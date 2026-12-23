# 0224: An achievement opens to its icon and full text

Date: 2026-12-23

## Context

The game page's achievements list (its text in the game's language
since 0223) truncates every name and description to one line and
shows a trophy or lock symbol instead of the achievement's own
icon: a long description could not be read at all, and no row
could be told from another at a glance. The schema Steam sends
carries each achievement's `icon` and `icon_gray` in its display
node; Playport's parse dropped them.

## Decision

- `StatsSchema.Achievement` keeps `icon`/`iconGray` as Steam
  spells them (optional, so a schema kept before this still
  decodes). `iconURL(appID:unlocked:)` is the one place a value
  becomes a URL: a bare hash or `.jpg`/`.png` file name lands on
  Steam's public image CDN under the app
  (`shared.akamai.steamstatic.com/community_assets/images/apps/<appid>/`;
  the legacy `cdn.akamai…/steamcommunity/public/…` path 404s, as
  Gao's phone log showed 2026-12-23 — schema icons themselves
  were fine, 35/35 bare hash file names),
  a full http(s) URL stands only on a `steamstatic.com` host, and
  path separators, traversal and other schemes refuse. Unlocked
  shows the colour icon, locked the grey one, each falling back
  to the other.
- The emulator's `achievements.json` gains `icon`/`icon_gray` as
  full CDN URLs when the schema carries them; an icon-less
  schema's file is unchanged.
- Each list row shows the icon as a thumbnail (the trophy/lock
  symbol while it loads, on failure, or when there is none) and
  opens a detail panel over the list: the icon large, the whole
  name and description in the game's language (0223), and the
  unlock state with its date. The detail is its own panel in the
  stack (`GamePanel.achievement`), so B — and the back row at
  its top — return to the list with the ring back on the row it
  came from; the list's rows leave the ring while it is up.
- A hidden achievement still locked shows neither icon nor text,
  in the row or the detail: "Hidden achievement" and the lock.
- Icons load through `AchievementIcons` (URLSession, memory and
  disk cache under `art/achievements/<appid>/`, each akamai CDN
  host retried once on its cloudflare twin), not `AsyncImage`, which on
  the phone showed placeholders and said nothing. The stats sync
  log line carries `icons <usable>/<total>`, raw samples of the
  first three icon values (truncated, with full lengths) and the
  first display node's keys, so a log proves what the schema
  sent; the loader logs its first failure per app with the HTTP
  status or error. `iconURL` also accepts Steam's other image
  hosts, the CDN's own leading path, and embedded base64 image
  data (data URI or bare blob, magic-checked and size-capped),
  should the schema ever spell icons that way.

## Checks

- [x] Host tests: icon parse, URL normalisation and refusal,
      locked-grey preference, emulator schema icons
      (SteamClientKit tests, 2026-12-23).
- [ ] Phone: open a game's achievements, tap one with long
      text; the detail shows its icon and the full name and
      description, a locked one its grey icon, a hidden one
      stays hidden, and back returns to the list.
