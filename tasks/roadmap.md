# GNU Smalltalk — containerize, modernize to C23, migrate to Meson

**Status:** in progress — started 2026-07-10 (branch `modernization`)
**Owner:** autonomous (Bill authorized commits on this project; git signing off).
Commits land locally on branch `modernization` (the git server `pi@192.168.0.186`
is unreachable from the container; Bill merges/pulls later).

## Goal

Take Bill's fork of GNU Smalltalk (upstream autotools C VM + Smalltalk kernel)
and: (1) get it building + running in his Fedora-44 Podman template, (2) study
the source, (3) understand the build system, (4) modernize the C to **C23**
incrementally (edit → build → test loop), then (5) replace autotools with
**Meson**.

## The five tasks (Bill's list, ordered)

1. ✅ **Podman build** — containerize in Bill's template and get the *existing*
   (autotools) build to compile + run. **DONE 2026-07-10** — `make image` +
   `make example` green; recipe in `entrypoint/build.sh`. Archived to
   `tasks/archive/2026/07/10/1-podman-legacy-build.md`.
2. ✅ **Study the source** — layout, what kind of C it is (C89/ANSI w/ K&R decls),
   the VM (`libgst/`), kernel/packages (`.st`), JIT (`lightning/`). **DONE
   2026-07-10** → `tasks/archive/2026/07/10/2-study-source.md` (architecture map +
   C-modernization hazard inventory).
3. ✅ **Understand the build system** — autoconf/automake/libtool flow, how the
   kernel `.st` gets compiled and the image (`gst.im`) generated. **DONE
   2026-07-10** → `tasks/archive/2026/07/10/3-build-system.md` (codegen wiring,
   image bootstrap, packages/.star, custom m4 layer, Meson-migration plan).
4. ✅ **Modernize to C23** — **DONE 2026-07-10** → whole build compiles clean under
   `-std=gnu2x` (no `-Wno-error`), `make image`/`example`/`gst-doc` green; plus a
   C23 idiom pass (static_assert invariants, `[[fallthrough]]`). Archived
   `tasks/archive/2026/07/10/4-c23-modernization.md`. **Follow-up proposals** (in
   that doc, need Bill's call): `nullptr` sweep (757 sites); `ATTRIBUTE_*` →
   `[[gnu::…]]`; fixed-underlying-type enums; drop `-fcommon`; full `mst_Boolean`→
   `bool` width-audit. Key lesson: `mst_Boolean` must stay **int-width** — a 1-byte
   `bool` corrupted VM state at runtime (gst-doc crash); a `static_assert` now
   guards it.
5. **Migrate to Meson** — port the autotools logic to `meson.build`; drop
   autotools. → doc when reached. (in progress)

Work each task on its own `tasks/<n>-*.md`, get it green, **archive** to
`tasks/archive/<YYYY>/<MM>/<DD>/`, **commit**, then next.

## Intel already gathered (2026-07-10 probe, Fedora 44)

- **GCC is 16.1.1** — very strict; the old-C fight (task 4) will be real.
- `autoreconf -vi` fails first in **autopoint**: *"Some files have been locally
  modified. Not overwriting … --force has not been specified."* → bootstrap must
  use **`autoreconf -vfi`** (force) and have **`gettext`/`gettext-devel`** installed.
- So even the *legacy* build (task 1) is a two-front fight: get autotools to
  bootstrap, THEN survive GCC 16. For task 1 the aim is a **minimal interpreter
  `gst`**: `--disable-jit`, optional packages (SDL/GTK/SQL) off; layer back later.
- Debian→Fedora dep mapping (from `.travis.yml`): readline-devel, ncurses-devel,
  gmp-devel, gdbm-devel, libffi-devel, libsigsegv-devel, libtool-ltdl-devel,
  expat-devel, sqlite-devel, gnutls-devel, texinfo, gawk, pkgconf, zip/unzip,
  automake/autoconf/libtool, gettext-devel. (SDL 1.2 / GTK2 may be dropped on
  Fedora 44 — keep them off for the minimal build.)

## Cross-cutting decisions

- **Out-of-tree autotools build** (`build/` dir) so the container `Makefile`
  (Bill's template, at repo root) is never overwritten by `configure`'s generated
  `Makefile`. `build/` gitignored.
- Container files (`Dockerfile`, `Makefile`, `entrypoint/`) live at repo root per
  the template; the actual autotools build runs inside the container.
- Verify builds **nested** (`--cgroups=disabled` on inner `podman run`).
