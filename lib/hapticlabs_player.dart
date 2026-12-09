import 'package:flutter/foundation.dart';

import 'hapticlabs_player_platform_interface.dart';

export 'hapticlabs_player_platform_interface.dart'
    show
        AndroidHapticCapabilities,
        AndroidPredefinedHapticEffect,
        HapticFormat,
        HapticMetadata,
        HapticPlayback,
        IOSPredefinedHapticEffect,
        LoadOptions,
        PlaybackOptions;
export 'hapticlabs_video_view.dart' show HapticPaths, HapticVideoView;

/// The format a file on Android plays as, by its extension: one of the haptics
/// engine's, or null for the deprecated formats, OGG files and directories.
HapticFormat? androidFormatOf(String path) {
  switch (extensionOf(path)) {
    case 'ahap':
      return HapticFormat.ahap;
    case 'xml':
      return HapticFormat.xml;
    default:
      return null;
  }
}

/// The extension of [path] in lower case, or an empty string without one.
String extensionOf(String path) {
  final dot = path.lastIndexOf('.');
  return dot <= path.lastIndexOf('/')
      ? ''
      : path.substring(dot + 1).toLowerCase();
}

/// A cross-platform haptic feedback player for Android and iOS devices.
///
/// Files play through the haptics engine, which mixes the haptics of the files
/// playing together, plays the audio of the media they link, and caches what
/// it renders on disk. Paths are absolute (starting with `/`), or relative to
/// the app's assets root on Android and to its main bundle root on iOS.
class HapticlabsPlayer {
  /// Plays the file at [iosPath] on iOS and the file at [androidPath] on
  /// Android.
  ///
  /// On iOS, the AHAP file plays like [playAHAP]. On Android, [androidPath]
  /// plays by its extension: an AHAP file like [playAHAP], a vibration XML
  /// file like `playAndroidXML`, and the deprecated formats like `playHAC`,
  /// `playHLA`, `playOGG` or a directory of them, without [options] and
  /// without aborting.
  ///
  /// `androidPath` - The file path to an .ahap, .xml, .hac, .hla or .ogg file,
  /// or a directory with `lvl1/main.hla`, `lvl2/main.hla` and `lvl3/main.ogg`,
  /// for Android devices.
  ///
  /// `iosPath` - The file path to an .ahap file for iOS devices.
  ///
  /// `options` - How the file plays.
  ///
  /// Returns a [HapticPlayback], a `Future` that completes when the playback
  /// is complete or aborted. Nothing plays, and it completes right away, if no
  /// path is given for the platform the app runs on. Throws an [ArgumentError]
  /// for options outside of their ranges.
  HapticPlayback playHaptics({
    String? androidPath,
    String? iosPath,
    PlaybackOptions options = const PlaybackOptions(),
  }) {
    final path = _pathOfPlatform(androidPath: androidPath, iosPath: iosPath);
    if (path == null) {
      return HapticPlayback.none();
    }
    final format = _formatOfPlatform(path);
    if (format != null) {
      return _play(format, path, options);
    }
    final platform = HapticlabsPlayerPlatform.instance;
    switch (extensionOf(path)) {
      case 'hla':
        return HapticPlayback(platform.playHLA(path), () {});
      case 'ogg':
        return HapticPlayback(platform.playOGG(path), () {});
      default:
        return HapticPlayback(platform.playAndroidHaptics(path), () {});
    }
  }

  /// Preloads the file that [playHaptics] plays on the platform the app runs
  /// on, like [preloadAHAP] or `preloadAndroidXML`, so that it plays with low
  /// latency. An OGG file preloads like `preloadOGG`, and a HAC file or a
  /// directory like `preload`; an HLA file can't be preloaded by itself.
  Future<void> preloadHaptics({
    String? androidPath,
    String? iosPath,
    LoadOptions options = const LoadOptions(),
  }) {
    final path = _pathOfPlatform(androidPath: androidPath, iosPath: iosPath);
    if (path == null) {
      return Future.value();
    }
    final platform = HapticlabsPlayerPlatform.instance;
    final format = _formatOfPlatform(path);
    if (format != null) {
      options.validate();
      return platform.preload(format, path, options);
    }
    switch (extensionOf(path)) {
      case 'ogg':
        return platform.preloadOGG(path);
      case 'hla':
        throw ArgumentError.value(
          path,
          'androidPath',
          'HLA files are preloaded by their directory',
        );
      default:
        return platform.preloadAndroidHaptics(path);
    }
  }

  /// Unloads the file that [preloadHaptics] preloaded on the platform the app
  /// runs on.
  Future<void> unloadHaptics({
    String? androidPath,
    String? iosPath,
    LoadOptions options = const LoadOptions(),
  }) {
    final path = _pathOfPlatform(androidPath: androidPath, iosPath: iosPath);
    if (path == null) {
      return Future.value();
    }
    final platform = HapticlabsPlayerPlatform.instance;
    final format = _formatOfPlatform(path);
    if (format != null) {
      options.validate();
      return platform.unload(format, path, options);
    }
    switch (extensionOf(path)) {
      case 'ogg':
        return platform.unloadOGG(path);
      case 'hla':
        throw ArgumentError.value(
          path,
          'androidPath',
          'HLA files are unloaded by their directory',
        );
      default:
        return platform.unloadAndroidHaptics(path);
    }
  }

