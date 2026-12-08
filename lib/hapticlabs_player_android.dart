import 'hapticlabs_player_platform_interface.dart';
import 'hapticlabs_player.dart';

/// Android-specific extensions for the HapticlabsPlayer.
extension AndroidHapticlabsPlayer on HapticlabsPlayer {
  /// Plays a vibration XML file from the specified [path], together with the
  /// media it links in an `hl_media` comment.
  ///
  /// Both of Android's root tags play, `vibration-effect` and `hapticPattern`.
  /// Repeating effects play until the playback is aborted with
  /// [HapticPlayback.abort].
  ///
  /// `path` - The file path to the .xml file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  ///
  /// `options` - How the file plays.
  ///
  /// Returns a [HapticPlayback], a `Future` that completes when the playback
  /// is complete or aborted. Throws an [ArgumentError] for options outside of
  /// their ranges.
  HapticPlayback playAndroidXML(
    String path, {
    PlaybackOptions options = const PlaybackOptions(),
  }) {
    options.validate();
    return HapticlabsPlayerPlatform.instance.play(
      HapticFormat.xml,
      path,
      options,
    );
  }

  /// Preloads a vibration XML file for low-latency playback, and keeps it in
  /// memory until [unloadAndroidXML] or [unloadAllAndroidXML].
  ///
  /// `path` - The file path to the .xml file, as for [playAndroidXML].
  ///
  /// `options` - How the file is loaded.
  ///
  /// Returns a `Future` that completes once the file is loaded. From then on,
  /// [playAndroidXML] starts right away.
  Future<void> preloadAndroidXML(
    String path, {
    LoadOptions options = const LoadOptions(),
  }) {
    options.validate();
    return HapticlabsPlayerPlatform.instance.preload(
      HapticFormat.xml,
      path,
      options,
    );
  }

  /// Unloads a vibration XML file preloaded with [preloadAndroidXML].
  ///
  /// `path` - The path the file was preloaded with.
  ///
  /// `options` - The options the file was preloaded with.
  Future<void> unloadAndroidXML(
    String path, {
    LoadOptions options = const LoadOptions(),
  }) {
    options.validate();
    return HapticlabsPlayerPlatform.instance.unload(
      HapticFormat.xml,
      path,
      options,
    );
  }

  /// Unloads all vibration XML files preloaded with [preloadAndroidXML].
  Future<void> unloadAllAndroidXML() {
    return HapticlabsPlayerPlatform.instance.unloadAll(HapticFormat.xml);
  }

  /// Gets what a vibration XML file plays. The metadata of a file with
  /// repeating effects has no duration.
  ///
  /// `path` - The file path to the .xml file, as for [playAndroidXML].
  ///
  /// Returns a `Future` that completes with the file's [HapticMetadata], or
  /// with null if the file can't be read.
  Future<HapticMetadata?> getAndroidXMLMetadata(String path) {
    return HapticlabsPlayerPlatform.instance.getMetadata(
      HapticFormat.xml,
      path,
    );
  }

  /// Plays an HLA file from the specified [path].
  ///
  /// For more information on HLA files, see:
  /// https://docs.hapticlabs.io/mobile/hlafiles/
  ///
  /// `path` - The file path to the .hla file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  ///
  /// Returns a `Future` that completes when the haptic playback has
  /// terminated.
  @Deprecated(
    'HLA files are deprecated. Export AHAP or vibration XML files from '
    'Hapticlabs Studio instead, and play them with playAHAP or playAndroidXML.',
  )
  Future<void> playHLA(String path) {
    return HapticlabsPlayerPlatform.instance.playHLA(path);
  }

  /// Plays an OGG file from the specified [path].
  ///
  /// For more information on OGG files, see:
  /// https://docs.hapticlabs.io/mobile/oggfiles/
  ///
  /// `path` - The file path to the .ogg file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  ///
  /// Returns a `Future` that completes when the haptic playback has
  /// terminated.
  Future<void> playOGG(String path) {
    return HapticlabsPlayerPlatform.instance.playOGG(path);
  }

