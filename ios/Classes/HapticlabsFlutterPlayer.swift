import Flutter
import HapticlabsPlayer
import UIKit

public class HapticlabsFlutterPlayer: NSObject, FlutterPlugin {
  private static var player = HapticlabsPlayer()

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "hapticlabs_player", binaryMessenger: registrar.messenger())
    let instance = HapticlabsFlutterPlayer()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "playAHAP", "playHaptics":
      if let ahapPath = (call.arguments as? String) {
        HapticlabsFlutterPlayer.player.playAHAP(
          ahapPath: ahapPath,
          onCompletion: {
            result(nil)
          },
          onFailure: { errorMessage in
            result(FlutterError(code: "PLAYBACK_ERROR", message: errorMessage, details: nil))
          })
      } else {
        result(
          FlutterError(
            code: "INVALID_ARGUMENT", message: "Expected a string argument for ahapPath",
            details: nil))
      }
      break
    case "playPredefinedHaptics":
      if let effectName = (call.arguments as? String) {
        Task { @MainActor in
          HapticlabsFlutterPlayer.player.playPredefinedIOSVibration(effectName)
        }
        result(nil)
      } else {
        result(
          FlutterError(
            code: "INVALID_ARGUMENT", message: "Expected a string argument for effectName",
            details: nil))
      }
      break
    case "setHapticsMute":
      if let shouldMute = (call.arguments as? Bool) {
        HapticlabsFlutterPlayer.player.setHapticsMute(mute: shouldMute)
        result(nil)
      } else {
        result(
          FlutterError(
            code: "INVALID_ARGUMENT", message: "Expected a boolean argument for shouldMute",
            details: nil))
      }
      break
    case "setAudioMute":
      if let shouldMute = (call.arguments as? Bool) {
        HapticlabsFlutterPlayer.player.setAudioMute(mute: shouldMute)
        result(nil)
      } else {
        result(
          FlutterError(
            code: "INVALID_ARGUMENT", message: "Expected a boolean argument for shouldMute",
            details: nil))
      }
      break
    case "isHapticsMuted":
      result(HapticlabsFlutterPlayer.player.isHapticsMuted())
      break
    case "isAudioMuted":
      result(HapticlabsFlutterPlayer.player.isAudioMuted())
      break
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
