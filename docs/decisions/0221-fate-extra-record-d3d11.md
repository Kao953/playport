# 0221: Fate/EXTRA Record launches with -d3d11

Date: 2026-12-19

## Context

Fate/EXTRA Record DEMO (app 4379410, Unreal Engine 5) starts in
Direct3D 12 through vkd3d-proton and compiles its shaders on first
launch. Five attempts on 2026-12-19 all stopped around 76-78%: the
footprint passed 7.5 GB, the Metal shader compiler service was
killed under memory pressure (`MTLLibrary` XPC interrupted), and
the game exited with "Out of video memory trying to allocate a
rendering resource". The shader caches cut the time to the wall
from 16 minutes to about 2, so it is a memory ceiling, not
unfinished compilation. DXMT cannot run the Direct3D 12 path.

Reporting less video memory (`vram-mb=2304`, the app-1174180
treatment) was tried first and did nothing: the override applied,
yet the footprint peaked higher (7,860 MB) and graphics memory
still passed 3.2 GB. The compile-phase allocation is not sized
from the reported video memory.

The game also ships a Direct3D 11 renderer. Launched with
`-d3d11` it goes straight in with no shader compilation phase.

## Decision

- compat-defaults gains app-4379410: graphics locked to vulkan
  (the tested combination), launch arguments `-d3d11`.
- A person's own launch arguments replace the default's, so
  adding arguments for this game means keeping `-d3d11` in them.

## Checks

- [x] Phone: `-d3d11` as a manual launch argument starts the game
      with no shader compilation (2026-12-19).
- [ ] Phone: with the manual argument removed, the compatibility
      default alone starts the game.
