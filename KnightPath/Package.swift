// swift-tools-version: 5.9
import PackageDescription

/// Runs KnightPath's tests without the simulator: `swift test` in this folder.
/// The app itself is built from KnightPath.xcodeproj. Both use the same source files.
let package = Package(
    name: "KnightPathLogic",
    platforms: [.iOS(.v17), .macOS(.v14)],
    dependencies: [
        .package(path: "Packages/KnightEngine"),
        .package(url: "https://github.com/chesskit-app/chesskit-swift", .upToNextMinor(from: "0.17.0"))
    ],
    targets: [
        .target(
            name: "KnightPathLogic",
            dependencies: ["KnightEngine", .product(name: "ChessKit", package: "chesskit-swift")],
            path: "KnightPath",
            exclude: ["App/LaunchScreen.storyboard", "Assets.xcassets", "Resources", "PrivacyInfo.xcprivacy"],
            sources: [
                "App/Services/HapticsService.swift",
                "App/Services/SoundCue.swift",
                "App/Services/SoundService.swift",
                "App/Services/SavedGame.swift",
                "Bots",
                "ChessCore",
                "Economy",
                "Engine",
                "Features/Basics/BasicsCourse.swift",
                "Features/Basics/BasicsProgress.swift",
                "Features/Basics/BasicsSession.swift",
                "Features/Basics/RulesLibrary.swift",
                "Features/Game/BotGameViewModel.swift",
                "Features/Game/GameClock.swift",
                "Features/Home/HomeStep.swift",
                "Features/PassAndPlay/PassAndPlayMatch.swift",
                "Features/Path/DrillCatalog.swift",
                "Features/Path/DrillSession.swift",
                "Features/Path/PathNode.swift",
                "Features/Puzzles/DailyPuzzles.swift",
                "Features/PostGame/RetrySession.swift",
                "Features/Puzzles/PuzzleLesson.swift",
                "Features/Puzzles/PuzzleModels.swift",
                "Features/Puzzles/PuzzleSession.swift",
                "Persistence/BoardTheme.swift",
                "Persistence/GameHistory.swift",
                "Persistence/GameRecord.swift",
                "Persistence/PlayerIdentity.swift",
                "Persistence/PlayerProfile.swift",
                "Persistence/PlayerProgress.swift",
                "Persistence/PlayerStore.swift"
            ]
        ),
        .testTarget(name: "KnightPathLogicTests", dependencies: ["KnightPathLogic"], path: "KnightPathTests")
    ]
)
