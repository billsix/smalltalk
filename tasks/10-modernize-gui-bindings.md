# Task 10 — modernize the GUI bindings to current libraries

**Status:** in progress — Blox/Tk DONE, GTK 3 DONE (both runtime-verified). SDL 3 is the scoped next milestone.
**Roadmap:** [[roadmap-phase2]] task 10. Depends on / follows [[9-gui-bindings]].

## Progress log

- **Blox/Tk → Tcl/Tk 9.0: DONE and runtime-verified (2026-07-11).**
  - C port (commit 05107149): `Tk_PhotoPutBlock` 6→8 args (interp + `TK_PHOTO_COMPOSITE_SET`);
    `Tcl_Eval` (removed in 9.0) → `gst_tcl_eval` shim over `Tcl_EvalEx`;
    `Tcl_GetStringResult` (now a macro) → `gst_tcl_get_string_result` wrapper so
    it can be taken by address for `defineCFunc`; dropped the `USE_OLD_IMAGE` /
    `USE_COMPOSITELESS_PHOTO_PUT_BLOCK` compat macros; `-DHAVE_TCLTK`.
  - **Found + fixed a separate, broader bug (commit 2cb889e2):** `MODULE_PATH`
    was hardcoded `'../lib/smalltalk'` but modules install to
    `libdir/smalltalk` = `../lib64/smalltalk` on Fedora. This broke loading of
    *every* C-extension module from an installed gst (not just blox-tk) with
    "requested module … was not found". Now derived from `get_option('libdir')`.
    This was the actual reason blox-tk "wasn't found" at runtime — the .so was
    fine; gst looked in the wrong directory.
  - **Runtime verification under Xvfb :99** (never Bill's :0): blox-tk loads via
    the default path; `Blox tclInit` succeeds (Tcl 9.0 + Tk 9.0 interp);
    `BWindow` create → `width:height:` → `BLabel` child → `map` → `destroy` all
    run clean, gst exits 0, no segfault. Tcl→Smalltalk **event callbacks fire**:
    a `<Destroy>` binding to a 0-arg selector runs after `win destroy` + idle
    pump (verified via a flag global). The `dispatchEvents: aWindow` blocking
    loop needs a `terminateMainLoop` to end — that's upstream design (unchanged
    by this port), not a Tk 9.0 regression.
  - Test scripts kept in the session scratchpad (`bloxstep.st`, `bloxcb.st`).

- **GTK binding revived as-is on GTK 2: DONE and runtime-verified (2026-07-11).**
  Commit ea830c93. Bill chose "ship GTK 2 as-is now, GTK 3 next" (2026-07-11).
  - The GTK package ships **no checked-in Smalltalk** — `Structs.st`/`Enums.st`/
    `Funcs.st` are *introspected from the installed GTK headers* by awk filters
    (`mkorder`→`cpp`→`structs`/`funcs`; `mk_enums`/`mk_sizeof`→compiled C→enums +
    sizes), plus a `libs.def` dlOpen list. That codegen lived in the deleted
    autotools `packages/gtk/Makefile.am`; reproduced as
    `build-aux-meson/gen-gtk.sh` + a top-level `gtk-codegen` custom_target that
    runs before the `.star` is archived (generated files are gitignored, written
    into the source pkg dir, picked up by gst-package like any hand-written .st).
  - `gst-gtk` module (`gst-gtk.c` + `placer.c`, links `libgst-gobject`) added in
    `packages/meson.build`, gated on `gtk+-2.0`. Dockerfile installs
    gtk2/gdk-pixbuf2/atk/pango-devel.
  - **Two codegen fixes for modern glib/gtk headers:** (1) `mkorder.awk` followed
    `#include` without evaluating `#ifdef`, aborting on `<glib/gwin32.h>`
    (G_PLATFORM_WIN32-guarded, absent on Linux) — now skips unfindable headers
    (cpp.awk already honours the guard). (2) `mk_enums.awk` emitted empty
    `!enumerations class methodsFor: 'N'!` stanzas for member-less enums, which
    abort the gst filein — now skips enums with no accessors.
  - **Runtime-verified under Xvfb** (on the real image): `PackageLoader load GTK`
    (+ GLib/Cairo), `GtkWindow` + `GtkButton`/`GtkLabel` created, shown,
    event-pumped (`Gtk mainIterationDo:`), destroyed — gst exit 0, no crash.
    61 of 71 packages now enabled; make check 43/43. Test: scratchpad
    `gtk-test.st` / `gtk-runtime.sh`.

## GTK 3 port — DONE and runtime-verified (2026-07-12, commit db5f5a3c)

