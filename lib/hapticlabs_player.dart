import 'hapticlabs_player_platform_interface.dart';

class HapticlabsPlayer {
  Future<void> playHaptics({String? androidPath, String? iosPath}) {
    return HapticlabsPlayerPlatform.instance.playHaptics(
      androidPath: androidPath,
      iosPath: iosPath,
    );
  }

  Future<void> playPredefinedHaptics({
    AndroidPredefinedHapticEffect? androidEffect,
    IOSPredefinedHapticEffect? iosEffect,
  }) {
    return HapticlabsPlayerPlatform.instance.playPredefinedHaptics(
      androidEffect: androidEffect,
      iosEffect: iosEffect,
    );
  }
}
