# 0212: A game's x86 emulator options are a dev build's again

**Status:** accepted, 2026-11-26, by the person running this fork. Supersedes
[0185](0185-x86-emulator-options-in-release.md).

## Context

Decision 0185 showed a game's x86 emulator options in the release app as well: the four memory
ordering switches, block size, x87 precision and the disk cache. They were added to try GUILTY GEAR
Xrd REV 2 (520440) another way, and no combination ran it. No fix since has needed them, and no
compatibility default sets them.

## Decision

- **The release app no longer shows the x86 emulator section.** The dev build keeps the rows, with
  the same ids, before its Developer section.
- **The release launch clears any stored choice for them again,** as before 0185. Every game runs
  its built-in FEX profile and the defaults.

## Consequences

A choice stored on the phone for one of these options no longer applies in the release app. A
game that needs a different setting gets it from its FEX profile in the code. Trying settings to
debug a game needs the dev build.
