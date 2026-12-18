# 0217 — An OpenGL 3.1 context with no flags is a compatibility context

**Status** Implemented 2026-12-18; phone check 2026-12-18 (IPA ac97b340) shows picture rendering correctly, but the c0000005 crash after the disclaimer screen remains (same tid/offset as before), so it is a separate fault.

## Context

Fate/stay night REMASTERED (2396980) presented black frames at about
2 FPS and crashed after 22 s with c0000005 in VCRUNTIME140_1
(report 20261218-101156). The game draws through OpenGL, so it takes
the Mesa EGL/Zink route of [0087](0087-opengl-through-zink-on-the-host.md)
whatever renderer the title page names.

Wine-Bug 60283 is this exact symptom: the game asks for an OpenGL 3.1
context with no flags and draws through deprecated features, which
Windows serves by giving a flagless 3.1 request the compatibility
profile. Wine 11.20's win32u only did that for 3.0 and below, so on
the EGL route the game got a core context without GL_ARB_compatibility
and presented black. WineHQ fixed it in wine-11.21
(commit f4691495173c, Vasiliy Stelmachenok); Playport's wine pin is
wine-11.20.

## Decision

Wine-unix 0209 takes that one-line change onto the pin:
`win32u_context_create` treats `attrs.major == 3 && attrs.minor <= 1`
(with no flags) as legacy and forces the compatibility profile. The
next wine pin move past 11.21 drops the patch.

## Checks

- The patch applies on the patched wine tree in `.work/run/unix/wine`
  and the unix stage rebuilds win32u with it.
- Phone: pending. The black frames are the expected fix; whether the
  c0000005 after the splash was the same root cause (a C++ exception
  path after GL setup failed) is what the phone run decides.
