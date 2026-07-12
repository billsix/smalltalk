# GNU Smalltalk — project notes (Bill's fork)

This is Bill's fork of **GNU Smalltalk** (upstream: an autotools C bytecode VM +
Smalltalk kernel/packages, with a `lightning` JIT). The active effort here —
tracked in `tasks/roadmap.md` — is to **containerize it in the Fedora-44 Podman
template, get it building/running, modernize the C to C23, then migrate the build
to Meson.** Work happens on branch **`modernization`**; commits are authorized
(git signing is off) and land locally (the `pi@192.168.0.186` git server is
unreachable from the container — Bill merges/pulls later).

> This file is the working guide; keep it updated as we learn more.
> `README.md` is the human-facing overview of the containerization effort.
> The upstream `README` (no extension) is left untouched.

## Source layout

- **`libgst/`** — the VM in C (interpreter, GC, object memory, the guts).
- **`main.c`, `gst-tool.c`** — the `gst` driver / command-line tools.
- **`kernel/*.st`** — the Smalltalk kernel classes (Object, Collection, …),
  compiled into the base image.
- **`packages/`** (~48) — optional Smalltalk packages (SDL, GTK, DBI, Sockets, …).
- **`lib-src/`** — *bundled, ancient* C support libs (e.g. `regex.c`) — the first
  to break on a modern compiler.
- **`lightning/`** — GNU lightning JIT (arch-specific; wants executable memory).
- **`snprintfv/`** — bundled printf implementation.
- **Build:** autotools — `configure.ac`, `Makefile.am` (recursive), `build-aux/`.
- **Editor:** `smalltalk-mode.el` (the Emacs mode ships in-tree).

> **In-depth architecture study:** `tasks/archive/2026/07/10/2-study-source.md` —
> the VM layering, the OOP/generational-GC object model, the token-threaded
> computed-`goto` interpreter, the `gst.im` cold-build bootstrap, the `.def`→`.inl`
> codegen, and the **C-modernization hazard inventory** (~359 empty-paren decls,
> `PTR`, `mst_Boolean`, incompatible-pointer errors, and the *load-bearing* GCC
> extensions to keep). Read it before starting task 4. **Key rule from it:**
> generated code (`vm.inl`/`prims.inl`/`match.h`) is a build artifact — modernize
> the **generators** (`.def`/`.y`/`.l`), never the generated output.

## Build system (autotools) — how to bootstrap it

Upstream CI (`.travis.yml`) does: `autoreconf -vi && ./configure && make && make
check && make distcheck`. On **Fedora 44 (GCC 16.1.1)** that needs adjustments:

1. **`autoreconf -vfi`** (note the **`-f`** / force). Plain `-vi` dies in
   `autopoint`: *"Some files have been locally modified. Not overwriting … --force
   has not been specified."* Requires `gettext`/`gettext-devel` installed.
