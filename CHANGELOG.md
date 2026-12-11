## 0.1.0

Initial release.

Supports the full APIs of the [HapticlabsPlayer](https://github.com/HapticlabsIO/androidplayer) Android package and the [HapticlabsPlayer](https://github.com/HapticlabsIO/swift-hapticlabs-player) CocoaPod / Swift package.

Implements two cross-platform functions to facilitate custom haptics deployment across devices. Platform-specific APIs are made available through dedicated extensions.

## 0.1.1

Update Android dependency to version 0.6.3.
Prepare for release with updated dependencies and versioning.

## 0.2.0

Update the iOS dependency to HapticlabsPlayer 0.2.2: patterns play on the advanced player, so the parameter curves of Hapticlabs Studio's exports keep applying on newer iPhones.
Update the Android dependency to version 1.0.0. Android apps must now compile with SDK 36 or later and use Kotlin 2.1 or later.
Support Swift Package Manager on iOS, Flutter's default since 3.44: the plugin then gets HapticlabsPlayer as a Swift package. Apps that still use CocoaPods keep HapticlabsPlayer 0.2.2, the last version on CocoaPods trunk. The plugin now needs Flutter 3.41 or later.

## 0.3.0

AHAP files play on Android too, through `playAHAP`, with the AHAP files their description lists and the audio files they reference. Vibration XML files play on Android through `playAndroidXML`. Both platforms play through the haptics engine (HapticlabsIO/android-haptics-engine and swift-haptics-engine), which mixes the files playing together and caches what it renders.
`PlaybackOptions` seek into a file and scale its haptics: `seek`, `amplitudeScale`, `frequencyOffset`, `durationScale`, `audioVolume`, and on Android `hapticSupportLevel` and `accuratePulses`. Playbacks are `HapticPlayback`s, `Future`s that `abort()` stops.
`preloadAHAP`, `unloadAHAP`, `unloadAllAHAP`, `getAHAPMetadata` and their `AndroidXML` counterparts load files and tell what they play; `clearHapticsCache` deletes what the engine rendered. `playHaptics` takes the options and routes `androidPath` by its extension, and `preloadHaptics`, `unloadHaptics`, `unloadAllHaptics` and `getHapticsMetadata` go with it.
HAC and HLA files are deprecated, along with `preload`, `unload` for them: export AHAP or vibration XML files from Hapticlabs Studio instead. They and OGG files keep playing as before.
`HapticVideoView` shows a video and plays its `haptics` along with it in sync, the video following the haptics. `paused` stops both where they are, `loop` plays them on repeat, as long as the longer of the two lasts, and `onEnd` tells when they ended. Without haptics, the video plays by itself. Android apps include it with `hapticlabs_player.video=true` in `android/gradle.properties`, as its Media3 ExoPlayer adds 1 to 5 MB.
`PlaybackOptions` have `copyWith`, and options of the same values are equal.
iOS compiles the sources of HapticlabsPlayer 0.3.0 and HapticsEngine 0.1.0 into the plugin, so apps that use CocoaPods play the same as apps that use Swift Package Manager. On iOS, preloading keeps a file's Core Haptics players and starts their engine, so that its first playback starts within a few milliseconds.
`getAndroidConstants` also tells whether the OS has a vendor haptics engine, `areVendorHapticsSupported`, and the version of the format it plays, `vendorHapticsVersion`.

## 0.3.1

The example's Button haptic has a new sound of our own, `Button.wav`, which `Button.ahap` links and `Button.hac` contains. If you copied the example's haptic files into your app, copy them again and delete `4bab56049a1248eeac8397f6c3f850e9short.wav`.

## 0.4.0

AHAP and vibration XML files play from the Flutter assets, with the media they link, and `HapticVideoView` shows videos from there: declare the files under `assets:` in your `pubspec.yaml` and play them by the names they have there, without adding them to the Android and Xcode projects. A relative path is looked up in the app's Android assets or its iOS main bundle first, so files there keep playing as before. OGG files and the deprecated HAC and HLA formats play from the Android assets only.
The example plays the presets of Hapticlabs Studio from its Flutter assets.
