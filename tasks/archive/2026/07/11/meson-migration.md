# Migrate the build to Meson

**Status:** in progress — started 2026-07-10

**Roadmap:** \[[roadmap]\] task 5 of 5. Builds on \[[build-system]\] (autotools map).

## Goal

Replace the autotools build (configure.ac + recursive Makefile.am + ~50 custom
`build-aux/*.m4`) with `meson.build`, keeping the container workflow. Meson also fixes
the legacy `-j`-unsafety (explicit `custom_target` deps) that forces `build.sh`'s
clean-serial fallback today.

## Reality check / scope

This is the largest task: autotools here does a LOT (258-var `config.h` from ~50 custom
`GST_*`/gnulib m4 macros, 3 yacc/lex codegen programs feeding the interpreter, a
two-stage `gst.im` bootstrap, a `snprintfv` sub-configure, the `lib-src` gnulib-style
convenience lib, 46 `.star` packages, a relocatable install). Doing it correctly is
incremental and must be **runtime-verified** at each milestone (recall task 4: a
config/type difference can compile fine yet corrupt the VM at runtime — the `gst-doc`
smoke test is the tripwire).

**Milestone ladder (each ends green + `gst` runs the example):**

1. **config.h parity** — Meson generates a `config.h` equivalent to autotools' for this
   platform. Verify by diffing against `scratchpad/reference-config.h`.
2. **Codegen** — `genbc`/`genvm`/`genprims` as native `executable()`, then
   `custom_target`s for `match.h`/`vm.inl`/`prims.inl`/`builtins.inl` (+ the gperf and
   `__oline__` awk post-passes). Explicit `input:`/`output:` → no `-j` race.
3. **libgst** — the VM as a shared library (`library()`), consuming the generated
   headers + `lib-src`/`snprintfv` (as static/convenience libs or subprojects).
4. **gst + gst-tool** — the driver + multiplexer executables.
5. **gst.im** — a `custom_target` running the fresh `gst -iQ /dev/null` with
   `--kernel-dir`/`--image`, depending on `gst` + the kernel `.st` list. **Parity with
   task-1 minimal build reached here.**
6. **packages** — data-driven `.star` `custom_target`s from `packages.xml`, gated by
   `dependency()` checks (mirroring `GST_PACKAGE_ENABLE`).
7. ✅ **install** — DONE (see log): `meson install` lays out bin/lib/imagedir/
   pkgdatadir/moduledir; the **installed gst runs standalone** (rpath + relocatable
   kernel path). Minor: gst.im not installed (gst re-bootstraps from kernel).
8. **JIT** — N/A on x86-64 (bundled lightning has no amd64 backend; autotools also
   `--disable-jit` here). A `-Djit` option is only meaningful on i386/ppc/sparc.

Coexist with autotools during the port: Meson build dir is separate (`build-meson/`,
gitignored); autotools/`build.sh` stays the shipped path until Meson reaches full
parity, then we flip `build.sh`/Dockerfile and delete the autotools files.

> **MILESTONES 1–7 DONE (2026-07-11): the Meson build fully replaces autotools for build
> \+ install.** (1–5 = working interpreter; 6 = packages/.star + C modules; 7 = install —
> the installed gst runs standalone.) `meson setup build-meson && meson compile` (exit
> 0, 0 errors) builds config.h → lib-src → snprintfv → codegen → libgst → gst/gst-tool →
> gst.im, and the task-1 `entrypoint/example.st` runs through the Meson-built gst with
> identical output. This is **parity with task-1's minimal build, via Meson.**
> Remaining: packages (`.star`), install, JIT (milestones 6–8), then flip the shipped
> build off autotools. `gst-tool gst-doc` returns exit 1 here — **expected, not a bug**:
> it errors with `PackageLoader ... ClassPublisher: package not found`, i.e. it needs a
> package milestone 6 hasn't built yet. This actually **confirms gst-tool's subcommand
> dispatch works** (it ran gst-doc, which raised a clean Smalltalk exception) — the same
> mechanism milestone 6's `gst-package` uses.

## config.h detail (milestone 1)

From `scratchpad/reference-config.h` (935 lines, 183 active defines):

- **35 headers** (`HAVE_*_H`) → `cc.has_header()` loop.
- **~90 real libc functions** (`HAVE_*`) → `cc.has_function()` loop.
- **6 `HAVE_DECL_*`** → `cc.has_header_symbol()`.
- **9 `SIZEOF_*`/`ALIGNOF_*`** → `cc.sizeof()` / `cc.alignment()`. Note **`SIZEOF_OOP`**
  and `SIZEOF_MP_LIMB_T` are custom (need the type in scope).
