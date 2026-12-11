# hapticlabs_player

A cross-platform Flutter plugin for advanced haptic feedback playback on **Android** and **iOS** devices.

See [Hapticlabs](https://www.hapticlabs.io/mobile) for our tool for designing haptic effects.

This project is hosted [here](https://github.com/HapticlabsIO/flutter_haptics_player) on GitHub.

## Features

- Play AHAP files on Android and iOS, with the audio they reference
- Play vibration XML files on Android
- Play the files from your Flutter assets, without adding them to the Android and Xcode projects
- Seek into files, scale their haptics, abort playbacks, preload files and read what they play
- Show the video a file links, in sync with its haptics and audio, pause it and play it on repeat
- Play predefined haptic effects

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  hapticlabs_player: 0.4.0
```

Then run:

```sh
flutter pub get
```

Android apps need to compile with SDK 36 or later and Kotlin 2.1 or later. iOS apps need iOS 15.6 or later.

## Usage

> **Note**: See also the [`example`](example/) for a complete Flutter app demonstrating usage.

Import the package:

```dart
import 'package:hapticlabs_player/hapticlabs_player.dart';
```

### Basic Example

```dart
final player = HapticlabsPlayer();

// Play an AHAP file, exported from Hapticlabs Studio, on both platforms
await player.playAHAP('haptics/sample.ahap');

// Play the file of the platform: an AHAP file on iOS, and on Android an AHAP
// or a vibration XML file
await player.playHaptics(
  androidPath: 'haptics/sample.xml',
  iosPath: 'haptics/sample.ahap',
);

// Play predefined effect
await player.playPredefinedHaptics(
  androidEffect: AndroidPredefinedHapticEffect.click,
  iosEffect: IOSPredefinedHapticEffect.success,
);
```

### Your Haptic Files

Declare your haptic files as assets in your app's `pubspec.yaml`, together with the audio and video files they link:

```yaml
flutter:
  assets:
    - haptics/
```

They play by the names they have there, such as `haptics/sample.ahap`, on both platforms.

A relative path is looked up in the native app first: in its assets on Android (`android/app/src/main/assets/`) and in its main bundle on iOS. Files that you added there keep playing as before, and where there is no such file, the Flutter asset of that name plays. A path that starts with `/` is a file in the filesystem.

Two things only play from the native locations:

- OGG files and the deprecated HAC and HLA formats.
- Audio and video that a haptic file links by a name with characters that Flutter encodes when it stores assets, such as spaces and square brackets: `My clip.wav` is stored as `My%20clip.wav`, where the file that links it doesn't find it. Rename such a file, in the haptic file that links it too.

### Playback Options and Aborting

```dart
// Start 1 second in, half as fast, softer and sharper
final playback = player.playAHAP(
  'haptics/sample.ahap',
  options: const PlaybackOptions(
    seek: 1,
    durationScale: 2,
    amplitudeScale: 0.5,
    frequencyOffset: 0.3,
  ),
);

// Stop it early: the playback completes once aborted
playback.abort();
await playback;
```

### Preloading and Metadata

```dart
// Keep the file in memory, so that it plays with low latency
await player.preloadAHAP('haptics/sample.ahap');

final metadata = await player.getAHAPMetadata('haptics/sample.ahap');
print('Lasts ${metadata?.duration}, with audio: ${metadata?.referencesAudio}');

await player.unloadAllAHAP();
```

### Video

```dart
// Shows the video and plays the haptic file along with it, unless paused
AspectRatio(
  aspectRatio: 16 / 9,
  child: HapticVideoView(
    source: 'haptics/sample.mp4',
    haptics: const HapticPaths(
      androidPath: 'haptics/sample.ahap',
      iosPath: 'haptics/sample.ahap',
    ),
    paused: paused,
    onEnd: () => setState(() => paused = true),
  ),
);
```

On Android, include the video view with this line in your app's `android/gradle.properties`:

```properties
hapticlabs_player.video=true
```

It plays videos with [Media3 ExoPlayer](https://developer.android.com/media/media3/exoplayer), which adds about 1 MB to apps that shrink their code with R8, Flutter's default for release builds, and about 5 MB to those that don't, so apps without video leave it out. On iOS it's always included.

### Android Extensions

```dart
import 'package:hapticlabs_player/hapticlabs_player_android.dart';

final player = HapticlabsPlayer();

// Play a vibration XML file; a repeating one plays until aborted
final playback = player.playAndroidXML('haptics/heartbeat.xml');
playback.abort();

// Query device haptic capabilities
final capabilities = await player.getAndroidConstants();
```

### iOS Extensions

```dart
import 'package:hapticlabs_player/hapticlabs_player_ios.dart';

final player = HapticlabsPlayer();

// Mute/unmute haptics or audio
await player.setHapticsMute(true);
await player.setAudioMute(true);

final isMuted = await player.isHapticsMuted();
```

## API Reference

### `HapticlabsPlayer` class (cross-platform)

A cross-platform haptic feedback player for Android and iOS devices. Files play through the haptics engine, which mixes the haptics of the files playing together, plays the audio of the media they reference, and caches what it renders on disk.

#### `HapticPlayback playAHAP(String path, {PlaybackOptions options})`

Plays an [AHAP](https://docs.hapticlabs.io/mobile/ahapexport/) file from the specified path, together with the AHAP files its description lists and the audio files it references. Plays right away if the file is preloaded, otherwise loads it in the background first.

- **path**: The file path to the `.ahap` file: absolute (starting with `/`), relative to the app's assets root on Android or its main bundle root on iOS, or the name of a Flutter asset, see [Your Haptic Files](#your-haptic-files).
- **options**: How the file plays, see [`PlaybackOptions`](#playbackoptions).

Returns a [`HapticPlayback`](#hapticplayback), a `Future` that completes when the playback is complete or aborted. Throws an `ArgumentError` for options outside of their ranges.

---

#### `Future<void> preloadAHAP(String path, {LoadOptions options})`

Preloads an AHAP file for low-latency playback, and keeps it in memory until `unloadAHAP` or `unloadAllAHAP`. On iOS it also keeps Core Haptics players made for it, which playbacks with the options it was loaded with and the full audio volume start on. Core Haptics holds about 4 MB of media audio across the app: once that runs out, the players kept the longest are released first, and are made again when their file plays next. Preloading also starts the engine they play on, until it stops after about 2 minutes idle, so that the first playback needn't wait for it. For a file whose media audio Core Haptics plays, that uses the app's audio session, as playing does, which with the default category stops other apps' music.

- **path**: The file path to the `.ahap` file, as for `playAHAP`.
- **options**: How the file is loaded, see [`LoadOptions`](#loadoptions).

Returns a `Future` that completes once the file is loaded. From then on, `playAHAP` starts right away.

---

#### `Future<void> unloadAHAP(String path, {LoadOptions options})`

Unloads an AHAP file preloaded with `preloadAHAP`.

- **path**: The path the file was preloaded with.
- **options**: The options the file was preloaded with.

---

#### `Future<void> unloadAllAHAP()`

Unloads all AHAP files preloaded with `preloadAHAP`.

---

#### `Future<HapticMetadata?> getAHAPMetadata(String path)`

Gets what an AHAP file plays.

- **path**: The file path to the `.ahap` file, as for `playAHAP`.

Returns a `Future` that completes with the file's [`HapticMetadata`](#hapticmetadata), or with `null` if the file can't be read.

---

#### `Future<void> clearHapticsCache()`

Deletes the files rendered for AHAP and vibration XML files from disk, such as the audio extracted from their media. They are rendered again when the files play or preload next.

---

#### `HapticPlayback playHaptics({String? androidPath, String? iosPath, PlaybackOptions options})`

Plays the file at `iosPath` on iOS and the file at `androidPath` on Android.

- **androidPath**: The file path to an `.ahap`, `.xml`, `.hac`, `.hla` or `.ogg` file, or a directory of HLA and OGG files, for Android devices. Can be absolute (starting with `/`) or relative to the app's assets root, and for an `.ahap` or `.xml` file the name of a Flutter asset.
- **iosPath**: The file path to an `.ahap` file for iOS devices. Can be absolute (starting with `/`), relative to the app's main bundle root, or the name of a Flutter asset.
- **options**: How the file plays, see [`PlaybackOptions`](#playbackoptions).

On iOS, the AHAP file plays like `playAHAP`. On Android, `androidPath` plays by its extension: an AHAP file like `playAHAP`, a vibration XML file like `playAndroidXML`, and the deprecated formats like `playHAC`, `playHLA`, `playOGG` or a directory of them, without the options and without aborting.

Returns a [`HapticPlayback`](#hapticplayback). Nothing plays, and it completes right away, if no path is given for the platform the app runs on.

---

#### `Future<void> preloadHaptics({String? androidPath, String? iosPath, LoadOptions options})`

Preloads the file that `playHaptics` plays on the platform the app runs on, like `preloadAHAP` or `preloadAndroidXML`. An OGG file preloads like `preloadOGG`, and a HAC file or a directory like `preload`; an HLA file can't be preloaded by itself.

---

#### `Future<void> unloadHaptics({String? androidPath, String? iosPath, LoadOptions options})`

Unloads the file that `preloadHaptics` preloaded on the platform the app runs on.

---

#### `Future<void> unloadAllHaptics()`

Unloads all AHAP and vibration XML files that were preloaded. The deprecated formats and OGG files stay loaded, see `unloadAll`.

---

#### `Future<HapticMetadata?> getHapticsMetadata({String? androidPath, String? iosPath})`

Gets what the file that `playHaptics` plays on the platform the app runs on plays, or `null` if it can't be read, or is of one of the deprecated formats, an OGG file or a directory.

---

#### `Future<void> playPredefinedHaptics({AndroidPredefinedHapticEffect? androidEffect, IOSPredefinedHapticEffect? iosEffect})`

Plays predefined haptic effects for Android and iOS devices.

- **androidEffect**: The predefined haptic effect to play on Android devices.
- **iosEffect**: The predefined haptic effect to play on iOS devices.

Returns a `Future` that completes when the haptic playback has started.

### Types

#### `PlaybackOptions`

How a file plays. The scales and the offset change the haptics, and `durationScale` stretches the audio of the file's media along with them. All are optional:

- **hapticSupportLevel** (`int?`, Android): The playback method to load for, as a haptic support level from 0 to 4, such as 3 to always play OGGs. The device's level if `null`.
- **seek** (`double`, 0): Where to start playing, in seconds after the start, in the playback's time, where `durationScale` stretched the haptics and the audio. Haptics and audio that started before then play from there on, except transients, which can't start part-way through. 0 or more.
- **amplitudeScale** (`double`, 1): What to multiply the intensity of the haptics with, up to full scale. 0 or more.
- **frequencyOffset** (`double`, 0): What to add to the sharpness of the haptics, from -1 to 1. It stays from 0 to 1.
- **durationScale** (`double`, 1): What to multiply the durations of the haptics with, such as 2 to play them half as fast. More than 0. Transients stay transients. Stretches the media's audio too, by 0.5 to 2.
- **accuratePulses** (`bool`, `false`, Android): Whether pulses play as the device's primitives on haptic support levels 1, 2 and 4, which is crisper, but silences the other haptics around each pulse for about a tenth of a second.
- **audioVolume** (`double`, 1): The volume of the media's audio, from 0 for silence to 1 for the volume the file sets.

`copyWith` replaces some of them, and options of the same values are equal.

#### `LoadOptions`

How a file is loaded: **hapticSupportLevel**, as in `PlaybackOptions`.

#### `HapticPlayback`

A playback of a haptic file: a `Future<void>` that completes when the playback is complete or aborted. **abort()** aborts it, which completes it; it does nothing once the playback completed, or for the deprecated formats.

#### `HapticMetadata`

What a haptic file plays:

- **mediaPaths** (`List<String>`): The media the file links to, each as an http(s) URL, an absolute path in the filesystem or a path in the app's assets (Android) or main bundle (iOS). The media of a Flutter asset are listed where the platform stores them, such as `flutter_assets/haptics/sample.wav` on Android. Empty if it links none.
- **duration** (`Duration?`): How long the file plays: until both its haptics and its media end. `null` if its haptics repeat forever.
- **referencesAudio** (`bool`): Whether any of the media has audio.
- **referencesVideo** (`bool`): Whether any of the media has video.

#### `HapticVideoView`

```dart
HapticVideoView(
  source: videoPath,
  haptics: HapticPaths(androidPath: …, iosPath: …),
  paused: …,
  loop: …,
  playbackOptions: …,
  onLoad: () { … },
  onEnd: () { … },
  onError: (message) { … },
)
```

A widget that shows a video, muted and letterboxed to fit, and plays a haptic file along with it, with the audio of the media the file links. The haptic playback sets the time, and the video follows it natively: the playback starts once the video is loaded, from the start, and the video plays from where the playback is, at the rate `durationScale` plays the media's audio. Pausing stops the haptics, the audio and the video where they are, and they go on from there together. At the end, the video goes back to its start. Without haptics, the video plays by itself, still muted, and pausing, resuming and `onEnd` work the same.

- **source** (`String`): The video: an http(s) URL, a file URL, an absolute path in the filesystem, a path in the app's assets (Android) or main bundle (iOS), like the `mediaPaths` of a file's [metadata](#hapticmetadata), or the name of a Flutter asset. Another video joins the haptics where they are, once it's loaded; along with other haptics, or without haptics, it starts from the beginning.
- **haptics** (`HapticPaths?`): The haptic file that plays along: an AHAP file, or on Android a vibration XML file, by its `androidPath` and `iosPath`. Another file, or one added to a video that plays, starts where the video is, and without one the video plays on from where it is. Without one for the platform the app runs on, the video plays by itself.
- **paused** (`bool`, `false`): Whether the haptics, the audio and the video stop where they are. `false` plays them once the video is loaded.
- **loop** (`bool`, `false`): Whether the haptics and the video play on repeat. Each round lasts until both the haptic file and the video ended, so the longer of the two sets its length, and then both start again from their beginning. Without haptics, the video repeats. A change while it plays goes on from where it is.
- **playbackOptions** (`PlaybackOptions`): How the haptic file plays, other than `seek`, which doesn't apply. A change while it plays restarts it from where it is. Without haptics, they don't apply.
- **onLoad** (`VoidCallback?`): Called once the video is loaded and shows its first frame.
- **onEnd** (`VoidCallback?`): Called once the haptic file, or without one the video, played to its end, which a `loop` never does. It plays again once `paused` turned `true` and then `false`.
- **onError** (`ValueChanged<String>?`): Called with why, if the video fails to load.

It throws an `ArgumentError` for `playbackOptions` outside of their ranges, and on Android for haptics of another format than AHAP or vibration XML. On Android, apps include it with `hapticlabs_player.video=true` in `android/gradle.properties`; without it, its platform view fails to be created, with an error that says so. The video's audio doesn't play: link the video in the haptic file to play its audio along with the haptics. Preload the haptic file to start without delay, and with `loop`, so that each round doesn't load it before it starts. Disposing the widget stops its playback. The video starts when the playback does, and then runs on its own clock. Videos at URLs stream, and may fall behind while they buffer. It's the haptics engine's `HapticVideoView` of [Android](https://github.com/HapticlabsIO/android-haptics-engine) and [iOS](https://github.com/HapticlabsIO/swift-haptics-engine) in a platform view.

### `AndroidHapticlabsPlayer` extension

To use the Android-specific API, import:

```dart
import 'package:hapticlabs_player/hapticlabs_player_android.dart';
```

#### `HapticPlayback playAndroidXML(String path, {PlaybackOptions options})`

Plays a vibration XML file from the specified path, together with the media it links in an `hl_media` comment. Both of Android's root tags play, `vibration-effect` and `hapticPattern`. Repeating effects play until the playback is aborted.

- **path**: The file path to the `.xml` file: absolute (starting with `/`), relative to the app's assets root, or the name of a Flutter asset.
- **options**: How the file plays, see [`PlaybackOptions`](#playbackoptions).

Returns a [`HapticPlayback`](#hapticplayback). Throws an `ArgumentError` for options outside of their ranges.

---

#### `Future<void> preloadAndroidXML(String path, {LoadOptions options})`

Preloads a vibration XML file for low-latency playback, and keeps it in memory until `unloadAndroidXML` or `unloadAllAndroidXML`.

---

#### `Future<void> unloadAndroidXML(String path, {LoadOptions options})`

Unloads a vibration XML file preloaded with `preloadAndroidXML`.

---

#### `Future<void> unloadAllAndroidXML()`

Unloads all vibration XML files preloaded with `preloadAndroidXML`.

---

#### `Future<HapticMetadata?> getAndroidXMLMetadata(String path)`

Gets what a vibration XML file plays. The metadata of a file with repeating effects has no duration.

---

#### `Future<void> playOGG(String path)`

Plays an [OGG](https://docs.hapticlabs.io/mobile/oggfiles/) file from the specified path.

- **path**: The file path to the `.ogg` file. Can be absolute (starting with `/`) or relative to the app's assets root.

Returns a `Future` that completes when the haptic playback has terminated.

---

#### `Future<void> preloadOGG(String path)`

Preloads an OGG file from the specified path to reduce latency for later playback through `playOGG`.

---

#### `Future<void> unloadOGG(String path)`

Unloads a previously preloaded OGG file from the specified path.

---

#### `Future<void> unloadAll()`

Unloads all previously preloaded HAC files, directories and OGG files. AHAP and vibration XML files stay loaded, see `unloadAllHaptics`.

---

#### `Future<AndroidHapticCapabilities> getAndroidConstants()`

Retrieves Android-specific haptic capabilities and constants.

Returns a `Future` that completes with an `AndroidHapticCapabilities` object containing the device's haptic capabilities:

```dart

class AndroidHapticCapabilities {
  final int hapticSupportLevel;
  final bool areOnOffHapticsSupported;
  final bool areAmplitudeControlHapticsSupported;
  final bool areAudioCoupledHapticsSupported;
  final bool areEnvelopeHapticsSupported;
  final bool areVendorHapticsSupported; // A vendor haptics engine, such as Xiaomi's for IEEE 2861.3
  final int? vendorHapticsVersion; // The version of the format it plays
  final double? resonanceFrequency;
  final double? qFactor;
  final double? minFrequency;
  final double? maxFrequency;
  final double? maxAcceleration;
  final Map<int, double>? frequencyResponse;
  final int? envelopeControlPointMinDurationMillis;
  final int? envelopeControlPointMaxDurationMillis;
  final int? envelopeMaxDurationMillis;
  final int? envelopeMaxControlPointCount;
}
```

#### Deprecated

[HAC](https://docs.hapticlabs.io/mobile/hacfiles/) and [HLA](https://docs.hapticlabs.io/mobile/hlafiles/) files are deprecated: export AHAP or vibration XML files from Hapticlabs Studio instead, and play them with `playAHAP` or `playAndroidXML`. These keep working for the time being:

- `Future<void> playHLA(String path)`: Plays an HLA file.
- `Future<void> playHAC(String path)`: Plays a HAC file.
- `Future<void> preload(String path)`: Preloads a HAC file or a directory of HLA and OGG files, for later playback through `playHaptics` or `playHAC`.
- `Future<void> unload(String path)`: Unloads a previously preloaded HAC file or directory.

### `IOSHapticlabsPlayer` extension

To use the iOS-specific API, import:

```dart
import 'package:hapticlabs_player/hapticlabs_player_ios.dart';
```

#### `Future<void> setHapticsMute(bool mute)`

Sets whether the haptics of AHAP files are muted. Playbacks go on meanwhile, and the audio of their media plays on. While Core Haptics plays media audio, the haptics fade out, and back in, over about a second. Predefined haptic effects are not affected.

- **mute**: Whether to mute haptics defined by AHAP files.

---

#### `Future<bool> isHapticsMuted()`

Checks whether haptics defined by AHAP files are currently muted.

---

#### `Future<void> setAudioMute(bool mute)`

Sets whether the audio of the media AHAP files reference is muted. Playbacks go on meanwhile, and their haptics play on.

- **mute**: Whether to mute audio playback defined by AHAP files.

---

#### `Future<bool> isAudioMuted()`

Checks whether audio playback defined by AHAP files is currently muted.

## File Formats

- **Both platforms:** [AHAP](https://docs.hapticlabs.io/mobile/ahapexport/)
- **Android:** vibration XML, [OGG](https://docs.hapticlabs.io/mobile/oggfiles/), and the deprecated [HAC](https://docs.hapticlabs.io/mobile/hacfiles/) and [HLA](https://docs.hapticlabs.io/mobile/hlafiles/)

## Upgrading from 0.2

- `playHaptics` returns a `HapticPlayback` instead of a `Future<void>`; awaiting it works as before.
- `playAHAP` moved from the iOS extension to the cross-platform class, and plays on Android too.
- `playHAC`, `playHLA`, `preload` and `unload` are deprecated.

## Example

See [`example/`](example/) for a complete Flutter app demonstrating usage. Its `sintel.mp4` is 0:25 to 0:31 of the [Sintel trailer](https://durian.blender.org/), © copyright Blender Foundation | durian.blender.org, licensed under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). It's scaled down to 640×360 and faded in and out.

## License

See [LICENSE](LICENSE).
