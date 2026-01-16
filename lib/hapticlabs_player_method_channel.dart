import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'hapticlabs_player_platform_interface.dart';

/// An implementation of [HapticlabsPlayerPlatform] that uses method channels.
class MethodChannelHapticlabsPlayer extends HapticlabsPlayerPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('hapticlabs_player');

  AndroidHapticCapabilities? androidCapabilities;

  @override
  Future<void> playHaptics({String? androidPath, String? iosPath}) {
    final path = defaultTargetPlatform == TargetPlatform.android
        ? androidPath
        : iosPath;
    if (path == null) {
      // Do nothing if no path is provided for the current platform
      return Future.value();
    }
    return methodChannel.invokeMethod<void>('playHaptics', path);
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

  // Android only
  @override
  Future<void> playHLA(String path) async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('playHLA() is only implemented on Android.');
    }

    await methodChannel.invokeMethod<void>('playHLA', path);
  }

  @override
  Future<void> playHAC(String path) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('playHAC() is only implemented on Android.');
    }

    return methodChannel.invokeMethod<void>('playHAC', path);
  }

  @override
  Future<void> playOGG(String path) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('playOGG() is only implemented on Android.');
    }

    return methodChannel.invokeMethod<void>('playOGG', path);
  }

  @override
  Future<void> preload(String path) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('preload() is only implemented on Android.');
    }

    return methodChannel.invokeMethod<void>('preload', path);
  }

  @override
  Future<void> preloadOGG(String path) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('preloadOGG() is only implemented on Android.');
    }

    return methodChannel.invokeMethod<void>('preloadOGG', path);
  }

  @override
  Future<void> unload(String path) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('unload() is only implemented on Android.');
    }

    return methodChannel.invokeMethod<void>('unload', path);
  }

  @override
  Future<void> unloadOGG(String path) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('unloadOGG() is only implemented on Android.');
    }

    return methodChannel.invokeMethod<void>('unloadOGG', path);
  }

  @override
  Future<void> unloadAll() {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError('unloadAll() is only implemented on Android.');
    }

    return methodChannel.invokeMethod<void>('unloadAll');
  }

  @override
  Future<AndroidHapticCapabilities> getAndroidConstants() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnimplementedError(
        'getAndroidConstants() is only implemented on Android.',
      );
    }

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
  Future<void> playAHAP(String path) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnimplementedError('playAHAP() is only implemented on iOS.');
    }
    return methodChannel.invokeMethod<void>('playAHAP', path);
  }

  @override
  Future<void> setHapticsMute(bool mute) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnimplementedError('setHapticsMute() is only implemented on iOS.');
    }
    return methodChannel.invokeMethod<void>('setHapticsMute', mute);
  }

  @override
  Future<bool> isHapticsMuted() {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnimplementedError('isHapticsMuted() is only implemented on iOS.');
    }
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
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnimplementedError('setAudioMute() is only implemented on iOS.');
    }
    return methodChannel.invokeMethod<void>('setAudioMute', mute);
  }

  @override
  Future<bool> isAudioMuted() {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnimplementedError('isAudioMuted() is only implemented on iOS.');
    }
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
