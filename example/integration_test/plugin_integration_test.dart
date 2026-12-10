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
}
