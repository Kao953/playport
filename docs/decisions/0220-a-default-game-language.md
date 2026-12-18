# 0220: A default game language under each game's own

Date: 2026-12-18

## Context

Decision 0186 gave each game a Game language row, defaulting to
English. A player whose games are mostly in one other language had to
set it on every game's page.

## Decision

- Settings > Graphics gains **Default game language**: the Steam
  language told to every game with no Game language of its own,
  saved in the global launch settings (`LaunchSettings.gameLanguage`
  on the global set). English stays the fallback when it is unset.
- Resolution order at launch: the game's own, else the global
  default, else English (`LaunchSettings.resolve`).
- A game's page names the global default its Default row falls back
  to.
- As in 0186, installed depots are unchanged; a game whose language
  lives in a language depot does not get it from this setting.

## Checks

- [x] Host tests: resolution order (GameLanguageTests, 4 tests pass).
- [x] Phone: set the default to Traditional Chinese, launch a game
      with no language of its own; it reports tchinese.
