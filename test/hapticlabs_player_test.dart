import 'package:flutter_test/flutter_test.dart';
import 'package:hapticlabs_player/hapticlabs_player.dart';
import 'package:hapticlabs_player/hapticlabs_player_platform_interface.dart';
import 'package:hapticlabs_player/hapticlabs_player_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockHapticlabsPlayerPlatform
    with MockPlatformInterfaceMixin
    implements HapticlabsPlayerPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final HapticlabsPlayerPlatform initialPlatform =
      HapticlabsPlayerPlatform.instance;

  test('$MethodChannelHapticlabsPlayer is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelHapticlabsPlayer>());
  });

  test('getPlatformVersion', () async {
    HapticlabsPlayer hapticlabsPlayer = HapticlabsPlayer();
    MockHapticlabsPlayerPlatform fakePlatform = MockHapticlabsPlayerPlatform();
    HapticlabsPlayerPlatform.instance = fakePlatform;

    expect(await hapticlabsPlayer.getPlatformVersion(), '42');
  });
}
