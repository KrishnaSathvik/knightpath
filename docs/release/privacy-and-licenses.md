# Privacy and license audit

Checked for version 1.0 by reading the source of the app, the engine and ChessKit, and by inspecting the Release build. Network traffic wasn't recorded on a real phone.

## Privacy

| Question | Answer | How it was checked |
|---|---|---|
| Does it use the network? | No | No networking code in the app, the engine or ChessKit. The Release binary imports no URL session |
| Analytics, ads, tracking? | None | No such library is linked. The binary links only Apple frameworks: SwiftUI, UIKit, SwiftData, Foundation, CoreGraphics, AVFAudio, Accessibility |
| Purchases? | None | No StoreKit |
| Permissions? | None asked | No usage descriptions in `Info.plist`, and no code that would need one |
| Account? | None | |
| Libraries from others | ChessKit 0.17.0 only | `Package.resolved` |

### What is stored, all on the phone

| What | Where | Leaves with |
|---|---|---|
| Name (optional), picture, progress, settings, two-player names | SwiftData, `KnightPath.store` | Deleting the app |
| Last 300 finished games: moves, result, date, Pathy's notes | SwiftData, `KnightPathHistory.store` | Deleting a game, all games, or the app |
| Up to four unfinished games | UserDefaults | Finishing or abandoning the game, or deleting the app |

Apple's device backup includes these files if the owner of the phone uses it. The developer never receives them.

### Privacy manifest

`PrivacyInfo.xcprivacy` is in the Release build. It declares no tracking, no collected data, and one required-reason API: UserDefaults, reason CA92.1 (the app reads only what it wrote itself). No other required-reason API was found: no file timestamps, boot time, disk space or keyboard list. ChessKit uses none and has no manifest of its own.

### App Store privacy answer

**Data Not Collected.** Apple counts data as collected when it leaves the phone in a way the developer can read. Nothing does.

### Encryption

None. `ITSAppUsesNonExemptEncryption` is `NO`.

## Licenses and origins

| Part | Origin | License | State |
|---|---|---|---|
| Chess rules | ChessKit 0.17.0 | MIT | License text is in the app: Settings, About |
| Engine | Written for this app, `Packages/KnightEngine` | The owner's | States it uses no Stockfish or GPL code. No trace of either was found in the source |
| 735 puzzles | Lichess puzzle database | CC0 | Credited in About, though CC0 doesn't ask for it |
| Sounds | VCSL recordings, and sounds made in code | CC0, and the owner's | Listed in [`SOUNDS.md`](../../KnightPath/SOUNDS.md) |
| Font | SF Rounded, the system font | Apple | Used through the system, not bundled |
| Characters, icon, scenery | Made with AI image tools, per the project's own documents | **Owner to confirm** | See below |

## Needs the owner's word

1. **Artwork.** The repository doesn't record which tool and plan made each final picture. Confirm that the plan allowed commercial use when they were made, and keep a note of it. If a real artist's work or a known character was used as a reference, say so before release.
2. **The name KnightPath.** No trademark search has been made.
3. **Traders in the EU.** App Store Connect asks whether you are a trader under the Digital Services Act. A free app without income often isn't, but that is the owner's decision.
