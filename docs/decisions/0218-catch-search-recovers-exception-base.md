# 0218 — The C++ catch search recovers a missing exception base

**Status** Implemented 2026-12-18, phone check pending.

## Context

With [0217](0217-opengl-31-contexts-are-compatibility.md) in, Fate/stay
night REMASTERED (2396980) renders, then crashes deterministically
after the disclaimer screen (report 20261218-103313): c0000005, AV READ
of 0x9380 in `find_catch_block4` (vcruntime140_1+0x6b4c,
`ldr w20, [x21], #4`).

The game throws a C++ exception at that transition. The catch search
reads the thrown type table at `exc_base + type_info_table RVA`, where
`exc_base` comes from `ExceptionInformation[3]`, filled by
`_CxxThrowException` with `RtlPcToFileHeader(type)`. Here that base
arrived as 0, so the RVA 0x9380 was dereferenced as an absolute
address. The type table RVA is small, so the throwing module is a
small one (the title loads WebView2Loader and steam_api64 beside the
game); why the throw-time lookup left the base 0 is not yet pinned
down.

## Decision

Wine-pe 0073: `find_catch_block` and `find_catch_block4` recover the
base from the exception type pointer (`cxx_rva_base(info)`) when it
arrives as 0, before walking the type table. A handler must not
dereference a bare RVA; recovering the base is what the thrower meant
to supply.

## Checks

- Phone 2026-12-18 (IPA 8b414e73, recovery only): still crashed at the
  same instruction (report 20261218-110734), so the handler-side
  `RtlPcToFileHeader(info)` lookup fails too.
- The patch now also logs the type pointer, type table RVA and
  catching frame when the base is unknown, and falls back to the
  catching image base. Success is the game passing the disclaimer
  screen; the log line identifies the throwing module either way.
- Phone 2026-12-18 (IPA ac2f0801, fallback to catching image base):
  got past `find_catch_block4` but crashed reading 0x8620 in the
  emulator module (report 20261218-123252), so the fallback base is
  not the throwing module either. Wine `ERR` is suppressed by
  `WINEDEBUG=-all`, so the diagnostic now goes through
  `__wine_dbg_output` directly, including at throw time in
  `_CxxThrowException`.
- Phone 2026-12-18 (IPA a8ff2088): same 0x8620 crash, and no
  `[exc-base]` line in the log, so Wine debug output is not captured
  in release reports. The 0x8620 read is the exception destructor RVA
  called with base 0 (`__DestructExceptionObject`), another consumer
  of the same missing base. The throwing module is likely a guest x64
  image (WebView2Loader is loaded beside the game) that
  `RtlPcToFileHeader` cannot place. Recovery now also scans the PEB
  loader list for a containing image, and covers
  `__DestructExceptionObject`, `__CxxExceptionFilter` and
  `_is_exception_typeof`.
- Phone 2026-12-18 (IPA bbbdd03e): same 0x8620 destructor crash.
  The guest images beside the game (WebView2Loader, steam_api64,
  null-ge) are registered intervals-only, in neither the loader
  index nor the PEB list, so both lookups miss. Recovery now asks
  the memory manager: an image allocation's AllocationBase is the
  image base, validated by the DOS signature.
- Phone 2026-12-18 (IPA e5e838b2): Fate/stay night REMASTERED
  passes the disclaimer and plays. The AllocationBase recovery is
  the fix; the ImageBase fallback and `[exc-base]` diagnostics stay
  as defense. Remaining known issue, separate: after backgrounding,
  the game has minimized itself on focus loss (ShowWindow cmd=6,
  drawable 1x1) and nothing restores it on resume, so the picture
  stays black and audio silent while FPS still moves
  (log Playport-report-app-2396980-20261218-150709.zip).