  /// Unloads all AHAP and vibration XML files that were preloaded. The
  /// deprecated formats and OGG files stay loaded, see `unloadAll`.
  Future<void> unloadAllHaptics() async {
    final platform = HapticlabsPlayerPlatform.instance;
    await platform.unloadAll(HapticFormat.ahap);
    if (defaultTargetPlatform == TargetPlatform.android) {
      await platform.unloadAll(HapticFormat.xml);
    }
  }

  /// Gets what the file that [playHaptics] plays on the platform the app runs
  /// on plays, or null if it can't be read, or is of one of the deprecated
  /// formats, an OGG file or a directory.
  Future<HapticMetadata?> getHapticsMetadata({
    String? androidPath,
    String? iosPath,
  }) {
    final path = _pathOfPlatform(androidPath: androidPath, iosPath: iosPath);
    final format = path == null ? null : _formatOfPlatform(path);
    if (path == null || format == null) {
      return Future.value(null);
    }
    return HapticlabsPlayerPlatform.instance.getMetadata(format, path);
  }

  /// Plays an AHAP file from the specified [path], together with the AHAP files
  /// its description lists and the audio files it references.
  ///
  /// Plays right away if the file is preloaded, see [preloadAHAP]. Otherwise,
  /// loads it in the background first.
  ///
  /// `path` - The file path to the .ahap file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root on Android, or its main bundle root on iOS.
  ///
  /// `options` - How the file plays.
  ///
  /// Returns a [HapticPlayback], a `Future` that completes when the playback
  /// is complete or aborted. Throws an [ArgumentError] for options outside of
  /// their ranges.
  HapticPlayback playAHAP(
    String path, {
    PlaybackOptions options = const PlaybackOptions(),
  }) {
    return _play(HapticFormat.ahap, path, options);
  }

  /// Preloads an AHAP file for low-latency playback, and keeps it in memory
  /// until [unloadAHAP] or [unloadAllAHAP]. On iOS it also keeps the file's
  /// Core Haptics players made and starts their engine, releasing the players
  /// kept the longest once Core Haptics holds no more audio, see the README.
  ///
  /// `path` - The file path to the .ahap file, as for [playAHAP].
  ///
  /// `options` - How the file is loaded.
  ///
  /// Returns a `Future` that completes once the file is loaded. From then on,
  /// [playAHAP] starts right away.
  Future<void> preloadAHAP(
    String path, {
    LoadOptions options = const LoadOptions(),
  }) {
    options.validate();
    return HapticlabsPlayerPlatform.instance.preload(
      HapticFormat.ahap,
      path,
      options,
    );
  }

  /// Unloads an AHAP file preloaded with [preloadAHAP].
  ///
  /// `path` - The path the file was preloaded with.
  ///
  /// `options` - The options the file was preloaded with.
  Future<void> unloadAHAP(
    String path, {
    LoadOptions options = const LoadOptions(),
  }) {
    options.validate();
    return HapticlabsPlayerPlatform.instance.unload(
      HapticFormat.ahap,
      path,
      options,
    );
  }

  /// Unloads all AHAP files preloaded with [preloadAHAP].
  Future<void> unloadAllAHAP() {
    return HapticlabsPlayerPlatform.instance.unloadAll(HapticFormat.ahap);
  }

  /// Gets what an AHAP file plays.
  ///
  /// `path` - The file path to the .ahap file, as for [playAHAP].
  ///
  /// Returns a `Future` that completes with the file's [HapticMetadata], or
  /// with null if the file can't be read.
  Future<HapticMetadata?> getAHAPMetadata(String path) {
    return HapticlabsPlayerPlatform.instance.getMetadata(
      HapticFormat.ahap,
      path,
    );
  }

  /// Deletes the files rendered for AHAP and vibration XML files from disk,
  /// such as the audio extracted from their media. They are rendered again when
  /// the files play or preload next.
  Future<void> clearHapticsCache() {
    return HapticlabsPlayerPlatform.instance.clearCache();
  }

  /// Plays predefined haptic effects for Android and iOS devices.
  ///
  /// `androidEffect` - The predefined haptic effect to play on Android devices.
  ///
  /// `iosEffect` - The predefined haptic effect to play on iOS devices.
  ///
  /// Returns a `Future` that completes when the haptic playback has started.
  Future<void> playPredefinedHaptics({
    AndroidPredefinedHapticEffect? androidEffect,
    IOSPredefinedHapticEffect? iosEffect,
  }) {
    return HapticlabsPlayerPlatform.instance.playPredefinedHaptics(
      androidEffect: androidEffect,
      iosEffect: iosEffect,
    );
  }

  /// Plays a file with one of the haptics engine's players, checking the
  /// options first.
  HapticPlayback _play(
    HapticFormat format,
    String path,
    PlaybackOptions options,
  ) {
    options.validate();
    return HapticlabsPlayerPlatform.instance.play(format, path, options);
  }

  /// The path for the platform the app runs on, or null if there is none.
  static String? _pathOfPlatform({String? androidPath, String? iosPath}) {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return androidPath;
      case TargetPlatform.iOS:
        return iosPath;
      default:
        return null;
    }
  }

  /// The format a file of the platform plays as: AHAP on iOS, by its
  /// extension on Android.
  static HapticFormat? _formatOfPlatform(String path) {
    return defaultTargetPlatform == TargetPlatform.iOS
        ? HapticFormat.ahap
        : androidFormatOf(path);
  }
}
