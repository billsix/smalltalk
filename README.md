# GNU Smalltalk — containerized build + modernization

> This is a working overview of an in-progress effort on Bill's fork of GNU
> Smalltalk. For the language/implementation itself, see the upstream **`README`**
> (no extension). For contributor/working notes, see **`CLAUDE.md`**; for the plan
> and status, see **`tasks/roadmap.md`**.

## What this is

GNU Smalltalk is a Smalltalk-80 implementation: a C bytecode VM (`libgst/`) plus a
Smalltalk kernel and packages (`.st`), historically built with autotools and a
GNU `lightning` JIT. This fork is being brought up to a modern toolchain.

## Goals (in order)

1. **Build + run in a container** — Fedora-44 Podman (Bill's project template):
   `make image` / `make shell`, with the autotools build running inside.
2. **Study** the source and build system.
3. **Modernize the C to C23** incrementally (edit → build → test), since the code
   is pre-standard K&R-style C that a current GCC rejects by default.
4. **Migrate the build to Meson.**

## Status

**In progress** (branch `modernization`). Established so far on Fedora 44 / GCC 16:

- Autotools bootstrap works with **`autoreconf -vfi`** (force) + `gettext-devel`.
- `configure` succeeds; the legacy build compiles once the C dialect is pinned
  with **`-std=gnu17 -fcommon`** (GCC's C23 default is what breaks the old K&R
  `foo()` = unspecified-args declarations — see `CLAUDE.md`).
- Currently working through the remaining `libgst/` build failures toward a first
  runnable `gst`.

## Build (target workflow, once scaffolded)

```sh
make image     # build the Fedora-44 dev image
make shell     # dev shell; build runs out-of-tree inside the container
```

(Interpreter-only / `--disable-jit` for the initial minimal build; JIT and
optional packages layered back later.)

## License

GNU Smalltalk is GPL/LGPL — see `COPYING`, `COPYING.LIB`, `COPYING.DOC`.
