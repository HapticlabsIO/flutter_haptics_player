import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hapticlabs_player_example/main.dart';
import 'package:hapticlabs_player_example/presets.dart';

void main() {
  const channel = MethodChannel('hapticlabs_player');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    // The app reads the device's capabilities when it starts
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return call.method == 'getAndroidConstants'
              ? {'hapticSupportLevel': 2}
              : null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('shows the playback buttons', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Play haptics (cross-platform)'), findsOneWidget);
    expect(find.text('Play AHAP'), findsOneWidget);
  });

  testWidgets('lists the presets among the Flutter assets and plays them', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('haptics/mobile-presets'), findsOneWidget);
    expect(find.text('haptics/sample-tracks'), findsOneWidget);
    // Only the AHAP files, not the audio one of them links
    expect(find.text('Button'), findsOneWidget);
    expect(find.text('Button.wav'), findsNothing);

    await tester.ensureVisible(find.text('Bouncing'));
    await tester.tap(find.text('Bouncing'));
    await tester.pumpAndSettle();

    final play = calls.singleWhere((call) => call.method == 'play');
    final arguments = play.arguments as Map<Object?, Object?>;
    expect(arguments['path'], 'haptics/mobile-presets/Bouncing.ahap');
    expect(arguments['assetKey'], 'haptics/mobile-presets/Bouncing.ahap');
    expect(
      find.text('haptics/mobile-presets/Bouncing.ahap played'),
      findsOneWidget,
    );
  });

  test('presetsByFolder groups the AHAP files of the presets folder', () {
    expect(
      presetsByFolder([
        'haptics/mobile-presets/Button.ahap',
        'haptics/mobile-presets/Button.wav',
        'haptics/sample-tracks/Pulseramp.ahap',
        'images/logo.png',
        'other/Click.ahap',
      ]),
      {
        'haptics/mobile-presets': ['haptics/mobile-presets/Button.ahap'],
        'haptics/sample-tracks': ['haptics/sample-tracks/Pulseramp.ahap'],
      },
    );
    expect(nameOf('haptics/mobile-presets/Button.ahap'), 'Button');
  });
}
