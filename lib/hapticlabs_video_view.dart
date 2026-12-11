import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'hapticlabs_player.dart' show androidFormatOf;
import 'hapticlabs_player_platform_interface.dart';
import 'src/flutter_assets.dart';

/// The type of the platform views that show videos.
const _viewType = 'hapticlabs_player/video_view';

/// The paths of the haptic file that plays on each platform, like
/// `HapticlabsPlayer.playHaptics` takes them.
@immutable
class HapticPaths {
  /// The AHAP file for Android, or a vibration XML file. Relative to the app's
  /// assets root, or absolute.
  final String? androidPath;

  /// The AHAP file for iOS. Relative to the app's main bundle root, or
  /// absolute.
  final String? iosPath;

  const HapticPaths({this.androidPath, this.iosPath});

  @override
  bool operator ==(Object other) =>
      other is HapticPaths &&
      other.androidPath == androidPath &&
      other.iosPath == iosPath;

  @override
  int get hashCode => Object.hash(androidPath, iosPath);
}

/// Shows a video, muted and letterboxed to fit, and plays its [haptics] along
/// with it, with the audio of the media the file links, unless [paused]: once,
/// or on repeat with [loop].
///
/// The haptic playback sets the time: it starts once the video is loaded, and
/// the video follows it natively, from where it is and at the rate
/// `durationScale` plays the media's audio. So link the video in the haptic
/// file to play its audio, and preload the file to start without delay.
/// Without [haptics], the video plays by itself, still muted.
///
/// On Android, apps include it with `hapticlabs_player.video=true` in
/// `android/gradle.properties`. Without it, the platform view fails to be
/// created, with an error that says so.
///
/// Throws an [ArgumentError] for [playbackOptions] outside of their ranges,
/// and on Android for [haptics] of another format than AHAP or vibration XML.
class HapticVideoView extends StatefulWidget {
  const HapticVideoView({
    super.key,
    required this.source,
    this.haptics,
    this.paused = false,
    this.loop = false,
    this.playbackOptions = const PlaybackOptions(),
    this.onLoad,
    this.onError,
    this.onEnd,
  });

  /// The video: an http(s) URL, a file URL, an absolute path in the filesystem
  /// or a path in the app's assets (Android) or main bundle (iOS), like the
  /// `mediaPaths` of a file's metadata.
  ///
  /// Another video joins the haptics where they are, once it's loaded, and
  /// another video along with other haptics starts from the beginning. Without
  /// haptics, another video starts from its beginning.
  final String source;

  /// The haptic file that plays along with the video, with the audio of the
  /// media it links: an AHAP file, or on Android a vibration XML file. Without
  /// one for the platform the app runs on, the video plays by itself.
  ///
  /// Another file, or one added to a video that plays, starts where the video
  /// is, and without one the video plays on from where it is.
  final HapticPaths? haptics;

  /// Whether the haptics, the audio and the video stop where they are, to go
  /// on from there once it's false again.
  final bool paused;

  /// Whether the haptics and the video play on repeat. Each round lasts until
  /// both the haptic file and the video ended, so the longer of the two sets
  /// its length, and then both start again from their beginning. Without
  /// [haptics], the video repeats. Preload the haptic file, or each round
  /// loads it before it starts. A change while it plays goes on from where it
  /// is.
  final bool loop;

  /// How the haptic file plays, other than its `seek`, which doesn't apply. A
  /// change while it plays restarts it from where it is. Without [haptics],
  /// they don't apply.
  final PlaybackOptions playbackOptions;

  /// Called once the video is loaded and shows its first frame.
  final VoidCallback? onLoad;

  /// Called with why, if the video fails to load.
  final ValueChanged<String>? onError;

  /// Called once the haptic file, or without one the video, played to its end,
  /// which a [loop] never does. The video is back at its start then, and plays
  /// again once [paused] turned true and then false.
  final VoidCallback? onEnd;

  @override
  State<HapticVideoView> createState() => _HapticVideoViewState();
}

/// The haptic file that plays on the platform the app runs on, and its format.
typedef _EngineFile = ({HapticFormat format, String path});

/// What a view plays: its video, its haptic file if any, and an epoch, which
/// advances when neither of them stays as it was, which starts from the
/// beginning.
typedef _Items = ({String source, _EngineFile? haptics, int epoch});

/// Where a view's playback stopped: in the epoch of the items it was in, and
/// in seconds of the media's time, the haptic file's own, before
/// `durationScale` stretches it, which is the video's.
typedef _Position = ({int epoch, double seconds});

/// The file of [haptics] that plays on the platform the app runs on, if any.
///
/// Throws an [ArgumentError] for a format that the haptics engine doesn't play.
_EngineFile? _engineFileOf(HapticPaths? haptics) {
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      final path = haptics?.iosPath;
      return path == null ? null : (format: HapticFormat.ahap, path: path);
    case TargetPlatform.android:
      final path = haptics?.androidPath;
      if (path == null) {
        return null;
      }
      final format = androidFormatOf(path);
      if (format == null) {
        throw ArgumentError.value(
          path,
          'haptics',
          'HapticVideoView plays AHAP and vibration XML files',
        );
      }
      return (format: format, path: path);
    default:
      return null;
  }
}