2. **Out-of-tree configure** — `mkdir build && cd build && ../configure …`. We do
   this so the container `Makefile` (Bill's template, at repo root) is never
   clobbered by `configure`'s generated `Makefile`. `build/` is gitignored.
3. `make`.

Fedora build deps (Debian→Fedora from `.travis.yml`): `gcc make automake autoconf
libtool gettext-devel gmp-devel libffi-devel libsigsegv-devel readline-devel
ncurses-devel libtool-ltdl-devel gawk m4 texinfo pkgconf-pkg-config zip unzip
gdbm-devel expat-devel sqlite-devel`. (SDL 1.2 / GTK2 are EOL and likely gone on
F44 — keep the optional packages off for the minimal build.)

## The "old C" problem (what Bill couldn't crack) — NOW MODERNIZED to C23

The code *was* **pre-standard / K&R-ish C**: declarations used **empty parens**,
e.g. `static void store_jump ();`. In old C, `foo()` means *"unspecified
arguments"*; **GCC 15/16 default to C23, where `()` means `(void)`**, so every
call like `store_jump(a,b,c)` errored ("too many arguments … expected 0, have 3").

**Task 4 fixed the source so it compiles clean under `-std=gnu2x` (GNU-dialect
C23) — `build.sh` now uses `CFLAGS="-std=gnu2x -fcommon -g -O2"` with NO
`-Wno-error` crutches.** History for reference:

- The *legacy* task-1 stopgap was `-std=gnu17 -fcommon` + `-Wno-error=…` (see the
  archived task-1 doc). That's gone.
- What the C23 fix actually touched (small — the core VM was nearly clean): real
  prototypes for the empty-paren decls (`regex.c` `_()` macro; `i18n.c`;
  `sysdep.h` `SigHandler` `()`→`(int)`); C23 `bool` keyword handling; a few
  incompatible-pointer casts (`iconv`, `expat`). See the archived task-4 doc.
- **KEY RUNTIME LESSON — `mst_Boolean` must stay int-width.** The historical
  `enum {false,true}` is int-sized (4 bytes); the VM stores/passes `mst_Boolean`
  assuming that. Making it a native 1-byte `bool` on C23 *compiled fine but
  corrupted object state at runtime* (gst-doc SIGABRT'd under reflection). Fix:
  `typedef int mst_Boolean` on C23 (true/false are builtin), NOT `bool`. A
  `static_assert(sizeof(mst_Boolean)==sizeof(int))` in `gstpriv.h` now guards it,
  alongside asserts for OOP/word-size/header-layout invariants.
- **`-fcommon` is still on** (undoes GCC-10's `-fno-common`; dropping it — fixing
  the tentative-definition multiple-defs — is a documented follow-up, not done).
- **`-j` is unsafe** (legacy BUILT_SOURCES race); `build.sh` does `make -j` then,
  on failure, a **clean serial rebuild in a fresh dir** (a raced pass leaves
  corrupt artifacts a same-dir retry would reuse → package core-dump). Meson
  (task 5) fixes parallelism properly.

## Container workflow (scaffolded + green — Task 1 done)

Fedora-44 + podman template (`Makefile`/`Dockerfile`/`entrypoint/`). gst is built
**at image-build time** so the image ships a working interpreter:

- `make image` — build the image (gst compiled inside via `entrypoint/build.sh`).
  `USE_EMACS=1` (default) also installs emacs + clang + the C LSP; `USE_EMACS=0`
  for a lean/fast image. Doesn't affect the gst build.
- `make example` — run `entrypoint/example.st` through the shipped gst (smoke test).
- `make shell` — dev shell with the **host repo bind-mounted** over the image copy
  so edits persist to the host. Rebuild inside with `build.sh` (full) or
  `make -C build -j$(nproc)` (fast). The image's prebuilt `build/` is shadowed by
  the mount — intended; `make example` runs *without* the mount.
- `make check` / `make format` / `make image-export|import` — as per template.
- Nested (inside the podman sandbox): pass `PODMAN_RUN_FLAGS=--cgroups=disabled`
  to any run target.

**The proven legacy build recipe** (in `entrypoint/build.sh`): `autoreconf -vfi`
→ out-of-tree `../configure --disable-jit CFLAGS="-std=gnu17 -fcommon -g -O2
-Wno-error=incompatible-pointer-types -Wno-error=implicit-function-declaration
-Wno-error=implicit-int -Wno-error=int-conversion"` → `make -j$(nproc) || make`
(the recursive make isn't `-j`-safe — generated-header races). Builds the VM, the
`gst.im` kernel image, and all ~48 packages green. gst needs
`--image-file=build/gst.im --kernel-directory=kernel` to run outside `build/`.
No format-on-exit trap here (would swamp modernization diffs); `make format` is opt-in.

## Conventions

- Branch **`modernization`**; small commits, build green at each step; commits
  authorized (signing off), local-only.
- Task docs in `tasks/` (roadmap + one per task); archive to
  `tasks/archive/<YYYY>/<MM>/<DD>/` when a task is green, then commit.
