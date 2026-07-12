# Task 11 — rewrite the SDL binding for SDL 3

**Status:** MVP done + runtime-verified (2026-07-12, commit 60a17185). Satellites next.
**Roadmap:** [[roadmap-phase2]] task 10 follow-on; see [[10-modernize-gui-bindings]].

## Done (MVP core)

Verified under Xvfb on the real image (SDL 3.4.12): `Sdl init:` → `SdlWindow
title:width:height:` → `createRenderer` → draw (`setColorR:g:b:a:`, `clear`,
`fillX:y:w:h:`, `present`) → a non-blocking `SdlEvent`/`poll` loop receiving real
events → clean teardown (`free`/`destroy`/`quit`).  A screenshot shows a 320x240
window with a red square on a blue field.  make check 43/43, 62 packages enabled.
Demo: scratchpad `sdl-demo.st` (+ `sdl.png`).

## Remaining

- **Keyboard/mouse depth**: scancode↔keysym tables, mod state, text input.
- **Textures / surfaces**: `SDL_Texture`, `SDL_CreateTextureFromSurface`, blitting,
  `SDL_RenderTexture` (for image display).
- **Satellites** (currently gated out — still SDL 1.2, and SDL3_* libs not yet on
  F44): SDL3_image, SDL3_ttf, SDL3_mixer, SDL3_net, GL, and the SDL-cairo glue.
- A higher-level `Display`-style convenience class (the old binding had one) if
  worthwhile.

## Why a rewrite (not a port)

Fedora 44 ships neither SDL 1.2 nor SDL 2 — only **SDL 3** (3.4.x). The old binding
(`packages/sdl/libsdl/`, ~4500 lines of hand-written Smalltalk over 22 files) maps
the SDL 1.2 C API 1:1, and SDL 1.2 → SDL 3 shares almost no API: the surface +
`SDL_SetVideoMode` + `SDL_Flip` model is gone, replaced by window + renderer +
texture; `SDL_Init` now returns `bool`; the `SDL_Event` union changed layout. So
this is a fresh, minimal SDL 3 binding, not a diff.

## Approach

Minimal, working core first (proven under Xvfb), then layer outward:
1. **Core** — `SDL_Init`/`SDL_Quit`, error, `SDL_Delay`. [MVP]
2. **Video** — `SDL_CreateWindow` + `SDL_CreateRenderer`, draw colour, clear,
   fill-rect, present, destroy. [MVP]
3. **Events** — a Smalltalk-owned `SDL_Event` buffer polled via `SDL_PollEvent`,
   with C accessors for the union fields (type/key/mouse). [MVP]
4. Keyboard/mouse constants, timer, then the satellites (SDL3_image/ttf/mixer/net
   — not packaged on F44 yet, deferred).

The `SDL_Event` union (128 bytes, version-dependent offsets) is read through C
accessor helpers in `gst-sdl.c` — the same tactic used for the GTK widget wrappers
— so the Smalltalk side needs no struct offsets.

## Layout

- `gst-sdl.c` / `gst-sdl.h` — rewritten for SDL 3 (`<SDL3/SDL.h>`, bool Init,
  event + fill-rect helpers).
- New Smalltalk core files replace the SDL-1.2 ones; `<library>libSDL3</library>`.
- Meson: `sdl` module gated on `dependency('sdl3')`; Dockerfile installs
  `SDL3-devel`; the `sdl` .star gate switches from `sdl` (1.2) to `sdl3`.
