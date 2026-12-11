package io.hapticlabs.flutter_player

import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.hapticlabs.ahapplayer.AhapPlayer
import io.hapticlabs.engine.HapticPlayer
import io.hapticlabs.engine.PlaybackStart
import io.hapticlabs.hapticlabsplayer.HapticlabsPlayer as Player
import io.hapticlabs.xmlplayer.XmlPlayer
import androidx.core.util.size
import java.io.IOException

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
    private lateinit var files: FileFinder
    private val player: Player by lazy { Player(context) }
    private val ahapPlayer: AhapPlayer by lazy { AhapPlayer.getInstance(context) }
    private val xmlPlayer: XmlPlayer by lazy { XmlPlayer.getInstance(context) }

    /** What aborts the playbacks in progress, by the ids the Dart side gave them */
    private val playbacks = HashMap<Int, () -> Unit>()

    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(hapticlabsPlayerBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(hapticlabsPlayerBinding.binaryMessenger, "hapticlabs_player")
        channel.setMethodCallHandler(this)
        context = hapticlabsPlayerBinding.applicationContext
        files = FileFinder(::isAsset, hapticlabsPlayerBinding.flutterAssets::getAssetFilePathByName)
        Video.register(hapticlabsPlayerBinding, files)
    }

    /** @return Whether the app's assets have a file at [path] */
    private fun isAsset(path: String): Boolean = try {
        context.assets.open(path).close()
        true
    } catch (missing: IOException) {
        false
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
                val request = PlaybackRequest.of(call.arguments, files)
                val player = playerOf(request.load.format)
                startPlayback(request.playbackId, request.videoViewId, request.seekMillis, result) { startCallback, completionCallback ->
                    val looping = if (request.loop) {
                        Video.playLooping(player, request, startCallback, completionCallback)
                    } else {
                        null
                    }
                    looping ?: player.play(
                        request.load.path,
                        request.load.hapticSupportLevel,
                        request.seekMillis,
                        request.amplitudeScale,
                        request.frequencyOffset,
                        request.durationScale,
                        request.accuratePulses,
                        request.audioVolume,
                        playingAlong(request.videoViewId, startCallback),
                        completionCallback
                    )
                }
            }

            "playVideo" -> {
                val request = VideoRequest.of(call.arguments)
                startPlayback(request.playbackId, request.videoViewId, request.seekMillis, result) { startCallback, completionCallback ->
                    playClock(
                        request.seekMillis,
                        Video.durationMillis(request.videoViewId),
                        request.loop,
                        playingAlong(request.videoViewId, startCallback),
                        completionCallback
                    )
                }
            }

            "abortPlayback" -> {
                playbacks[(call.arguments as? Number)?.toInt()]?.invoke()
                result.success(null)
            }

            "preload" -> {
                val request = LoadRequest.of(call.arguments, files)
                playerOf(request.format).preload(request.path, request.hapticSupportLevel) {
                    result.success(null)
                }
            }

            "unload" -> {
                val request = LoadRequest.of(call.arguments, files)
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
                val request = LoadRequest.of(call.arguments, files)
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
                val capabilities = player.hapticsCapabilities
                val constants = hashMapOf<String, Any>(
                    "hapticSupportLevel" to capabilities.hapticSupportLevel,
                    "areOnOffHapticsSupported" to capabilities.supportsOnOff,
                    "areAmplitudeControlHapticsSupported" to capabilities.supportsAmplitudeControl,
                    "areAudioCoupledHapticsSupported" to capabilities.supportsAudioCoupled,
                    "areEnvelopeHapticsSupported" to capabilities.supportsEnvelopeEffects,
                    "areVendorHapticsSupported" to capabilities.supportsVendorHaptics,
                )
                capabilities.vendorHapticsVersion?.let { constants["vendorHapticsVersion"] = it }
                // NaN where the device doesn't report them, which Dart reads as null
                if (!capabilities.resonantFrequency.isNaN()) {
                    constants["resonanceFrequency"] = capabilities.resonantFrequency
                }
                if (!capabilities.qFactor.isNaN()) {
                    constants["qFactor"] = capabilities.qFactor
                }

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

    /**
     * @return [startCallback], which also plays the video view whose platform view has the id
     * [videoViewId] along with the playback
     */
    private fun playingAlong(videoViewId: Int, startCallback: (PlaybackStart) -> Unit): (PlaybackStart) -> Unit = {
        Video.playAlong(videoViewId, it)
        startCallback(it)
    }

    /**
     * Starts a playback with [play], which takes the start and completion callbacks and returns
     * what aborts it, and sends [result] once it completes or is aborted with `abortPlayback` where
     * it was then, in seconds of its time. [play] plays the video view whose platform view has the
     * id [videoViewId] along, if any, such as through [playingAlong]: once the playback ends, it
     * goes back to its start, and once it's aborted, it stays where it is.
     */
    private fun startPlayback(
        id: Int,
        videoViewId: Int,
        seekMillis: Long,
        result: Result,
        play: (startCallback: (PlaybackStart) -> Unit, completionCallback: () -> Unit) -> () -> Unit
    ) {
        // Registered before playing, so that a playback that completes at once unregisters itself
        playbacks[id] = {}
        var start: PlaybackStart? = null
        var isAborted = false
        val abort = play({ start = it }) {
            if (isAborted) Video.pause(videoViewId) else Video.rewind(videoViewId)
            playbacks.remove(id)
            val positionMillis = start?.let { SystemClock.uptimeMillis() - it.uptimeMillis } ?: seekMillis
            result.success(positionMillis / 1000.0)
        }
        if (playbacks.containsKey(id)) {
            playbacks[id] = {
                isAborted = true
                abort()
            }
        }
    }

    /**
     * Plays nothing but time, for a video without haptics: starts right away from [seekMillis], and
     * completes once [durationMillis] passed, if it's known, or when aborted. With [loop], it starts
     * again from the start each time [durationMillis] passed instead, until aborted.
     *
     * @return What aborts it
     */
    private fun playClock(
        seekMillis: Long,
        durationMillis: Long?,
        loop: Boolean,
        startCallback: (PlaybackStart) -> Unit,
        completionCallback: () -> Unit
    ): () -> Unit {
        // Identifies what the clock scheduled, so that aborting drops it
        val token = Any()
        var isComplete = false
        val complete = {
            if (!isComplete) {
                isComplete = true
                mainHandler.removeCallbacksAndMessages(token)
                completionCallback()
            }
        }
        var startUptimeMillis = SystemClock.uptimeMillis() - seekMillis
        startCallback(PlaybackStart(startUptimeMillis, 1.0))
        if (durationMillis != null) {
            val end = object : Runnable {
                override fun run() {
                    if (!loop || durationMillis <= 0) {
                        complete()
                        return
                    }
                    // From where the last round ended, so that the rounds don't drift
                    startUptimeMillis += durationMillis
                    startCallback(PlaybackStart(startUptimeMillis, 1.0))
                    mainHandler.postAtTime(this, token, startUptimeMillis + durationMillis)
                }
            }
            mainHandler.postAtTime(end, token, startUptimeMillis + durationMillis)
        }
        return complete
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
