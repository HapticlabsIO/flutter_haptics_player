import 'package:async/async.dart';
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

/// The formats the haptics engine's players play.
enum HapticFormat {
  /// Apple's Core Haptics patterns, on both platforms.
  ahap,

  /// Android's vibration XML, on Android.
  xml,
}

/// How a file is loaded.
class LoadOptions {
  /// The playback method to load for, as a haptic support level from 0 to 4,
  /// such as 3 to always play OGGs. The device's level if null.
  ///
  /// Only applies on Android.
  final int? hapticSupportLevel;

  const LoadOptions({this.hapticSupportLevel});

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is LoadOptions &&
      other.hapticSupportLevel == hapticSupportLevel;

  @override
  int get hashCode => hapticSupportLevel.hashCode;

  /// Throws an [ArgumentError] for a value outside of its range.
  void validate() {
    final level = hapticSupportLevel;
    if (level != null && (level < 0 || level > 4)) {
      throw ArgumentError.value(level, 'hapticSupportLevel', 'must be 0 to 4');
    }
  }
}

/// How a file plays. The scales and the offset change the haptics, and
/// [durationScale] stretches the audio of the file's media along with them.
class PlaybackOptions extends LoadOptions {
  /// Where to start playing, in seconds after the start, in the playback's
  /// time, where [durationScale] stretched the haptics and the audio. Haptics
  /// and audio that started before then play from there on, except transients,
  /// which can't start part-way through. 0 or more.
  final double seek;

  /// What to multiply the intensity of the haptics with, up to full scale. 0 or
  /// more.
  final double amplitudeScale;

  /// What to add to the sharpness of the haptics, from -1 to 1. It stays from
  /// 0 to 1.
  final double frequencyOffset;

  /// What to multiply the durations of the haptics with, such as 2 to play
  /// them half as fast. More than 0. Transients stay transients. Stretches the
  /// media's audio too, by 0.5 to 2.
  final double durationScale;

  /// Whether pulses play as the device's primitives on haptic support levels
  /// 1, 2 and 4, which is crisper, but silences the other haptics around each
  /// pulse for about a tenth of a second.
  ///
  /// Only applies on Android.
  final bool accuratePulses;

  /// The volume of the media's audio, from 0 for silence to 1 for the volume
  /// the file sets.
  final double audioVolume;

  const PlaybackOptions({
    super.hapticSupportLevel,
    this.seek = 0,
    this.amplitudeScale = 1,
    this.frequencyOffset = 0,
    this.durationScale = 1,
    this.accuratePulses = false,
    this.audioVolume = 1,
  });

