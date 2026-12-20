# 0222: The Steam client mode records achievements for the next sync

Date: 2026-12-20

## Context

Decision 0197 left achievements earned in the Default mode
(Playport's Steam client, decision 0115) unsent: the shim served
only `RequestCurrentStats`, so `SetAchievement` answered 0 and
nothing was recorded anywhere. PUKEY GODDESS SHOT TRICK
(app 4150720) made it visible on 2026-12-20: achievements the
player had earned in play, the first-toast one among them, were
not on Steam and could not be recovered. The emulator mode has
recorded and synced achievements all along: gbe_fork writes
`%APPDATA%\GSE Saves\<appid>\achievements.json`, and the host's
stats sync uploads what Steam lacks at the next app start or
game-page open.

## Decision

- The shim serves `SetAchievement`, `GetAchievement`,
  `ClearAchievement` and `StoreStats` on ISteamUserStats.
- It also serves `GetNumAchievements` and `GetAchievementName`
  from the kept schema's names, carried in HELLO (protocol 3):
  PUKEY asks the count first and, at 0, never touches
  achievements at all (phone log 2026-12-20).
- An unlock is kept for the play and, at `StoreStats`, merged
  into the emulator's `achievements.json` in its format
  (`{"name": {"earned": true, "earned_time": <unix>}}`), keeping
  every entry already there. The existing sync then uploads it;
  no host or protocol change.
- `GetAchievement` answers from this play's unlocks and that
  file. What Steam already has beyond the file is still not
  served, and stats (`SetStat` and friends) stay unserved, as
  in 0197.
- `ClearAchievement` drops only this play's not-yet-stored
  record; a recorded or synced unlock is not taken back, as
  the sync only accumulates.
- `StoreStats` posts `UserStatsStored_t` (1102) once the file
  is written, as Steam's client does.
- A recorded unlock toasts over the game with its display name
  (the overlay stays off); emulator-mode unlocks do not toast.
- Achievement names outside plain identifier characters are
  refused rather than written into JSON unescaped.

## Consequences

- Achievements earned in the Default mode reach Steam at the
  next sync, the same delay the emulator mode has.
- A game that reads back an achievement Steam has but the file
  does not still sees it locked; serving the kept snapshot is
  future work if a game needs it.

## Checks

- [x] Host: shim compiles for x86-64 and i386 (steamclient stage)
- [x] Phone: PUKEY unlocks an achievement in the Default mode,
      and it is on Steam after the next app start (2026-12-20:
      TROPHY_24 and TROPHY_01 recorded, stored, synced 19 to 21 of 35)
- [ ] Phone: a game waiting on stats still loads (0197's case)