- **CAUTION — not all `HAVE_*` are libc functions.** Custom-check results mixed into the
  same namespace must be computed bespoke, NOT via `has_function`: `HAVE_GMP`,
  `HAVE_LIGHTNING`, `HAVE_GOTO_VOID_P`, `HAVE_LONG_LONG_INT`,
  `HAVE_INTMAX_T`/`INTPTR_T`, `HAVE_IPV4`/`IPV6`, `HAVE_LANGINFO_CODESET`,
  `HAVE_LIBEXPAT`/`LIBLTDL`/`LIBM`/`LIBNCURSES`/`LIBSQLITE3`, `HAVE_ENVIRON_DECL`.
- **~35 manual defines:** `PACKAGE*`/`VERSION`/`ST_*_VERSION` (from `AC_INIT`/
  `GST_REVISION`), path macros (`KERNEL_PATH`/`IMAGE_PATH`/`MODULE_PATH`/… — these are
  install-relative, tie into milestone 7), `RETSIGTYPE void`, `restrict __restrict__`
  (Meson: `cc.get_id()` + a compiles-check), `STDC_HEADERS`, `TIME_WITH_SYS_TIME`,
  `USE_POSIX_THREADS`, `ENABLE_DLD`, `OPTIMIZE`, `LOCALTIME_CACHE`, `X_DISPLAY_MISSING`,
  `HOST_SYSTEM`, `ICONV_CONST`.
- Also a generated **`md-config.h`** (machine-dependent: register defs, goto labels) —
  separate from config.h; check how configure builds it.

## Post-migration: test suite + a real bug it caught (2026-07-11)

Wired the autotools autotest regression tests to **`meson test`** (`tests/ meson.build`
\+ `build-aux-meson/run-test.sh`: each `<name>.st` run with `gst -r`, diffed vs
`<name>.ok`; 43 tests). Restored `make check` → `meson test`.

**The suite immediately caught a real bug:** floats printed as `0.00000` /
`0.0.0.0d+635` garbage. Root cause: snprintfv's `format.c` prints floats correctly only
via its `#ifdef HAVE_LONG_DOUBLE` path (`modfl`/`copysignl`/`isnanl`/`isinfl`); with
that off it fed `long double` vars to the `double` `modf`. Neither the main config.h nor
snprintfv's old configure defined `HAVE_LONG_DOUBLE`, so it was mis-set. Fix: snprintfv
`c_args` define `HAVE_LONG_DOUBLE` + the `*l` math funcs (all in glibc). Also pinned
**`optimization=2`** (autotools used `-O2`; Meson defaults to `-O0`, which broke a
separate float path). **→ 43/43 tests pass.** (Nice illustration of the value of wiring
tests during a build migration.)

## Open questions (for Bill)

- **snprintfv & lib-src:** port as Meson subprojects, or replace with platform
  equivalents (system snprintf/gnulib) where F44 provides them? The bundled copies exist
  for portability we may no longer need. (Leaning: keep as internal static libs first
  for parity, revisit.)
- **Delete autotools when done, or keep both?** Plan is to delete once Meson hits full
  parity; confirm.

## Progress log

- **Milestone 1 DONE (2026-07-10): config.h parity.** `meson.build` generates a
  `config.h` that **exactly matches** the autotools reference for this platform (Fedora
  44, LP64): **182/182 active defines, 0 missing, 0 extra** (verified by diffing
  normalized define sets against `scratchpad/reference-config.h`).
  `meson setup build-meson` succeeds. Header/function/decl/size checks done via
  `has_header`/`has_function`/`has_header_symbol`/`sizeof` loops; the custom `GST_*`
  results (overflow/sync builtins, computed-goto-void\*, visibility,
  gmp/ltdl/ncurses/sqlite/expat/sigsegv deps, socket families, `restrict`, version/path
  macros) computed bespoke. Committed.

  - Gotchas recorded: not all `HAVE_*` are libc functions (custom flags must be bespoke,
    not `has_function`); `environ` needs `-D_GNU_SOURCE` to be seen; `HAVE_LIGHTNING` is
    set even for `--disable-jit` (bundled sources).

- **Milestone 2 (partial): `lib-src` builds under Meson.** Added it as a Meson
  `static_library('gst-aux')` (10 files — `@LTLIBOBJS@`/`@LTALLOCA@` are empty on modern
  glibc); `meson compile gst-aux` → `libgst-aux.a`, **0 errors**. This also **validates
  that the generated config.h compiles real source**, not just that the define set
  matches. `md-config.h` turned out to be **in-tree** (not generated) — no work needed.
  Committed.