  /// Plays a HAC file from the specified [path].
  ///
  /// For more information on HAC files, see:
  /// https://docs.hapticlabs.io/mobile/hacfiles/
  ///
  /// `path` - The file path to the .hac file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  ///
  /// Returns a `Future` that completes when the haptic playback has
  /// terminated.
  @Deprecated(
    'HAC files are deprecated. Export AHAP or vibration XML files from '
    'Hapticlabs Studio instead, and play them with playAHAP or playAndroidXML.',
  )
  Future<void> playHAC(String path) {
    return HapticlabsPlayerPlatform.instance.playHAC(path);
  }

  /// Preloads a HAC file or a directory of HLA and OGG files from the
  /// specified [path].
  ///
  /// Preloading can reduce latency on later calls to `playHaptics` and
  /// `playHAC` for the same file.
  ///
  /// `path` - The file path to the .hac file or the directory. Can be an
  /// absolute path (starting with `/`) or a relative path (not starting with
  /// `/`) from the app's assets root.
  ///
  /// Returns a `Future` that completes when the file has started preloading.
  /// Note that the preload process may continue in the background after this
  /// `Future` completes.
  @Deprecated(
    'HAC files and directories are deprecated. Preload AHAP and vibration XML '
    'files with preloadAHAP and preloadAndroidXML.',
  )
  Future<void> preload(String path) {
    return HapticlabsPlayerPlatform.instance.preloadAndroidHaptics(path);
  }

  /// Preloads an OGG file from the specified [path].
  ///
  /// Preloading an OGG file can reduce latency on later calls to `playOGG` for
  /// the same file.
  ///
  /// `path` - The file path to the .ogg file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  ///
  /// Returns a `Future` that completes when the OGG file has started
  /// preloading. Note that the preload process may continue in the background
  /// after this `Future` completes.
  Future<void> preloadOGG(String path) {
    return HapticlabsPlayerPlatform.instance.preloadOGG(path);
  }

  /// Unloads a previously preloaded HAC file or directory from the specified
  /// [path].
  ///
  /// `path` - The file path to the .hac file or the directory. Can be an
  /// absolute path (starting with `/`) or a relative path (not starting with
  /// `/`) from the app's assets root.
  ///
  /// Returns a `Future` that completes when the file has been unloaded.
  @Deprecated(
    'HAC files and directories are deprecated. Unload AHAP and vibration XML '
    'files with unloadAHAP and unloadAndroidXML.',
  )
  Future<void> unload(String path) {
    return HapticlabsPlayerPlatform.instance.unloadAndroidHaptics(path);
  }

  /// Unloads a previously preloaded OGG file from the specified [path].
  ///
  /// Unloading an OGG file frees up resources used by the preloaded file.
  /// Later calls to `playOGG` for the same file may have higher latency.
  ///
  /// `path` - The file path to the .ogg file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  Future<void> unloadOGG(String path) {
    return HapticlabsPlayerPlatform.instance.unloadOGG(path);
  }

  /// Unloads all previously preloaded HAC files, directories and OGG files.
  /// AHAP and vibration XML files stay loaded, see
  /// [HapticlabsPlayer.unloadAllHaptics].
  ///
  /// Returns a `Future` that completes when all preloaded files have been
  /// unloaded.
  Future<void> unloadAll() {
    return HapticlabsPlayerPlatform.instance.unloadAllAndroidHaptics();
  }

  /// Retrieves Android-specific haptic capabilities and constants.
  ///
  /// Returns a `Future` that completes with an `AndroidHapticCapabilities`
  /// object containing the device's haptic capabilities.
  Future<AndroidHapticCapabilities> getAndroidConstants() {
    return HapticlabsPlayerPlatform.instance.getAndroidConstants();
  }
}
