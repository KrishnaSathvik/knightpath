# 4. StoreKit, screens, matrix, roadmap, risks

Labels: **Inspected**, **Existing**, **Proposed**, **Unverified**.

Competitor prices and Apple policy quotes in the Plus brief were **not** re-checked in this audit.

## 4.1 Monetization architecture today (**Inspected**)

There is no StoreKit, no `Product`, no receipt, no entitlement, no restore button, no subscription group, and no paid flag on `PlayerProgress`.

Coins are local integers. They are not Apple purchases.

## 4.2 Proposed StoreKit 2 architecture (**Proposed**)

Keep this on device. A backend is **not** required for the Plus features in the brief, if:

- entitlements come from StoreKit 2 `Transaction.currentEntitlements`
- training and reports run locally
- restore uses Apple’s restore / `AppStore.sync()`

A backend becomes useful later for fraud analytics, cross-platform accounts, or server-side receipt checks. It is optional for a first iOS-only Plus.

### Products

| Product | Type | Id from the brief |
|---|---|---|
| Plus monthly | Auto-renewable | `com.knightpath.plus.monthly` |
| Plus annual | Auto-renewable | `com.knightpath.plus.annual` |
| Plus lifetime | Non-consumable | `com.knightpath.plus.lifetime` |

Monthly and annual share one subscription group, `KnightPath Plus`. Lifetime sits outside that group.

Prices in the brief ($2.99 / $19.99 / $39.99) are **Proposed** launch prices. The purchase screen must show StoreKit localized prices, never hardcoded dollars.

### Entitlement manager

One `@Observable` `PlusStore` (name flexible), created in `KnightPathApp`, injected like `PlayerStore`.

Responsibilities:

- load products
- purchase with verified transactions only (`VerificationResult.verified`)
- listen to `Transaction.updates`
- finish transactions
- expose `isPlus` = lifetime owned **or** subscription active
- cache last known entitlement for offline launch, then refresh
- never grant Plus from an unverified payload

Do **not** store Plus only as a bool in `PlayerProgress`. A reinstall would lose a local bool; StoreKit is the source of truth. A cached bool is a launch hint.

### Cases to handle

| Case | Behavior |
|---|---|
| Localized prices | `Product.displayPrice` |
| Verified transactions | Ignore unverified |
| Pending / Ask to Buy | Show pending, do not unlock yet |
| User cancel | Stay on the paywall, no error drama |
| Restore | `AppStore.sync()`, then re-read entitlements |
| Expiration | Lock Plus features and Plus cosmetics. Keep progress, history, coins, earned items |
| Billing retry / grace | If StoreKit still reports entitlement, keep Plus. If Apple says expired, lock |
| Refund / revocation | `Transaction.updates` removes access |
| Offline | Use cached entitlement; refresh when online. Do not delete local training data |
| Subscriber buys lifetime | Unlock lifetime. **Tell them the subscription is still active until they cancel in Apple ID settings.** Lifetime does not cancel it |
| Reinstall / new device | Restore with the same Apple ID. Local history does **not** move unless an iCloud backup restores the app container. Say that clearly |
| Family Sharing | Decide on or off in App Store Connect. Default for many indie apps is off until support exists |

First IAPs must be submitted with an app version. Sandbox and StoreKit Testing in Xcode are required before review.

Subscriptions should wait until weekly reports and ongoing training exist. Lifetime can theoretically ship earlier, but the brief’s own advice is to build the paid value first.

## 4.3 Screen-by-screen integration (**Inspected** screens, **Proposed** placement)

Keep four tabs. No fifth tab.

```mermaid
flowchart TD
    A[KnightPath] --> B[Home]
    A --> C[Path]
    A --> D[Puzzles]
    A --> E[Profile]
    B --> F[Continue Journey]
    B --> G[Daily Puzzles]
    B --> H[My Training]
    B --> I[Sparring / Pass and Play / Bosses]
    D --> J[Practice Themes]
    D --> K[Missed Puzzles]
    D --> L[Mistake Trainer]
    E --> M[Game History]
    E --> N[Insights]
    E --> O[Customize]
    E --> P[KnightPath Plus]
    O --> Q[Coin Shop]
    O --> R[Premium Collection]
    E --> S[Settings]
    S --> T[Manage Purchases]
```