The binding now targets **GTK 3** (3.24.x on F44); the shipped build is GTK 3, not
GTK 2. The codegen was already version-agnostic (introspects whatever headers
pkg-config names), so retargeting to `gtk+-3.0`/`gdk-3.0` was one line. The real
work was the native C and the opaque-type fallout:
- **`gst-gtk.c`** — the widget wrappers moved off opaque-struct access + the
  removed `GTK_WIDGET_*` flag macros to GTK 3 accessors
  (`gtk_widget_get_window/allocation`, `gtk_dialog_get_content_area`,
  `gtk_scrolled_window_get_{h,v}scrollbar` + `get_visible`,
  `gtk_adjustment_get_*`). flag get/set/unset are reconstructed from the
  individual GTK 3 predicates using the stable legacy `GtkWidgetFlags` bit values.
- **`placer.c`** (the custom container) — `size_request` vfunc →
  `get_preferred_width/height`; `gtk_widget_size_request` →
  `gtk_widget_get_preferred_size`; `widget->{window,allocation,style,parent}` →
  the accessors; `GTK_WIDGET_SET_FLAGS(GTK_NO_WINDOW)` →
  `gtk_widget_set_has_window`; realize drops GDK colormaps (removed) and uses
  `gtk_widget_set_window`/`register_window`.
- **`GtkImpl.st` / `MoreFuncs.st`** — `GdkDrawable` (removed; drawing → Cairo) →
  the `cairoCreate`/`withContextDo:` helpers extend `GdkWindow` (what
  `gdk_cairo_create` takes now).
- **`MoreStructs.st`** — GdkWindow/Display/Screen/Device/Visual/Cursor/Keymap/
  DragContext/Seat/GLContext/DisplayManager/DeviceManager/AppLaunchContext +
  GdkDrawable were public structs in GTK 2 but are **opaque** in GTK 3, so
  `structs.awk` no longer emits them. Declared by hand (GObject-derived) so the
  ~650 generated call-out methods that reference them file in cleanly.

Verified on the real image under Xvfb: GTK files in with **zero** errors, `make
image` 0 errors, make check 43/43. Runtime: a GtkWindow + GtkButton/GtkLabel is
created/shown/pumped/destroyed; `getWindow` → a `GdkWindow`; `withContextDo:`
yields a live Cairo context (the ported drawing path) — gst exit 0. Test:
scratchpad `gtk3-test.st`.

## Goal

The GUI/graphics bindings target EOL libraries. Upgrade them to what Fedora 44
actually ships, so they build *and* run on a current system:

- **GTK 2 → GTK 3 or 4.** The binding is generated by introspecting the GTK
  headers (`Structs/Funcs/Enums.st` via the `cpp`/`structs`/`funcs`/`mk_enums`
  pipeline). A GTK3/4 port means (a) pointing the codegen at gtk+-3.0 / gtk4
  headers, and (b) fixing the Smalltalk glue for the API changes (GTK 2→3 dropped
  many APIs, changed drawing to Cairo, containers, signals, etc.; GTK 4 is a much
  bigger jump — no `GtkContainer`, new event model). Given the introspection
  approach, GTK3 is the pragmatic target; GTK4 is a stretch. A modern alternative
  is to drive it from **GObject-Introspection** (gir, present) instead of the
  bespoke awk codegen.
- **SDL 1.2 → SDL 3** (3.4 is packaged; SDL 1.2 is gone, so this is the only way to
  get any SDL binding at all). SDL 2→3 also changed a lot (init, windowing, events,
  render API); the binding's `sdl/libsdl*` packages (image/mixer/ttf/sound/gl)
  each need their SDL3-era equivalents (SDL3_image, SDL3_mixer, SDL3_ttf...).
- **Blox/Tk** — confirmed **broken as-is** against Tcl/Tk 9.0 (Fedora 44):
  `BloxTK.c` calls `Tk_PhotoPutBlock` with the old 6-arg signature (now 8) and uses
  `Tcl_Eval` (removed). Needs a Tcl/Tk 8.6→9.0 API port (same flavour as SDL/GTK).
- **Cairo**, **OpenGL/GLUT** — build as-is on current libs (done in task 9); only
  runtime behaviour against newer cairo/mesa is unverified (needs a display).

## Approach (when picked up)

1. Land task 9 first (as-is builds for the still-available libs) as the baseline.
2. GTK: try the codegen against gtk+-3.0 headers; triage the Smalltalk-side API
   breaks. Consider a gir-driven binding as the modern replacement for the awk
   codegen.
3. SDL: retarget `sdl/libsdl` to SDL3; port the event/window/render glue; then the
   satellite SDL3_* packages.
4. Keep `make check` (43/43) green throughout — these are additive optional
   packages; they must not regress the core.

This is a sizeable, GUI-focused effort (and real verification needs a display /
X11 or Wayland passthrough into the container), best done as its own session.

## VisualGST IDE runs on the GTK 3 port (2026-07-12, commit 835a0d41)

