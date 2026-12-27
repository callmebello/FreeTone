// swift-tools-version:6.0
import PackageDescription

let privateFrameworks: [LinkerSetting] = [
  .unsafeFlags(["-F/System/Library/PrivateFrameworks"]),
  .linkedFramework("CoreDisplay"),
  .linkedFramework("DisplayServices"),
  .linkedFramework("IOKit"),
]

let package = Package(
  name: "FreeTone",
  platforms: [.macOS("26.0")],
  targets: [
    .target(name: "CDisplayPrivate"),
    .target(name: "DisplayKit", dependencies: ["CDisplayPrivate"], linkerSettings: privateFrameworks),
    .executableTarget(name: "FreeTone", dependencies: ["DisplayKit"], linkerSettings: privateFrameworks),
    .executableTarget(name: "freetone-probe", dependencies: ["DisplayKit"]),
    .testTarget(name: "DisplayKitTests", dependencies: ["DisplayKit"]),
  ],
  swiftLanguageModes: [.v5]
)
