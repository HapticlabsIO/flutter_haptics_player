import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hapticlabs_player/src/flutter_assets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('flutterAssetKey', () {
    test('keeps names that a URL path takes as they are', () {
      expect(flutterAssetKey('haptics/heartbeat.ahap'), 'haptics/heartbeat.ahap');
      expect(flutterAssetKey('haptics/Click_1(a).wav'), 'haptics/Click_1(a).wav');
    });

    test('encodes what a URL path does not take', () {
      expect(flutterAssetKey('haptics/My clip.wav'), 'haptics/My%20clip.wav');
      expect(flutterAssetKey('haptics/clip [1].wav'), 'haptics/clip%20%5B1%5D.wav');
      expect(flutterAssetKey('haptics/心拍.ahap'), 'haptics/%E5%BF%83%E6%8B%8D.ahap');
      expect(flutterAssetKey('haptics/100%.ahap'), 'haptics/100%25.ahap');
      expect(flutterAssetKey('haptics/a?b#c.ahap'), 'haptics/a%3Fb%23c.ahap');
    });

    // The native side reads Flutter assets by this key, so it has to be the
    // one the framework itself asks the engine for.
    test('is the key Flutter\'s asset bundle loads an asset by', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final loadedKeys = <String>[];
      messenger.setMockMessageHandler('flutter/assets', (message) async {
        loadedKeys.add(utf8.decode(Uint8List.sublistView(message!)));
        return ByteData(1);
      });
      addTearDown(
        () => messenger.setMockMessageHandler('flutter/assets', null),
      );
      const names = [
        'haptics/heartbeat.ahap',
        'haptics/My clip [1].wav',
        'haptics/心拍.ahap',
        'haptics/100%.ahap',
        'haptics/a?b#c.ahap',
      ];

      for (final name in names) {
        await rootBundle.load(name);
      }

      expect(loadedKeys, names.map(flutterAssetKey));
    });
  });

  test('fileArguments names the path and the asset key', () {
    expect(fileArguments('haptics/My clip.ahap'), {
      'path': 'haptics/My clip.ahap',
      'assetKey': 'haptics/My%20clip.ahap',
    });
  });
}
