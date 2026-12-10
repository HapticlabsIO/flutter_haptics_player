import 'hapticlabs_player_platform_interface.dart';
import 'hapticlabs_player.dart';

/// iOS-specific extensions for the HapticlabsPlayer. AHAP files play on both
/// platforms with [HapticlabsPlayer.playAHAP].
extension IOSHapticlabsPlayer on HapticlabsPlayer {
  /// Sets whether the haptics of AHAP files are muted. Playbacks go on
  /// meanwhile, and the audio of their media plays on. While Core Haptics
  /// plays media audio, the haptics fade out, and back in, over about a
  /// second.
  ///
  /// This applies exclusively to haptics defined by AHAP files; predefined
  /// haptic effects played via `playPredefinedHaptics` are not affected.
  ///
  /// `mute` - Whether to mute haptics defined by AHAP files.
  ///
  /// Returns a `Future` that completes when the mute setting has been applied.
  Future<void> setHapticsMute(bool mute) {
    return HapticlabsPlayerPlatform.instance.setHapticsMute(mute);
  }

  /// Checks whether haptics defined by AHAP files are currently muted.
  ///
  /// Returns a `Future` that completes with `true` if haptics defined by
  /// AHAP files are muted, and `false` otherwise.
  ///
  /// See also: `setHapticsMute`
  Future<bool> isHapticsMuted() {
    return HapticlabsPlayerPlatform.instance.isHapticsMuted();
  }

  /// Sets whether the audio of the media AHAP files reference is muted.
  /// Playbacks go on meanwhile, and their haptics play on.
  ///
  /// `mute` - Whether to mute audio playback defined by AHAP files.
  ///
  /// Returns a `Future` that completes when the mute setting has been applied.
  Future<void> setAudioMute(bool mute) {
    return HapticlabsPlayerPlatform.instance.setAudioMute(mute);
  }

  /// Checks whether audio playback defined by AHAP files is currently muted.
  ///
  /// Returns a `Future` that completes with `true` if audio playback defined
  /// by AHAP files is muted, and `false` otherwise.
  ///
  /// See also: `setAudioMute`
  Future<bool> isAudioMuted() {
    return HapticlabsPlayerPlatform.instance.isAudioMuted();
  }
}
