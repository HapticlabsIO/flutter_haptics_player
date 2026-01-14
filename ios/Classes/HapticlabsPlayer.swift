import Flutter
import UIKit

public class HapticlabsPlayer: NSObject, HapticlabsPlayer {
  public static func register(with registrar: HapticlabsPlayerRegistrar) {
    let channel = FlutterMethodChannel(name: "hapticlabs_player", binaryMessenger: registrar.messenger())
    let instance = HapticlabsPlayer()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getPlatformVersion":
      result("iOS " + UIDevice.current.systemVersion)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
