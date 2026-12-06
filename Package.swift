// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "PolliDesign",
  // SwiftPM sets one minimum per package. FlightRecorder runs on macOS 14 so
  // an app can adopt it before moving to 26; every PolliDesign declaration
  // carries `@available(macOS 26, *)`, so PolliDesign itself needs macOS 26.
  platforms: [.macOS(.v14), .iOS(.v26)],
  products: [
    .library(name: "PolliDesign", targets: ["PolliDesign"]),
    .library(name: "FlightRecorder", targets: ["FlightRecorder"]),
  ],
  targets: [
    .target(name: "PolliDesign"),
    .target(name: "FlightRecorder"),
    .testTarget(name: "PolliDesignTests", dependencies: ["PolliDesign"]),
    .testTarget(
      name: "FlightRecorderTests", dependencies: ["FlightRecorder"],
      resources: [.copy("Fixtures")]),
  ]
)
