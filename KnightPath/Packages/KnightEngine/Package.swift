// swift-tools-version: 5.9
import PackageDescription

/// KnightPath's own chess engine. Written for this app: no Stockfish, no GPL code, no downloads.
let package = Package(
    name: "KnightEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "KnightEngine", targets: ["KnightEngine"])],
    targets: [
        .target(name: "KnightEngine"),
        .testTarget(name: "KnightEngineTests", dependencies: ["KnightEngine"])
    ]
)
