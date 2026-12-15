// swift-tools-version: 6.2
import PackageDescription

let approachableConcurrency: [SwiftSetting] = [
  .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
  .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
  name: "Dimmer",
  platforms: [.macOS(.v13)],
  targets: [
    .target(name: "ShadeCore", swiftSettings: approachableConcurrency),
    .executableTarget(
      name: "Dimmer",
      dependencies: ["ShadeCore"],
      swiftSettings: approachableConcurrency + [.defaultIsolation(MainActor.self)]),
    .testTarget(name: "ShadeCoreTests", dependencies: ["ShadeCore"], swiftSettings: approachableConcurrency),
  ]
)
