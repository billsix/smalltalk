# Task 8 — gate `.star` to upstream's package decisions

**Status:** DONE — 2026-07-11
**Roadmap:** [[roadmap-phase2]] task 8.

## Goal

Meson archived all 70 `.star`; the old autotools build gated to ~53 via
`GST_PACKAGE_ENABLE` (a package with an unmet external-library dep was not built).
Replicate that decision logic in Meson so the enabled set matches upstream's intent
for the current build environment.

## What was done

The gating conditions came from the deleted `configure.ac` (git history): most
`GST_PACKAGE_ENABLE` entries are unconditional (pure-Smalltalk), the rest are gated
on an external lib. `meson.build` now defines `pkg_gates` — `[dir-prefix,
dependency]` — for the lib-gated package trees (gtk+-2.0, glib-2.0, gobject-
introspection, cairo, GL, glut, sdl, tk, libpq, mysqlclient). Any `package.xml`
whose path is under a prefix whose dep is **not found** is dropped from the set
passed to `build-star.sh` (which now takes an explicit enabled list instead of
globbing everything).

- On the base container (no GUI/SDL/DB-client dev libs): **52 of 71 enabled**, 19
  gated out — the GUI (gtk/glib/gir/cairo/opengl/glut/blox) and SDL trees and
  postgres/mysql. `.star` count 70 → 52, matching the autotools reference's 53
  essentially (the ±1 is environment-dependent). `make image` + `make check`
  (43/43) green.
- **This is also the mechanism for task 9:** adding a GUI dev lib to the
  Dockerfile makes its gate `.found()`, which re-enables that package's `.star`
  (and, with task 9, its C module).
