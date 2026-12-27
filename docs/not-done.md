# What's not done

These are gaps in the current 1.0 code, not future product ideas. Future ideas are in [Next phases](next.md). Release chores are in [Pending for release](pending-release.md).

## Art

- The Clock and The Hoarder have only a neutral picture. Taunt and defeated fall back to that same neutral picture (`BotDefinition.picture`).
- Unused pictures still in the catalog: `icon-chest`, `hero-sword`, `hero-staff`, `ghost-king`, `ghost-darkqueen`.

## Play and learning

- Only two bosses. The Phoenix and The Fog are named in older notes and are not in `BossRoster`.
- No lesson whose only job is "take the free piece."
- Stars for a won match are Win, No hints, No blunders. They do not use an accuracy line.
- Pass & Play games are kept in history with no review, because the engine does not judge them.
- Games finished before history existed cannot be rebuilt.

## Economy

- Coins buy only extra hints and streak freezes. There is no shop.
- No frames, titles, piece sets, or extra avatars.

## Product edges

- No reminders.
- No iCloud sync, no account, no online play.
- iPad is not laid out as its own design. The phone layout is used.
- No StoreKit.
