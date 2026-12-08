package io.hapticlabs.flutter_player

import android.content.Context
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.hapticlabs.ahapplayer.AhapPlayer
import io.hapticlabs.engine.HapticPlayer
import io.hapticlabs.hapticlabsplayer.HapticlabsPlayer as Player
import io.hapticlabs.xmlplayer.XmlPlayer
import androidx.core.util.size

/**
 * Forwards the method channel `hapticlabs_player` to the players: `AhapPlayer` and `XmlPlayer` of
 * the haptics engine, and `HapticlabsPlayer` for the deprecated formats and OGG files. Flutter
 * calls it on the main thread, which the engine's players are called from.
 */
class HapticlabsPlayer :
    FlutterPlugin,
    MethodCallHandler {
    // The MethodChannel that will the communication between Flutter and native Android
    //
    // This local reference serves to register the plugin with the Flutter Engine and unregister it
    // when the Flutter Engine is detached from the Activity
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private val player: Player by lazy { Player(context) }
    private val ahapPlayer: AhapPlayer by lazy { AhapPlayer.getInstance(context) }
    private val xmlPlayer: XmlPlayer by lazy { XmlPlayer.getInstance(context) }

    /** What aborts the playbacks in progress, by the ids the Dart side gave them */
    private val playbacks = HashMap<Int, () -> Unit>()

    override fun onAttachedToEngine(hapticlabsPlayerBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(hapticlabsPlayerBinding.binaryMessenger, "hapticlabs_player")
        channel.setMethodCallHandler(this)
        context = hapticlabsPlayerBinding.applicationContext
        Video.register(hapticlabsPlayerBinding)
    }

    override fun onMethodCall(
        call: MethodCall,
        result: Result
    ) {
        try {
            handle(call, result)
        } catch (e: IllegalArgumentException) {
            result.error("invalid_argument", e.message, null)
        }
    }

    private fun playerOf(format: HapticFormat): HapticPlayer = when (format) {
        HapticFormat.AHAP -> ahapPlayer
        HapticFormat.XML -> xmlPlayer
    }

    /** @throws IllegalArgumentException if the call's argument isn't a string */
    private fun stringArgument(call: MethodCall): String =
        call.arguments as? String ?: throw IllegalArgumentException("Expected a string, got ${call.arguments}")

    /** @throws IllegalArgumentException if the call's arguments aren't what its method takes */
    private fun handle(
        call: MethodCall,
        result: Result
    ) {
        when (call.method) {
            "play" -> {
                val request = PlaybackRequest.of(call.arguments)
                val id = request.playbackId
                // Registered before playing, so that a playback that completes at once
                // unregisters itself
                playbacks[id] = {}
                var stopVideo = {}
                val abort = playerOf(request.load.format).play(
                    request.load.path,
                    request.load.hapticSupportLevel,
                    request.seekMillis,
                    request.amplitudeScale,
                    request.frequencyOffset,
                    request.durationScale,
                    request.accuratePulses,
                    request.audioVolume,
                    startCallback = { start ->
                        if (request.playsVideo) {
                            stopVideo = Video.playAlong(start)
                        }
                    }
                ) {
                    stopVideo()
                    playbacks.remove(id)
                    result.success(null)
                }
                if (playbacks.containsKey(id)) {
                    playbacks[id] = abort
                }
            }

            "abortPlayback" -> {
                playbacks[(call.arguments as? Number)?.toInt()]?.invoke()
                result.success(null)
            }

            "preload" -> {
                val request = LoadRequest.of(call.arguments)
                playerOf(request.format).preload(request.path, request.hapticSupportLevel) {
                    result.success(null)
                }
            }

            "unload" -> {
                val request = LoadRequest.of(call.arguments)
                playerOf(request.format).unload(request.path, request.hapticSupportLevel)
                result.success(null)
            }

            "unloadAll" -> {
                playerOf(HapticFormat.named(call.arguments)).unloadAll()
                result.success(null)
            }

            "clearCache" -> {
                // The engine's players share the cache
                ahapPlayer.clearCache()
                result.success(null)
            }

            "getMetadata" -> {
                val request = LoadRequest.of(call.arguments)
                playerOf(request.format).getMetadata(request.path) { metadata ->
                    result.success(metadata?.let(::channelMapOf))
                }
            }

            "playAndroidHaptics" -> {
                player.play(stringArgument(call)) {
                    result.success(null)
                }
            }

            "playPredefinedHaptics" -> {
                player.playBuiltIn(stringArgument(call))
                result.success(null)
            }

            "playHLA" -> {
                player.playHLA(stringArgument(call)) {
                    result.success(null)
                }
            }

            "playHAC" -> {
                player.playHAC(stringArgument(call)) {
                    result.success(null)
                }
            }

            "playOGG" -> {
                player.playOGG(stringArgument(call)) {
                    result.success(null)
                }
            }

            "preloadAndroidHaptics" -> {
                player.preload(stringArgument(call))
                result.success(null)
            }

            "preloadOGG" -> {
                player.preloadOGG(stringArgument(call))
                result.success(null)
            }

            "unloadAndroidHaptics" -> {
                player.unload(stringArgument(call))
                result.success(null)
            }

            "unloadOGG" -> {
                player.unloadOGG(stringArgument(call))
                result.success(null)
            }

            "unloadAllAndroidHaptics" -> {
                player.unloadAll()
                result.success(null)
            }

            "getAndroidConstants" -> {
                val constants = hashMapOf<String, Any>(
                    "hapticSupportLevel" to player.hapticsCapabilities.hapticSupportLevel,
                    "areOnOffHapticsSupported" to player.hapticsCapabilities.supportsOnOff,
                    "areAmplitudeControlHapticsSupported" to player.hapticsCapabilities.supportsAmplitudeControl,
                    "areAudioCoupledHapticsSupported" to player.hapticsCapabilities.supportsAudioCoupled,
                    "areEnvelopeHapticsSupported" to player.hapticsCapabilities.supportsEnvelopeEffects,
                    "resonanceFrequency" to player.hapticsCapabilities.resonantFrequency,
                    "qFactor" to player.hapticsCapabilities.qFactor,
                )

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
                    val frequencyResponse = player.hapticsCapabilities.frequencyResponse
                    if (frequencyResponse != null) {
                        // Convert SparseArray to HashMap
                        val freqMap = HashMap<Int, Float>()
                        for (i in 0 until frequencyResponse.frequenciesOutputAcceleration.size) {
                            val key = frequencyResponse.frequenciesOutputAcceleration.keyAt(i)
                            val value = frequencyResponse.frequenciesOutputAcceleration.valueAt(i)
                            freqMap[key] = value
                        }
                        constants.putAll(
                            mapOf(
                                "minFrequency" to frequencyResponse.minFrequencyHz,
                                "maxFrequency" to frequencyResponse.maxFrequencyHz,
                                "maxAcceleration" to frequencyResponse.maxOutputAccelerationGs,
                                "frequencyResponse" to freqMap,
                            )
                        )
                    }

                    val envelopeEffectInfo = player.hapticsCapabilities.envelopeEffectInfo
                    if (envelopeEffectInfo != null) {
                        constants.putAll(
                            mapOf(
                                "envelopeControlPointMinDurationMillis" to envelopeEffectInfo.minControlPointDurationMillis,
                                "envelopeControlPointMaxDurationMillis" to envelopeEffectInfo.maxControlPointDurationMillis,
                                "envelopeMaxControlPointCount" to envelopeEffectInfo.maxSize,
                                "envelopeMaxDurationMillis" to envelopeEffectInfo.maxDurationMillis,
                            )
                        )
                    }
                }

                result.success(constants)
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
