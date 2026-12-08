// swift-tools-version: 5.9

import PackageDescription

// HapticlabsPlayer and HapticsEngine are copied into Sources/hapticlabs_player/ by
// tool/vendor-hapticlabs-player.sh rather than depended on, so that the plugin builds the same
// with CocoaPods, whose trunk is read-only, and with Swift Package Manager
let package = Package(
    name: "hapticlabs_player",
    platforms: [.iOS("15.6")],
    products: [
        .library(name: "hapticlabs-player", targets: ["hapticlabs_player"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ],
    targets: [
        .target(
            name: "hapticlabs_player",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ],
            resources: [.process("PrivacyInfo.xcprivacy")]
        )
    ]
)
