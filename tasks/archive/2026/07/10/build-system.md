# Understand the autotools build system

**Status:** DONE — 2026-07-10

**Roadmap:** \[[roadmap]\] task 3 of 5

## Goal

Map the autoconf/automake/libtool build in enough detail to (a) know what every stage
does and (b) drive the **Meson migration** (task 5). Companion to the source study
\[[study-source]\].

## Bootstrap & toolchain

- `configure.ac`: `AC_PREREQ(2.63)`, `AM_INIT_AUTOMAKE`, **deprecated
  `AC_PROG_LIBTOOL`** (autoreconf silently upgrades to `LT_INIT`),
  `AC_CONFIG_HEADERS([config.h])`, `AC_CONFIG_AUX_DIR/MACRO_DIR([build-aux])`,
  `AC_CONFIG_SUBDIRS(snprintfv)` (snprintfv is its own sub-configure).
- **`autoreconf -vfi`** is mandatory (the `-f` fixes the autopoint "locally modified"
  abort); needs `gettext-devel`, plus `bison`/`flex` because the codegen parsers
  regenerate (see below). Confirmed in task 1.

## The pieces automake builds (top-level `Makefile.am`)

```
SUBDIRS = lib-src lightning $(subdirs) libgst . $(BUILT_PACKAGES) doc tests
```

Order matters: compat libs → JIT → (snprintfv via subdirs) → the VM lib → `.` (the
driver + image) → the enabled packages → docs → tests.

| Target | Kind | Notes |
| -- | -- | -- |
| `lib-src/library.la` | convenience libtool lib | bundled gnulib-style compat (regex, getopt, alloca, long-double math…) |
| `libgst/libgst.la` | `lib_LTLIBRARIES` | the VM shared library |
| `gst` | `bin_PROGRAMS` | the interpreter driver (`main.c`) |
| `gst-tool` | `noinst_PROGRAMS` | `gst-tool.c`; links `libgst.la` + `library.la`, `-export-dynamic`. The **multiplexer**: `gst-package`, `gst-convert`, `gst-reload`, `gst-sunit`, `gst-blox`… are subcommands/wrappers (`GST_EXTRA_TOOLS`) |
| `gst-config` | `bin_SCRIPTS` | generated config-query script |
| `gst.im` | `noinst_DATA` | the base image (see below) |

## Codegen — `libgst/Makefile.am` (the `-j`-unsafe part)

- `EXTRA_PROGRAMS = genprims genbc genvm` — three little yacc+lex compilers built first;
  each links `@LIBSNPRINTFV@ + lib-src/library.la`.
- `BUILT_SOURCES = prims.inl match.h builtins.inl vm.inl` + the bison/flex `.c/.h`
  outputs (`genbc-decl.c`, `genvm-parse.c`, …).
- Generation is guarded by **`.stamp` files** + `cmp`-against-old so an unchanged regen
  doesn't retrigger dependents, e.g. `match.h`:
  ```
  match.stamp: byte.def byte.c opt.c xlat.c
      $(MAKE) genbc$(EXEEXT)
      ./genbc byte.def byte.c opt.c xlat.c > _match.h
      cmp _match.h match.h || mv _match.h match.h   # keep timestamp if same
  ```
  Likewise `prims.inl` ← genprims ← `prims.def`; `vm.inl` ← genvm ← `vm.def`;
  `builtins.inl` ← gperf ← `builtins.gperf`. `superop1.inl`/`superop2.inl` are checked
  in.
- **Why `-j` races (task 1):** automake's `BUILT_SOURCES` is only guaranteed to exist
  before the *first* recursive target, not synchronized against every compile in
  `libgst/` and `.`. A cold `-j` build can start compiling a unit that `#include`s
  `vm.inl`/`prims.inl`/`match.h` before genvm/genprims/genbc have emitted it. `build.sh`
  works around with `make -j || make`. **Meson fixes this properly** with explicit
  `custom_target()` outputs as declared deps.

## The image (`gst.im`) — build & install

**Build (in-tree):**

```
GST_OPTS = --kernel-dir "@srcdir@/kernel" --image gst.im
GST      = ... ./gst $(GST_OPTS)
gst.im: gst  kernel/stamp-classes
        $(GST) -iQ /dev/null
```

i.e. run the freshly built `gst` in image-build mode (`-i`) over the kernel dir; it
executes the two-stage cold build (\[[study-source]\] §4) and snapshots `gst.im`.

**Kernel file list is data-driven:** `kernel/stamp-classes` depends on the file list of
the **"Kernel" package in `packages.xml`**, extracted at build time:

```
kernel/Makefile.frag: packages.xml
    ( echo 'stamp-classes: \' ; \
      $(GST_PACKAGE) --list-files Kernel --vpath ... packages.xml ) > Makefile.frag
-include kernel/Makefile.frag
```

So `packages.xml` is the single source of truth for what `.st` compose the kernel (and
every package). `GST_PACKAGE = ./gst-tool gst-package $(GST_OPTS)`.

