// swift-tools-version: 5.9
import PackageDescription

/// KnightPath's own chess engine. Written for this app: no Stockfish, no GPL code, no downloads.
let package = Package(
    name: "KnightEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "KnightEngine", targets: ["KnightEngine"])],
    targets: [
        // Optimized in debug builds too: unoptimized, the bots would think many times slower.
        .target(name: "KnightEngine", swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]),
        .testTarget(name: "KnightEngineTests", dependencies: ["KnightEngine"])
    ]
)
