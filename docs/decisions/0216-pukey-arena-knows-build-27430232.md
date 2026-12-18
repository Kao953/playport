# 0216 — PUKEY's arena match knows build 27430232 too

**Status** Implemented 2026-12-18. Amends [0214](0214-pukey-uses-a-24-gib-arena.md).

## Context

The game's 2026-12-17 update moved Steam build 27263398 to 27430232.
Report 20261218-083933 shows the shipping image unmatched and its
49,152 MiB reserve failing with c0000017 again: 0 FPS, the failure
0214 fixed, because every fingerprint field changed with the rebuild
(image size, timestamp, entry point, `.text` raw size, region hash).

Comparing the two shipping executables, the allocator is unchanged:
same RVA, the same twelve stride sites holding 0x7f at the same
offsets with near-identical context, and 229 of the region's
24,576 bytes differing in 1–2 byte runs at address-shift deltas.
The keyed-mutex fix of [0215](0215-keyed-mutexes-without-shared-fences.md)
is generic and was not implicated.

## Decision

Madeira-unix 0301 keeps the exact match and gains a second
fingerprint: build 27430232's metadata tuple and region hash
`0x2b6e78c9e0adefdd`, checked the same way, before relocation, in
the private image only. Build 27263398 still matches. A future
build that fails both checks keeps its original code and can stall
the same way; a pattern match that survives rebuilds is a separate,
riskier change, not taken here.

## Checks

A host run of the header against both supplied executables changed
exactly twelve bytes in each, and rejected a truncated input, a
one-byte change, the other build's hash and a second pass.
