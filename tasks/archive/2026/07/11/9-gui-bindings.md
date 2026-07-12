# Task 9 — port the GUI/graphics bindings as-is (where the libs exist)

**Status:** DONE (as-is scope) — 2026-07-11 — GTK/SDL are task 10
**Roadmap:** [[roadmap-phase2]] task 9. Builds on the task-8 gating.

## Fedora-44 lib availability (decides what's portable as-is)

- **gtk2-devel 2.24 present**, gtk3 3.24, gtk4 4.22; cairo 1.18; glib2 2.88;
  gobject-introspection 1.86; mesa-libGL; freeglut 3.8 — all present.
- **SDL 1.2 GONE** (only SDL3 3.4). So the SDL binding can't build as-is → task 10.

## Per-package build shape (investigated)

| pkg | C files | generation | as-is difficulty |
|---|---|---|---|
| **glib** | 2 | none | easy — a `shared_module` + `glib-2.0` dep |
| **glut** | 1 | none | easy — module + `freeglut`/`GL` |
| **opengl** | 5 | none | moderate — module + `GL`/`GLU` |
| **cairo** | 0 | 1 generated `.st` | mostly Smalltalk (FFI); minor |
| **gtk** | 3 | **9 generated `.st`** (`Structs.st`/`Funcs.st`/`Enums.st` via `cpp.awk`/`structs`/`funcs`/`mk_enums`/`mk_sizeof` awk scripts introspecting the GTK2 headers, + `sizeof`/`enums` C helper programs) | **hard** — a whole codegen sub-build |
| **blox/tk** | — | Tk | needs tcl/tk-devel |
| **sdl/\*** | — | — | **blocked**: SDL 1.2 absent → task 10 |

## Plan

1. Add the present GUI dev libs to the Dockerfile (gtk2-devel, cairo-devel,
   glib2-devel, gobject-introspection-devel, mesa-libGL(U)-devel, freeglut-devel).
   The task-8 gates then flip `.found()` → those `.star` re-enable automatically.
2. Build the **easy** C modules as Meson `shared_module`s: `glib`, `glut`,
   `opengl` (and `cairo`'s minimal bits). Verify they compile + link.
3. **gtk** — reproduce the `Structs/Funcs/Enums.st` codegen (the `cpp`/`structs`/
   `funcs`/`mk_enums` awk + `sizeof`/`enums` C helpers) as Meson custom_targets
   against the GTK2 headers, then the 3 C modules. This is the bulk of the task.
4. Runtime verification is limited (GUI needs a display); target *builds link* +
   the `.star` load without error. Real GUI exercise is out of scope here.

## Note

Bill's two named bindings are the two *hardest*: GTK (codegen sub-build) and SDL
(lib gone). The straightforward wins are glib/glut/opengl/cairo. Whatever isn't
reasonable as-is rolls into task 10 (modernize to GTK 3/4, SDL 3).

## Progress log

- **OpenGL + GLUT bindings build as-is (2026-07-11).** Added mesa-libGL/GLU-devel,
  freeglut-devel, cairo/glib2/gobject-introspection-devel to the Dockerfile; added
  `gstopengl` + `gstglut` Meson `shared_module`s in `packages/meson.build`, gated on
  `find_library('GL'/'GLU'/'glut')`. Their sources use `#include GL_GL_H` (config
  macros autotools set to the platform GL header) → supplied as
  `-DGL_GL_H=<GL/gl.h>` etc. **`gstopengl.so` + `gstglut.so` build clean.** With the
  GUI libs present the gating rises to **57 of 71** (cairo/glib/gir/opengl/glut
  `.star` re-enable). `make image` + `make check` (43/43) green.
- **glib/gobject done (2026-07-11).** Built the `gst-gobject` helper `shared_library`
  (links `libgst`) + the `gst-glib` `shared_module`, gated on `glib-2.0`/`gobject-2.0`.
  Reproduced its generated **`libs.def`** (the dlAddSearchDir/dlOpen list) via
  `build-aux-meson/gen-libsdef.sh` (loops the `pkg-config --libs` output, as the old
  Makefile.am did). `gst-glib.so` + `libgst-gobject.so` build clean.
- **cairo done — nothing to build.** Its `.st` are all checked in (pure FFI; it
  dlopen's system `libcairo` at runtime), so the task-8 gating already ships its
  `.star` once cairo-devel is present.

### Task 9 scope complete
Reasonable-as-is GUI/graphics bindings now build on Fedora 44: **OpenGL, GLUT,
glib/gobject** (C modules) + **Cairo** (pure ST). `make image` + `make check`
(43/43) green. The two Bill named — **GTK** (header-introspection codegen) and
**SDL** (1.2 gone) — are the genuinely hard ones and are [[10-modernize-gui-bindings]].
- **Deferred to task 10:**
  - **gtk**: the `Structs/Funcs/Enums.st` codegen sub-build (awk pipeline + C
    helpers introspecting GTK2 headers) — the bulk; belongs with the GTK3/4 upgrade.
  - **sdl/\***: SDL 1.2 absent → SDL 3 port.

Verification is build+link only (GUI needs a display); runtime GUI exercise is out
of scope. Bill's two named bindings (GTK, SDL) are the two hardest → task 10.
