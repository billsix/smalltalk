# Task 15 — can a new GUI backend be built on Dear ImGui?

**Status:** proposed — needs go-ahead. **Investigation / feasibility**, not applied work.
**Priority:** 5  **Difficulty:** 8
**Roadmap:** [[roadmap-phase2]] GUI direction. Alternative to the GTK/Blox/SDL
backends ([[10-modernize-gui-bindings]], [[11-sdl3-rewrite]]). Informs
[[16-imgui-wasm-backend]]; relates to [[14-debugger-parity-with-squeak]].

## BLUF

Investigate whether a new GUI backend for GNU Smalltalk can be built on **Dear
ImGui**, and whether it can reach **feature parity with a Squeak-class live IDE** —
class browser, code editor, object inspector, and a real debugger (breakpoints,
stepping, current-statement highlighting; see [[14-debugger-parity-with-squeak]]).
"Done" = a feasibility report (architecture sketch + risks) and a go/no-go.

## Context (cold-start)

- Current GUI backends are each a **C-extension module + Smalltalk `.st`**, gated
  on a dependency: GTK 3 (`packages/gtk`, module `gst-gtk`, drives the VisualGST
  IDE), Blox/Tcl-Tk 9 (`packages/blox/tk`), SDL 3 core (`packages/sdl/libsdl`).
  See `CLAUDE.md` "GUI / graphics bindings" and [[10-modernize-gui-bindings]].
- **ImGui is C++ immediate-mode.** gst extension modules are **C**; the tree
  already has 13 `.cc` files, so a C++ module with a C-ABI shim is precedented but
  must be confirmed against the Meson module build (`packages/meson.build`).
- **Fleet precedent for ImGui:** `github.com/billsix/towersofhanoi` `cpp/` — a
  native SDL2 + OpenGL 3 ImGui app (and a wasm build, which drives
  [[16-imgui-wasm-backend]]). Reuse its toolchain/layout as the model.

## What to investigate

**Research (online + sources):**
- Squeak/Pharo live-IDE anatomy (Morphic, the browser/inspector/debugger tools)
  and what a *reflective* IDE needs from its UI layer — the reference bar for
  "parity."
- How immediate-mode (ImGui) maps to a live, reflective IDE (retained GTK widgets
  vs per-frame redraw); prior art for Smalltalk/Lisp live-coding over ImGui.

**Repo / design:**
- The binding pattern: how `gst-gtk`/`sdl` expose a C API to Smalltalk and how the
  `.st` side builds UI; whether a `gst-imgui` module (C++ core + C ABI) fits the
  Meson `shared_module` build and the `package.xml`/`<module>` loading.
- **Reuse the model, replace the view:** VisualGST's browser/debugger *logic*
  (`packages/visualgst/**`) should be reusable behind an ImGui view — identify the
  model/view seam so an ImGui IDE is not a from-scratch rewrite of the tools.
- A rendering host: ImGui needs a backend (SDL3 + OpenGL/GL-ES). The SDL 3 work
  ([[11-sdl3-rewrite]]) is a possible host.

## Deliverable

- `tasks/reference/imgui-backend-feasibility.md` (durable): verdict, architecture
  (module layout, C-ABI shim, model/view reuse, render host), risk list, rough
  effort. Scaffolds a build task only on a "go".

## Open questions

1. Is **C++ inside the gst module system** acceptable (a `gst-imgui.cc` with a C
   ABI), or must a backend stay pure C? (Recommendation: C++ core + thin C ABI,
   matching the existing `.cc` usage and towersofhanoi.)
2. Should an ImGui IDE **replace** VisualGST or **coexist** as a second front end?
3. Minimum parity bar — which Squeak features are must-have vs nice-to-have (tie to
   [[14-debugger-parity-with-squeak]]'s matrix)?
