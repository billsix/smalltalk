# GNU Smalltalk — containerize, modernize to C23, migrate to Meson

**Status:** ✅ **ALL 5 TASKS DONE** — 2026-07-10/11 (branch `modernization`)

**Owner:** autonomous (Bill authorized commits on this project; git signing off).
Commits land locally on branch `modernization` (the git server `pi@192.168.0.186` is
unreachable from the container; Bill merges/pulls later).

**Final state:** GNU Smalltalk builds + runs in Bill's Fedora-44 Podman template; the C
is modernized to C23 (`-std=gnu2x`, no crutches); the build system is **Meson**
(autotools deleted); `make image` / `make check` (43/43 regression tests) /
`make example` all green. Optional follow-ups are noted per task below + in the archived
task-4/5 docs (C23 idiom sweeps, snprintfv port-vs-replace, `.star` gating). JIT is N/A
on x86-64.

## Goal

Take Bill's fork of GNU Smalltalk (upstream autotools C VM + Smalltalk kernel) and: (1)
get it building + running in his Fedora-44 Podman template, (2) study the source, (3)
understand the build system, (4) modernize the C to **C23** incrementally (edit → build
→ test loop), then (5) replace autotools with **Meson**.

## The five tasks (Bill's list, ordered)

1. ✅ **Podman build** — containerize in Bill's template and get the *existing*
   (autotools) build to compile + run. **DONE 2026-07-10** — `make image` +
   `make example` green; recipe in `entrypoint/build.sh`. Archived to
   `tasks/archive/2026/07/10/podman-legacy-build.md`.
2. ✅ **Study the source** — layout, what kind of C it is (C89/ANSI w/ K&R decls), the VM
   (`libgst/`), kernel/packages (`.st`), JIT (`lightning/`). **DONE 2026-07-10** →
   `tasks/archive/2026/07/10/study-source.md` (architecture map + C-modernization hazard
   inventory).
3. ✅ **Understand the build system** — autoconf/automake/libtool flow, how the kernel
   `.st` gets compiled and the image (`gst.im`) generated. **DONE 2026-07-10** →
   `tasks/archive/2026/07/10/build-system.md` (codegen wiring, image bootstrap,
   packages/.star, custom m4 layer, Meson-migration plan).
4. ✅ **Modernize to C23** — **DONE 2026-07-10** → whole build compiles clean under
   `-std=gnu2x` (no `-Wno-error`), `make image`/`example`/`gst-doc` green; plus a C23
   idiom pass (static_assert invariants, `[[fallthrough]]`). Archived
   `tasks/archive/2026/07/10/c23-modernization.md`. **Follow-up proposals** (in that
   doc, need Bill's call): `nullptr` sweep (757 sites); `ATTRIBUTE_*` → `[[gnu::…]]`;
   fixed-underlying-type enums; drop `-fcommon`; full `mst_Boolean`→ `bool` width-audit.
   Key lesson: `mst_Boolean` must stay **int-width** — a 1-byte `bool` corrupted VM
   state at runtime (gst-doc crash); a `static_assert` now guards it.
5. ✅ **Migrate to Meson** — **DONE (shipped) 2026-07-11.** `meson.build` (+ per-dir
   ones) build config.h, the genbc/genvm/genprims codegen, libgst, gst/gst-tool, gst.im,
   70 `.star` packages, and 7 C-extension modules; `meson install` yields a
   standalone-running installed gst. **`build.sh`/Dockerfile now build via Meson**
   (`make image` green), so Meson is the shipped build, and the **autotools files are
   deleted** (84: configure.ac, all Makefile.am, build-aux/\*.m4 — `make image` verified
   green without them; Bill authorized 2026-07-11). Details in
   `tasks/archive/2026/07/11/meson-migration.md`. Remaining/optional: JIT (N/A on
   x86-64), `.star` gating to the enabled 53, snprintfv port-vs-replace.

Work each task on its own `tasks/<slug>.md`, get it green, **archive** to
`tasks/archive/<YYYY>/<MM>/<DD>/`, **commit**, then next.

## Where things live now (post-completion)

- **Build:** `meson.build` (+ `libgst/`, `snprintfv/`, `packages/`, `tests/`) and
  `build-aux-meson/` helpers. `entrypoint/build.sh` = `meson setup` + `meson compile`.
  Autotools is gone. See `CLAUDE.md` for the build-system rundown.
- **Container:** `Dockerfile`/`Makefile`/`entrypoint/` at repo root per Bill's template.
  `make image`/`shell`/`example`/`check`/`format`. Nested runs auto-apply
  `--cgroups=disabled` where the cgroup tree is read-only via `PODMAN_RUN_FLAGS` (keyed
  on `NESTED_PODMAN=1`).
- **Full detail** is in the archived task docs under `tasks/archive/2026/07/{10,11}/` —
  including the historical autotools intel (GCC-16 `-std` fight, `autoreconf -vfi`, the
  codegen/image bootstrap) that drove the migration.
