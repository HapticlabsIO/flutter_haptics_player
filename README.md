# hapticlabs_player

A cross-platform Flutter plugin for advanced haptic feedback playback on **Android** and **iOS** devices.

See [Hapticlabs](https://www.hapticlabs.io/mobile) for our tool for designing haptic effects.

This project is hosted [here](https://github.com/HapticlabsIO/flutter_haptics_player) on GitHub.

## Features

- Play custom haptic signals on Android and iOS
- Play predefined haptic effects

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  hapticlabs_player: 0.2.0
```

Then run:

```sh
flutter pub get
```

## Usage

> **Note**: See also the [`example`](example/) for a complete Flutter app demonstrating usage.

Import the package:

```dart
import 'package:hapticlabs_player/hapticlabs_player.dart';
```

### Basic Example

```dart
final player = HapticlabsPlayer();

// Play haptic file (Android: .hac, iOS: .ahap)
await player.playHaptics(
    androidPath: 'sample.hac',
    iosPath: 'sample.ahap',
);

// Play predefined effect
await player.playPredefinedHaptics(
    androidEffect: AndroidPredefinedHapticEffect.click,
    iosEffect: IOSPredefinedHapticEffect.success,
);
```

### Android Extensions

```dart
import 'package:hapticlabs_player/hapticlabs_player_android.dart';

final player = HapticlabsPlayer();

// Play HLA file
await player.playHLA('sample.hla');

// Preload and unload files
await player.preload('sample.hac');
await player.unload('sample.hac');

// Query device haptic capabilities
final capabilities = await player.getAndroidConstants();
```

### iOS Extensions

```dart
import 'package:hapticlabs_player/hapticlabs_player_ios.dart';

final player = HapticlabsPlayer();

// Play AHAP file
await player.playAHAP('Bundle/sample.ahap');

// Mute/unmute haptics or audio
await player.setHapticsMute(true);
await player.setAudioMute(true);

final isMuted = await player.isHapticsMuted();
```

## API Reference

### `HapticlabsPlayer` class (cross-platform)

A cross-platform haptic feedback player for Android and iOS devices.

#### `Future<void> playHaptics({String? androidPath, String? iosPath})`

Plays haptic feedback using the provided file paths for Android and iOS.

- **androidPath**: Path to a `.hac` file for Android. Can be absolute (starting with `/`) or relative to the app's assets root.
- **iosPath**: Path to an `.ahap` file for iOS. Can be absolute (starting with `/`) or relative to the app's main bundle root.

_Deprecated_: For Android, you may also provide a directory with the following structure:

```
directoryPath
├── lvl1
│   └── main.hla
│   └── optionalAudio.wav
├── lvl2
│   └── main.hla
│   └── optionalAudio.wav
└── lvl3
    └── main.ogg
```

It is recommended to use `.hac` files instead of directories for Android.

Returns a `Future` that completes when the haptic playback has terminated.

---

#### `Future<void> playPredefinedHaptics({AndroidPredefinedHapticEffect? androidEffect, IOSPredefinedHapticEffect? iosEffect})`

Plays predefined haptic effects for Android and iOS devices.

- **androidEffect**: The predefined haptic effect to play on Android devices.
- **iosEffect**: The predefined haptic effect to play on iOS devices.

Returns a `Future` that completes when the haptic playback has started.

---

For additional platform-specific methods, see the Android and iOS extension documentation above.

### `AndroidHapticlabsPlayer` extension

> **Note:** While there are many functions available for playing haptics on Android devices, the cross-platform `playHaptics` method is sufficient and recommended for most use cases. Use `preload` to address latency issues.

To use the Android-specific API, import:

```dart
import 'package:hapticlabs_player/hapticlabs_player_ios.dart';
```

#### `Future<void> playHLA(String path)`

Plays an [HLA](https://docs.hapticlabs.io/mobile/hlafiles/) file from the specified path.

- **path**: The file path to the `.hla` file. Can be absolute (starting with `/`) or relative to the app's assets root.

Returns a `Future` that completes when the haptic playback has terminated.

---

#### `Future<void> playOGG(String path)`

Plays an [OGG](https://docs.hapticlabs.io/mobile/oggfiles/) file from the specified path.

- **path**: The file path to the `.ogg` file. Can be absolute (starting with `/`) or relative to the app's assets root.

Returns a `Future` that completes when the haptic playback has terminated.

---

#### `Future<void> playHAC(String path)`

Plays a [HAC](https://docs.hapticlabs.io/mobile/hacfiles/) file from the specified path.

- **path**: The file path to the `.hac` file. Can be absolute (starting with `/`) or relative to the app's assets root.

Returns a `Future` that completes when the haptic playback has terminated.

---

#### `Future<void> preload(String path)`

Preloads a [HAC](https://docs.hapticlabs.io/mobile/hacfiles/) file from the specified path to reduce latency for later playback through `playHaptics` or `playHAC`.

- **path**: The file path to the `.hac` file. Can be absolute (starting with `/`) or relative to the app's assets root.

Returns a `Future` that completes when the HAC file has started preloading.

---

#### `Future<void> preloadOGG(String path)`

Preloads an [OGG](https://docs.hapticlabs.io/mobile/oggfiles/) file from the specified path to reduce latency for later playback through `playOGG`.

- **path**: The file path to the `.ogg` file. Can be absolute (starting with `/`) or relative to the app's assets root.

Returns a `Future` that completes when the OGG file has started preloading.

---

#### `Future<void> unload(String path)`

Unloads a previously preloaded [HAC](https://docs.hapticlabs.io/mobile/hacfiles/) file from the specified path.

- **path**: The file path to the `.hac` file. Can be absolute (starting with `/`) or relative to the app's assets root.

Returns a `Future` that completes when the HAC file has been unloaded.

---

#### `Future<void> unloadOGG(String path)`

Unloads a previously preloaded [OGG](https://docs.hapticlabs.io/mobile/oggfiles/) file from the specified path.

- **path**: The file path to the `.ogg` file. Can be absolute (starting with `/`) or relative to the app's assets root.

Returns a `Future` that completes when the OGG file has been unloaded.

---

#### `Future<void> unloadAll()`

Unloads all previously preloaded [HAC](https://docs.hapticlabs.io/mobile/hacfiles/) and [OGG](https://docs.hapticlabs.io/mobile/oggfiles/) files.

Returns a `Future` that completes when all preloaded files have been unloaded.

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

### `IOSHapticlabsPlayer` extension

To use the iOS-specific API, import:

```dart
import 'package:hapticlabs_player/hapticlabs_player_ios.dart';
```

#### `Future<void> playAHAP(String path)`

Plays an [AHAP](https://docs.hapticlabs.io/mobile/ahapexport/) file from the specified path.

- **path**: The file path to the `.ahap` file. Can be absolute (starting with `/`) or relative to the app's main bundle root.

Returns a `Future` that completes when the haptic playback has terminated.

---

#### `Future<void> setHapticsMute(bool mute)`

Sets whether haptics defined by AHAP files should be muted.

- **mute**: Whether to mute haptics defined by AHAP files.

Returns a `Future` that completes when the mute setting has been applied.

---

#### `Future<bool> isHapticsMuted()`

Checks whether haptics defined by AHAP files are currently muted.

Returns a `Future` that completes with `true` if haptics are muted, and `false` otherwise.

---

#### `Future<void> setAudioMute(bool mute)`

Sets whether audio playback defined by AHAP files should be muted.

- **mute**: Whether to mute audio playback defined by AHAP files.

Returns a `Future` that completes when the mute setting has been applied.

---

#### `Future<bool> isAudioMuted()`

Checks whether audio playback defined by AHAP files is currently muted.

Returns a `Future` that completes with `true` if audio is muted, and `false` otherwise.

## File Formats

- **Android:** [HAC](https://docs.hapticlabs.io/mobile/hacfiles/), [HLA](https://docs.hapticlabs.io/mobile/hlafiles/), [OGG](https://docs.hapticlabs.io/mobile/oggfiles/)
- **iOS:** [AHAP](https://docs.hapticlabs.io/mobile/ahapexport/)

## Example

See [`example/`](example/) for a complete Flutter app demonstrating usage.

## License

See [LICENSE](LICENSE).
