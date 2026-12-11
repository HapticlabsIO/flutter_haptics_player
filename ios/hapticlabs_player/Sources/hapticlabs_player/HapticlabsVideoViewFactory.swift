import Flutter
import UIKit

/// Makes the platform views of Dart's `HapticVideoView`, which Dart creates with their source:
/// the engine's `HapticVideoView`s, which the plugin plays by the ids of their platform views.
final class HapticlabsVideoViewFactory: NSObject, FlutterPlatformViewFactory {
  /// The type of the platform views, as Dart names it
  static let viewType = "hapticlabs_player/video_view"

  /// The video views by the ids of their platform views, which they leave once they're gone
  @MainActor private static let videoViews = NSMapTable<NSNumber, HapticVideoView>.strongToWeakObjects()

  /// - Returns: The video view whose platform view has the id `videoViewId`, if it's shown
  @MainActor
  static func videoView(withId videoViewId: Int) -> HapticVideoView? {
    videoViews.object(forKey: NSNumber(value: videoViewId))
  }

  /// - Parameter arguments: A video's source as the Dart side sends it: its `path`, with the
  ///   `assetKey` of the Flutter asset of that name
  /// - Returns: Where `FileFinder` found the video, or nil if `arguments` isn't a source
  static func source(of arguments: Any?) -> String? {
    guard let map = arguments as? [String: Any], let path = map["path"] as? String else {
      return nil
    }
    return FileFinder.path(of: path, assetKey: map["assetKey"] as? String)
  }

  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    MainActor.assumeIsolated {
      let platformView = VideoPlatformView(
        source: Self.source(of: args) ?? "",
        channel: FlutterMethodChannel(
          name: "hapticlabs_player/video_view_\(viewId)", binaryMessenger: messenger)
      )
      Self.videoViews.setObject(platformView.videoView, forKey: NSNumber(value: viewId))
      return platformView
    }
  }
}

/// Shows a video view in Dart. Over its channel, Dart sets its source, and learns when the video
/// loaded or failed to load.
private final class VideoPlatformView: NSObject, FlutterPlatformView {
  let videoView: HapticVideoView
  private let channel: FlutterMethodChannel

  @MainActor
  init(source: String, channel: FlutterMethodChannel) {
    let videoView = HapticVideoView(frame: .zero)
    self.videoView = videoView
    self.channel = channel
    super.init()
    videoView.source = Self.url(of: source)
    videoView.onLoad = {
      channel.invokeMethod("onLoad", arguments: nil)
    }
    videoView.onError = { error in
      channel.invokeMethod("onError", arguments: error.localizedDescription)
    }
    channel.setMethodCallHandler { call, result in
      MainActor.assumeIsolated {
        guard call.method == "setSource" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let source = HapticlabsVideoViewFactory.source(of: call.arguments) else {
          result(
            FlutterError(
              code: "invalid_argument",
              message: "Expected the video's source, got \(String(describing: call.arguments))",
              details: nil))
          return
        }
        videoView.source = Self.url(of: source)
        result(nil)
      }
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  func view() -> UIView {
    videoView
  }

  /// - Parameter source: A video where `FileFinder` found it: an http(s) URL, a file URL, an
  ///   absolute path in the filesystem or a path in the main bundle
  private static func url(of source: String) -> URL? {
    if source.hasPrefix("/") {
      return URL(fileURLWithPath: source)
    }
    if source.contains("://") {
      return URL(string: source)
    }
    return Bundle.main.resourceURL?.appendingPathComponent(source)
  }
}
