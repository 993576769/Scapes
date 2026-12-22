// swift-tools-version: 5.10
import PackageDescription
import Foundation

let package = Package(
    name: "Scapes",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Scapes",
            dependencies: ["Sparkle"],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        ProcessInfo.processInfo.environment["SCAPES_LOCAL_SPARKLE"] == "1"
        ? .binaryTarget(name: "Sparkle", path: ".build/vendor/Sparkle.xcframework")
        : .binaryTarget(
            name: "Sparkle",
            url: "https://github.com/sparkle-project/Sparkle/releases/download/2.11.0/Sparkle-for-Swift-Package-Manager.zip",
            checksum: "f5328479d1cc4474e22ee872b4bba05f1db736490aedf9edfa50cf07f98a6c15"
        )
    ]
)
