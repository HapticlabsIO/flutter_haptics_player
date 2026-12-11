import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hapticlabs_player/hapticlabs_player.dart';
import 'package:hapticlabs_player/hapticlabs_player_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// A playback the fake platform started: of a haptic file with its format,
/// path and options, or of a video by itself without them.
class FakePlayback {
  final HapticFormat? format;
  final String? path;
  final PlaybackOptions? options;
  final double seek;
  final int videoViewId;
  final bool loop;
  final Completer<double> _stoppedAt = Completer();
  bool isAborted = false;

  FakePlayback({
    this.format,
    this.path,
    this.options,
    required this.seek,
    required this.videoViewId,
    required this.loop,
  });

  /// Completes the playback as having played to its end.
  void end() => _stoppedAt.complete(10);
}

/// Starts playbacks that play until the test ends or aborts them.
class FakePlatform extends HapticlabsPlayerPlatform
    with MockPlatformInterfaceMixin {
  final playbacks = <FakePlayback>[];

  /// Where the playbacks it aborts report to have been, in seconds.
  double abortedAt = 0;

  PositionedPlayback _start(FakePlayback playback) {
    playbacks.add(playback);
    return PositionedPlayback(playback._stoppedAt.future, () {
      if (playback._stoppedAt.isCompleted) {
        return;
      }
      playback.isAborted = true;
      playback._stoppedAt.complete(abortedAt);
    });
  }

  @override
  PositionedPlayback playWithVideo(
    HapticFormat format,
    String path,
    PlaybackOptions options, {
    required int videoViewId,
    required bool loop,
  }) => _start(
    FakePlayback(
      format: format,
      path: path,
      options: options,
      seek: options.seek,
      videoViewId: videoViewId,
      loop: loop,
    ),
  );

  @override
  PositionedPlayback playVideo({
    required int videoViewId,
    required double seek,
    required bool loop,
  }) => _start(FakePlayback(seek: seek, videoViewId: videoViewId, loop: loop));
}

