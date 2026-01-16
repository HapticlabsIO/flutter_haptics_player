import 'hapticlabs_player_platform_interface.dart';
import 'hapticlabs_player.dart';

/// iOS-specific extensions for the HapticlabsPlayer.
extension IOSHapticlabsPlayer on HapticlabsPlayer {
  /// Plays an AHAP file from the specified [path].
  ///
  /// If the AHAP file references audio files, or other AHAP files, those will
  /// automatically be loaded from the same directory as the main AHAP file.
  ///
  /// For more information on AHAP files, see:
  /// https://docs.hapticlabs.io/mobile/ahapexport/
  ///
  /// `path` - The file path to the .ahap file. Can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's main bundle root.
  ///
  Future<void> playAHAP(String path) {
    return HapticlabsPlayerPlatform.instance.playAHAP(path);
  }

  /// Sets whether haptics defined by AHAP files should be muted.
  ///
  /// When haptics are muted, calls to `play` and `playAHAP` will not produce
  /// any haptic feedback, and ongoing haptic feedback will be stopped.
  ///
  /// This applies exclusively to haptics defined by AHAP files; predefined
  /// haptic effects played via `playPredefinedHaptics` are not affected.
  ///
  /// Audio playback defined by AHAP files is not affected by this setting.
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

  /// Sets whether audio playback defined by AHAP files should be muted.
  ///
  /// When audio is muted, calls to `play` and `playAHAP` will not produce any
  /// audio playback, and ongoing audio playback will be stopped.
  ///
  /// This applies exclusively to audio playback defined by AHAP files.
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
