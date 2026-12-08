import Flutter
import UIKit

/// Makes the platform views of Dart's `HapticVideoView`, which Dart creates with their source:
/// the engine's `HapticVideoView`s, which play along with the playbacks started with `playsVideo`
/// while they're in a window.
final class HapticlabsVideoViewFactory: NSObject, FlutterPlatformViewFactory {
  /// The type of the platform views, as Dart names it
  static let viewType = "hapticlabs_player/video_view"

  /// The video views in a window, which play along with the playbacks started with `playsVideo`
  @MainActor static let videoViews = PlayAlongGroup()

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
      VideoPlatformView(
        source: args as? String ?? "",
        channel: FlutterMethodChannel(
          name: "hapticlabs_player/video_view_\(viewId)", binaryMessenger: messenger)
      )
    }
  }
}

/// Shows a video view in Dart. Over its channel, Dart sets its source, and learns when the video
/// loaded or failed to load.
private final class VideoPlatformView: NSObject, FlutterPlatformView {
  private let container: WindowObservingView
  private let channel: FlutterMethodChannel

  @MainActor
  init(source: String, channel: FlutterMethodChannel) {
    let videoView = HapticVideoView(frame: .zero)
    container = WindowObservingView(videoView: videoView)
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
        guard let source = call.arguments as? String else {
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
    container
  }

  /// - Parameter source: An http(s) URL, a file URL, an absolute path in the filesystem or a path
  ///   in the main bundle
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

/// Holds a video view, in the group that plays along while it's in a window.
private final class WindowObservingView: UIView {
  private let videoView: HapticVideoView

  init(videoView: HapticVideoView) {
    self.videoView = videoView
    super.init(frame: .zero)
    videoView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addSubview(videoView)
  }

  required init?(coder: NSCoder) {
    nil
  }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    if window != nil {
      HapticlabsVideoViewFactory.videoViews.add(videoView)
    } else {
      // Rewound, so that it doesn't play on out of sight
      HapticlabsVideoViewFactory.videoViews.remove(videoView)
      videoView.rewind()
    }
  }
}