class _HapticVideoViewState extends State<HapticVideoView> {
  /// The source the platform view is created with.
  late final String _initialSource = widget.source;

  /// The channel of the platform view, once it's created.
  MethodChannel? _channel;

  /// The id of the platform view, once it's created, by which the native side
  /// finds the video to play.
  int? _viewId;

  late _Items _items;

  /// The epoch of the last video that loaded.
  int? _loadedEpoch;

  /// The epoch that played to its end, until the view is paused.
  int? _endedEpoch;

  _Position _position = (epoch: 0, seconds: 0);

  /// What plays, while something does: what tells it apart, and what aborts it.
  ({Object key, void Function() abort})? _playing;

  /// Completes once the last playback did, and [_position] tells where.
  Future<void> _lastPlayback = Future.value();

  @override
  void initState() {
    super.initState();
    _items = (
      source: widget.source,
      haptics: _engineFileOf(widget.haptics),
      epoch: 0,
    );
  }

  @override
  void didUpdateWidget(HapticVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source) {
      _channel?.invokeMethod<void>('setSource', fileArguments(widget.source));
    }
    final haptics = _engineFileOf(widget.haptics);
    if (_items.source != widget.source || _items.haptics != haptics) {
      // What stays plays on, and what's new joins it there
      final staysInPart =
          _items.source == widget.source ||
          (haptics != null && _items.haptics == haptics);
      _items = (
        source: widget.source,
        haptics: haptics,
        epoch: staysInPart ? _items.epoch : _items.epoch + 1,
      );
    }
    if (widget.paused) {
      _endedEpoch = null;
    }
    _update();
  }

  @override
  void dispose() {
    _playing?.abort();
    _playing = null;
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  /// Starts what the view should play, unless it plays already, after
  /// aborting what it played before.
  void _update() {
    final viewId = _viewId;
    final epoch = _items.epoch;
    final file = _items.haptics;
    // Starts once a video of the epoch loaded, and plays on while another
    // replaces it, which the engine plays along from where the playback is
    final plays =
        !widget.paused && _loadedEpoch == epoch && _endedEpoch != epoch;
    final Object? key = plays && viewId != null
        ? (
            epoch,
            file,
            file == null ? null : widget.playbackOptions.copyWith(seek: 0),
            widget.loop,
          )
        : null;
    if (key == _playing?.key) {
      return;
    }
    _playing?.abort();
    _playing = key == null || viewId == null
        ? null
        : (key: key, abort: _start(viewId, epoch, file));
  }

  /// Plays [file], or without one the video by itself, from where the last
  /// playback of [epoch] stopped, once that playback settled.
  ///
  /// Returns what aborts it.
  void Function() _start(int viewId, int epoch, _EngineFile? file) {
    var isAborted = false;
    void Function() abortPlayback = () {};
    final previousPlayback = _lastPlayback;
    _lastPlayback =
        () async {
          await previousPlayback;
          if (isAborted) {
            return;
          }
          final options = widget.playbackOptions;
          final loop = widget.loop;
          // How much slower the playback's time runs than the media's
          final timeScale = file == null ? 1.0 : options.durationScale;
          final seek =
              (_position.epoch == epoch ? _position.seconds : 0) * timeScale;
          final platform = HapticlabsPlayerPlatform.instance;
          final playback = file == null
              ? platform.playVideo(videoViewId: viewId, seek: seek, loop: loop)
              : platform.playWithVideo(
                  file.format,
                  file.path,
                  options.copyWith(seek: seek),
                  videoViewId: viewId,
                  loop: loop,
                );
          abortPlayback = playback.abort;
          final stoppedAt = await playback;
          if (isAborted) {
            _position = (epoch: epoch, seconds: stoppedAt / timeScale);
            return;
          }
          _position = (epoch: epoch, seconds: 0);
          if (mounted) {
            _endedEpoch = epoch;
            _update();
            widget.onEnd?.call();
          }
        }().catchError((Object error, StackTrace stack) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'hapticlabs_player',
              context: ErrorDescription('while HapticVideoView played'),
            ),
          );
        });
    return () {
      isAborted = true;
      abortPlayback();
    };
  }

  void _onPlatformViewCreated(int id) {
    final channel = MethodChannel('hapticlabs_player/video_view_$id');
    channel.setMethodCallHandler(_handle);
    _channel = channel;
    _viewId = id;
    // The source may have changed while the view was being created
    if (widget.source != _initialSource) {
      channel.invokeMethod<void>('setSource', fileArguments(widget.source));
    }
    _update();
  }

  Future<void> _handle(MethodCall call) async {
    switch (call.method) {
      case 'onLoad':
        _loadedEpoch = _items.epoch;
        _update();
        widget.onLoad?.call();
      case 'onError':
        widget.onError?.call('${call.arguments}');
    }
  }

  @override
  Widget build(BuildContext context) {
    widget.playbackOptions.validate();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidView(
          viewType: _viewType,
          creationParams: fileArguments(_initialSource),
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _onPlatformViewCreated,
        );
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: _viewType,
          creationParams: fileArguments(_initialSource),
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
