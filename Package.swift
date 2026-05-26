// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MenuMate",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "MenuMate", targets: ["MenuMate"])
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift", from: "6.29.0"),
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.2.0"),
        .package(url: "https://github.com/sindresorhus/Defaults", from: "8.2.0")
    ],
    targets: [
        .executableTarget(
            name: "MenuMate",
            dependencies: [
                .product(name: "GRDB", package: "GRDB.swift"),
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
                .product(name: "Defaults", package: "Defaults")
            ],
            path: "MenuMate",
            exclude: [
                "Info.plist",
                "MenuMate.entitlements",
                "Supporting/MenuMate-Bridging-Header.h"
            ],
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .testTarget(
            name: "MenuMateTests",
            dependencies: ["MenuMate"],
            path: "MenuMateTests",
            resources: [
                .copy("Fixtures")
            ]
        )
    ]
)
