package io.hapticlabs.flutter_player

import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.hapticlabs.hapticlabsplayer.HapticlabsPlayer as Player
import androidx.core.util.size

/** HapticlabsPlayer */
class HapticlabsPlayer :
    FlutterPlugin,
    MethodCallHandler {
    // The MethodChannel that will the communication between Flutter and native Android
    //
    // This local reference serves to register the plugin with the Flutter Engine and unregister it
    // when the Flutter Engine is detached from the Activity
    private lateinit var channel: MethodChannel
    private lateinit var player: Player

    override fun onAttachedToEngine(hapticlabsPlayerBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(hapticlabsPlayerBinding.binaryMessenger, "hapticlabs_player")
        channel.setMethodCallHandler(this)
        player = Player(hapticlabsPlayerBinding.applicationContext)
    }

    override fun onMethodCall(
        call: MethodCall,
        result: Result
    ) {
        when (call.method) {
            "playHaptics" -> {
                val path = call.arguments<String>()
                if (path == null) {
                    result.error("path", "path is null", null)
                } else {
                    player.play(path) {
                        result.success(null)
                    }
                }
            }

            "playPredefinedHaptics" -> {
                val effectName = call.arguments<String>()
                if (effectName == null) {
                    result.error("effectName", "effectName is null", null)
                } else {
                    player.playBuiltIn(effectName)
                    result.success(null)
                }
            }

            "playHLA" -> {
                val path = call.arguments<String>()
                if (path == null) {
                    result.error("path", "path is null", null)
                } else {
                    player.playHLA(path) {
                        result.success(null)
                    }
                }
            }

            "playHAC" -> {
                val path = call.arguments<String>()
                if (path == null) {
                    result.error("path", "path is null", null)
                } else {
                    player.playHAC(path) {
                        result.success(null)
                    }
                }
            }

            "playOGG" -> {
                val path = call.arguments<String>()
                if (path == null) {
                    result.error("path", "path is null", null)
                } else {
                    player.playOGG(path) {
                        result.success(null)
                    }
                }
            }

            "preload" -> {
                val path = call.arguments<String>()
                if (path == null) {
                    result.error("path", "path is null", null)
                } else {
                    player.preload(path)
                    result.success(null)
                }
            }

            "preloadOGG" -> {
                val path = call.arguments<String>()
                if (path == null) {
                    result.error("path", "path is null", null)
                } else {
                    player.preloadOGG(path)
                    result.success(null)
                }
            }

            "unload" -> {
                val path = call.arguments<String>()
                if (path == null) {
                    result.error("path", "path is null", null)
                } else {
                    player.unload(path)
                    result.success(null)
                }
            }

            "unloadOGG" -> {
                val path = call.arguments<String>()
                if (path == null) {
                    result.error("path", "path is null", null)
                } else {
                    player.unloadOGG(path)
                }
            }

            "unloadAll" -> {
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