### Home
- **Existing:** next-step card, daily row, three modes.
- **Proposed:** My Training card under the daily row, or as a fourth mode. Locked state: one real insight + Preview Training. Empty: not enough games, offer puzzles instead. Purchased: today’s plan. Expired: same lock as free, progress kept.

### Path
- No Plus gate. Campaign stays free.

### Puzzles
- **Existing:** daily five, missed pile, themes.
- **Proposed:** Mistake Trainer row. Free: locked preview of one personal mistake. Plus: full list. Empty: play a reviewed game first.

### Profile
- **Existing:** identity, journey, games/win rate/sparkline, history row, badges.
- **Proposed:** Insights, Customize, Plus. History stays free.

### Settings
- **Proposed:** Manage Purchases, Restore, subscription terms. Privacy rewrite.

### After a game
- Keep the free report and review. Optional later: “Save this mistake to training” for Plus.

### States every new screen needs
- Empty, locked, preview, purchased, expired, offline, restore success/fail.

## 4.4 Free vs Plus matrix

Existing free play stays free. Daily puzzles stay at five for everyone, matching current design and the brief.

| Feature | Exists today | Free | Plus | Reusable code | New work | Dependencies | Complexity |
|---|---|---|---|---|---|---|---|
| Chess Basics | Yes | All 12 | All 12 | `BasicsCourse` | None | — | — |
| Campaign, rivals, bosses | Yes | All | All | Path, bots, bosses | None | — | — |
| Pass & Play, sparring | Yes | Unlimited | Unlimited | Existing | None | — | — |
| Daily puzzles | Yes | Five | Five | `DailyPuzzles` | None | — | — |
| Practice, drills, missed pile | Yes | Unlimited | Unlimited | Puzzle runs | None | — | — |
| Ads | None | None | None | — | None | — | — |
| Beginner coach, sparring coach, review, retry | Yes | Yes | Yes | Coach, review, retry | None | — | — |
| Permanent history | Yes | Yes | Yes | `GameHistory` | Mistake index later | — | — |
| Player name and 8 avatars | Yes | Yes | Yes | `PlayerIdentity` | Premium avatars later | — | — |
| My Training | No | Preview | Full | Reviews, puzzles, drills | Plan engine + UI | History, mistake index | M |
| Mistake Trainer | No | Preview one | Full + schedule | Retry, explainer | Store + UI + SRS | History | M |
| Weakness detection | No | Teaser | Full | Explainer kinds, puzzle themes | Counters | Dated attempts for weeks | M |
| Insights | Partial profile stats | Basic | Advanced | History, profile | Phase splits, rival table | History | M |
| Weekly report | No | No | Yes | History | Puzzle log + report | Dated activity | M |
| Personalized Pathy | No | Current coach | Extra lines from history | Sparring notes | Safe copy rules | Mistake kinds | M |
| Recommended rival | No | No | Yes | History + unlocks | Picker | History | S |
| Coin shop | Hints and freezes only | Yes | Yes | Reward spend | Shop UI, ownership | Art, prices | M |
| Premium boards / pieces / avatars / frames / effects | No | Preview | Included | Board colors, avatars | Art + equip rules | Plus entitlement | M–L |
| Plus badge | No | No | Yes | Badge wall | Art | Plus | S |
| StoreKit paywall | No | See offer | Manage | None | Full purchase stack | App Store Connect | L |

## 4.5 Implementation roadmap (**Proposed**)

History and identity are already on `main`. Do not start StoreKit first.

### Phase 0 — Stabilize the local 1.0 tree
- Finish remaining 1.0 polish: boss taunt/defeated art, device checklist, privacy URL.
- `main` and GitHub already match at `35aa1af`. This audit does not push.
- Device checklist on a real iPhone.

### Phase 1 — History hardening
- **Modify:** `GameHistory.swift`, `GameRecord.swift`, history views if gaps appear.
- **Create:** migration notes; optional export later.
- Decide the 300 cap vs insights window.
- Tests: already present; add cap and Pass & Play clock if those fields are added.
- Device: finish a game, kill the app, reopen history.

### Phase 2 — Mistake archive
- **Create:** `Persistence/MistakeArchive.swift`, tests.
- **Modify:** `BotGameViewModel` / history add path to record mistakes when a game is kept.
- Store explainer kind at save time so later code changes do not rewrite old labels silently. Keep the raw review too.
- UI can wait; data cannot.

