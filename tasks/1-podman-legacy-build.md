# Task 1 — Podman build (get the legacy autotools build green)

**Status:** in progress — started 2026-07-10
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

## Notes / findings

- (log build errors + the flags/patches that unblocked them here as I go — this
  is the raw material for task 4's C23 plan.)

## Open questions

- Does the minimal build even need the kernel image regenerated, or does a
  prebuilt image ship? (Determine during configure/make.)
