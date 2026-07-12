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
- **Build:** **Meson** — `meson.build` (+ `libgst/`, `snprintfv/`, `packages/`) and
  `build-aux-meson/` helpers (autotools was removed — see the build section below).
- **Editor:** `smalltalk-mode.el` (the Emacs mode ships in-tree).

> **In-depth architecture study:** `tasks/archive/2026/07/10/2-study-source.md` —
> the VM layering, the OOP/generational-GC object model, the token-threaded
> computed-`goto` interpreter, the `gst.im` cold-build bootstrap, the `.def`→`.inl`
> codegen, and the **C-modernization hazard inventory** (~359 empty-paren decls,
> `PTR`, `mst_Boolean`, incompatible-pointer errors, and the *load-bearing* GCC
> extensions to keep). Read it before starting task 4. **Key rule from it:**
> generated code (`vm.inl`/`prims.inl`/`match.h`) is a build artifact — modernize
> the **generators** (`.def`/`.y`/`.l`), never the generated output.

## Build system — **Meson** (task 5 migration; autotools is gone)

The build was **migrated from autotools to Meson** and the autotools files
(`configure.ac`, all `Makefile.am`, `build-aux/*.m4`) were **deleted** (2026-07-11).
`meson.build` (top level) + `libgst/meson.build`, `snprintfv/meson.build`,
`packages/meson.build` do everything:

- generate `config.h` (mirrors what autoconf produced for this platform) and
  snprintfv's `compat.h` (via `snprintfv/gen-compat.sh`, from `compat.in`);
- build the `genbc`/`genvm`/`genprims` codegen tools and run them → `vm.inl`,
  `prims.inl`, `match.h` (explicit `custom_target` deps → **`-j`-safe**, unlike the
  old autotools BUILT_SOURCES race);
- build `lib-src` + `snprintfv` (static libs), `libgst` (shared), `gst`/`gst-tool`,
  the `gst.im` base image, the 70 `.star` package archives (`build-aux-meson/
  build-star.sh`), and the C-extension modules (iconv/digest/i18n/netlink/sqlite/
  gdbm/xmlparser `.so`);
- `meson install` lays out bin/lib/imagedir/pkgdatadir/moduledir (+ `.star`/modules/
  gst.im via `build-aux-meson/install-extras.sh`); the installed gst runs standalone.

**How to build:** `entrypoint/build.sh` does `meson setup build-meson` (once) +
`meson compile -C build-meson`. Interactively, just `meson compile -C build-meson`
after an edit (fast, parallel-safe). `--disable-jit` equivalent is the default
(config.h has no `ENABLE_JIT_*`); JIT is N/A on x86-64.

Deps (Dockerfile): `gcc make meson ninja-build gperf bison flex gawk m4
libtool-ltdl-devel gmp-devel libffi-devel libsigsegv-devel readline-devel
ncurses-devel gdbm-devel expat-devel sqlite-devel zip pkgconf-pkg-config`.

> Full migration record: `tasks/5-meson-migration.md` (milestones 1–8). Open
> follow-ups: `.star` gating to the enabled 53, snprintfv port-vs-replace, and the
> C23 idiom proposals in the task-4 doc.

## The "old C" problem (what Bill couldn't crack) — NOW MODERNIZED to C23

The code *was* **pre-standard / K&R-ish C**: declarations used **empty parens**,
e.g. `static void store_jump ();`. In old C, `foo()` means *"unspecified
arguments"*; **GCC 15/16 default to C23, where `()` means `(void)`**, so every
call like `store_jump(a,b,c)` errored ("too many arguments … expected 0, have 3").

**Task 4 fixed the source so it compiles clean under `-std=gnu2x` (GNU-dialect
C23) — the Meson build uses `c_std=gnu2x` + `-fcommon` with NO `-Wno-error`
crutches.** History for reference:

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
- **Parallelism is safe now.** The old autotools build had a BUILT_SOURCES `-j`
  race (generated headers vs the units that include them); the **Meson** build
  declares those `custom_target` deps explicitly, so `meson compile` is fully
  `-j`-safe — no serial fallback.
- The C dialect (`c_std=gnu2x`) + `-fcommon` are set in `meson.build`, not build.sh.

## Container workflow (scaffolded + green — Task 1 done)

Fedora-44 + podman template (`Makefile`/`Dockerfile`/`entrypoint/`). gst is built
**at image-build time** so the image ships a working interpreter:

- `make image` — build the image (gst compiled inside via `entrypoint/build.sh`).
  `USE_EMACS=1` (default) also installs emacs + clang + the C LSP; `USE_EMACS=0`
  for a lean/fast image. Doesn't affect the gst build.
- `make example` — run `entrypoint/example.st` through the shipped gst (smoke test).
- `make shell` — dev shell with the **host repo bind-mounted** over the image copy
  so edits persist to the host. Rebuild inside with `build.sh` (full) or
  `meson compile -C build-meson` (fast). The image's prebuilt `build-meson/` is
  shadowed by the mount — intended; `make example` runs *without* the mount.
- `make format` / `make image-export|import` — as per template.
- Nested (inside the podman sandbox): pass `PODMAN_RUN_FLAGS=--cgroups=disabled`
  to any run target.

**The build** (`entrypoint/build.sh`) is now `meson setup build-meson` (once) +
`meson compile -C build-meson` — see the Meson build-system section above. gst runs
outside the build dir via `--image-file=build-meson/gst.im
--kernel-directory=kernel` (the `entrypoint.sh` used by `make example`).
No format-on-exit trap here (would swamp modernization diffs); `make format` is opt-in.

## Conventions

- Branch **`modernization`**; small commits, build green at each step; commits
  authorized (signing off), local-only.
- Task docs in `tasks/` (roadmap + one per task); archive to
  `tasks/archive/<YYYY>/<MM>/<DD>/` when a task is green, then commit.