### Phase 3 — Training engine
- **Create:** `Training/TrainingPlan.swift`, `MistakeTrainer` session, spaced repetition.
- **Modify:** Puzzles and Home entry points.
- Tests: plan with 0 games, 1 game, many games; retry uses stored FEN.
- Simulator: complete a plan. Device: same, plus VoiceOver on squares.

### Phase 4 — Insights and weekly report
- **Create:** activity log, `WeeklyReport`, Insights screen.
- **Modify:** puzzle solve paths to append dated attempts.
- Tests: week with no games; week with mixed results; no invented stats.
- Do not ship a paywall before this phase if the product is a subscription.

### Phase 5 — Shop and customization
- **Create:** ownership list, shop, customize.
- **Modify:** `PlayerProgress` optional fields; board theme list; piece set id.
- Boards can ship as colors. Piece sets wait on art.
- Tests: buy with coins is atomic; insufficient coins; old saves.

### Phase 6 — Premium art
- Produce the inventory in `03-history-economy-artwork.md` and `docs/generation.md`.
- Contrast-check every new board and piece set.

### Phase 7 — Plus screens
- Paywall, locked states, preview training, welcome.
- Restore, close, terms, privacy.
- No hardcoded prices.

### Phase 8 — StoreKit
- **Create:** `Plus/PlusStore.swift`, StoreKit configuration file for tests.
- App Store Connect: group, three products, review screenshot, tax/banking.
- Handle lifetime + active subscription copy.

### Phase 9 — Purchase and gameplay testing
- StoreKit Testing: buy, cancel, pending, restore, expire, refund, grace, Ask to Buy.
- Sandbox Apple ID on a device.
- Confirm free play is unchanged.
- Confirm expiry locks cosmetics and training, keeps history.

### Phase 10 — App Store
- Privacy nutrition labels.
- Subscription disclosure.
- Screenshots.
- First IAP submitted with the version.
- Review notes: offline training, no account.

## 4.6 Risks

| Risk | Why it matters |
|---|---|
| Stale GitHub review | The original Plus brief was written from an older GitHub tree. Current `main` already has history and identity |
| Product-doc conflict | Current docs say 1.0 is free, with no purchases |
| Subscription without weekly value | App Review risk |
| Tactic overclaim | Naming pins from games without a classifier |
| 300-game cap | Long-range insights silently forget old games |
| Puzzle weeks | No dated puzzle log |
| Loss farming | 10 coins per loss, no cap |
| Piece-set art cost | 48 paintings plus readability QA |
| Boss moods incomplete | Taunt/defeated still missing |
| Privacy copy | StoreKit contradicts “nothing is sent” |
| History not on a new phone | Restore purchases ≠ restore games |
| Lifetime + subscription double pay | Must be explicit |
| Engine time on old phones | Re-analysis of many games could hitch. Prefer stored reviews |
| Paywall too early | Brief is right: new players should meet Ryan first |

## 4.7 Unresolved product decisions

1. Does 1.0 ship with history and identity only, and Plus later?
2. Is real-money Plus approved, given the PRD and the 26 December “no real money” rule?
3. Keep the 300-game cap, raise it, or keep summaries longer than full reviews?
4. If a player deletes a game, does the Mistake Trainer item stay?
5. Are weekly puzzle sentences required? If yes, dated attempts must be stored.
6. Are premium boards color-only, or textured paintings?
7. Are frames SwiftUI or painted?
8. Coin prices: wait for real balances?
9. Loss rewards: leave, cap, or cut before a shop?
10. Family Sharing on or off?
11. Lifetime at launch, or subscriptions only after weekly reports exist?
12. Free preview: one insight after several games, as the brief says?
13. Should Plus cosmetics lock on expiry, as the brief says, or stay owned like coin items?
14. Competitor prices: re-check before locking $2.99 / $19.99 / $39.99?

## 4.8 Recommendation

Build the paid value before the payment screen.

Order that matches the code:

1. History and identity are already on `main`. Finish 1.0 polish.
2. Store mistakes and dated puzzle attempts.
3. Ship training, insights, and a weekly report as a complete free-to-preview loop.
4. Add shop and cosmetics.
5. Add StoreKit last.

The engine can support personalized training offline. The missing pieces are storage, honest labels, and product decisions, not a cloud model.
