import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hapticlabs_player_example/main.dart';

void main() {
  const channel = MethodChannel('hapticlabs_player');

  setUp(() {
    // The app reads the device's capabilities when it starts
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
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
}
