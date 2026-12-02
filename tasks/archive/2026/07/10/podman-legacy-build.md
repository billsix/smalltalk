# Podman build (get the legacy autotools build green)

**Status:** DONE — 2026-07-10 (green `make image` + `make example`)

**Roadmap:** [[roadmap]] task 1 of 5

## Goal

Containerize GNU Smalltalk in Bill's Fedora-44 Podman template and get the
*existing* autotools build to compile and produce a runnable `gst` (interpreter,
minimal features). This is the foundation the later tasks (study, C23, Meson)
build on. Definition of done: `make image` builds, and inside the container a
minimal build yields a `gst` that evaluates a Smalltalk expression.

## Plan

### Scaffold (Bill's template)
- [ ] `Dockerfile` — Fedora 44 base, dnf-cache idiom, `ARG USE_EMACS=0`, install
      the build toolchain + deps (autotools, gettext-devel, libtool, gmp-devel,
      libffi-devel, libsigsegv-devel, readline-devel, ncurses-devel,
      libtool-ltdl-devel, gawk, m4, texinfo, pkgconf, zip/unzip, gdbm-devel).
- [ ] `Makefile` — template targets (`help`/`image`/`shell`/`format`,
      `image-export`/`import`, `PODMAN_RUN_FLAGS`, `USE_EMACS`/`ELPA_MOUNT`).
- [ ] `entrypoint/` — `shell.sh` (cd + exec bash), `buildDebug.sh`-style build
      script (autoreconf → out-of-tree configure → make), `format.sh`,
      `dotfiles/.emacs.d/` (smalltalk-mode).
- [ ] `.gitignore` — `build/`, autotools generated files, `*.im`, tar artifacts.