  /// These options, with the given ones in place of theirs.
  PlaybackOptions copyWith({
    int? hapticSupportLevel,
    double? seek,
    double? amplitudeScale,
    double? frequencyOffset,
    double? durationScale,
    bool? accuratePulses,
    double? audioVolume,
  }) {
    return PlaybackOptions(
      hapticSupportLevel: hapticSupportLevel ?? this.hapticSupportLevel,
      seek: seek ?? this.seek,
      amplitudeScale: amplitudeScale ?? this.amplitudeScale,
      frequencyOffset: frequencyOffset ?? this.frequencyOffset,
      durationScale: durationScale ?? this.durationScale,
      accuratePulses: accuratePulses ?? this.accuratePulses,
      audioVolume: audioVolume ?? this.audioVolume,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlaybackOptions &&
      super == other &&
      other.seek == seek &&
      other.amplitudeScale == amplitudeScale &&
      other.frequencyOffset == frequencyOffset &&
      other.durationScale == durationScale &&
      other.accuratePulses == accuratePulses &&
      other.audioVolume == audioVolume;

  @override
  int get hashCode => Object.hash(
    hapticSupportLevel,
    seek,
    amplitudeScale,
    frequencyOffset,
    durationScale,
    accuratePulses,
    audioVolume,
  );

  @override
  void validate() {
    super.validate();
    if (!(seek >= 0 && seek.isFinite)) {
      throw ArgumentError.value(seek, 'seek', 'must be 0 or more');
    }
    if (!(amplitudeScale >= 0 && amplitudeScale.isFinite)) {
      throw ArgumentError.value(
        amplitudeScale,
        'amplitudeScale',
        'must be 0 or more',
      );
    }
    if (!(frequencyOffset >= -1 && frequencyOffset <= 1)) {
      throw ArgumentError.value(
        frequencyOffset,
        'frequencyOffset',
        'must be from -1 to 1',
      );
    }
    if (!(durationScale > 0 && durationScale.isFinite)) {
      throw ArgumentError.value(
        durationScale,
        'durationScale',
        'must be more than 0',
      );
    }
    if (!(audioVolume >= 0 && audioVolume <= 1)) {
      throw ArgumentError.value(
        audioVolume,
        'audioVolume',
        'must be from 0 to 1',
      );
    }
  }
}

/// What a haptic file plays.
class HapticMetadata {
  /// The media the file links to, each as an http(s) URL, an absolute path in
  /// the filesystem or a path in the app's assets (Android) or main bundle
  /// (iOS). Empty if it links none.
  final List<String> mediaPaths;

  /// How long the file plays: until both its haptics and its media end. Null if
  /// its haptics repeat forever.
  final Duration? duration;

  /// Whether any of the media has audio.
  final bool referencesAudio;

  /// Whether any of the media has video.
  final bool referencesVideo;

  const HapticMetadata({
    required this.mediaPaths,
    required this.duration,
    required this.referencesAudio,
    required this.referencesVideo,
  });

  /// Reads the metadata as the native players report it: the duration in
  /// seconds, or -1 if the haptics repeat forever.
  factory HapticMetadata.fromMap(Map<Object?, Object?> map) {
    final seconds = map['duration'];
    final mediaPaths = map['mediaPaths'];
    return HapticMetadata(
      mediaPaths: mediaPaths is List
          ? mediaPaths.whereType<String>().toList()
          : const [],
      duration: seconds is num && seconds >= 0
          ? Duration(microseconds: (seconds * 1000000).round())
          : null,
      referencesAudio: map['referencesAudio'] == true,
      referencesVideo: map['referencesVideo'] == true,
    );
  }
}

/// A playback of a haptic file: a `Future` that completes when the playback is
/// complete or aborted.
class HapticPlayback extends DelegatingFuture<void> {
  /// Aborts the playback, which completes it. Does nothing once it completed,
  /// or for the deprecated formats.
  final void Function() abort;

  HapticPlayback(super.done, this.abort);

  /// A playback that completed already, of a file that plays nothing.
  HapticPlayback.none() : this(Future.value(), () {});
}

/// A playback that a `HapticVideoView` plays: a `Future` that completes with
/// where it was when it completed or was aborted, in seconds of its time, as
/// `seek` counts them, of the round it was in if it loops.
class PositionedPlayback extends DelegatingFuture<double> {
  /// Aborts the playback, which completes it. Does nothing once it completed.
  final void Function() abort;

  PositionedPlayback(super.stoppedAt, this.abort);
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

  // The haptics engine's players: of AHAP files on both platforms and of
  // vibration XML files on Android. The options are validated already.
  HapticPlayback play(
    HapticFormat format,
    String path,
    PlaybackOptions options,
  ) {
    throw UnimplementedError('play() has not been implemented.');
  }

  /// Plays a file like [play], with the video view whose platform view has
  /// the id [videoViewId] playing along: once the playback ends, it goes back
  /// to its start, and once it's aborted, it stays where it is. With [loop],
  /// the file and the video play on repeat until aborted, each round lasting
  /// until both ended.
  PositionedPlayback playWithVideo(
    HapticFormat format,
    String path,
    PlaybackOptions options, {
    required int videoViewId,
    required bool loop,
  }) {
    throw UnimplementedError('playWithVideo() has not been implemented.');
  }

  /// Plays the video of the video view whose platform view has the id
  /// [videoViewId] by itself, from [seek] seconds until it ends, or with
  /// [loop] on repeat until aborted, like [playWithVideo].
  PositionedPlayback playVideo({
    required int videoViewId,
    required double seek,
    required bool loop,
  }) {
    throw UnimplementedError('playVideo() has not been implemented.');
  }

  Future<void> preload(HapticFormat format, String path, LoadOptions options) {
    throw UnimplementedError('preload() has not been implemented.');
  }

  Future<void> unload(HapticFormat format, String path, LoadOptions options) {
    throw UnimplementedError('unload() has not been implemented.');
  }

  Future<void> unloadAll(HapticFormat format) {
    throw UnimplementedError('unloadAll() has not been implemented.');
  }

  Future<void> clearCache() {
    throw UnimplementedError('clearCache() has not been implemented.');
  }

  Future<HapticMetadata?> getMetadata(HapticFormat format, String path) {
    throw UnimplementedError('getMetadata() has not been implemented.');
  }

  // Cross-platform
  Future<void> playPredefinedHaptics({
    AndroidPredefinedHapticEffect? androidEffect,
    IOSPredefinedHapticEffect? iosEffect,
  }) {
    throw UnimplementedError(
      'playPredefinedHaptics() has not been implemented.',
    );
  }

  // Android only: the player of the deprecated formats and of OGG files
  Future<void> playAndroidHaptics(String directoryOrHacPath) {
    throw UnimplementedError('playAndroidHaptics() has not been implemented.');
  }

  Future<void> playHLA(String path) {
    throw UnimplementedError('playHLA() has not been implemented.');
  }

  Future<void> playOGG(String path) {
    throw UnimplementedError('playOGG() has not been implemented.');
  }

  Future<void> playHAC(String path) {
    throw UnimplementedError('playHAC() has not been implemented.');
  }

  Future<void> preloadAndroidHaptics(String directoryOrHacPath) {
    throw UnimplementedError(
      'preloadAndroidHaptics() has not been implemented.',
    );
  }

  Future<void> preloadOGG(String path) {
    throw UnimplementedError('preloadOGG() has not been implemented.');
  }

  Future<void> unloadAndroidHaptics(String directoryOrHacPath) {
    throw UnimplementedError(
      'unloadAndroidHaptics() has not been implemented.',
    );
  }

  Future<void> unloadOGG(String path) {
    throw UnimplementedError('unloadOGG() has not been implemented.');
  }

  Future<void> unloadAllAndroidHaptics() {
    throw UnimplementedError(
      'unloadAllAndroidHaptics() has not been implemented.',
    );
  }

  Future<AndroidHapticCapabilities> getAndroidConstants() {
    throw UnimplementedError('getAndroidConstants() has not been implemented.');
  }

  // iOS only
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

/// The haptic capabilities of the Android device the app runs on.
class AndroidHapticCapabilities {
  final int hapticSupportLevel;
  final bool areOnOffHapticsSupported;
  final bool areAmplitudeControlHapticsSupported;
  final bool areAudioCoupledHapticsSupported;
  final bool areEnvelopeHapticsSupported;

  /// Whether the OS has a vendor haptics engine, such as Xiaomi's for
  /// IEEE 2861.3.
  final bool areVendorHapticsSupported;

  /// The version of the format the vendor haptics engine plays, if there is
  /// one.
  final int? vendorHapticsVersion;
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
    this.areVendorHapticsSupported = false,
    this.vendorHapticsVersion,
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
      areVendorHapticsSupported: map['areVendorHapticsSupported'] ?? false,
      vendorHapticsVersion: map['vendorHapticsVersion'],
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
