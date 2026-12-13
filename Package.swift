// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "Raedam",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [.library(name: "Raedam", targets: ["Raedam"])],
  targets: [
    .target(name: "Raedam", path: "Raedam/Raedam/Driver"),
    .executableTarget(name: "DriverDemo", dependencies: ["Raedam"], path: "Tools/DriverDemo"),
    .testTarget(name: "DriverTests", dependencies: ["Raedam"]),
    .executableTarget(name: "Screenshots", dependencies: ["Raedam"], path: "Tools/Screenshots"),
  ]
)
