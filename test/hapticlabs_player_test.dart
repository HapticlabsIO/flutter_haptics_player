import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hapticlabs_player/hapticlabs_player.dart';
import 'package:hapticlabs_player/hapticlabs_player_android.dart';
import 'package:hapticlabs_player/hapticlabs_player_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// A platform that records what the player asks of it.
class RecordingPlatform extends HapticlabsPlayerPlatform
    with MockPlatformInterfaceMixin {
  /// The calls so far, as `method(arguments)`
  final calls = <String>[];

  /// The options of the last `play`
  PlaybackOptions? playbackOptions;

  /// What `getMetadata` answers
  HapticMetadata? metadata;

  @override
  HapticPlayback play(
    HapticFormat format,
    String path,
    PlaybackOptions options,
  ) {
    calls.add('play(${format.name}, $path)');
    playbackOptions = options;
    return HapticPlayback(Future.value(), () => calls.add('abort'));
  }

  @override
  Future<void> preload(HapticFormat format, String path, LoadOptions options) {
    calls.add('preload(${format.name}, $path, ${options.hapticSupportLevel})');
    return Future.value();
  }

  @override
  Future<void> unload(HapticFormat format, String path, LoadOptions options) {
    calls.add('unload(${format.name}, $path, ${options.hapticSupportLevel})');
    return Future.value();
  }

  @override
  Future<void> unloadAll(HapticFormat format) {
    calls.add('unloadAll(${format.name})');
    return Future.value();
  }

  @override
  Future<void> clearCache() {
    calls.add('clearCache()');
    return Future.value();
  }

  @override
  Future<HapticMetadata?> getMetadata(HapticFormat format, String path) {
    calls.add('getMetadata(${format.name}, $path)');
    return Future.value(metadata);
  }

  @override
  Future<void> playAndroidHaptics(String directoryOrHacPath) {
    calls.add('playAndroidHaptics($directoryOrHacPath)');
    return Future.value();
  }

  @override
  Future<void> playHLA(String path) {
    calls.add('playHLA($path)');
    return Future.value();
  }

  @override
  Future<void> playOGG(String path) {
    calls.add('playOGG($path)');
    return Future.value();
  }

  @override
  Future<void> playHAC(String path) {
    calls.add('playHAC($path)');
    return Future.value();
  }

  @override
  Future<void> preloadAndroidHaptics(String directoryOrHacPath) {
    calls.add('preloadAndroidHaptics($directoryOrHacPath)');
    return Future.value();
  }

  @override
  Future<void> preloadOGG(String path) {
    calls.add('preloadOGG($path)');
    return Future.value();
  }

  @override
  Future<void> unloadAndroidHaptics(String directoryOrHacPath) {
    calls.add('unloadAndroidHaptics($directoryOrHacPath)');
    return Future.value();
  }

  @override
  Future<void> unloadOGG(String path) {
    calls.add('unloadOGG($path)');
    return Future.value();
  }

  @override
  Future<void> unloadAllAndroidHaptics() {
    calls.add('unloadAllAndroidHaptics()');
    return Future.value();
  }
}

