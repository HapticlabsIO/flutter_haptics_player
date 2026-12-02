// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "hapticlabs_player",
    platforms: [.iOS("15.6")],
    products: [
        .library(name: "hapticlabs-player", targets: ["hapticlabs_player"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(url: "https://github.com/HapticlabsIO/swift-hapticlabs-player.git", from: "0.2.2"),
    ],
    targets: [
        .target(
            name: "hapticlabs_player",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "HapticlabsPlayer", package: "swift-hapticlabs-player"),
            ],
            resources: [.process("PrivacyInfo.xcprivacy")]
        )
    ]
)
