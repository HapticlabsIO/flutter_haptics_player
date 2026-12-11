import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'hapticlabs_player_platform_interface.dart';
import 'src/flutter_assets.dart';

/// An implementation of [HapticlabsPlayerPlatform] that uses method channels.
class MethodChannelHapticlabsPlayer extends HapticlabsPlayerPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('hapticlabs_player');

  AndroidHapticCapabilities? androidCapabilities;

  /// The id of the next playback [play] starts, which `abortPlayback` names.
  int _nextPlaybackId = 1;

  /// The native players take the haptic support level as -1 for the device's.
  static int _nativeHapticSupportLevel(LoadOptions options) =>
      options.hapticSupportLevel ?? -1;

  /// Throws if [format] doesn't play on the platform the app runs on: vibration
  /// XML files only play on Android.
  static void _requireFormatOfPlatform(HapticFormat format) {
    if (format == HapticFormat.xml &&
        defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('Vibration XML files only play on Android.');
    }
  }

  static Map<String, Object> _loadArguments(
    HapticFormat format,
    String path,
    LoadOptions options,
  ) {
    _requireFormatOfPlatform(format);
    return {
      'format': format.name,
      ...fileArguments(path),
      'hapticSupportLevel': _nativeHapticSupportLevel(options),
    };
  }

  @override
  HapticPlayback play(
    HapticFormat format,
    String path,
    PlaybackOptions options,
  ) {
    final playback = playWithVideo(
      format,
      path,
      options,
      videoViewId: -1,
      loop: false,
    );
    return HapticPlayback(playback.then((_) {}), playback.abort);
  }

  @override
  PositionedPlayback playWithVideo(
    HapticFormat format,
    String path,
    PlaybackOptions options, {
    required int videoViewId,
    required bool loop,
  }) {
    _requireFormatOfPlatform(format);
    return _playIdentified(
      'play',
      options.seek,
      (playbackId) => {
        'playbackId': playbackId,
        ..._loadArguments(format, path, options),
        'seek': options.seek,
        'amplitudeScale': options.amplitudeScale,
        'frequencyOffset': options.frequencyOffset,
        'durationScale': options.durationScale,
        'accuratePulses': options.accuratePulses,
        'audioVolume': options.audioVolume,
        'videoViewId': videoViewId,
        'loop': loop,
      },
    );
  }

  @override
  PositionedPlayback playVideo({
    required int videoViewId,
    required double seek,
    required bool loop,
  }) {
    return _playIdentified(
      'playVideo',
      seek,
      (playbackId) => {
        'playbackId': playbackId,
        'videoViewId': videoViewId,
        'seek': seek,
        'loop': loop,
      },
    );
  }

  /// Starts a playback with [method], whose arguments [arguments] makes with
  /// the id it gives the playback for `abortPlayback`. The native side
  /// resolves with where the playback stopped, or [seek] if it didn't say.
  PositionedPlayback _playIdentified(
    String method,
    double seek,
    Map<String, Object> Function(int playbackId) arguments,
  ) {
    final playbackId = _nextPlaybackId++;
    final stoppedAt = methodChannel
        .invokeMethod<double>(method, arguments(playbackId))
        .then((position) => position ?? seek);
    return PositionedPlayback(stoppedAt, () {
      unawaited(methodChannel.invokeMethod<void>('abortPlayback', playbackId));
    });
  }

  @override
  Future<void> preload(HapticFormat format, String path, LoadOptions options) {
    return methodChannel.invokeMethod<void>(
      'preload',
      _loadArguments(format, path, options),
    );
  }

  @override
  Future<void> unload(HapticFormat format, String path, LoadOptions options) {
    return methodChannel.invokeMethod<void>(
      'unload',
      _loadArguments(format, path, options),
    );
  }

  @override
  Future<void> unloadAll(HapticFormat format) {
    _requireFormatOfPlatform(format);
    return methodChannel.invokeMethod<void>('unloadAll', format.name);
  }

  @override
  Future<void> clearCache() {
    return methodChannel.invokeMethod<void>('clearCache');
  }

  @override
  Future<HapticMetadata?> getMetadata(HapticFormat format, String path) async {
    _requireFormatOfPlatform(format);
    final map = await methodChannel.invokeMapMethod<Object?, Object?>(
      'getMetadata',
      {'format': format.name, ...fileArguments(path)},
    );
    return map == null ? null : HapticMetadata.fromMap(map);
  }

  @override
  Future<void> playPredefinedHaptics({
    AndroidPredefinedHapticEffect? androidEffect,
    IOSPredefinedHapticEffect? iosEffect,
  }) {
    final effectName = defaultTargetPlatform == TargetPlatform.android
        ? androidEffect?.effectName
        : iosEffect?.effectName;
    if (effectName == null) {
      // Do nothing if no effect is provided for the current platform
      return Future.value();
    }
    return methodChannel.invokeMethod<void>(
      'playPredefinedHaptics',
      effectName,
    );
  }

  /// Throws if the app doesn't run on Android, where [method] is implemented.
  static void _requireAndroid(String method) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('$method() is only implemented on Android.');
    }
  }

  /// Throws if the app doesn't run on iOS, where [method] is implemented.
  static void _requireIOS(String method) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnimplementedError('$method() is only implemented on iOS.');
    }
  }

  // Android only
  @override
  Future<void> playAndroidHaptics(String directoryOrHacPath) {
    _requireAndroid('playAndroidHaptics');
    return methodChannel.invokeMethod<void>(
      'playAndroidHaptics',
      directoryOrHacPath,
    );
  }

  @override
  Future<void> playHLA(String path) {
    _requireAndroid('playHLA');
    return methodChannel.invokeMethod<void>('playHLA', path);
  }

  @override
  Future<void> playHAC(String path) {
    _requireAndroid('playHAC');
    return methodChannel.invokeMethod<void>('playHAC', path);
  }

  @override
  Future<void> playOGG(String path) {
    _requireAndroid('playOGG');
    return methodChannel.invokeMethod<void>('playOGG', path);
  }

  @override
  Future<void> preloadAndroidHaptics(String directoryOrHacPath) {
    _requireAndroid('preloadAndroidHaptics');
    return methodChannel.invokeMethod<void>(
      'preloadAndroidHaptics',
      directoryOrHacPath,
    );
  }

  @override
  Future<void> preloadOGG(String path) {
    _requireAndroid('preloadOGG');
    return methodChannel.invokeMethod<void>('preloadOGG', path);
  }

  @override
  Future<void> unloadAndroidHaptics(String directoryOrHacPath) {
    _requireAndroid('unloadAndroidHaptics');
    return methodChannel.invokeMethod<void>(
      'unloadAndroidHaptics',
      directoryOrHacPath,
    );
  }

  @override
  Future<void> unloadOGG(String path) {
    _requireAndroid('unloadOGG');
    return methodChannel.invokeMethod<void>('unloadOGG', path);
  }

  @override
  Future<void> unloadAllAndroidHaptics() {
    _requireAndroid('unloadAllAndroidHaptics');
    return methodChannel.invokeMethod<void>('unloadAllAndroidHaptics');
  }

  @override
  Future<AndroidHapticCapabilities> getAndroidConstants() async {
    _requireAndroid('getAndroidConstants');

    // Check cache
    if (androidCapabilities != null) {
      return Future.value(androidCapabilities);
    }

    final resolvedCapabilities = await methodChannel
        .invokeMapMethod<String, dynamic>('getAndroidConstants')
        .then((map) {
          if (map == null) {
            throw PlatformException(
              code: 'NULL_CONSTANTS',
              message: 'Received null Android constants from platform.',
            );
          }
          return AndroidHapticCapabilities.fromMap(map);
        });

    // Cache the capabilities, they are constant for the device
    androidCapabilities = resolvedCapabilities;
    return resolvedCapabilities;
  }

  // iOS only
  @override
  Future<void> setHapticsMute(bool mute) {
    _requireIOS('setHapticsMute');
    return methodChannel.invokeMethod<void>('setHapticsMute', mute);
  }

  @override
  Future<bool> isHapticsMuted() {
    _requireIOS('isHapticsMuted');
    return methodChannel.invokeMethod<bool>('isHapticsMuted').then((value) {
      if (value == null) {
        throw PlatformException(
          code: 'NULL_HAPTICS_MUTED',
          message: 'Received null value for isHapticsMuted from platform.',
        );
      }
      return value;
    });
  }

  @override
  Future<void> setAudioMute(bool mute) {
    _requireIOS('setAudioMute');
    return methodChannel.invokeMethod<void>('setAudioMute', mute);
  }

  @override
  Future<bool> isAudioMuted() {
    _requireIOS('isAudioMuted');
    return methodChannel.invokeMethod<bool>('isAudioMuted').then((value) {
      if (value == null) {
        throw PlatformException(
          code: 'NULL_AUDIO_MUTED',
          message: 'Received null value for isAudioMuted from platform.',
        );
      }
      return value;
    });
  }
}