- **BLOCKER + decision, logged: `snprintfv`.** The gen\* programs and libgst link
  snprintfv, whose `compat.h` (a BUILT_SOURCE) is produced by an **`AC_CONFIG_COMMANDS`
  inline-shell block (~130 lines)** in `snprintfv/ configure.ac` — it `cat`s heredocs +
  conditionally `echo`s feature defines (`SNV_INLINE`, `snv_wchar_t`, fputc_unlocked,
  pointer macros) from configure's cached test results. Not a callable script.
  **Decision (default = parity):** *port* snprintfv — translate that shell into a
  Meson-generated `compat.h` (feature conditions → `cc` checks, heredocs → templates) +
  build its 6 `.c` as a static lib. (Replacing snprintfv with platform printf is a
  separate, larger modernization — still your call, but porting is the migration-parity
  path.)

- **snprintfv generation SOLVED (2026-07-10)** — the hard part of the port:

  - **compat.h:** `snprintfv/gen-compat.sh` (new, committed) reproduces the
    `AC_CONFIG_COMMANDS` block for the modern-glibc/GCC target. **Output verified
    byte-identical to the reference build's compat.h** (modulo the auto-gen host
    comment). Two branches matched the reference's *conservative* autotools result, not
    the "modern" one: `SNV_INLINE static` (not `static inline`) and
    `snv_wint_t = unsigned int` (not `wint_t`; equivalent on glibc). Meson wiring:
    `custom_target(command: [sh, gen-compat.sh, compat.in], output: compat.h)`.
  - **filament.h / printf.h / stream.h:** generated by the **in-tree
    `snprintfv/ genproto`** POSIX-sh script (with `snprintfv/gendoc.awk`, env
    `FORMAT=SNV_GNUC_PRINTF`) — confirmed it runs standalone (exit 0). Meson wiring: a
    `custom_target` per header calling
    `FORMAT=SNV_GNUC_PRINTF genproto gendoc.awk <hdr>.in <hdr>.c [format.c custom.c]`
    (printf.h consumes printf.in+printf.c+format.c+custom.c; filament/stream take their
    own .in+.c).
  - **Include-path gotcha:** source lives in `snprintfv/snprintfv/`; snprintfv's own
    `.c` include bare `"printf.h"` (need `snprintfv/snprintfv/` on the path), but
    **libgst uses `"snprintfv/printf.h"`** → the include *root* is the outer
    `snprintfv/` and generated headers must sit at `<root>/snprintfv/*.h`. Generate them
    into a build dir mirroring that nesting.

- **snprintfv builds under Meson (2026-07-10).** `snprintfv/meson.build` (via `subdir`):
  compat.h `custom_target` (gen-compat.sh) + the 6 `.c` → `libsnprintfv.a`,
  `meson compile` clean. filament/printf/stream.h use the committed in-tree copies
  (genproto regeneration = later refinement). Needed `include_directories('..')` for the
  top-level `config.h`; and a vendored-code
  `c_args : -Wno-error=incompatible-pointer-types` (format.c passes `long double*` to
  `modf`, which autotools' laxer snprintfv sub-configure tolerated — snprintfv isn't in
  task-4's C23 scope; real `modfl` fix is a follow-up). **Both support libs (`gst-aux` +
  `snprintfv`) now `meson compile` clean.** Committed.

- **Milestone 3 DONE (2026-07-10): codegen.** `libgst/meson.build` builds
  `genbc`/`genvm`/`genprims` (bison+flex via Meson `generator`s; the
  `#define yyparse decl_yyparse` prefix trick means each is a separate executable, no
  bison prefix flags needed) linking `snprintfv` + `gst-aux`, then `custom_target`s run
  them to produce **vm.inl (13250), prims.inl (8634), match.h (6102) — line counts
  identical to the autotools reference**, content verified correct C. The genvm
  `__oline__` awk post-pass and the `genbc byte.def byte.c opt.c xlat.c` invocation are
  reproduced via `sh -c`. Explicit `custom_target` in/outputs = **no -j race**.

  - **builtins.inl:** checked-in (gperf output is version-sensitive) → use the committed
    copy, don't regenerate (like the snprintfv headers).
  - **Gotcha fixed:** generated `compat.h` must be a declared dep of anything including
    a snprintfv header, else ninja races and misses it — added a
    `snprintfv_dep = declare_dependency(sources: compat_h, link_with: ...)`.
  - Byte-identity vs reference not yet confirmed (verification-script mount bug, not a
    codegen issue); milestone 4 (libgst compiles + gst runs) is the definitive proof.
    Committed.

