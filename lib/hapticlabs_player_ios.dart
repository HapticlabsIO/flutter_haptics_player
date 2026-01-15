import 'hapticlabs_player_platform_interface.dart';
import 'hapticlabs_player.dart';

extension IOSHapticlabsPlayer on HapticlabsPlayer {
  Future<void> playAHAP(String path) {
    return HapticlabsPlayerPlatform.instance.playAHAP(path);
  }

  Future<void> setHapticsMute(bool mute) {
    return HapticlabsPlayerPlatform.instance.setHapticsMute(mute);
  }

  Future<bool> isHapticsMuted() {
    return HapticlabsPlayerPlatform.instance.isHapticsMuted();
  }

  Future<void> setAudioMute(bool mute) {
    return HapticlabsPlayerPlatform.instance.setAudioMute(mute);
  }

  Future<bool> isAudioMuted() {
    return HapticlabsPlayerPlatform.instance.isAudioMuted();
  }
}
