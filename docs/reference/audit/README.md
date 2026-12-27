# KnightPath Plus — monetization readiness audit

**Date:** 27 December 2026  
**Scope:** audit only. No app code was changed, committed, pushed, or uploaded.  
**Source of truth for this audit:** the current app on `main`, commit `35aa1af`. Local `main` and GitHub `origin/main` match. History and identity are in that commit. This copy was restored on 27 December 2026 after the docs were reorganized; git facts below were updated to the current tree.

This folder is the written report. A visual summary sits beside the chat as a canvas.

## How to read the labels

| Label | Meaning |
|---|---|
| **Inspected** | Read from local source, git, assets, or a test run on this machine |
| **Existing** | The app already does this today |
| **Proposed** | From the KnightPath Plus brief. Not built |
| **Unverified** | Not re-checked here (competitor prices, App Store listings, physical-device feel) |

## Documents

| File | What it covers |
|---|---|
| [01-current-state.md](01-current-state.md) | Branch, git, architecture, features, tests, iOS version, source map |
| [02-engine-and-learning.md](02-engine-and-learning.md) | Engine capabilities and personalized-learning feasibility |
| [03-history-economy-artwork.md](03-history-economy-artwork.md) | Persistence, storage estimates, coins, artwork inventory |
| [04-storekit-screens-roadmap.md](04-storekit-screens-roadmap.md) | StoreKit plan, screens, free/Plus matrix, phases, risks, open decisions |

## Headline

KnightPath already has an on-device engine, move reviews, retry, coaching, puzzles, coins, permanent game history, and a player name and avatar. There is **no StoreKit, shop, Plus entitlement, mistake archive, or weekly report**.

The GitHub inspection in the Plus brief is out of date. The current `main` already keeps finished games, and `GameReviewView` already reads a review list rather than a live match.

Personalized training can be built from the existing engine and board facts, with no paid AI API. Tactic names such as pin, skewer, and discovered attack are **not** reliable labels for game mistakes today. Puzzle themes can support that language; game-review explanations cannot, until a verified classifier exists.

Do not turn on subscriptions until recurring training and weekly reports actually exist. Apple requires ongoing value for auto-renewing plans.

## What this audit did not do

- It did not re-check Chess.com, Dr. Wolf, Chess Universe, Chessy, or Lichess prices or feature lists.
- It did not run the app on a simulator or a physical iPhone.
- It did not run `KnightEngine` package tests as a separate `swift test` in `Packages/KnightEngine`. App logic tests did run: **232 passed, 0 failed**. A full 300-game history opened in 8 ms on this Mac when the tests were re-run on 27 December 2026.
- It did not implement Plus, StoreKit, or any of the proposed screens.
