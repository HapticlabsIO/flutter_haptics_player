import 'package:flutter/material.dart';
import 'dart:async';

import 'package:hapticlabs_player/hapticlabs_player.dart';
import 'package:hapticlabs_player/hapticlabs_player_android.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class PlayButton extends StatelessWidget {
  final VoidCallback onPressed;
  const PlayButton({required this.onPressed, super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(onPressed: onPressed, child: const Text('Play'));
  }
}

class _MyAppState extends State<MyApp> {
  String _platformVersion = 'Unknown';
  final _hapticlabsPlayer = HapticlabsPlayer();

  @override
  void initState() {
    super.initState();
    initPlatformState();
  }

  // Platform messages are asynchronous, so we initialize in an async method.
  Future<void> initPlatformState() async {
    // If the widget was removed from the tree while the asynchronous platform
    // message was in flight, we want to discard the reply rather than calling
    // setState to update our non-existent appearance.
    if (!mounted) return;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        // Added PlayButton below
        floatingActionButton: PlayButton(
          onPressed: () {
            _hapticlabsPlayer.playHaptics(
              androidPath: 'assets/haptics/android_pattern.hap',
              iosPath: 'assets/haptics/ios_pattern.hap',
            );
          },
        ),
        appBar: AppBar(title: const Text('Plugin example app')),
        body: Center(child: Text('Running on: $_platformVersion\n')),
      ),
    );
  }
}