### Get the build green (the fight)
- [ ] **Bootstrap:** `autoreconf -vfi` (force — fixes the autopoint "locally
      modified" abort) with `gettext-devel` present.
- [ ] **Configure:** out-of-tree — `mkdir build && cd build && ../configure
      --disable-jit <--without optional pkgs>`. Capture what it enables/needs.
- [ ] **Compile:** `make`. Expect GCC-16 hard errors from the old C. For task 1,
      get past them with the *least invasive* toolchain flags (e.g.
      `CFLAGS='-std=gnu89 -fcommon -Wno-error=implicit-function-declaration
      -Wno-error=implicit-int -Wno-error=incompatible-pointer-types
      -Wno-error=int-conversion'`) — real source modernization is **task 4**, not
      here. Record every error class seen (feeds task 4's plan).
- [ ] **Run:** `gst` evaluates e.g. `Transcript showCr: 'hello'`. Wire a
      `make example` smoke test.

## Notes / findings (running log, Fedora 44 / GCC 16.1.1)

Progress via throwaway-container probes (copy source, autoreconf, out-of-tree
configure, make); each fix moves the wall further:

1. `autoreconf -vi` → **autopoint aborts** ("locally modified … --force not
   specified"). Fix: **`autoreconf -vfi`** + `gettext-devel` installed. ✓
2. `configure --disable-jit` → **succeeds** (creates Makefiles, config.h). ✓
3. First `make` wall: **23× "too many arguments to function … expected 0"** in
   `lib-src/regex.c` — pre-standard K&R empty-paren decls vs GCC's C23 default.
   Fix (legacy): **`CFLAGS='-std=gnu17 -fcommon -g -O2'`** on configure. ✓
   → this is the crux of Bill's "old C standard" and the core of task 4.
4. Next wall: **`bison: command not found`** at `YACC genpr-parse.c` in `libgst/`
   (parser regenerated because autoreconf touched timestamps). Fix: add **`bison`
   + `flex`** to deps. (probing…)

5. Next wall (optional pkg): `packages/iconv/iconv.c:85` **"passing argument 2 of
   'iconv' from incompatible pointer type"** — glibc's `iconv` wants
   `char **restrict`, the code passes `const char **`. GCC 14+ makes
   `-Wincompatible-pointer-types` a **hard error by default**; `-std=gnu17`
   doesn't demote it. Fix (legacy): add **`-Wno-error=incompatible-pointer-types`**
   (plus `-Wno-error=implicit-function-declaration -Wno-error=implicit-int
   -Wno-error=int-conversion` for the same class elsewhere). → with these,
   **the FULL `make` goes green (VM + kernel image + all ~48 packages), exit 0.** ✓
   `build/gst` runs and prints "GNU Smalltalk version 3.2.92". (`-e` isn't a flag
   in this old version; gst reads code from stdin or a `.st` file.)
6. Baking into the Dockerfile, the **cold `-j$(nproc)` build races and dies** in
   `all-recursive` (serial probe was fine). The legacy recursive make has
   undeclared deps: generated headers (`vm.inl`, `prims.inl`, `match.h` from
   `genvm`/`genprims`/`genbc`) vs the units that `#include` them. Fix in
   `build.sh`: **`make -j$(nproc) || make`** (parallel for speed, serial pass
   finishes it). Real parallel-safe deps → a build-system ([[build-system]]/[[meson-migration]]) concern.

**Proven legacy recipe (Fedora 44 / GCC 16, interpreter-only):**
`autoreconf -vfi` → out-of-tree `../configure --disable-jit
CFLAGS="-std=gnu17 -fcommon -g -O2 -Wno-error=incompatible-pointer-types
-Wno-error=implicit-function-declaration -Wno-error=implicit-int
-Wno-error=int-conversion"` → `make -j$(nproc) || make`.

**Deps needed:** gcc make automake autoconf libtool libtool-ltdl-devel
gettext-devel bison flex gmp-devel libffi-devel libsigsegv-devel readline-devel
ncurses-devel gdbm-devel expat-devel sqlite-devel gawk m4 texinfo
pkgconf-pkg-config zip unzip. (Plus gdb/git/tmux/which for the dev shell; emacs +
clang + clang-tools-extra only when USE_EMACS=1.)

7. **Running gst outside the build dir** → *"gst: couldn't load system file
   'Builtins.st' ... image bootstrap failed, use option --kernel-directory"*. The
   build produces `build/gst.im` (a 4 MB compiled kernel image) and `build/gst`
   (a libtool wrapper). Run from CWD=build, gst finds `gst.im` automatically; from
   anywhere else it can't. Fix in `entrypoint.sh`: pass
   **`--image-file=$BUILD/gst.im --kernel-directory=$SRC/kernel`** so it bootstraps
   regardless of CWD. `make example` then renders the full program. ✓

## Outcome (done)

`make image` builds the Fedora-44 image (gst compiled at image-build time via
`entrypoint/build.sh`); `make example` runs `entrypoint/example.st` through the
shipped gst and prints correct results (factorial, inject:into:, collect:).
Verified nested with `PODMAN_RUN_FLAGS=--cgroups=disabled`. Scaffold committed:
`Dockerfile`, `Makefile`, `entrypoint/{build,shell,entrypoint,format}.sh` +
`example.st`, emacs dotfiles, `.clang-format`, `.dockerignore`, `.gitignore`.

Deliberately **no format-on-exit trap** (unlike other template projects): auto
clang-format over the legacy tree would swamp the C23 modernization diffs. `make
format` is opt-in.

## Answered questions

- *Kernel image regenerated or shipped?* — The build **generates** `build/gst.im`
  from `kernel/*.st` using the freshly built gst (bootstrap). No prebuilt image is
  shipped; gst needs `--image-file` + `--kernel-directory` (or CWD=build) to find
  it. Feeds the build-system study ([[build-system]]).
- *Parallelism?* — The recursive make is **not `-j`-safe** (generated-header
  races); `build.sh` does `-j || serial`. A real fix belongs to the Meson migration ([[meson-migration]]).
