import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'hapticlabs_player_method_channel.dart';

enum AndroidPredefinedHapticEffect {
  click('Click'),
  doubleClick('Double Click'),
  heavyClick('Heavy Click'),
  tick('Tick');

  final String effectName;
  const AndroidPredefinedHapticEffect(this.effectName);
}

enum IOSPredefinedHapticEffect {
  light('light'),
  medium('medium'),
  heavy('heavy'),
  rigid('rigid'),
  soft('soft'),
  success('success'),
  warning('warning'),
  error('error'),
  selection('selection');

  final String effectName;
  const IOSPredefinedHapticEffect(this.effectName);
}

class AndroidHapticCapabilities {
  final int hapticSupportLevel;
  final bool areOnOffHapticsSupported;
  final bool areAmplitudeControlHapticsSupported;
  final bool areAudioCoupledHapticsSupported;
  final bool areEnvelopeHapticsSupported;
  final double? resonanceFrequency;
  final double? qFactor;
  final double? minFrequency;
  final double? maxFrequency;
  final double? maxAcceleration;
  final Map<int, double>? frequencyResponse;
  final int? envelopeControlPointMinDurationMillis;
  final int? envelopeControlPointMaxDurationMillis;
  final int? envelopeMaxDurationMillis;
  final int? envelopeMaxControlPointCount;

  AndroidHapticCapabilities({
    required this.hapticSupportLevel,
    required this.areOnOffHapticsSupported,
    required this.areAmplitudeControlHapticsSupported,
    required this.areAudioCoupledHapticsSupported,
    required this.areEnvelopeHapticsSupported,
    this.resonanceFrequency,
    this.qFactor,
    this.minFrequency,
    this.maxFrequency,
    this.maxAcceleration,
    this.frequencyResponse,
    this.envelopeControlPointMinDurationMillis,
    this.envelopeControlPointMaxDurationMillis,
    this.envelopeMaxDurationMillis,
    this.envelopeMaxControlPointCount,
  });

  factory AndroidHapticCapabilities.fromMap(Map<String, dynamic> map) {
    return AndroidHapticCapabilities(
      hapticSupportLevel: map['hapticSupportLevel'] ?? 0,
      areOnOffHapticsSupported: map['areOnOffHapticsSupported'] ?? false,
      areAmplitudeControlHapticsSupported:
          map['areAmplitudeControlHapticsSupported'] ?? false,
      areAudioCoupledHapticsSupported:
          map['areAudioCoupledHapticsSupported'] ?? false,
      areEnvelopeHapticsSupported: map['areEnvelopeHapticsSupported'] ?? false,
      resonanceFrequency: map['resonanceFrequency'],
      qFactor: map['qFactor'],
      minFrequency: map['minFrequency'],
      maxFrequency: map['maxFrequency'],
      maxAcceleration: map['maxAcceleration'],
      frequencyResponse: map['frequencyResponse']?.map<int, double>(
        (k, v) => MapEntry(
          (k is int) ? k : int.tryParse(k.toString()) ?? 0,
          (v as num).toDouble(),
        ),
      ),
      envelopeControlPointMinDurationMillis:
          map['envelopeControlPointMinDurationMillis'],
      envelopeControlPointMaxDurationMillis:
          map['envelopeControlPointMaxDurationMillis'],
      envelopeMaxDurationMillis: map['envelopeMaxDurationMillis'],
      envelopeMaxControlPointCount: map['envelopeMaxControlPointCount'],
    );
  }
}

abstract class HapticlabsPlayerPlatform extends PlatformInterface {
  /// Constructs a HapticlabsPlayerPlatform.
  HapticlabsPlayerPlatform() : super(token: _token);

  static final Object _token = Object();

  static HapticlabsPlayerPlatform _instance = MethodChannelHapticlabsPlayer();

  /// The default instance of [HapticlabsPlayerPlatform] to use.
  ///
  /// Defaults to [MethodChannelHapticlabsPlayer].
  static HapticlabsPlayerPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [HapticlabsPlayerPlatform] when
  /// they register themselves.
  static set instance(HapticlabsPlayerPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  // Cross-platform methods
  Future<void> playHaptics({String? androidPath, String? iosPath}) {
    throw UnimplementedError('playHaptics() has not been implemented.');
  }

  Future<void> playPredefinedHaptics({
    AndroidPredefinedHapticEffect? androidEffect,
    IOSPredefinedHapticEffect? iosEffect,
  }) {
    throw UnimplementedError(
      'playPredefinedHaptics() has not been implemented.',
    );
  }

  // Android only
  Future<void> playHLA(String path) {
    throw UnimplementedError('playHLA() has not been implemented.');
  }

  Future<void> playOGG(String path) {
    throw UnimplementedError('playOGG() has not been implemented.');
  }

  Future<void> playHAC(String path) {
    throw UnimplementedError('playHAC() has not been implemented.');
  }

  Future<void> preload(String path) {
    throw UnimplementedError('preloadHLA() has not been implemented.');
  }

  Future<void> preloadOGG(String path) {
    throw UnimplementedError('preloadOGG() has not been implemented.');
  }

  Future<void> unload(String path) {
    throw UnimplementedError('unloadHLA() has not been implemented.');
  }

  Future<void> unloadOGG(String path) {
    throw UnimplementedError('unloadOGG() has not been implemented.');
  }

  Future<void> unloadAll() {
    throw UnimplementedError('unloadAll() has not been implemented.');
  }

  Future<AndroidHapticCapabilities> getAndroidConstants() {
    throw UnimplementedError('getAndroidConstants() has not been implemented.');
  }

  // iOS only
  Future<void> playAHAP(String path) {
    throw UnimplementedError('playAHAP() has not been implemented.');
  }

  Future<void> setHapticsMute(bool mute) {
    throw UnimplementedError('setHapticsMute() has not been implemented.');
  }

  Future<bool> isHapticsMuted() {
    throw UnimplementedError('isHapticsMuted() has not been implemented.');
  }

  Future<void> setAudioMute(bool mute) {
    throw UnimplementedError('setAudioMute() has not been implemented.');
  }

  Future<bool> isAudioMuted() {
    throw UnimplementedError('isAudioMuted() has not been implemented.');
  }
}
