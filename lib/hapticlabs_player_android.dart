import 'hapticlabs_player_platform_interface.dart';
import 'hapticlabs_player.dart';

/// Android-specific extensions for the HapticlabsPlayer.
extension AndroidHapticlabsPlayer on HapticlabsPlayer {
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
  Future<void> playHAC(String path) {
    return HapticlabsPlayerPlatform.instance.playHAC(path);
  }

  /// Preloads a HAC file from the specified [path].
  ///
  /// Preloading a HAC file can reduce latency on later calls to `play` and
  /// `playHAC` for the same file.
  ///
  /// `path` - The file path to the .hac file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  ///
  /// Returns a `Future` that completes when the HAC file has started
  /// preloading. Note that the preload process may continue in the background
  /// after this `Future` completes.
  Future<void> preload(String path) {
    return HapticlabsPlayerPlatform.instance.preload(path);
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

  /// Unloads a previously preloaded HAC file from the specified [path].
  ///
  /// Unloading a HAC file frees up resources used by the preloaded file.
  /// Later calls to `play` and `playHAC` for the same file may have higher
  /// latency.
  ///
  /// `path` - The file path to the .hac file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  ///
  /// Returns a `Future` that completes when the HAC file has been unloaded.
  Future<void> unload(String path) {
    return HapticlabsPlayerPlatform.instance.unload(path);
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

  /// Unloads all previously preloaded HAC and OGG files.
  ///
  /// Unloading all files frees up resources used by the preloaded files.
  /// Later calls to `play`, `playHAC`, and `playOGG` for previously preloaded
  /// files may have higher latency.
  ///
  /// Returns a `Future` that completes when all preloaded files have been
  /// unloaded.
  Future<void> unloadAll() {
    return HapticlabsPlayerPlatform.instance.unloadAll();
  }

  /// Retrieves Android-specific haptic capabilities and constants.
  ///
  /// Returns a `Future` that completes with an `AndroidHapticCapabilities`
  /// object containing the device's haptic capabilities.
  Future<AndroidHapticCapabilities> getAndroidConstants() {
    return HapticlabsPlayerPlatform.instance.getAndroidConstants();
  }
}