/// Tests how the video view creates its platform view, talks to it, and plays
/// its haptics and video, on iOS, whose platform views are created with a
/// single call.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  const haptics = HapticPaths(
    iosPath: 'AHAP/sintel.ahap',
    androidPath: 'AHAP/sintel.ahap',
  );
  const otherHaptics = HapticPaths(
    iosPath: 'AHAP/other.ahap',
    androidPath: 'AHAP/other.ahap',
  );

  /// The arguments of the platform views created, by their ids.
  final created = <int, Map<Object?, Object?>>{};
  late FakePlatform platform;

  setUp(() {
    created.clear();
    platform = FakePlatform();
    HapticlabsPlayerPlatform.instance = platform;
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
    // Lets the platform view's creation and the playbacks settle
    await tester.pump();
    return MethodChannel('hapticlabs_player/video_view_${created.keys.last}');
  }

  /// Sends the widget a call from the platform view of [channel], and lets
  /// the playbacks settle.
  Future<void> callFromView(
    WidgetTester tester,
    MethodChannel channel,
    String method, [
    Object? arguments,
  ]) async {
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, arguments)),
      (_) {},
    );
    await tester.pump();
  }

  /// Shows [view], and has its first video load.
  Future<MethodChannel> showLoaded(
    WidgetTester tester,
    HapticVideoView view,
  ) async {
    final channel = await show(tester, view);
    await callFromView(tester, channel, 'onLoad');
    return channel;
  }

  /// Ends [playback], and lets the view learn of it.
  Future<void> end(WidgetTester tester, FakePlayback playback) async {
    playback.end();
    await tester.pump();
  }

  testWidgets('creates its platform view with the source', (tester) async {
    await show(tester, const HapticVideoView(source: 'videos/My clip.mp4'));

    final arguments = created.values.single;
    expect(arguments['viewType'], 'hapticlabs_player/video_view');
    final params = arguments['params'] as Uint8List;
    expect(
      const StandardMessageCodec().decodeMessage(ByteData.sublistView(params)),
      {'path': 'videos/My clip.mp4', 'assetKey': 'videos/My%20clip.mp4'},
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

    await callFromView(tester, channel, 'onLoad');
    await callFromView(tester, channel, 'onError', 'Not found');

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
    expect(calls.single.arguments, {'path': 'b.mp4', 'assetKey': 'b.mp4'});
    expect(created, hasLength(1));
  }, variant: ios);

  testWidgets('plays its haptics from the start once the video is loaded', (
    tester,
  ) async {
    final channel = await show(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
    );
    expect(platform.playbacks, isEmpty);

    await callFromView(tester, channel, 'onLoad');

    final playback = platform.playbacks.single;
    expect(playback.format, HapticFormat.ahap);
    expect(playback.path, 'AHAP/sintel.ahap');
    expect(playback.seek, 0);
    expect(playback.videoViewId, created.keys.single);
    expect(playback.loop, isFalse);
  }, variant: ios);

  testWidgets('plays nothing while paused', (tester) async {
    await showLoaded(
      tester,
      const HapticVideoView(
        source: 'AHAP/sintel.mp4',
        haptics: haptics,
        paused: true,
      ),
    );

    expect(platform.playbacks, isEmpty);
  }, variant: ios);

  testWidgets('stops where it is when paused, and plays on from there', (
    tester,
  ) async {
    await showLoaded(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
    );
    platform.abortedAt = 2.5;

    await show(
      tester,
      const HapticVideoView(
        source: 'AHAP/sintel.mp4',
        haptics: haptics,
        paused: true,
      ),
    );
    expect(platform.playbacks.single.isAborted, isTrue);
    await show(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
    );

    expect(platform.playbacks, hasLength(2));
    expect(platform.playbacks[1].seek, 2.5);
  }, variant: ios);

  testWidgets(
    'plays on from the same point of the file as durationScale changes',
    (tester) async {
      await showLoaded(
        tester,
        const HapticVideoView(
          source: 'AHAP/sintel.mp4',
          haptics: haptics,
          playbackOptions: PlaybackOptions(durationScale: 2),
        ),
      );
      platform.abortedAt = 3;

      await show(
        tester,
        const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
      );

      expect(platform.playbacks[1].seek, 1.5);
      expect(platform.playbacks[1].options?.durationScale, 1);
    },
    variant: ios,
  );

  testWidgets('plays on for options of the same values', (tester) async {
    await showLoaded(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
    );

    await show(
      tester,
      const HapticVideoView(
        source: 'AHAP/sintel.mp4',
        haptics: haptics,
        playbackOptions: PlaybackOptions(amplitudeScale: 1),
      ),
    );

    expect(platform.playbacks.single.isAborted, isFalse);
  }, variant: ios);

  testWidgets(
    'calls onEnd at the end, and plays again once paused and resumed',
    (tester) async {
      var ends = 0;
      HapticVideoView view({bool paused = false}) => HapticVideoView(
        source: 'AHAP/sintel.mp4',
        haptics: haptics,
        paused: paused,
        onEnd: () => ends++,
      );
      await showLoaded(tester, view());

      await end(tester, platform.playbacks.single);
      expect(ends, 1);
      await show(tester, view(paused: true));
      await show(tester, view());

      expect(platform.playbacks, hasLength(2));
      expect(platform.playbacks[1].seek, 0);
    },
    variant: ios,
  );

  testWidgets('starts another haptic file where the video is', (tester) async {
    await showLoaded(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
    );
    platform.abortedAt = 2;

    await show(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: otherHaptics),
    );

    expect(platform.playbacks[0].isAborted, isTrue);
    expect(platform.playbacks[1].path, 'AHAP/other.ahap');
    expect(platform.playbacks[1].seek, 2);
  }, variant: ios);

  testWidgets('plays its haptics on while another video joins them', (
    tester,
  ) async {
    final channel = await showLoaded(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
    );

    await show(
      tester,
      const HapticVideoView(source: 'other.mp4', haptics: haptics),
    );
    await callFromView(tester, channel, 'onLoad');

    expect(platform.playbacks.single.isAborted, isFalse);
  }, variant: ios);

  testWidgets(
    'starts from the beginning once both the video and the haptic file are '
    'replaced',
    (tester) async {
      final channel = await showLoaded(
        tester,
        const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
      );
      platform.abortedAt = 2;

      await show(
        tester,
        const HapticVideoView(source: 'other.mp4', haptics: otherHaptics),
      );
      expect(platform.playbacks.single.isAborted, isTrue);
      await callFromView(tester, channel, 'onLoad');

      expect(platform.playbacks[1].path, 'AHAP/other.ahap');
      expect(platform.playbacks[1].seek, 0);
    },
    variant: ios,
  );

  testWidgets('stops playing once disposed', (tester) async {
    await showLoaded(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
    );

    await tester.pumpWidget(const SizedBox());

    expect(platform.playbacks.single.isAborted, isTrue);
  }, variant: ios);

  testWidgets('plays the haptics and the video on repeat with loop', (
    tester,
  ) async {
    await showLoaded(
      tester,
      const HapticVideoView(
        source: 'AHAP/sintel.mp4',
        haptics: haptics,
        loop: true,
      ),
    );

    expect(platform.playbacks.single.loop, isTrue);
  }, variant: ios);

  testWidgets('goes on from where it is when loop changes', (tester) async {
    await showLoaded(
      tester,
      const HapticVideoView(source: 'AHAP/sintel.mp4', haptics: haptics),
    );
    platform.abortedAt = 1;

    await show(
      tester,
      const HapticVideoView(
        source: 'AHAP/sintel.mp4',
        haptics: haptics,
        loop: true,
      ),
    );

    expect(platform.playbacks[0].isAborted, isTrue);
    expect(platform.playbacks[1].seek, 1);
    expect(platform.playbacks[1].loop, isTrue);
  }, variant: ios);

  group('without haptics', () {
    testWidgets('plays the video by itself once it is loaded', (tester) async {
      await showLoaded(tester, const HapticVideoView(source: 'a.mp4'));

      final playback = platform.playbacks.single;
      expect(playback.path, isNull);
      expect(playback.seek, 0);
      expect(playback.videoViewId, created.keys.single);
    }, variant: ios);

    testWidgets('plays the video by itself without haptics for the platform', (
      tester,
    ) async {
      await showLoaded(
        tester,
        const HapticVideoView(
          source: 'a.mp4',
          haptics: HapticPaths(androidPath: 'a.xml'),
        ),
      );

      expect(platform.playbacks.single.path, isNull);
    }, variant: ios);

    testWidgets('plays the video on repeat with loop', (tester) async {
      await showLoaded(
        tester,
        const HapticVideoView(source: 'a.mp4', loop: true),
      );

      expect(platform.playbacks.single.loop, isTrue);
    }, variant: ios);

    testWidgets('calls onEnd once the video ended', (tester) async {
      var ends = 0;
      await showLoaded(
        tester,
        HapticVideoView(source: 'a.mp4', onEnd: () => ends++),
      );

      await end(tester, platform.playbacks.single);

      expect(ends, 1);
    }, variant: ios);

    testWidgets('starts another video from its beginning', (tester) async {
      final channel = await showLoaded(
        tester,
        const HapticVideoView(source: 'a.mp4'),
      );
      platform.abortedAt = 2;

      await show(tester, const HapticVideoView(source: 'b.mp4'));
      await callFromView(tester, channel, 'onLoad');

      expect(platform.playbacks[1].seek, 0);
    }, variant: ios);

    testWidgets('plays on when playback options change, as they do not apply', (
      tester,
    ) async {
      await showLoaded(tester, const HapticVideoView(source: 'a.mp4'));

      await show(
        tester,
        const HapticVideoView(
          source: 'a.mp4',
          playbackOptions: PlaybackOptions(durationScale: 2),
        ),
      );

      expect(platform.playbacks.single.isAborted, isFalse);
    }, variant: ios);

    testWidgets(
      'plays the video on from where it is once the haptics are gone',
      (tester) async {
        await showLoaded(
          tester,
          const HapticVideoView(
            source: 'AHAP/sintel.mp4',
            haptics: haptics,
            playbackOptions: PlaybackOptions(durationScale: 2),
          ),
        );
        platform.abortedAt = 3;

        await show(tester, const HapticVideoView(source: 'AHAP/sintel.mp4'));

        expect(platform.playbacks[1].path, isNull);
        expect(platform.playbacks[1].seek, 1.5);
      },
      variant: ios,
    );

    testWidgets('starts added haptics where the video is', (tester) async {
      await showLoaded(
        tester,
        const HapticVideoView(source: 'AHAP/sintel.mp4'),
      );
      platform.abortedAt = 2;

      await show(
        tester,
        const HapticVideoView(
          source: 'AHAP/sintel.mp4',
          haptics: haptics,
          playbackOptions: PlaybackOptions(durationScale: 2),
        ),
      );

      expect(platform.playbacks[1].path, 'AHAP/sintel.ahap');
      expect(platform.playbacks[1].seek, 4);
    }, variant: ios);
  });

  testWidgets(
    'throws on Android for haptics that the haptics engine does not play',
    (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: HapticVideoView(
            source: 'a.mp4',
            haptics: HapticPaths(androidPath: 'a.hac'),
          ),
        ),
      );

      expect(tester.takeException(), isArgumentError);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('throws for options outside of their ranges', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: HapticVideoView(
          source: 'a.mp4',
          playbackOptions: PlaybackOptions(amplitudeScale: -1),
        ),
      ),
    );

    expect(tester.takeException(), isArgumentError);
  }, variant: ios);
}
