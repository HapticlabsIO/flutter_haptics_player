import 'hapticlabs_player_platform_interface.dart';

/// A cross-platform haptic feedback player for Android and iOS devices.
class HapticlabsPlayer {
  /// Plays haptic feedback using the provided file paths for Android and iOS.
  ///
  /// For Android, provide the path to a .hac file. It can be an absolute path
  /// (starting with `/`) or a relative path (not starting with `/`) from the
  /// app's assets root.
  ///
  /// For iOS, provide the path to an .ahap file. It can also be an absolute
  /// path starting with `/`) or a relative path (not starting with `/`) from
  /// the app's main bundle root.
  ///
  /// *Deprecated*:
  /// For Android, you can also provide the absolute or relative path to a
  /// directory of the following structure:
  /// ```
  ///   directoryPath
  ///   ├── lvl1
  ///   │   └── main.hla
  ///   │   └── optionalAudio.wav
  ///   ├── lvl2
  ///   │   └── main.hla
  ///   │   └── optionalAudio.wav
  ///   └── lvl3
  ///       └── main.ogg
  /// ```
  /// It is recommended to use .hac files instead of directories for Android.
  ///
  /// `androidPath` - The file path to a .hac file for Android devices.
  ///
  /// `iosPath` - The file path to an .ahap file for iOS devices.
  ///
  /// Returns a `Future` that completes when the haptic playback has terminated.
  Future<void> playHaptics({String? androidPath, String? iosPath}) {
    return HapticlabsPlayerPlatform.instance.playHaptics(
      androidPath: androidPath,
      iosPath: iosPath,
    );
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
}
