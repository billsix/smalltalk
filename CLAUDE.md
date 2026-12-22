# GNU Smalltalk — project notes (Bill's fork)

This is Bill's fork of **GNU Smalltalk** (upstream: an autotools C bytecode VM +
Smalltalk kernel/packages, with a `lightning` JIT). Two rounds of work are done:

- **Phase 1** (`tasks/roadmap.md`, all 5 done): containerize in the Fedora-44 Podman
  template, get it building/running, modernize the C to C23, migrate the build autotools
  → Meson.
- **Phase 2** (`tasks/roadmap-phase2.md`): rip out bundled `snprintfv` (→ glibc printf),
  gate the `.star` packages to upstream's decisions, and **modernize the GUI/graphics
  bindings** — Blox/Tk to Tcl/Tk 9.0, GTK 2 → **GTK 3** (the VisualGST IDE runs), SDL
  1.2 → **SDL 3**, plus OpenGL/GLUT/glib/cairo/net.

Work happens on a branch off `master`, one per task (the old `modernization` branch was
merged into `master`). When the maintainer authorizes commits, each one is unsigned
(`git commit --no-gpg-sign`) and stays local; the maintainer merges and pushes.

> This file is the working guide; keep it updated as we learn more. `README.md` is the
> human-facing overview of the containerization effort. The upstream `README` (no
> extension) is left untouched.

## Source layout

- **`libgst/`** — the VM in C (interpreter, GC, object memory, the guts).
- **`main.c`, `gst-tool.c`** — the `gst` driver / command-line tools.
- **`kernel/*.st`** — the Smalltalk kernel classes (Object, Collection, …), compiled
  into the base image.
- **`packages/`** (71 package.xml; 62 enabled on this host) — optional Smalltalk
  packages, incl. the modernized GUI/graphics bindings under `packages/gtk`,
  `packages/sdl/libsdl`, `packages/blox/tk`, `packages/opengl`, `packages/glut`,
  `packages/glib` (see the GUI-bindings section below).
- **`lib-src/`** — *bundled, ancient* C support libs (e.g. `regex.c`) — the first to
  break on a modern compiler.
- **`lightning/`** — bundled GNU lightning JIT (1.x). Off by default (interpreter-
  only); opt-in via `-Djit=true`, but the bundled **x86-64 backend is incomplete**, so
  that flag errors on x86-64. Parked — see \[[jit-lightning]\] for the full map.
- **`libgst/gstprintf.{c,h}`** — the glibc-backed printf helper that **replaced** the
  bundled `snprintfv/` (task 7; that directory is gone).
- **Build:** **Meson** — `meson.build` (+ `libgst/`, `packages/`) and `build-aux-meson/`
  helpers (autotools was removed — see the build section below).
- **Editor:** `smalltalk-mode.el` (the Emacs mode ships in-tree).

> **In-depth architecture study:** `tasks/archive/2026/07/10/study-source.md` — the VM
> layering, the OOP/generational-GC object model, the token-threaded computed-`goto`
> interpreter, the `gst.im` cold-build bootstrap, the `.def`→`.inl` codegen, and the
> **C-modernization hazard inventory** (~359 empty-paren decls, `PTR`, `mst_Boolean`,
> incompatible-pointer errors, and the *load-bearing* GCC extensions to keep). Read it
> before starting task 4. **Key rule from it:** generated code
> (`vm.inl`/`prims.inl`/`match.h`) is a build artifact — modernize the **generators**
> (`.def`/`.y`/`.l`), never the generated output.

## Build system — **Meson** (task 5 migration; autotools is gone)

The build was **migrated from autotools to Meson** and the autotools files
(`configure.ac`, all `Makefile.am`, `build-aux/*.m4`) were **deleted** (2026-07-11).
`meson.build` (top level) + `libgst/meson.build`, `packages/meson.build` do everything:

- generate `config.h` (mirrors what autoconf produced for this platform);
- build the `genbc`/`genvm`/`genprims` codegen tools and run them → `vm.inl`,
  `prims.inl`, `match.h` (explicit `custom_target` deps → **`-j`-safe**, unlike the old
  autotools BUILT_SOURCES race);
