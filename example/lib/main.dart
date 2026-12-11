import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:hapticlabs_player/hapticlabs_player.dart';
import 'package:hapticlabs_player/hapticlabs_player_android.dart';
import 'package:hapticlabs_player/hapticlabs_player_ios.dart';

import 'presets.dart';

void main() {
  runApp(const MyApp());
}

/// The AHAP files play on both platforms. These are in the native projects:
/// on iOS in the app's bundle, on Android in its assets. The presets are
/// Flutter assets instead, see presets.dart.
const buttonAhap = 'AHAP/Button.ahap';
const purringAhap = 'AHAP/CatPurring.ahap';

/// An AHAP file that links a video, `sintel.mp4` next to it. The video's path
/// is like the file's metadata lists it in `mediaPaths`. The video is 0:25 to
/// 0:31 of the Sintel trailer, (c) copyright Blender Foundation |
/// durian.blender.org, licensed under CC BY 3.0.
const sintelAhap = 'AHAP/sintel.ahap';
const sintelVideo = 'AHAP/sintel.mp4';

/// The Android-only files, from the app's assets
const envelopeXml = 'Android samples/envelope.xml';
const heartbeatXml = 'Android samples/heartbeat.xml';
const purringHac = 'Android samples/Purring cat.hac';
const eightBitHla = 'Android samples/8bit/main.hla';
const eightBitOgg = 'Android samples/8bit/main.ogg';