void main() {
  late RecordingPlatform platform;
  final player = HapticlabsPlayer();

  setUp(() {
    platform = RecordingPlatform();
    HapticlabsPlayerPlatform.instance = platform;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  group('playAHAP', () {
    test('plays with the default options', () async {
      await player.playAHAP('AHAP/Button.ahap');

      expect(platform.calls, ['play(ahap, AHAP/Button.ahap)']);
      expect(platform.playbackOptions?.seek, 0);
      expect(platform.playbackOptions?.amplitudeScale, 1);
      expect(platform.playbackOptions?.hapticSupportLevel, isNull);
    });

    test('passes the options on', () async {
      const options = PlaybackOptions(seek: 2, durationScale: 0.5);

      await player.playAHAP('AHAP/Button.ahap', options: options);

      expect(platform.playbackOptions, same(options));
    });

    test('aborts through the playback', () async {
      final playback = player.playAHAP('AHAP/Button.ahap');
      playback.abort();
      await playback;

      expect(platform.calls, ['play(ahap, AHAP/Button.ahap)', 'abort']);
    });

    for (final (name, options) in [
      ('a negative seek', const PlaybackOptions(seek: -1)),
      ('an infinite seek', const PlaybackOptions(seek: double.infinity)),
      (
        'a negative amplitude scale',
        const PlaybackOptions(amplitudeScale: -0.1),
      ),
      (
        'a frequency offset over 1',
        const PlaybackOptions(frequencyOffset: 1.5),
      ),
      (
        'a frequency offset under -1',
        const PlaybackOptions(frequencyOffset: -1.5),
      ),
      (
        'a NaN frequency offset',
        const PlaybackOptions(frequencyOffset: double.nan),
      ),
      ('a duration scale of 0', const PlaybackOptions(durationScale: 0)),
      ('an audio volume over 1', const PlaybackOptions(audioVolume: 2)),
      (
        'a haptic support level over 4',
        const PlaybackOptions(hapticSupportLevel: 5),
      ),
      (
        'a negative haptic support level',
        const PlaybackOptions(hapticSupportLevel: -1),
      ),
    ]) {
      test('rejects $name without playing', () {
        expect(
          () => player.playAHAP('AHAP/Button.ahap', options: options),
          throwsArgumentError,
        );
        expect(platform.calls, isEmpty);
      });
    }

    test('accepts the bounds of the options', () async {
      await player.playAHAP(
        'AHAP/Button.ahap',
        options: const PlaybackOptions(
          hapticSupportLevel: 4,
          seek: 0,
          amplitudeScale: 0,
          frequencyOffset: -1,
          durationScale: 0.001,
          audioVolume: 0,
        ),
      );
      await player.playAHAP(
        'AHAP/Button.ahap',
        options: const PlaybackOptions(
          hapticSupportLevel: 0,
          frequencyOffset: 1,
          audioVolume: 1,
        ),
      );

      expect(platform.calls, hasLength(2));
    });
  });

  group('the AHAP loads', () {
    test('preload, unload and unloadAll name the format', () async {
      await player.preloadAHAP(
        'AHAP/Button.ahap',
        options: const LoadOptions(hapticSupportLevel: 3),
      );
      await player.unloadAHAP('AHAP/Button.ahap');
      await player.unloadAllAHAP();
      await player.clearHapticsCache();

      expect(platform.calls, [
        'preload(ahap, AHAP/Button.ahap, 3)',
        'unload(ahap, AHAP/Button.ahap, null)',
        'unloadAll(ahap)',
        'clearCache()',
      ]);
    });

    test('rejects a level outside of 0 to 4', () {
      expect(
        () => player.preloadAHAP(
          'AHAP/Button.ahap',
          options: const LoadOptions(hapticSupportLevel: 5),
        ),
        throwsArgumentError,
      );
      expect(platform.calls, isEmpty);
    });

    test('getAHAPMetadata answers the platform\'s', () async {
      platform.metadata = const HapticMetadata(
        mediaPaths: [],
        duration: Duration(seconds: 1),
        referencesAudio: false,
        referencesVideo: false,
      );

      final metadata = await player.getAHAPMetadata('AHAP/Button.ahap');

      expect(platform.calls, ['getMetadata(ahap, AHAP/Button.ahap)']);
      expect(metadata, same(platform.metadata));
    });
  });

  group('the Android XML functions', () {
    test('play, load and read with the xml format', () async {
      await player.playAndroidXML(
        'Android samples/envelope.xml',
        options: const PlaybackOptions(accuratePulses: true),
      );
      await player.preloadAndroidXML('Android samples/envelope.xml');
      await player.unloadAndroidXML('Android samples/envelope.xml');
      await player.unloadAllAndroidXML();
      await player.getAndroidXMLMetadata('Android samples/envelope.xml');

      expect(platform.calls, [
        'play(xml, Android samples/envelope.xml)',
        'preload(xml, Android samples/envelope.xml, null)',
        'unload(xml, Android samples/envelope.xml, null)',
        'unloadAll(xml)',
        'getMetadata(xml, Android samples/envelope.xml)',
      ]);
      expect(platform.playbackOptions?.accuratePulses, isTrue);
    });

    test('validate the options', () {
      expect(
        () => player.playAndroidXML(
          'Android samples/envelope.xml',
          options: const PlaybackOptions(audioVolume: -1),
        ),
        throwsArgumentError,
      );
      expect(platform.calls, isEmpty);
    });
  });

  group('playHaptics', () {
    test('plays the iOS path on iOS as AHAP, whatever its extension', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      await player.playHaptics(
        androidPath: 'Android samples/envelope.xml',
        iosPath: 'AHAP/Button',
      );

      expect(platform.calls, ['play(ahap, AHAP/Button)']);
    });

    test('plays nothing without a path for the platform', () async {
      await player.playHaptics(iosPath: 'AHAP/Button.ahap');

      expect(platform.calls, isEmpty);
    });

    test('plays nothing on other platforms', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;

      await player.playHaptics(
        androidPath: 'AHAP/Button.ahap',
        iosPath: 'AHAP/Button.ahap',
      );

      expect(platform.calls, isEmpty);
    });

    for (final (path, call) in [
      ('AHAP/Button.ahap', 'play(ahap, AHAP/Button.ahap)'),
      ('AHAP/Button.AHAP', 'play(ahap, AHAP/Button.AHAP)'),
      (
        'Android samples/envelope.xml',
        'play(xml, Android samples/envelope.xml)',
      ),
      (
        'Android samples/8bit/main.hla',
        'playHLA(Android samples/8bit/main.hla)',
      ),
      (
        'Android samples/8bit/main.ogg',
        'playOGG(Android samples/8bit/main.ogg)',
      ),
      (
        'Android samples/Button.hac',
        'playAndroidHaptics(Android samples/Button.hac)',
      ),
      ('Android samples/8bit', 'playAndroidHaptics(Android samples/8bit)'),
      ('samples.v2/8bit', 'playAndroidHaptics(samples.v2/8bit)'),
    ]) {
      test('plays $path on Android by its extension', () async {
        await player.playHaptics(
          androidPath: path,
          iosPath: 'AHAP/Button.ahap',
        );

        expect(platform.calls, [call]);
      });
    }

    test('passes the options to the engine\'s players', () async {
      const options = PlaybackOptions(seek: 1);

      await player.playHaptics(androidPath: 'a.xml', options: options);

      expect(platform.playbackOptions, same(options));
    });

    test('validates the options for the engine\'s formats only', () async {
      const options = PlaybackOptions(seek: -1);

      expect(
        () => player.playHaptics(androidPath: 'a.ahap', options: options),
        throwsArgumentError,
      );
      await player.playHaptics(androidPath: 'a.hac', options: options);

      expect(platform.calls, ['playAndroidHaptics(a.hac)']);
    });

    test('can\'t abort the deprecated formats', () async {
      final playback = player.playHaptics(androidPath: 'a.hac');
      playback.abort();
      await playback;

      expect(platform.calls, ['playAndroidHaptics(a.hac)']);
    });
  });

  group('the cross-platform loads', () {
    test('preload and unload by the extension on Android', () async {
      await player.preloadHaptics(
        androidPath: 'a.ahap',
        options: const LoadOptions(hapticSupportLevel: 1),
      );
      await player.preloadHaptics(androidPath: 'a.xml');
      await player.preloadHaptics(androidPath: 'a.ogg');
      await player.preloadHaptics(androidPath: 'a.hac');
      await player.unloadHaptics(androidPath: 'a.ahap');
      await player.unloadHaptics(androidPath: 'a.ogg');
      await player.unloadHaptics(androidPath: 'dir');

      expect(platform.calls, [
        'preload(ahap, a.ahap, 1)',
        'preload(xml, a.xml, null)',
        'preloadOGG(a.ogg)',
        'preloadAndroidHaptics(a.hac)',
        'unload(ahap, a.ahap, null)',
        'unloadOGG(a.ogg)',
        'unloadAndroidHaptics(dir)',
      ]);
    });

    test('reject an HLA file, which loads with its directory', () {
      expect(
        () => player.preloadHaptics(androidPath: 'dir/main.hla'),
        throwsArgumentError,
      );
      expect(
        () => player.unloadHaptics(androidPath: 'dir/main.hla'),
        throwsArgumentError,
      );
      expect(platform.calls, isEmpty);
    });

    test('preload and unload the iOS path as AHAP on iOS', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      await player.preloadHaptics(androidPath: 'a.hac', iosPath: 'a');
      await player.unloadHaptics(iosPath: 'a');
      await player.unloadHaptics(androidPath: 'a.hac');

      expect(platform.calls, [
        'preload(ahap, a, null)',
        'unload(ahap, a, null)',
      ]);
    });

    test(
      'unloadAllHaptics unloads both formats on Android, AHAP on iOS',
      () async {
        await player.unloadAllHaptics();
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        await player.unloadAllHaptics();

        expect(platform.calls, [
          'unloadAll(ahap)',
          'unloadAll(xml)',
          'unloadAll(ahap)',
        ]);
      },
    );

    test('getHapticsMetadata reads the engine\'s formats only', () async {
      platform.metadata = const HapticMetadata(
        mediaPaths: [],
        duration: null,
        referencesAudio: false,
        referencesVideo: false,
      );

      final xml = await player.getHapticsMetadata(androidPath: 'a.xml');
      final hac = await player.getHapticsMetadata(androidPath: 'a.hac');
      final none = await player.getHapticsMetadata(iosPath: 'a.ahap');

      expect(platform.calls, ['getMetadata(xml, a.xml)']);
      expect(xml, same(platform.metadata));
      expect(hac, isNull);
      expect(none, isNull);
    });
  });

  group('HapticMetadata.fromMap', () {
    test('reads the duration in seconds', () {
      final metadata = HapticMetadata.fromMap({
        'mediaPaths': ['a.wav', 1],
        'duration': 0.5,
        'referencesAudio': true,
        'referencesVideo': false,
      });

      expect(metadata.mediaPaths, ['a.wav']);
      expect(metadata.duration, const Duration(milliseconds: 500));
      expect(metadata.referencesAudio, isTrue);
      expect(metadata.referencesVideo, isFalse);
    });

    test('reads -1 as repeating forever', () {
      final metadata = HapticMetadata.fromMap({'duration': -1});

      expect(metadata.duration, isNull);
      expect(metadata.mediaPaths, isEmpty);
      expect(metadata.referencesAudio, isFalse);
    });
  });

  test('HapticPlayback.none completes at once and aborts nothing', () async {
    final playback = HapticPlayback.none();
    playback.abort();
    await playback;
  });
}
