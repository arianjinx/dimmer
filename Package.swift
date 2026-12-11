// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "Dimmer",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "ShadeCore"),
    .executableTarget(
      name: "Dimmer",
      dependencies: ["ShadeCore"],
      swiftSettings: [.defaultIsolation(MainActor.self)]),
    .testTarget(name: "ShadeCoreTests", dependencies: ["ShadeCore"]),
  ]
)