- build `lib-src` (static lib), `libgst` (shared; printf via the glibc-backed
  `libgst/gstprintf.c`, not the removed snprintfv), `gst`/`gst-tool`, the `gst.im` base
  image, the enabled `.star` package archives (`build-aux-meson/build-star.sh`, gated to
  upstream's decisions — task 8), and the C-extension `.so` modules.
- **Modules built** (`packages/meson.build`): the base set (iconv, digest, i18n,
  netlink, and sqlite/gdbm/xmlparser/gstnet when their libs are present) plus the
  GUI/graphics bindings — `gstopengl`, `gstglut`, `gst-glib` (+ the `libgst-gobject`
  helper lib), `gst-gtk`, `blox-tk`, `sdl`. Each is gated on its dependency, so the set
  tracks what the host provides.
- The **GTK/SDL codegen + gating** live in `build-aux-meson/`: `gen-gtk.sh` introspects
  the GTK headers into `Structs/Enums/Funcs.st` + `libs.def` (a top-level `gtk-codegen`
  target), `gen-libsdef.sh` does the glib dlopen list, and the `pkg_gates` map in
  `meson.build` decides which packages are enabled.
- `meson install` lays out bin/lib/imagedir/pkgdatadir/moduledir (+ `.star`/modules/
  gst.im via `build-aux-meson/install-extras.sh`); the installed gst runs standalone.
  **`MODULE_PATH` is derived from `libdir`** (so it resolves to `../lib64/smalltalk` on
  Fedora, matching where modules install — a hardcoded `lib` previously broke *every*
  installed C-extension module; fixed in the GTK work).

**How to build:** `entrypoint/build.sh` does `meson setup build-meson` (once) +
`meson compile -C build-meson`. Interactively, just `meson compile -C build-meson` after
an edit (fast, parallel-safe). The JIT is off by default (no `ENABLE_JIT_*`); opt in
with `meson setup … -Djit=true`, though it errors on x86-64 because the bundled
lightning's 64-bit backend is unfinished — details in \[[jit-lightning]\].

Deps (`entrypoint/01-install-base.sh`): core build —
`gcc make meson ninja-build gperf bison flex gawk m4 libtool-ltdl-devel gmp-devel libffi-devel libsigsegv-devel readline-devel ncurses-devel gdbm-devel expat-devel sqlite-devel pkgconf-pkg-config`;
GUI/graphics bindings —
`mesa-libGL-devel mesa-libGLU-devel freeglut-devel cairo-devel glib2-devel gobject-introspection-devel gnutls-devel tcl-devel tk-devel gtk3-devel gdk-pixbuf2-devel atk-devel pango-devel SDL3-devel`.

> Full migration record (archived): the phase-1 task docs under `tasks/archive/`. The
> `.star`-gating and snprintfv follow-ups are **done** (phase 2, tasks 7–8).

## The "old C" problem (what Bill couldn't crack) — NOW MODERNIZED to C23

The code *was* **pre-standard / K&R-ish C**: declarations used **empty parens**, e.g.
`static void store_jump ();`. In old C, `foo()` means *"unspecified arguments"*; **GCC
15/16 default to C23, where `()` means `(void)`**, so every call like
`store_jump(a,b,c)` errored ("too many arguments … expected 0, have 3").

**The C23 modernization (\[[c23-modernization]\]) fixed the source so it compiles clean
under `-std=gnu2x` (GNU-dialect C23) — the Meson build uses `c_std=gnu2x` + `-fcommon`
with NO `-Wno-error` crutches.** History for reference:

- The *legacy* task-1 stopgap was `-std=gnu17 -fcommon` + `-Wno-error=…` (see the
  archived task-1 doc). That's gone.
- What the C23 fix actually touched (small — the core VM was nearly clean): real
  prototypes for the empty-paren decls (`regex.c` `_()` macro; `i18n.c`; `sysdep.h`
  `SigHandler` `()`→`(int)`); C23 `bool` keyword handling; a few incompatible-pointer
  casts (`iconv`, `expat`). See the archived task-4 doc.
- **KEY RUNTIME LESSON — `mst_Boolean` must stay int-width.** The historical
  `enum {false,true}` is int-sized (4 bytes); the VM stores/passes `mst_Boolean`
  assuming that. Making it a native 1-byte `bool` on C23 *compiled fine but corrupted
  object state at runtime* (gst-doc SIGABRT'd under reflection). Fix:
  `typedef int mst_Boolean` on C23 (true/false are builtin), NOT `bool`. A
  `static_assert(sizeof(mst_Boolean)==sizeof(int))` in `gstpriv.h` now guards it,
  alongside asserts for OOP/word-size/header-layout invariants.
- **`-fcommon` is still on** (undoes GCC-10's `-fno-common`; dropping it — fixing the
  tentative-definition multiple-defs — is a documented follow-up, not done).
- **Parallelism is safe now.** The old autotools build had a BUILT_SOURCES `-j` race
  (generated headers vs the units that include them); the **Meson** build declares those
  `custom_target` deps explicitly, so `meson compile` is fully `-j`-safe — no serial
  fallback.
- The C dialect (`c_std=gnu2x`) + `-fcommon` are set in `meson.build`, not build.sh.

## Container workflow (scaffolded + green — \[[podman-legacy-build]\] done)

Fedora-45 + podman template (`Makefile`/`Dockerfile`/`entrypoint/`), conformed to the
template contract 2026-12-18
(`tasks/archive/2026/12/18/makefile-dockerfile-contract.md`). gst is built **at
image-build time** so the image ships a working interpreter. The packages are in
`entrypoint/01-install-base.sh` and `entrypoint/02-install-emacs.sh`, each bind-mounted
into its `RUN`.

- `make image` — build the image (gst compiled inside via `entrypoint/build.sh`).
  `USE_EMACS` (on unless `MINIMAL_IMAGE=1`) also installs emacs + clang + the C LSP and
  clang-format; `make image MINIMAL_IMAGE=1` (or `USE_EMACS=0`) for a lean/fast image,
  in which `make format` skips the C. Doesn't affect the gst build. Emacs's packages are
  vendored in `entrypoint/dotfiles/.emacs.d/elpa` (refresh:
  `make update-emacs-packages`), mounted by `make shell`, and byte-compiled by `init.el`
  on Emacs's first start.
- `make example` — run `entrypoint/example.st` through the shipped gst (smoke test).
- `make shell-exec SCRIPT=<repo-relative path> | CMD='...'` — `make shell`'s batch twin:
  the same mounts and setup (`entrypoint/shell.sh`, run from the repo mount), one
  command, no TTY, and it never builds the image (it says to run `make image` when the
  image is missing).
- `make shell` — dev shell with the **host repo bind-mounted** over the image copy so
  edits persist to the host. Rebuild inside with `build.sh` (full) or
  `meson compile -C build-meson` (fast). The image's prebuilt `build-meson/` is shadowed
  by the mount — intended; `make example` runs *without* the mount. **GUI-capable**: it
  forwards `$DISPLAY` (X11) and `$WAYLAND_DISPLAY` (Wayland) via
  `X_FLAGS_FOR_CONTAINER`/`WAYLAND_FLAGS_FOR_CONTAINER` (each empty when unset).
- `make visualgst` — build (if needed) and launch the **VisualGST GTK IDE** (class
  browser + code editor + debugger). Mirrors `make example` (no source mount, uses the
  image's prebuilt gst) and runs `entrypoint/visualgst.sh`, which `meson install`s into
  the prefix (so the installed gst finds the `.star` packages and the `install:false`
  `gst-gtk.so`, placed by `install-extras.sh`) then launches `GtkLauncher open` +
  `Gtk main`. Needs a display; if it dies with "cannot open display", run
  `xhost +SI:localuser:root` on the host (the container runs as root).
- `make format` / `make image-export|import` — as per template. `make format` applies
  the maintainer's fleet style (Google, one argument per line when a call does not fit;
  `.clang-format`) to `libgst/`, `main.c` and `gst-tool.c`. Upstream GNU style was
  dropped because upstream is abandoned (William Emerison Six <billsix@gmail.com>,
  2026-12-03). `lib-src/` and `lightning/` are third-party and never formatted (each has
  a `.clang-format` holding `DisableFormat: true`).
- Nested (inside the podman sandbox): run targets auto-apply `--cgroups=disabled` where
  the cgroup tree is read-only via `PODMAN_RUN_FLAGS` (keyed on the sandbox's
  `NESTED_PODMAN=1` export) — no manual flag.

> **GUI testing**: run graphical apps against a throwaway `Xvfb :99` (never Bill's `:0`)
> — start `Xvfb :99 …`, pass `-e DISPLAY=:99 -v /tmp/.X11-unix:/tmp/.X11-unix` to the
> run, and screenshot with `import -window root`. Note VisualGST redirects the Smalltalk
> `Transcript` into its own GUI pane on startup, so stdout goes quiet once it's up —
> trace to a file / check `xdotool search --name VisualGST` instead of reading it as a
> hang.

**The build** (`entrypoint/build.sh`) is now `meson setup build-meson` (once) +
`meson compile -C build-meson` — see the Meson build-system section above. gst runs
outside the build dir via `--image-file=build-meson/gst.im --kernel-directory=kernel`
(the `entrypoint.sh` used by `make example`). No format-on-exit trap here (would swamp
modernization diffs); `make format` is opt-in.

## GUI / graphics bindings (phase 2, tasks 9–11)

The bindings targeted EOL libraries; they've been brought to what Fedora 44 ships and
**runtime-verified under Xvfb**. Each is a C-extension module + Smalltalk `.st`, gated
on its dependency.

- **Blox/Tk → Tcl/Tk 9.0** (`packages/blox/tk`, module `blox-tk`) — DONE. Ported the
  removed 8.x API (`Tk_PhotoPutBlock` arg count, `Tcl_Eval`→`Tcl_EvalEx` shim,
  `Tcl_GetStringResult` wrapper). Windows/widgets/event-callbacks verified.
- **GTK 2 → GTK 3** (`packages/gtk`, module `gst-gtk`) — DONE. The binding is
  **introspected from the GTK headers** by awk codegen (`build-aux-meson/gen-gtk.sh` →
  `Structs/Enums/Funcs.st` + `libs.def`); retargeting to `gtk+-3.0` was one line, the
  work was the native C (`gst-gtk.c` accessors, the custom `placer.c` container widget's
  GTK 3 lifecycle) and hand-declaring the now-opaque GDK types. **The VisualGST IDE runs
  on it** (`make visualgst`). Key fix: the GTK-side `GObject` is rooted at
  `GLib.GObject` (else every widget lost `connectSignal:`).
- **SDL 1.2 → SDL 3** (`packages/sdl/libsdl`, module `sdl`) — core rewritten
  (`SDL.st`/`SDLVideo.st`/`SDLEvents.st`): init, window+renderer, draw, a polled event
  loop. The SDL-1.2 files were removed (no SDL 3 counterpart). Satellites
  (image/ttf/mixer/net/gl + SDL-cairo) are gated out until ported. See
  `tasks/sdl3-rewrite.md`.
- **OpenGL/GLUT** (`gstopengl`, `gstglut`), **glib/gobject** (`gst-glib`), **net**
  (`gstnet`, gnutls), **cairo** (pure-`.st`) — build as-is on current libs (task 9);
  OpenGL/GLUT runtime against modern mesa is unverified (needs a GL context).

> Details: `tasks/modernize-gui-bindings.md`, `tasks/sdl3-rewrite.md`. The GTK 3 port
> also surfaced the `MODULE_PATH` lib64 fix (build section above).

## Conventions

- A branch off `master` per task; small commits, build green at each step; commits
  unsigned (`--no-gpg-sign`), local-only.
- Task docs in `tasks/` (roadmap + one per task); archive to
  `tasks/archive/<YYYY>/<MM>/<DD>/` when a task is green, then commit.