/// What a file's metadata says
String describe(String path, HapticMetadata? metadata) {
  if (metadata == null) {
    return "$path can't be read";
  }
  final duration = metadata.duration;
  final lasts = duration == null
      ? 'repeats forever'
      : 'lasts ${(duration.inMilliseconds / 1000).toStringAsFixed(2)} s';
  final media = metadata.mediaPaths.isEmpty
      ? ''
      : ' with ${metadata.referencesAudio ? 'audio' : 'media'}: '
            '${metadata.mediaPaths.join(', ')}';
  return '$path $lasts$media';
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _hapticlabsPlayer = HapticlabsPlayer();

  // Local states for iOS mute status and Android haptic support level
  bool hapticsMuted = false;
  bool audioMuted = false;

  /// Whether the video and its haptics stay where they are
  bool videoPaused = true;

  /// Whether the AHAP file plays along with the video, or the video by itself
  bool videoHaptics = true;

  /// Whether the video and its haptics play on repeat
  bool videoLoops = false;
  int androidHapticSupportLevel = 0;

  /// What the last action reports
  String status = '';

  /// The AHAP file playing, while one does, so that a button can abort it
  HapticPlayback? ahap;

  /// The repeating heartbeat, which doesn't end by itself, while it plays
  HapticPlayback? heartbeat;

  Future<void> updateAndroidHapticSupportLevel() async {
    // 0: no haptics, 1: on/off, 2: amplitude control, 3: audio-coupled,
    // 4: envelope-controlled
    final level =
        (await _hapticlabsPlayer.getAndroidConstants()).hapticSupportLevel;
    setState(() {
      androidHapticSupportLevel = level;
    });
  }

  Future<void> updateMuteStates() async {
    final hMuted = await _hapticlabsPlayer.isHapticsMuted();
    final aMuted = await _hapticlabsPlayer.isAudioMuted();
    setState(() {
      hapticsMuted = hMuted;
      audioMuted = aMuted;
    });
  }

  @override
  void initState() {
    super.initState();
    if (defaultTargetPlatform == TargetPlatform.android) {
      updateAndroidHapticSupportLevel();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      updateMuteStates();
    }
  }

  void setStatus(String newStatus) {
    setState(() {
      status = newStatus;
    });
  }

  /// Runs an action, and shows what it reports, or the error it throws
  Future<void> run(Future<String> Function() action) async {
    try {
      setStatus(await action());
    } catch (error) {
      setStatus('$error');
    }
  }

  /// Plays with [play], keeping the playback with [keep] meanwhile so that a
  /// button can abort it, and shows [done] once it's complete or aborted
  Future<void> playAbortable(
    HapticPlayback Function() play,
    void Function(HapticPlayback? playback) keep,
    String done,
  ) async {
    final playback = play();
    setState(() {
      keep(playback);
      status = 'Playing';
    });
    await playback;
    setState(() {
      keep(null);
      status = done;
    });
  }

  Widget _button(String label, VoidCallback onPressed) {
    return ElevatedButton(onPressed: onPressed, child: Text(label));
  }

  Widget _section(String title, List<Widget> children) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        ...children,
      ],
    );
  }

  Widget _buildCrossPlatformControls() {
    return _section('Cross-platform', [
      _button('Play haptics (cross-platform)', () {
        run(() async {
          // Plays the file of the platform: the AHAP file on iOS, and on
          // Android the file by its extension, here the same AHAP file with
          // its audio, which playAHAP plays
          await _hapticlabsPlayer.playHaptics(
            iosPath: buttonAhap,
            androidPath: buttonAhap,
          );
          return 'Haptics played';
        });
      }),
      _button(ahap == null ? 'Play AHAP' : 'Stop AHAP', () {
        final playing = ahap;
        if (playing != null) {
          // Aborting completes the playback
          playing.abort();
          return;
        }
        // AHAP files play on both platforms, with the AHAP files their
        // description lists and the audio files they reference
        playAbortable(
          () => _hapticlabsPlayer.playAHAP(purringAhap),
          (playback) => ahap = playback,
          'AHAP played',
        );
      }),
      _button('Play AHAP from 1 s, half as fast, softer, sharper, quieter', () {
        run(() async {
          // The options seek into the file and scale its haptics;
          // durationScale stretches the audio too, and audioVolume turns it
          // down. Options outside of their ranges throw an ArgumentError
          await _hapticlabsPlayer.playAHAP(
            purringAhap,
            options: const PlaybackOptions(
              seek: 1,
              durationScale: 2,
              amplitudeScale: 0.5,
              frequencyOffset: 0.3,
              audioVolume: 0.3,
            ),
          );
          return 'AHAP played with options';
        });
      }),
      _button('Preload AHAP and read its metadata', () {
        run(() async {
          // Preloading keeps a file in memory, so that it plays with low
          // latency. The metadata tells what a file plays, such as how long
          // it lasts and which media it references
          await _hapticlabsPlayer.preloadAHAP(buttonAhap);
          final metadata = await _hapticlabsPlayer.getAHAPMetadata(buttonAhap);
          return 'Preloaded: ${describe(buttonAhap, metadata)}';
        });
      }),
      _button('Unload AHAP', () {
        run(() async {
          await _hapticlabsPlayer.unloadAHAP(buttonAhap);
          return 'AHAP unloaded';
        });
      }),
      _button('Unload all AHAP', () {
        run(() async {
          await _hapticlabsPlayer.unloadAllAHAP();
          return 'All AHAP files unloaded';
        });
      }),
      _button('Preload haptics (cross-platform) and read their metadata', () {
        run(() async {
          // Preloads and reads the file of the platform, like playHaptics
          await _hapticlabsPlayer.preloadHaptics(
            iosPath: buttonAhap,
            androidPath: buttonAhap,
          );
          final metadata = await _hapticlabsPlayer.getHapticsMetadata(
            iosPath: buttonAhap,
            androidPath: buttonAhap,
          );
          return 'Preloaded: ${describe(buttonAhap, metadata)}';
        });
      }),
      _button('Unload haptics (cross-platform)', () {
        run(() async {
          await _hapticlabsPlayer.unloadHaptics(
            iosPath: buttonAhap,
            androidPath: buttonAhap,
          );
          return 'Haptics unloaded';
        });
      }),
      _button('Unload all haptics', () {
        run(() async {
          // Unloads all AHAP and vibration XML files that were preloaded
          await _hapticlabsPlayer.unloadAllHaptics();
          return 'All haptics unloaded';
        });
      }),
      _button('Clear haptics cache', () {
        run(() async {
          // Deletes what was rendered for AHAP and vibration XML files from
          // disk, such as the audio extracted from their media. It's rendered
          // again when the files play or preload next
          await _hapticlabsPlayer.clearHapticsCache();
          return 'Haptics cache cleared';
        });
      }),
      _button('Predefined "Heavy"', () {
        run(() async {
          await _hapticlabsPlayer.playPredefinedHaptics(
            iosEffect: IOSPredefinedHapticEffect.heavy,
            androidEffect: AndroidPredefinedHapticEffect.heavyClick,
          );
          return 'Played predefined "Heavy" haptics';
        });
      }),
    ]);
  }

  Widget _buildIOSControls() {
    return _section('iOS', [
      Text(
        'Haptics muted: ${hapticsMuted ? 'Yes' : 'No'}',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: hapticsMuted ? Colors.red : Colors.green,
          height: 2,
        ),
      ),
      _button('Toggle Haptics Mute', () {
        run(() async {
          // Mutes the haptics of the files played through this plugin, not
          // the predefined ones. Playbacks go on meanwhile, and their audio
          // plays on
          await _hapticlabsPlayer.setHapticsMute(!hapticsMuted);
          await updateMuteStates();
          return '';
        });
      }),
      Text(
        'Audio muted: ${audioMuted ? 'Yes' : 'No'}',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: audioMuted ? Colors.red : Colors.green,
          height: 2,
        ),
      ),
      _button('Toggle Audio Mute', () {
        run(() async {
          // Mutes the audio of the media the files reference
          await _hapticlabsPlayer.setAudioMute(!audioMuted);
          await updateMuteStates();
          return '';
        });
      }),
    ]);
  }

  Widget _buildAndroidControls() {
    return _section('Android', [
      Text('Haptic support level: $androidHapticSupportLevel'),
      _button('Play XML with accurate pulses', () {
        run(() async {
          // Vibration XML files play with the media they link in an hl_media
          // comment. Accurate pulses play as the device's primitives
          await _hapticlabsPlayer.playAndroidXML(
            envelopeXml,
            options: const PlaybackOptions(accuratePulses: true),
          );
          return 'XML played';
        });
      }),
      _button(
        heartbeat == null ? 'Play repeating XML' : 'Stop repeating XML',
        () {
          final playing = heartbeat;
          if (playing != null) {
            playing.abort();
            return;
          }
          // Repeating effects play until their playback is aborted
          playAbortable(
            () => _hapticlabsPlayer.playAndroidXML(heartbeatXml),
            (playback) => heartbeat = playback,
            'Heartbeat stopped',
          );
        },
      ),
      _button('Play AHAP as on a level 1 device', () {
        run(() async {
          // hapticSupportLevel loads the file for another playback method
          // than the device's best: here on/off haptics
          await _hapticlabsPlayer.playAHAP(
            buttonAhap,
            options: const PlaybackOptions(
              hapticSupportLevel: 1,
              accuratePulses: true,
            ),
          );
          return 'AHAP played as on/off haptics';
        });
      }),
      _button('Preload XML and read its metadata', () {
        run(() async {
          await _hapticlabsPlayer.preloadAndroidXML(envelopeXml);
          final metadata = await _hapticlabsPlayer.getAndroidXMLMetadata(
            envelopeXml,
          );
          return 'Preloaded: ${describe(envelopeXml, metadata)}';
        });
      }),
      _button("Read the repeating XML's metadata", () {
        run(() async {
          // A file with repeating effects has no duration
          final metadata = await _hapticlabsPlayer.getAndroidXMLMetadata(
            heartbeatXml,
          );
          return describe(heartbeatXml, metadata);
        });
      }),
      _button('Unload XML', () {
        run(() async {
          await _hapticlabsPlayer.unloadAndroidXML(envelopeXml);
          return 'XML unloaded';
        });
      }),
      _button('Unload all XML', () {
        run(() async {
          await _hapticlabsPlayer.unloadAllAndroidXML();
          return 'All XML files unloaded';
        });
      }),
    ]);
  }

  Widget _buildAndroidDeprecatedControls() {
    return _section('Android, deprecated formats', [
      _button('Play HAC (deprecated)', () {
        run(() async {
          // HAC files are deprecated: export AHAP or vibration XML files from
          // Hapticlabs Studio instead
          // ignore: deprecated_member_use
          await _hapticlabsPlayer.playHAC(purringHac);
          return 'HAC played';
        });
      }),
      _button('Play HLA (deprecated)', () {
        run(() async {
          // HLA files are deprecated, like HAC files. This one references an
          // audio file that plays along
          // ignore: deprecated_member_use
          await _hapticlabsPlayer.playHLA(eightBitHla);
          return 'HLA played';
        });
      }),
      _button('Play HAC by its path (deprecated)', () {
        run(() async {
          // playHaptics plays the deprecated formats by their extension too,
          // without options
          await _hapticlabsPlayer.playHaptics(androidPath: purringHac);
          return 'HAC played by its path';
        });
      }),
      _button('Preload HAC (deprecated)', () {
        run(() async {
          // ignore: deprecated_member_use
          await _hapticlabsPlayer.preload(purringHac);
          return 'HAC preloaded';
        });
      }),
      _button('Unload HAC (deprecated)', () {
        run(() async {
          // ignore: deprecated_member_use
          await _hapticlabsPlayer.unload(purringHac);
          return 'HAC unloaded';
        });
      }),
      _button('Preload OGG', () {
        run(() async {
          // OGG files are only preloaded and cached if their uncompressed
          // size is less than 1 MB (see Android's SoundPool documentation)
          await _hapticlabsPlayer.preloadOGG(eightBitOgg);
          return 'OGG preloaded';
        });
      }),
      _button('Play OGG', () {
        run(() async {
          // OGG files need haptic support level 3
          await _hapticlabsPlayer.playOGG(eightBitOgg);
          return 'OGG played';
        });
      }),
      _button('Unload OGG', () {
        run(() async {
          await _hapticlabsPlayer.unloadOGG(eightBitOgg);
          return 'OGG unloaded';
        });
      }),
      _button('Unload all HAC and OGG', () {
        run(() async {
          // AHAP and vibration XML files stay loaded, see unloadAllHaptics
          await _hapticlabsPlayer.unloadAll();
          return 'All HAC and OGG files unloaded';
        });
      }),
    ]);
  }

  Widget _buildPresets() {
    return _section('Presets, from the Flutter assets', [
      PresetButtons(
        onPressed: (path) {
          run(() async {
            // The path is the name the file has as an asset in pubspec.yaml
            await _hapticlabsPlayer.playAHAP(path);
            return '$path played';
          });
        },
      ),
    ]);
  }

  Widget _buildVideoControls() {
    return _section('Video', [
      // Shows the video and plays the AHAP file along with it, with the
      // video's audio, which the file links. The haptics set the time and the
      // video follows them. Without haptics, the video plays by itself, muted.
      // With loop, they play on repeat, as long as the longer of the two
      // lasts. Android apps include the view with hapticlabs_player.video=true
      // in android/gradle.properties
      AspectRatio(
        aspectRatio: 16 / 9,
        child: HapticVideoView(
          source: sintelVideo,
          haptics: videoHaptics
              ? const HapticPaths(androidPath: sintelAhap, iosPath: sintelAhap)
              : null,
          paused: videoPaused,
          loop: videoLoops,
          onEnd: () {
            setState(() => videoPaused = true);
            setStatus('Video played');
          },
          onError: (message) => setStatus('The video failed: $message'),
        ),
      ),
      _button(videoPaused ? 'Play video' : 'Pause video', () {
        setState(() => videoPaused = !videoPaused);
      }),
      _button(videoHaptics ? 'Play without haptics' : 'Play with haptics', () {
        setState(() => videoHaptics = !videoHaptics);
      }),
      _button(videoLoops ? 'Play once' : 'Play on repeat', () {
        setState(() => videoLoops = !videoLoops);
      }),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;

    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Plugin example app')),
        body: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(status, textAlign: TextAlign.center),
                ),
                _buildCrossPlatformControls(),
                _buildPresets(),
                _buildVideoControls(),
                if (isIOS) _buildIOSControls(),
                if (isAndroid) _buildAndroidControls(),
                if (isAndroid) _buildAndroidDeprecatedControls(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
