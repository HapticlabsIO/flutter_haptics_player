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