**Install:** `install-data-hook` runs `gst-package --dist --copy --all-files` to lay the
kernel/package sources under `$(pkgdatadir)`, then rebuilds `gst.im` in `$(imagedir)`
from the installed tree (so paths are install-relative). `imagedir` defaults under
`$libdir`, overridable with `--with-imagedir`. There's a whole **relocatable-install**
apparatus (`relocatable.m4`, `RELOC_LDFLAGS`).

## Packages → `.star`

- Declared in `packages.xml`: `<package>` with `<name>`, `<prereq>`, `<file>`, `<start>`
  expr; `<disabled-package>` for off-by-default. A package is bundled into a **`.star`**
  (a Smalltalk archive/zip) by `gst-package`.
- `configure.ac` gates each with **`GST_PACKAGE_ENABLE([Name],[dir], [checks])`** (~40
  of them). Feature detection (GTK/Cairo/SDL/GIR/GMP/readline via `PKG_CHECK_MODULES` +
  custom checks) decides which land in **`BUILT_PACKAGES`** and **`MODULES`**,
  substituted into the Makefile as **`@PACKAGE_RULES@`** (the generated per-`.star`
  rules) — plus hand-written inter-package deps like `GTK.star: GLib.star`.
- The minimal container build compiles the `.star`s that need no external GUI/db libs;
  GTK/SDL/Cairo/Postgres etc. are simply not enabled when their `pkg-config` modules are
  absent.

## The custom m4 layer (the real porting cost for Meson)

`configure.ac` leans on a large in-tree macro suite in `build-aux/`:

- **Project macros** (`gst.m4`, `gst-package.m4`, `modules.m4`, `relocatable.m4`,
  `version.m4`): `GST_PROG_CC` (warning/opt flags), `GST_HAVE_LIB`,
  `GST_PACKAGE_ENABLE`/`_PREFIX`/`_DEPENDENCIES`/`ALLOW_DISABLING`,
  `GST_ARG_ENABLE_MODULES`, `GST_REVISION`, `GST_C_SYNC_BUILTINS`,
  `GST_C_OVERFLOW_BUILTINS`, `GST_C_HIDDEN_VISIBILITY`, `GST_C_LONG_DOUBLE`,
  `GST_C_GOTO_VOID_P`, `GST_LOCK`, `GST_SOCKETS`/`GST_SOCKET_FAMILIES`,
  `GST_REPLACE_POLL`, `GST_FUNC_LRINT/STRTOUL/LOCALTIME`, `GST_LIBC_SO_NAME`,
  `GST_HAVE_GMP/READLINE/OPENGL/GLUT/TCLTK`, `GST_WINE*`, `GST_EMACS_PACKAGE`.
- **~50 feature-detection `.m4`** (many gnulib-derived): `long-double.m4`,
  `overflow-builtins.m4`, `sync-builtins.m4`, `mmap-anon.m4`, `sigaltstack*.m4`,
  `fault.m4`, `poll.m4`, `sockets.m4`, `getpagesize.m4`, `relocatable.m4`, plus the
  library-detection `.m4` for gtk/sdl/glut/gmp/readline/iconv/gnutls.

## Implications for task 5 (Meson migration)

The migration must reproduce, in `meson.build`:

1. **Feature detection** — translate each `GST_*` check and `PKG_CHECK_MODULES` into
   `cc.has_function`/`has_header`/`compiles`, `dependency()`, `cc.check_header`,
   `meson.get_compiler('c').links()`, etc. Emit a `config.h` via `configure_file`. The
   `GST_C_SYNC_BUILTINS`/`OVERFLOW_BUILTINS`/`GOTO_VOID_P` compile-probes map cleanly to
   `cc.compiles()`.
2. **The codegen** — `genprims`/`genbc`/`genvm` as `executable()` built for the **build
   machine**, then `custom_target()`s producing `prims.inl`/`match.h`/
   `vm.inl`/`builtins.inl` with **explicit `output:`/`input:`** so deps are exact (kills
   the `-j` race). gperf + the `__oline__` awk post-pass become custom targets too.
   `superop*.inl` are checked-in inputs.
3. **The image** — a `custom_target('gst.im')` that runs the just-built `gst`
   `-iQ /dev/null` with `--kernel-dir`/`--image`, depending on `gst` + the kernel `.st`
   list (parse `packages.xml` at configure time, or a small generator).
4. **Packages/`.star`** — data-driven from `packages.xml`; generate a `.star`
   `custom_target` per enabled package with `PKG_CHECK_MODULES`-equivalent gates and the
   `GTK↔GLib` style inter-package deps.
5. **Install layout** — `pkgdatadir`, `imagedir` (+ `--with-imagedir` → a Meson option),
   the install-time image rebuild, and (optionally) the relocatable bits.
6. **Sub-projects** — `snprintfv` (currently `AC_CONFIG_SUBDIRS`) and the bundled
   `lib-src`/`lightning` become Meson subprojects or internal static libs.

Recommended order for task 5: config.h + libgst codegen + `gst`/`gst-tool` + `gst.im`
first (the interpreter, `--disable-jit`, no packages) to reach parity with task 1's
minimal build; then layer packages, then install, then JIT.

## Method note

Read from `Makefile.am`, `libgst/Makefile.am`, `configure.ac`, `packages.xml`, and
`build-aux/*.m4`. No source modified.
