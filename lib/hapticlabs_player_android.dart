import 'hapticlabs_player_platform_interface.dart';
import 'hapticlabs_player.dart';

extension AndroidHapticlabsPlayer on HapticlabsPlayer {
  Future<void> playHLA(String path) {
    return HapticlabsPlayerPlatform.instance.playHLA(path);
  }

  Future<void> playOGG(String path) {
    return HapticlabsPlayerPlatform.instance.playOGG(path);
  }

  Future<void> playHAC(String path) {
    return HapticlabsPlayerPlatform.instance.playHAC(path);
  }

  Future<void> preload(String path) {
    return HapticlabsPlayerPlatform.instance.preload(path);
  }

  Future<void> preloadOGG(String path) {
    return HapticlabsPlayerPlatform.instance.preloadOGG(path);
  }

  Future<void> unload(String path) {
    return HapticlabsPlayerPlatform.instance.unload(path);
  }

  Future<void> unloadOGG(String path) {
    return HapticlabsPlayerPlatform.instance.unloadOGG(path);
  }

  Future<void> unloadAll() {
    return HapticlabsPlayerPlatform.instance.unloadAll();
  }

  Future<AndroidHapticCapabilities> getAndroidConstants() {
    return HapticlabsPlayerPlatform.instance.getAndroidConstants();
  }
}
