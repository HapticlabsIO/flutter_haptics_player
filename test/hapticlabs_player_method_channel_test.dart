import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hapticlabs_player/hapticlabs_player_method_channel.dart';
import 'package:hapticlabs_player/hapticlabs_player_platform_interface.dart';

/// Tests what the method channel sends the native players and what it reads back.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MethodChannelHapticlabsPlayer platform;
  final calls = <MethodCall>[];
  Object? reply;

  setUp(() {
    platform = MethodChannelHapticlabsPlayer();
    calls.clear();
    reply = null;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(platform.methodChannel, (call) async {
          calls.add(call);
          return reply;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(platform.methodChannel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('play sends the options with the id of the playback', () async {
    await platform.play(
      HapticFormat.xml,
      'Android samples/heartbeat.xml',
      const PlaybackOptions(
        hapticSupportLevel: 3,
        seek: 1.5,
        amplitudeScale: 0.5,
        frequencyOffset: -0.25,
        durationScale: 2,
        accuratePulses: true,
        audioVolume: 0.75,
      ),
    );

    expect(calls.single.method, 'play');
    expect(calls.single.arguments, {
      'playbackId': 1,
      'format': 'xml',
      'path': 'Android samples/heartbeat.xml',
      'assetKey': 'Android%20samples/heartbeat.xml',
      'hapticSupportLevel': 3,
      'seek': 1.5,
      'amplitudeScale': 0.5,
      'frequencyOffset': -0.25,
      'durationScale': 2.0,
      'accuratePulses': true,
      'audioVolume': 0.75,
      'videoViewId': -1,
      'loop': false,
    });
  });

  test('play sends the defaults, with -1 for the device\'s level', () async {
    await platform.play(
      HapticFormat.ahap,
      'AHAP/Button.ahap',
      const PlaybackOptions(),
    );

    expect(calls.single.arguments, {
      'playbackId': 1,
      'format': 'ahap',
      'path': 'AHAP/Button.ahap',
      'assetKey': 'AHAP/Button.ahap',
      'hapticSupportLevel': -1,
      'seek': 0.0,
      'amplitudeScale': 1.0,
      'frequencyOffset': 0.0,
      'durationScale': 1.0,
      'accuratePulses': false,
      'audioVolume': 1.0,
      'videoViewId': -1,
      'loop': false,
    });
  });

  test('playWithVideo names the video view and whether it loops', () async {
    reply = 2.5;

    final stoppedAt = await platform.playWithVideo(
      HapticFormat.ahap,
      'AHAP/sintel.ahap',
      const PlaybackOptions(seek: 1),
      videoViewId: 7,
      loop: true,
    );

    expect(stoppedAt, 2.5);
    expect(calls.single.method, 'play');
    expect(calls.single.arguments, containsPair('videoViewId', 7));
    expect(calls.single.arguments, containsPair('loop', true));
  });

  test('playVideo plays the video view from the seek', () async {
    reply = 3.0;

    final stoppedAt = await platform.playVideo(
      videoViewId: 7,
      seek: 1.5,
      loop: true,
    );

    expect(stoppedAt, 3.0);
    expect(calls.single.method, 'playVideo');
    expect(calls.single.arguments, {
      'playbackId': 1,
      'videoViewId': 7,
      'seek': 1.5,
      'loop': true,
    });
  });

  test(
    'a playback the native side does not place stopped at its seek',
    () async {
      final stoppedAt = await platform.playVideo(
        videoViewId: 7,
        seek: 1.5,
        loop: false,
      );

      expect(stoppedAt, 1.5);
    },
  );

  test('abort names the playback', () async {
    final first = platform.play(
      HapticFormat.ahap,
      'AHAP/Button.ahap',
      const PlaybackOptions(),
    );
    final second = platform.play(
      HapticFormat.ahap,
      'AHAP/CatPurring.ahap',
      const PlaybackOptions(),
    );

    second.abort();
    await first;
    await second;
    await pumpEventQueue();

    expect(calls.map((call) => call.method), ['play', 'play', 'abortPlayback']);
    expect(calls.last.arguments, 2);
  });

  test('loads send the file, its format and the level', () async {
    await platform.preload(
      HapticFormat.ahap,
      'AHAP/Button.ahap',
      const LoadOptions(hapticSupportLevel: 2),
    );
    await platform.unload(
      HapticFormat.xml,
      'Android samples/envelope.xml',
      const LoadOptions(),
    );
    await platform.unloadAll(HapticFormat.xml);
    await platform.clearCache();

    expect(calls.map((call) => call.method), [
      'preload',
      'unload',
      'unloadAll',
      'clearCache',
    ]);
    expect(calls[0].arguments, {
      'format': 'ahap',
      'path': 'AHAP/Button.ahap',
      'assetKey': 'AHAP/Button.ahap',
      'hapticSupportLevel': 2,
    });
    expect(calls[1].arguments, {
      'format': 'xml',
      'path': 'Android samples/envelope.xml',
      'assetKey': 'Android%20samples/envelope.xml',
      'hapticSupportLevel': -1,
    });
    expect(calls[2].arguments, 'xml');
    expect(calls[3].arguments, isNull);
  });

  test('getMetadata reads the duration in seconds', () async {
    reply = {
      'mediaPaths': ['AHAP/chime.wav'],
      'duration': 1.25,
      'referencesAudio': true,
      'referencesVideo': false,
    };

    final metadata = await platform.getMetadata(
      HapticFormat.ahap,
      'AHAP/Button.ahap',
    );

    expect(calls.single.method, 'getMetadata');
    expect(calls.single.arguments, {
      'format': 'ahap',
      'path': 'AHAP/Button.ahap',
      'assetKey': 'AHAP/Button.ahap',
    });
    expect(metadata?.mediaPaths, ['AHAP/chime.wav']);
    expect(metadata?.duration, const Duration(milliseconds: 1250));
    expect(metadata?.referencesAudio, isTrue);
    expect(metadata?.referencesVideo, isFalse);
  });

  test(
    'getMetadata reads a file that repeats forever, and one that can\'t be read',
    () async {
      reply = {
        'mediaPaths': <String>[],
        'duration': -1.0,
        'referencesAudio': false,
        'referencesVideo': false,
      };
      final repeating = await platform.getMetadata(
        HapticFormat.xml,
        'Android samples/heartbeat.xml',
      );

      reply = null;
      final unreadable = await platform.getMetadata(
        HapticFormat.ahap,
        'missing.ahap',
      );

      expect(repeating?.duration, isNull);
      expect(repeating?.mediaPaths, isEmpty);
      expect(unreadable, isNull);
    },
  );

  test('vibration XML files only play on Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    expect(
      () => platform.play(HapticFormat.xml, 'a.xml', const PlaybackOptions()),
      throwsUnimplementedError,
    );
    expect(
      () => platform.preload(HapticFormat.xml, 'a.xml', const LoadOptions()),
      throwsUnimplementedError,
    );
    expect(
      () => platform.unloadAll(HapticFormat.xml),
      throwsUnimplementedError,
    );
    expect(
      () => platform.getMetadata(HapticFormat.xml, 'a.xml'),
      throwsUnimplementedError,
    );
    await platform.play(HapticFormat.ahap, 'a.ahap', const PlaybackOptions());
    expect(calls.single.method, 'play');
  });

  test('getAndroidConstants reads the capabilities the device reports', () async {
    reply = {
      'hapticSupportLevel': 4,
      'areOnOffHapticsSupported': true,
      'areAmplitudeControlHapticsSupported': true,
      'areAudioCoupledHapticsSupported': false,
      'areEnvelopeHapticsSupported': true,
      'areVendorHapticsSupported': true,
      'vendorHapticsVersion': 2,
      'resonanceFrequency': 170.0,
      'frequencyResponse': {150: 0.5, 170: 1.0},
    };

    final capabilities = await platform.getAndroidConstants();

    expect(calls.single.method, 'getAndroidConstants');
    expect(capabilities.hapticSupportLevel, 4);
    expect(capabilities.areEnvelopeHapticsSupported, isTrue);
    expect(capabilities.areVendorHapticsSupported, isTrue);
    expect(capabilities.vendorHapticsVersion, 2);
    expect(capabilities.resonanceFrequency, 170.0);
    expect(capabilities.qFactor, isNull);
    expect(capabilities.frequencyResponse, {150: 0.5, 170: 1.0});
  });

  test('getAndroidConstants reads missing vendor haptics as none', () async {
    reply = {'hapticSupportLevel': 1};

    final capabilities = await platform.getAndroidConstants();

    expect(capabilities.areVendorHapticsSupported, isFalse);
    expect(capabilities.vendorHapticsVersion, isNull);
  });

  test('the deprecated formats only play on Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    expect(() => platform.playHLA('a.hla'), throwsUnimplementedError);
    expect(() => platform.playHAC('a.hac'), throwsUnimplementedError);
    expect(() => platform.playOGG('a.ogg'), throwsUnimplementedError);
    expect(
      () => platform.playAndroidHaptics('a.hac'),
      throwsUnimplementedError,
    );
    expect(() => platform.getAndroidConstants(), throwsUnimplementedError);
    expect(calls, isEmpty);
  });

  test('the deprecated formats play through their own methods', () async {
    await platform.playAndroidHaptics('Android samples/Button.hac');
    await platform.preloadAndroidHaptics('Android samples/Button.hac');
    await platform.unloadAndroidHaptics('Android samples/Button.hac');
    await platform.unloadAllAndroidHaptics();

    expect(calls.map((call) => call.method), [
      'playAndroidHaptics',
      'preloadAndroidHaptics',
      'unloadAndroidHaptics',
      'unloadAllAndroidHaptics',
    ]);
    expect(calls.first.arguments, 'Android samples/Button.hac');
  });

  test('the mutes only apply on iOS', () async {
    expect(() => platform.setHapticsMute(true), throwsUnimplementedError);
    expect(() => platform.isAudioMuted(), throwsUnimplementedError);

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    reply = true;
    await platform.setHapticsMute(true);
    final muted = await platform.isHapticsMuted();

    expect(calls.map((call) => call.method), [
      'setHapticsMute',
      'isHapticsMuted',
    ]);
    expect(calls.first.arguments, isTrue);
    expect(muted, isTrue);
  });
}
