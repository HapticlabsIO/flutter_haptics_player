import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The type of the platform views that show videos.
const _viewType = 'hapticlabs_player/video_view';

/// Shows a video, muted and letterboxed to fit, still at its start until a
/// playback started with `PlaybackOptions.playsVideo` plays it along: from
/// where that playback is, in sync with its haptics and audio, until it ends.
/// Then it goes back to the start. A view shown while such a playback plays
/// joins it.
///
/// Its audio doesn't play: link the video in the haptic file to play that
/// along.
///
/// On Android, apps include it with `hapticlabs_player.video=true` in
/// `android/gradle.properties`. Without it, the platform view fails to be
/// created, with an error that says so.
class HapticVideoView extends StatefulWidget {
  const HapticVideoView({
    super.key,
    required this.source,
    this.onLoad,
    this.onError,
  });

  /// The video: an http(s) URL, a file URL, an absolute path in the filesystem
  /// or a path in the app's assets (Android) or main bundle (iOS), like the
  /// `mediaPaths` of a file's metadata.
  final String source;

  /// Called once the video is loaded and shows its first frame.
  final VoidCallback? onLoad;

  /// Called with why, if the video fails to load.
  final ValueChanged<String>? onError;

  @override
  State<HapticVideoView> createState() => _HapticVideoViewState();
}

class _HapticVideoViewState extends State<HapticVideoView> {
  /// The source the platform view is created with.
  late final String _initialSource = widget.source;

  /// The channel of the platform view, once it's created.
  MethodChannel? _channel;

  @override
  void didUpdateWidget(HapticVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source) {
      _channel?.invokeMethod<void>('setSource', widget.source);
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _onPlatformViewCreated(int id) {
    final channel = MethodChannel('hapticlabs_player/video_view_$id');
    channel.setMethodCallHandler(_handle);
    _channel = channel;
    // The source may have changed while the view was being created
    if (widget.source != _initialSource) {
      channel.invokeMethod<void>('setSource', widget.source);
    }
  }

  Future<void> _handle(MethodCall call) async {
    switch (call.method) {
      case 'onLoad':
        widget.onLoad?.call();
      case 'onError':
        widget.onError?.call('${call.arguments}');
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidView(
          viewType: _viewType,
          creationParams: _initialSource,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _onPlatformViewCreated,
        );
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: _viewType,
          creationParams: _initialSource,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _onPlatformViewCreated,
        );
      default:
        throw UnsupportedError(
          'HapticVideoView only shows videos on Android and iOS.',
        );
    }
  }
}
