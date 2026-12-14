# 0214 — PUKEY GODDESS SHOT TRICK uses a 24 GiB arena

**Status** Implemented 2026-12-14. Host checks only.

## Context

Steam app 4150720, build 27263398, reached the shipping executable but never
presented a frame. In report 20261214-105328, thread 00fc failed a 49,152 MiB
reserve with c0000017 and then waited until Quit game. The largest hole below
FEX was 32 GiB at boot, with 23.25 GiB left after the default hold.

[Madeira issue 667](https://github.com/willfaust/Madeira/issues/667) reports
that the allocator uses 48 pools and accesses high pool indices even at startup.
A short reservation with the original 1 GiB stride would put pool 44 outside
the backed region. Address-to-pool lookup on free needs the same stride as
allocation.

## Decision

The compatibility entry sets `jumbo-mb=24576` for the exact-size hold of
[0129](0129-the-holds-serve-only-their-own-request.md) and opts into
`pukey-binned3=1`. Madeira-unix 0301 checks the x64 executable's PE metadata
and fingerprints the 24 KiB allocator region before relocation. On a match
it halves the stride to 512 MiB at all twelve sites in the private image.
The existing multiplication by 48 then reserves 24 GiB. Both the cached
and direct loading paths pass here before translation. The installed file
and cache stay unchanged.

A different build that fails the checks keeps its original code and can
still stall. A pool that exhausts its smaller range may fail later in play.

## Checks

A host run against the supplied executable found exactly twelve changed
bytes and rejected a truncated input, a one-byte change and a second pass.
The hold and short-reservation helpers confirmed that a 24 GiB hold fits
below FEX and that the old stride overruns a 24 GiB short grant.
The device log distinguishes the shipping image's `[pukey]` match from
an unchanged launcher. The grant is visible in the jumbo reservation log.
