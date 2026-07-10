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

**Task 1 done** (branch `modernization`) — it builds and runs in a container on
Fedora 44 / GCC 16:

- Autotools bootstrap works with **`autoreconf -vfi`** (force) + `gettext-devel`.
- The legacy build compiles once the C dialect is pinned with **`-std=gnu17
  -fcommon`** and the GCC-14+ pointer/implicit hard-errors are demoted with
  `-Wno-error=…` (GCC's C23 default is what breaks the old K&R `foo()` =
  unspecified-args declarations — see `CLAUDE.md`).
- `make image` ships a working `gst`; `make example` evaluates a Smalltalk program.
- Next: study the source (Task 2), the build system (Task 3), C23 modernization
  (Task 4), Meson migration (Task 5).

## Build

```sh
make image     # build the Fedora-44 image (gst compiled inside)
make example   # smoke test: run entrypoint/example.st through the shipped gst
make shell     # dev shell; host repo mounted, rebuild inside with build.sh
```

Interpreter-only (`--disable-jit`) for now; the JIT is layered back later. Inside
the podman sandbox add `PODMAN_RUN_FLAGS=--cgroups=disabled` to run targets.

## License

GNU Smalltalk is GPL/LGPL — see `COPYING`, `COPYING.LIB`, `COPYING.DOC`.