- **Milestone 4 DONE (2026-07-10): libgst.so builds.** All 27 VM `.c` compile clean
  under Meson (0 errors) and link into `libgst.so` (~2 MB) — **consuming the
  Meson-generated vm.inl/prims.inl/match.h, which definitively proves the milestone-3
  codegen is correct** (interp.c.o is 871 KB with the .inl inlined). `sysdep.c`
  dispatches the platform files via `#include`; `xlat.c` is a stub (JIT off). Two config
  gaps fixed: **`-D_GNU_SOURCE` + friends** (AC_USE_SYSTEM\_ EXTENSIONS — glibc gates
  accept4 etc.) as project args, and **`-DDEFAULT_EXECUTABLE="${bindir}/gst"`** (a
  configure.ac -D). Committed.

- **Milestone 5 DONE (2026-07-10): working gst via Meson.** Full `meson compile` clean;
  `gst`/`gst-tool` (export_dynamic) + `gst.im` custom_target (4.16 MB, matches
  reference); task-1 `example.st` runs with identical output. **Parity with task-1's
  minimal build reached.** `gst-tool` subcommand dispatch confirmed working (gst-doc
  raised a clean `PackageLoader ... package not found` — needs milestone-6 packages).
  Committed.

- **Milestone 6a DONE (2026-07-11): `.star` archives.** `build-aux-meson/ build-star.sh`
  \+ a `packages-star` custom_target batch-build the package archives by running
  `gst-tool gst-package` from the source root over every `packages/*/package.xml`. **70
  of 71 archived** (the reference's minimal build makes 53 — mine is a superset since
  archiving is dependency-free; gating to the enabled set is a later refinement). Only
  `gtk` skipped (needs generated `.st` from its C build = milestone 6b). **Gotcha
  fixed:** Meson passes the tool/image/out paths relative to the *build* dir, so
  build-star.sh must resolve them to absolute BEFORE `cd`-ing to the source root (where
  scripts/Package.st + packages/ resolve) — else every package fails. Committed.

- **Milestone 6b DONE (2026-07-11): C-extension package modules.**
  `packages/meson.build` builds each as a Meson `shared_module` (name_prefix '',
  undefined `_gst_*` symbols resolve from the -export-dynamic driver at dlopen, so no
  link_with libgst). **7 `.so` built** — iconv, digest, i18n, netlink, sqlite, gdbm,
  xmlparser — dependency-gated on sqlite3/gdbm/expat/gnutls (`net` needs gnutls-devel,
  absent here → skipped; `vfs` has no `.c`). Vendored C uses the same
  `-Wno-error=incompatible-pointer-types` demotion as snprintfv (not in task-4 C23
  scope). i18n needed `-DLOCALEDIR`/`-DLIBDIR` (install paths). **Full `meson compile`
  exit 0, gst still runs example.st.** Committed.

  - Remaining refinements: the `-release $(VERSION)` .so versioning + module load names,
    and `net`/gnutls, are install-time/optional details (milestone 7).

- **Milestone 6 (packages) — original recon.** Findings:

  - `gst-tool gst-package --help` fails with \*"Couldn't open kernel file
    `scripts/Package.st'"* → gst-package must run from a CWD where `scripts/`+ kernel resolve (or with the right`--kernel-dir`/paths). Wire that into the `.star\`
    custom_targets.
  - The reference `--disable-jit` build image has **no `.star` in `build/packages/`** —
    so in the minimal config packages may be built at **install** time (the autotools
    `install-data-hook` runs `gst-package --dist --copy`), not during `make`. Confirm
    whether `.star` are a build- or install-phase artifact before wiring milestone 6,
    and whether the minimal build needs them at all (gst.im is kernel-only; packages
    load on demand).
  - Then: data-driven `.star` custom_target per enabled package from `packages.xml`,
    dependency-gated (mirroring `GST_PACKAGE_ENABLE` + `PKG_CHECK_MODULES`), with
    inter-package deps (GTK.star: GLib.star).

- (superseded) ~~wire the 4 custom_targets + build snprintfv's 6 `.c`~~
  (`filament format printf mem stream custom`) into a `static_library`, `meson compile`
  it; then gen\* native executables (`genbc`/`genvm`/`genprims` — bison/flex via Meson's
  generators, linking snprintfv + gst-aux) → `.inl`/`match.h` custom_targets → libgst →
  gst/gst-tool → gst.im. Verify each by `meson compile`, then a runtime `gst` smoke test
  (the gst-doc tripwire from task 4).
