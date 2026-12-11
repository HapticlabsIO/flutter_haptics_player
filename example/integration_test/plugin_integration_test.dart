// This is a basic Flutter integration test.
//
// Since integration tests run in a full Flutter application, they can interact
// with the host side of a plugin implementation, unlike Dart unit tests.
//
// For more information about Flutter integration tests, please see
// https://flutter.dev/to/integration-testing

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:hapticlabs_player/hapticlabs_player.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reads the metadata of the example AHAP', (
    WidgetTester tester,
  ) async {
    final player = HapticlabsPlayer();

    final metadata = await player.getAHAPMetadata('AHAP/Button.ahap');
    final missing = await player.getAHAPMetadata('AHAP/Missing.ahap');

    expect(metadata?.duration, isNotNull);
    expect(metadata!.duration!, greaterThan(Duration.zero));
    expect(missing, isNull);
  });

  testWidgets('plays the example AHAP to its end', (WidgetTester tester) async {
    final player = HapticlabsPlayer();

    await player.playAHAP('AHAP/Button.ahap');
  });

  // The presets are only among the Flutter assets, declared in pubspec.yaml
  testWidgets('reads an AHAP among the Flutter assets with its audio', (
    WidgetTester tester,
  ) async {
    final player = HapticlabsPlayer();
    const preset = 'haptics/mobile-presets/Button.ahap';

    final metadata = await player.getAHAPMetadata(preset);

    expect(metadata?.duration, isNotNull);
    expect(metadata!.referencesAudio, isTrue);
    expect(
      metadata.mediaPaths.single,
      endsWith('haptics/mobile-presets/Button.wav'),
    );
  });

  testWidgets('plays an AHAP among the Flutter assets to its end', (
    WidgetTester tester,
  ) async {
    final player = HapticlabsPlayer();

    await player.preloadAHAP('haptics/mobile-presets/Bouncing.ahap');
    await player.playAHAP('haptics/mobile-presets/Bouncing.ahap');
    await player.unloadAHAP('haptics/mobile-presets/Bouncing.ahap');
  });
}
