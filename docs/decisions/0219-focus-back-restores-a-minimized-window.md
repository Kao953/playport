# 0219: Focus back restores a window the game minimized

Date: 2026-12-18

## Context

Fate/stay night REMASTERED plays after decisions 0217/0218, but
backgrounding the app (photo, then back) left a black picture and
silent audio with FPS still moving. The log
(`Playport-report-app-2396980-20261218-150709.zip`) shows the game
minimizing itself on the focus loss: `[show-win] cmd=6`, window at
-32000,-32000, drawable 1x1, chain recreated 1x1. On resume the
session and audio host resumed and the focus restore activated the
saved window, but nothing un-minimized it, so it stayed 1x1 black.

## Decision

`winios_focus_restore` (madeira-winios patch 0012) checks
WS_MINIMIZE on the restore target and SW_RESTOREs it before
activating. This covers both the focus-back restore and the
input-driven restore when no window is foreground.

That alone never ran: `host_focus_pick` (`app/Sources/HostIO/
hio_focus.c`) rejected minimized windows outright, so the saved
window was never picked as the target (`focus back: no window to
activate (saved=0x2003a)`, log
`Playport-report-app-2396980-20261218-153532.zip`). The picker now
accepts the saved window even minimized -- it is the window the
user was looking at, and the restore un-minimizes it -- while a
minimized window that is not the saved one is still passed over,
as are hidden, disabled, child-styled and WS_EX_NOACTIVATE ones.

## Checks

- [x] Host: `focus_test` covers the minimized saved window being
      picked, and a minimized non-saved window being passed over.
- [x] Phone: Fate/stay night, background and return; picture and
      audio come back without restart.
