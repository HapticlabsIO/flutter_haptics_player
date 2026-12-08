import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hapticlabs_player/hapticlabs_player.dart';

/// Tests how the video view creates its platform view and talks to it, on iOS,
/// whose platform views are created with a single call.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  /// The arguments of the platform views created, by their ids.
  final created = <int, Map<Object?, Object?>>{};

  setUp(() {
    created.clear();
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final arguments = call.arguments as Map<Object?, Object?>;
        created[arguments['id'] as int] = arguments;
      }
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
  });

  /// Shows [view] where platform views can lay themselves out, and returns the
  /// channel of the platform view it created.
  Future<MethodChannel> show(WidgetTester tester, HapticVideoView view) async {
    await tester.pumpWidget(
      Directionality(textDirection: TextDirection.ltr, child: view),
    );
    // Lets the platform view's creation complete
    await tester.pump();
    return MethodChannel('hapticlabs_player/video_view_${created.keys.last}');
  }

  /// Sends the widget a call from the platform view of [channel].
  Future<void> callFromView(
    MethodChannel channel,
    String method, [
    Object? arguments,
  ]) => messenger.handlePlatformMessage(
    channel.name,
    channel.codec.encodeMethodCall(MethodCall(method, arguments)),
    (_) {},
  );

  testWidgets('creates its platform view with the source', (tester) async {
    await show(tester, const HapticVideoView(source: 'AHAP/sintel.mp4'));

    final arguments = created.values.single;
    expect(arguments['viewType'], 'hapticlabs_player/video_view');
    final params = arguments['params'] as Uint8List;
    expect(
      const StandardMessageCodec().decodeMessage(ByteData.sublistView(params)),
      'AHAP/sintel.mp4',
    );
  }, variant: ios);

  testWidgets('tells when the video loaded or failed', (tester) async {
    var loads = 0;
    final errors = <String>[];
    final channel = await show(
      tester,
      HapticVideoView(
        source: 'AHAP/sintel.mp4',
        onLoad: () => loads++,
        onError: errors.add,
      ),
    );

    await callFromView(channel, 'onLoad');
    await callFromView(channel, 'onError', 'Not found');

    expect(loads, 1);
    expect(errors, ['Not found']);
  }, variant: ios);

  testWidgets('sets a new source on its platform view', (tester) async {
    final calls = <MethodCall>[];
    final channel = await show(tester, const HapticVideoView(source: 'a.mp4'));
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });

    await show(tester, const HapticVideoView(source: 'b.mp4'));
    messenger.setMockMethodCallHandler(channel, null);

    expect(calls.single.method, 'setSource');
    expect(calls.single.arguments, 'b.mp4');
    expect(created, hasLength(1));
  }, variant: ios);
}
