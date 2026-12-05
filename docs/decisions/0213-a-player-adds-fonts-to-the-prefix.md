# 0213: A player adds fonts to the prefix from a game's page

**Status:** accepted, 2026-12-05, by the person running this fork.

## Context

Decision 0187 lets a game's Chinese, Japanese or Korean text fall back to the phone's faces.
On the owner's phone those four system files loaded no face, so a font the player puts in
`C:\windows\Fonts` is the way to CJK text. A game that drew Chinese as boxes needed one. The
Files app could not reach that folder, so the player had no way to put a font there.

## Decision

- **The game page has Add a font** (Files picker, several at once) and, once one is in,
  **Remove a font** (`PlayportKit/PrefixFonts.swift`, `UI/FontInstalls.swift`).
- **A picked file is copied into `drive_c/windows/fonts`** under its own name, which win32u scans
  at every start of the runtime. Its header must be TrueType, OpenType or a collection, or it is
  refused. Its name table gives the family the page shows.
- **Each font is also named in `HKLM\…\Windows NT\CurrentVersion\Fonts`** (`Full Name (TrueType)`
  or `(OpenType)`), through the prefix registry top-up of decision 0081, so DirectWrite finds it
  too.
- **The runtime's own fonts there are links** (`wine_host.c` `link_fonts`), so the page lists and
  removes only plain files. A name one of those links holds is refused.
- **Every game shares the prefix,** so a font is every game's. It applies from a game's next start.

## Consequences

- GDI finds an added font under its own family name. For a Windows CJK face the prefix lacks,
  0187's stand-in becomes the first loaded family that covers the script, which can be the
  added font.
- Remove a font deletes the file. Its Fonts value stays in the hive, because top-up never
  removes a value, and DirectWrite skips a value whose file is gone.
- Not yet tried on the phone.
