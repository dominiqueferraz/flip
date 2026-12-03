// swift-tools-version: 5.9
import Foundation
import PackageDescription

// Sources points to the plugin selected by pub. Flutter's build hook embeds
// its engine after SwiftPM links the plugin, so use a text stub at link time.
let engineStub = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .appendingPathComponent("flutter_soloud_plugin.tbd")

let package = Package(
    name: "flutter_soloud",
    platforms: [.iOS(.v13)],
    products: [
        .library(name: "flutter-soloud", type: .dynamic, targets: ["flutter_soloud"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../../Flutter/ephemeral/Packages/.packages/FlutterFramework")
    ],
    targets: [
        .target(
            name: "flutter_soloud",
            dependencies: [.product(name: "FlutterFramework", package: "FlutterFramework")],
            exclude: ["src", "miniaudio_objc_prefix.h"],
            resources: [.process("PrivacyInfo.xcprivacy")],
            cSettings: [.headerSearchPath("src")],
            cxxSettings: [.headerSearchPath("src")],
            linkerSettings: [.linkedFramework("Flutter"), .unsafeFlags([engineStub.path])]
        )
    ],
    cxxLanguageStandard: .cxx17
)
