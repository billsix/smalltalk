# GNU Smalltalk — containerized build + modernization

> This is a working overview of an in-progress effort on Bill's fork of GNU Smalltalk.
> For the language/implementation itself, see the upstream **`README`** (no extension).
> For contributor/working notes, see **`CLAUDE.md`**; for the plan and status, see
> **`tasks/roadmap.md`**.

## What this is

GNU Smalltalk is a Smalltalk-80 implementation: a C bytecode VM (`libgst/`) plus a
Smalltalk kernel and packages (`.st`), historically built with autotools and a GNU
`lightning` JIT. This fork is being brought up to a modern toolchain.

## Goals (the original phase-1 plan, in order — all done; see Status)

1. **Build + run in a container** — Fedora-44 Podman (Bill's project template):
   `make image` / `make shell` (originally driving the autotools build, since replaced
   by Meson in goal 4).
2. **Study** the source and build system.
3. **Modernize the C to C23** incrementally (edit → build → test), since the code was
   pre-standard K&R-style C that a current GCC rejects by default.
4. **Migrate the build to Meson.**

Phase 2 (dependency/GUI-binding modernization) followed — see Status and
`tasks/roadmap-phase2.md`.

## Status

**Phase 1 — all five tasks done** (branch `modernization`) — on Fedora 44 / GCC 16:

1. **Containerized** in the Fedora-44 Podman template; `make image`/`shell`/`example`.
2. **Studied** the source and (3) the build system (archived task docs under `tasks/`).
3. **Modernized the C to C23** — the whole tree compiles clean under **`-std=gnu2x`**
   with no `-Wno-error` crutches (the pre-standard K&R `foo()` empty-paren decls got
   real prototypes; `mst_Boolean` kept int-width — see `CLAUDE.md` for the runtime bug
   that taught us that). `static_assert` invariants + `[[fallthrough]]` added.
4. **Migrated the build to Meson** — `meson.build` replaces autotools entirely
   (configure.ac / Makefile.am / build-aux were deleted): config.h, the
   genbc/genvm/genprims codegen, libgst, gst/gst-tool, gst.im, the `.star` packages (62
   of 71 enabled on this host), the C-extension modules, and `meson install`.

**Phase 2 — dependency modernization** (`tasks/roadmap-phase2.md`):

- Ripped out the bundled **snprintfv** printf (→ glibc printf, `libgst/gstprintf.c`).
- Gated the `.star` packages to upstream's build decisions.
- **Modernized the GUI/graphics bindings** and verified them under a headless X:
  **Blox/Tk → Tcl/Tk 9.0**, **GTK 2 → GTK 3** (the **VisualGST IDE** — class browser
  - code editor — runs: `make visualgst`), **SDL 1.2 → SDL 3** (core: window + renderer
    \+ event loop), plus OpenGL/GLUT/glib/cairo/net building on current libs.

`make image` ships a working `gst`; `make example` evaluates a Smalltalk program;
`make visualgst` launches the GTK IDE.

## Build

```sh
make image     # build the Fedora-45 image (gst compiled inside)
make example   # smoke test: run entrypoint/example.st through the shipped gst
make check     # run the meson test suite inside the image
make shell     # dev shell; host repo mounted, `meson compile -C build-meson` to rebuild
make shell-exec CMD='meson compile -C build-meson'  # the same env, one command, no TTY
make visualgst # launch the VisualGST GTK IDE (needs an X11/Wayland display)
```

`make shell` and `make visualgst` forward `$DISPLAY`/`$WAYLAND_DISPLAY` into the
container, so graphical packages (GTK, SDL, Blox/Tk) run from them. If a GUI app fails
with "cannot open display", run `xhost +SI:localuser:root` on the host once.

Interpreter-only by default. There's an opt-in `-Djit=true` build flag for the bundled
GNU lightning JIT, but its x86-64 backend is incomplete so the flag errors on x86-64
(see `tasks/jit-lightning.md`). Inside the podman sandbox, run targets auto-apply
`--cgroups=disabled` where the cgroup tree is read-only via `PODMAN_RUN_FLAGS` (keyed on
`NESTED_PODMAN=1`).

## License

GNU Smalltalk is GPL/LGPL — see `COPYING`, `COPYING.LIB`, `COPYING.DOC`.
