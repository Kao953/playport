# 0223: Artwork and achievement text follow the game language

Date: 2026-12-23

## Context

Decision 0220's default game language reached the game, but not
Playport's own surfaces. Covers were always the English asset:
`SteamAppInfo.parse` kept only the `english` child of each PICS
art node and discarded the other languages. And the achievement
toast (0222) showed the raw achievement name (`TROPHY_01`): the
kept schema's `displayName`/`description` are by-language
dictionaries, but the launch read `displayName` as a plain string,
so it never matched and fell back to the name, with no
description at all.

## Decision

- `SteamAppInfo.Art` keeps every language PICS lists for the
  capsule, capsule 2x, hero and header (`*ByLanguage`, by Steam
  language code) beside the English fields. They are optional so
  an older cache still decodes; a fresh parse always sets them
  (empty when PICS lists no such asset), and a games cache
  without them counts as stale (`SteamService.cachedGames`), so
  covers are fetched again instead of staying English.
- `ArtworkCache` takes a language: that language's path when PICS
  lists one, else the English path, else the legacy name; an
  unsafe path at either step is skipped. The Library, Home and
  the game page fetch covers in Settings' default game language
  (0220; English when unset), and changing it drops the loaded
  images so they refetch. A game's own language does not move
  its cover.
- The toast resolves the kept schema's `displayName` and
  `description` dictionaries in the play's language (the game's
  own, else the default, else English), falling back to English,
  then any language carried, then the raw name for the display
  and nothing for the description
  (`StatsSchema.Achievement.resolve`). The toast shows the
  description under the name, and its "Achievement unlocked"
  title is in the play's language. The game page's achievements
  list reads in the same resolved language instead of English.
- `GetNumAchievements`/`GetAchievementName` are unchanged: the
  names carried in HELLO are still the raw names.

Amends 0220 (the default language now also picks covers) and
0222 (the toast's text).

## Checks

- [x] Host tests: localized art parse/selection and achievement
      text resolution (SteamClientKit tests, 2026-12-23).
- [x] Phone: default language Traditional Chinese, refresh the
      Library; covers with a Traditional Chinese asset show it,
      others stay English (Gao confirmed 2026-12-23).
- [ ] Phone: unlock an achievement; the toast shows its
      Traditional Chinese name and description, not `TROPHY_…`.