Testing a sample program (Bill: "the code editor or browser or whatever it's
called") against the GTK 3 binding surfaced and fixed a real bug, and now the full
**VisualGST** IDE — class browser + code editor + method panes + debugger — opens
and renders under Xvfb.

- **Root bug (commit 835a0d41):** GTK 3 removed `GtkObject` and roots `GtkWidget`
  at `GInitiallyUnowned < GObject`, both of which now appear in the parsed gobject
  headers — so `structs.awk` emitted a fresh `GObject` in the GTK namespace,
  shadowing `GLib.GObject` and cutting every widget off from GLib's signal /
  property methods.  Result: `aWidget connectSignal:to:selector:userData:` failed
  with doesNotUnderstand on *every* widget (VisualGST builds its menus with it).
  Fix: root the GTK-side GObject at `GLib.GObject` (structs.awk `known_parent`).
- **GTK 2 compat shims:** `#hideAll` (gtk_widget_hide_all removed → `#hide`) and
  `#setColormap:` (GDK colormaps removed → no-op), both still called by VisualGST.
- **Diagnosis note for the next session:** VisualGST redirects the Smalltalk
  `Transcript` to its own GUI transcript widget partway through startup, so
  stdout-based tracing goes dark and the process *looks* like it exits silently.
  It isn't — trace to a file (or check `xdotool search --name VisualGST`) instead.
  Verified on the real image: `GtkLauncher open` returns, the 1024x600 IDE window
  maps with the live class tree (Smalltalk/Cairo/GLib/GTK/… → Object/Behavior/…),
  method categories, and a code editor showing Object's source.  make check 43/43.
  Test: scratchpad `visualgst-live.st` (+ `vgst.png` screenshot).

## SDL 3 rewrite — the next milestone (scoped, not started)

Unlike GTK, there is **no as-is option**: Fedora 44 ships neither SDL 1.2 nor
SDL 2 (checked — no `SDL-devel` / `SDL2-devel`), only **SDL3 3.4.x**. The binding
is **hand-written** (no codegen to lean on): ~4500 lines of Smalltalk across 22
`libsdl/*.st` files, each mirroring an SDL 1.2 header (`SDL_video.st`,
`SDL_events.st`, `SDL_keysym.st`, …) via direct `<cCall: 'SDL_*'>` call-outs, plus
a small `gst-sdl.c` (105 lines) and the satellite packages `libsdl_{gl,image,
mixer,ttf,sound,net}` + `sdl/cairo`.

This is therefore a **from-scratch rebinding against SDL 3**, the largest of the
three GUI tasks — SDL 1.2 and SDL 3 share almost no API:
- **Video/render model**: SDL 1.2's `SDL_SetVideoMode` + `SDL_Surface` +
  `SDL_Flip` blitting is gone. SDL 3 is `SDL_CreateWindow` + `SDL_CreateRenderer`
  + `SDL_Texture` + `SDL_RenderPresent`. `Display.st`/`SDL_video.st` (759 +
  432 lines) need rewriting around windows/renderers/textures.
- **Events**: `SDL_Event` union layout, type enums, and field names all changed
  (e.g. `key.keysym.sym` → `key.key`; motion/button structs differ).
  `SDL_events.st` (411) + `EventSource.st` (392) are a rewrite.
- **Keysyms**: `SDLK_*` values and the scancode split changed —
  `SDL_keysym.st` (799) regenerates against SDL3's `SDL_keycode.h`/`SDL_scancode.h`.
- **Init/subsystems, timers, mutex, rwops, loadso**: renamed/reshaped
  (`SDL_RWops` → `SDL_IOStream`, `SDL_CreateThread` signature, etc.).
- **Satellites**: `SDL3_image`/`SDL3_mixer`/`SDL3_ttf` replace the SDL_* ones;
  each satellite `.st` needs its SDL3-era equivalents.

Recommended approach when picked up: treat it as a new binding, not a diff.
Start with a minimal core (init + window + renderer + a solid event loop) proven
under Xvfb, then layer keyboard/mouse/timer, then the satellites. Gate on
`dependency('sdl3')`; add `SDL3-devel` to the Dockerfile. Budget it as its own
session (or several) — comparable to or larger than the GTK 3 port.

## Session summary (2026-07-11)

Delivered and committed on `modernization`:
1. **Blox/Tk → Tcl/Tk 9.0** — ported + runtime-verified (windows, widgets, event
   callbacks) [05107149].
2. **MODULE_PATH lib64 fix** — a real bug the Blox work surfaced: *no* installed
   C-extension module loaded on Fedora because the runtime search path was
   hardcoded `lib` while modules install to `lib64` [2cb889e2].
3. **GTK binding revived (GTK 2, as-is)** — codegen reproduced under Meson (+ two
   awk fixes for modern headers), module builds, runtime-verified [ea830c93].
4. **GTK binding ported GTK 2 → GTK 3** — native C (gst-gtk.c + the custom
   placer.c widget) migrated to GTK 3 accessors / widget lifecycle; opaque GTK 3
   types hand-declared; loads with zero errors, runtime-verified [db5f5a3c].

Remaining task-10 work: **SDL 3 rewrite**, scoped above.
