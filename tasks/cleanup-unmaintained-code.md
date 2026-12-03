# Clean up the old/unmaintained code (behaviour-preserving)

**Status:** proposed — needs go-ahead. This is a **findings list**, not applied work.

**Roadmap:** \[[roadmap-phase2]\] follow-on. Companion to \[[modernize-gui-bindings]\] /
\[[sdl3-rewrite]\].

## Goal & ground rules

GNU Smalltalk is old and no longer maintained upstream; a lot of the tree is
CVS/autotools-era cruft, gnulib fallbacks for functions modern glibc always has, and
dead platform code. The aim here is to **tidy without changing behaviour** on the
supported target (Fedora 44 / Linux / x86-64, interpreter-only, Meson build).

Each item is tagged:

- **[dead]** — provably unused by the Meson build; removing it changes nothing.
- **[consistency]** — a mismatch/dedup fix; no behaviour change.
- **[cosmetic]** — license headers, comments, changelogs; zero functional risk.
- **[decision]** — safe *only if we accept a scope reduction* (drop Windows, drop the
  vendored JIT, swap a bundled lib for the system one). Not silent cleanup — needs an
  explicit yes.

Everything was verified by reading the tree (four survey passes, 2026-07-12); file paths
and counts below are grounded, not guessed.

______________________________________________________________________

## A. Big dead-weight removals (high value, low risk)

1. **`lightning/` — KEPT; now behind an opt-in build flag. \[decision — done
   2026-07-12\]** Rather than delete it, wired a `-Djit=true` Meson option
   (`meson_options.txt` + the jit block in `meson.build` +
   `build-aux-meson/gen-lightning.sh`) that sets `ENABLE_JIT_TRANSLATION`, generates the
   arch-selected lightning headers (`asm/core/fp/funcs.h`), adds `-Ilightning`, and
   compiles `xlat.c` for real. **Finding from testing it:** the bundled GNU lightning
   (1.x) **x86-64 backend is incomplete** — `lightning/i386/{asm,core}-64.h` reference
   instruction-encoding helpers (`_r8`, `_u32P`, `_s32P`, `_PSI`, the `_qO_*` forms)
   that are **defined nowhere** in the tree, so `xlat.c` cannot compile on x86-64.
   (lightning 1.x abandoned x86-64 for the incompatible 2.x rewrite.) The 32-bit x86 /
   ppc / sparc backends are complete. So `-Djit=true` now **errors fast on x86-64** with
   an explanatory message; the option is the switch a future lightning-2 port or a
   completed 64-bit backend would flip. Enabling it also required real prototypes for
   the JIT-path empty-paren decls in `xlat.h`/`xlat.c` (`_gst_run_native_code` etc. —
   the C23 hazard from item 6, now fixed). *Net: keep `lightning/`; it's no longer
   silently-dead, and the "no x86-64 backend" claim is now precise (the files exist but
   are unfinished).* Default build stays interpreter-only, 43/43.

2. **`lib-src/`: ~42 of 52 `.c` files are never compiled — remove them. [dead]** Meson
   builds only 10 (`meson.build:266-269`: getopt/getopt1/md5/avltrees/rbtrees/
   lock/strspell/regex/socketx/pointer-set). The rest are gnulib fallbacks for functions
   glibc always provides:

   - **Long-double / rounding math (22):**
     `acosl asinl atanl ceill cosl expl floorl frexpl ldexpl logl powl sinl sqrtl tanl truncl trunc truncf lrint lrintf lrintl sincosl trigl`.
     Plus their shared header **`lib-src/mathl.h`** (just re-declares standard
     `<math.h>` funcs) and its `#include "mathl.h"` at `gstpriv.h:579` — `gstpriv.h:69`
     already pulls in `<math.h>`.
   - **POSIX/stdio/string (19):**
     `alloca ftruncate getdtablesize getpagesize mkdtemp mkstemp poll putenv setenv strdup strerror strpbrk strsep strsignal strstr strtoul symlink inet_ntop getaddrinfo`
     (+ dead headers `poll_.h`, `getaddrinfo.h`).
   - **`obstack.c`/`obstack.h`:** dead — `gstpriv.h:66` includes `<obstack.h>` (angle
     brackets = the system header, gated by `HAVE_OBSTACK`). Net: ~42 `.c` + ~4 headers
     gone, zero functional change on the target.

3. **Dead autotools/CVS artifacts tracked in git — untrack/remove. [dead]**

   - **~73 `Makefile.frag`** (one per package + `lightning/i386/`) — autotools per-dir
     fragments, referenced by no `meson.build`.
   - **~69 `stamp-classes`** (0-byte autotools build stamps). `meson.build:319` already
     `exclude_files`s them from the kernel install; two (`object-dumper`, `sttools`) are
     even in `.gitignore` yet committed — drift.
   - **~60 `ChangeLog` files** (root 286 KB, `libgst/` 350 KB, `lib-src/`, per-package)
     — CVS-era, superseded by git. Note: some package `ChangeLog`s are shipped via
     `<file>ChangeLog</file>` in their `package.xml`, so drop those lines too. *Keep the
     root ChangeLog if you want the pre-git provenance.*
   - **7 stale autotools `.in` templates** processed by no `configure_file`:
     `gnu-smalltalk.pc.in`, `gst-config.in`, `gst-mode.el.in`,
     `smalltalk-mode-init.el.in`, `tests/atlocal.in`, `tests/gst.in`,
     `packages/blox/tests/package.xml.in`. *(If we still want a pkg-config file or
     `gst-config`, that's a re-wire, not a delete — flag, don't drop blindly.)*
   - **`.travis.yml`** — Travis CI that `autoreconf && ./configure && make distcheck`
     and apt-installs SDL 1.2 / GTK 2 / autotools. Entirely dead.
   - **Autotest harness in `tests/`:** `testsuite.at`, `local.at`, `package.m4` (+ the
     `.in`s above) — replaced by `tests/meson.build` + `run-test.sh`.
   - **`superops/`** — a standalone C++ "superoperator" generator (32 files, own
     hand-rolled Makefile, ChangeLog last touched 2011), unreferenced by Meson; it only
     regenerates the checked-in `libgst/superop{1,2}.inl`. **[decision]**: keep only if
     we intend to regenerate those `.inl`s, else remove.
   - **Windows relics:** `winewrapper.c`, `gsticon.ico`, root `packages.xml` —
     unreferenced by the build. `Doxyfile` (41 KB) — no doxygen target.

4. **`tests/`: ~930 KB of ANSI conformance data never run. [dead-ish]** `tests/Ansi.st`
   (443 KB), `AnsiDB.st` (458 KB), `AnsiInit/Load/Run.st` have **no `.ok` files**, and
   `tests/meson.build` only runs `.st` with a matching `.ok`, so they never execute.
   Either **wire them into the suite** (better — they're real conformance tests) or drop
   them. Decide, don't leave in limbo.

5. **`unsupported/` (13 scratch `.st`) and `examples/` — not built or installed.**
   `unsupported/` is self-labelled dead scratch (`t.st`, `torture.st`, …) → remove.
   `examples/` is reference demo code (DeltaBlue, Cairo demos, …); harmless, keep but
   note it's unbuilt.

______________________________________________________________________

## B. C modernization in `libgst/` (behaviour-preserving)

6. **K&R / pre-C23 remnants still in the VM. [consistency]**

   - **Empty-paren prototypes** (C23: `()` == `(void)`) in `libgst/xlat.h:72,93,96`
     (`_gst_reset_inline_caches ()`, the two `_gst_*_native_code` fn-ptrs). They slipped
     through because `xlat.c` is a JIT stub; give them real prototypes like the
     already-fixed `sysdep.h` `SigHandler`.
   - **`lib-src/ansidecl.h`** (live via `gstpriv.h:578`): its `ATTRIBUTE_*` macros are
     used everywhere, but it also carries dead `PARAMS()` (K&R), a duplicate `PTR` def,
     and a `#ifndef __attribute__` fallback that's dead on GCC/Clang. Trim the dead
     branches (optionally migrate `ATTRIBUTE_*` → C23 `[[gnu::…]]`).
   - **`register` storage class** in `opt.c`, `interp.c`, `gst-parse.c`, `xlat.c`,
     `callin.h`, `md-config.h`, `builtins.inl` — a no-op in modern C; strip.
   - **`__P(...)`** K&R wrapper in `lib-src/md5.h`.

7. **Dead compiler shims. [dead]** `gst.h:90-103` —
   `#ifdef _MSC_VER … #define __STDC__ 1` and the `PTR = char *` (`!__STDC__`) arm are
   unreachable under C23; normalize `PTR` to `void *` (keep the `PTR` spelling — it's in
   public `gstpub.h`). `sockets.c:64` `#if __STDC__` is always-true. `RETSIGTYPE`
   (`meson.build:210`) → plain `void`.

8. **`#if 0` dead blocks — prune after reading. [dead]** Densest in `libgst/gst-parse.c`
   (~14: lines 649,878,890,904,925,967,975,986,999,1007,1040, 1052,1061), plus
   `interp.c:2011,2280`, `xlat.c:1917,2818,3516`, and a block in `genbc-impl.y`. Verify
   none is an intentionally-kept reference before deleting.

9. **Header hygiene. [consistency]** `libgst/re.h` has **no include guard**;
   `libgst/files.h` guard is `GST_LIB_H` (should be `GST_FILES_H`); `jitpriv.h` uses
   `GST_INTERNAL_H`. Normalize to the `GST_<NAME>_H` house style.

______________________________________________________________________

## C. Build-file hygiene

10. **Stale comments that now lie. [cosmetic]**

    - `meson.build:1-10` still says "WORK IN PROGRESS… currently implements MILESTONE 1…
      autotools remains the shipped path" — false; Meson is the sole build. Rewrite the
      header.
    - `entrypoint/build.sh` header: "autotools files still live in the tree (deletion
      pending)" — they're deleted.
    - `entrypoint/format.sh`: lists **`snprintfv/`** among "bundled relic libs" —
      removed. `packages/meson.build:6` cites `snprintfv` as the example error.
    - `packages/meson.build:50-54`: comment says sdl "needs the gone SDL 1.2" / "both
      are task 10", but the file builds the SDL3 `sdl` module at 141-147.
    - `gen-gtk.sh` header + `meson.build:376-388`: say the codegen "runs only when **GTK
      2** is present" and default to GTK-2 pkg names; the gate is `gtk+-3.0` and Meson
      always passes the GTK-3 names — the GTK-2 defaults are dead paths.
    - `Makefile:30` references "runClaudeInContainer" (foreign repo) — genericize.

11. **Dependency probes duplicated across meson files. [consistency]** `gtk+-3.0` is
    probed **3×** (`pkg_gates` 327, `gtk3_dep` 379, `gtk_dep` in
    `packages/meson.build:108`); `sdl3` 2×, `cairo` 2×, and `GL/glut/tk/glib` each in
    both `pkg_gates` and `packages/meson.build`. Compute each once (hoist a shared deps
    dict / reuse `pkg_gates`), keeping `required:false` semantics.

12. **`.gitignore` drift. [dead]** Stray `+*` on line 1 (looks like a merge artifact); a
    whole block of autotools in-tree ignores that Meson (out-of-tree in `build-meson/`)
    never produces (`aclocal.m4`, `config.h*`, `configure`, `Makefile.in`, `libtool`,
    `libgst/genbc|genvm|genprims`, `lightning/asm-i386.h`, …);
    `snprintfv/snprintfv/compat.stamp` (dir gone); and the stale narrative comments
    justifying `!/Makefile`. *Keep the still-correct generated-file ignores
    (`packages/gtk/{Structs,Enums,Funcs}.st`, both `libs.def`, `*.star`, `gst.im`).*

13. **`pkg_c_args` over-broad. [consistency]** `packages/meson.build:7-8` applies
    `-Wno-error=incompatible-pointer-types`/`implicit-function-declaration` to **every**
    module, including the clean ones (iconv, digest, netlink, i18n). Narrow to just the
    vendored/relic modules that need it (the scoped `-Wno-deprecated-declarations` on
    gtk is the model). Verify per module.

14. **Dockerfile. [cosmetic/decision]** `m4` in the dnf list is orphaned (autotools
    tool; no build step invokes it — only a comment mentions "m4 macros") → drop after
    confirming. `COPY .clang-format /root` is redundant (clang-format finds the tracked
    one by walking up from the source). Group + comment the flat install list (build
    tools / VM deps / GUI deps / dev shell). Note the latent
    `clang-format`-only-when-`USE_EMACS=1` coupling.

15. **Minor dedup. [consistency]** The `abspath()` helper is copy-pasted in
    `build-star.sh` and `run-test.sh`; the `libs.def` dlOpen loop is duplicated in
    `gen-gtk.sh` and `gen-libsdef.sh`. Low value — optional.

______________________________________________________________________

## D. Package consistency & quarantine

16. **`package.xml` `<module>` names that don't match the built module. [consistency]**
    These will silently fail to load once install is wired up:

    - `dbd-sqlite/package.xml` says `<module>dbd-sqlite3</module>`, built as
      **`sqlite`**.
    - `xml/expat/package.xml` says `<module>expat</module>`, built as **`xmlparser`**.
    - `net` builds a **`gstnet`** module but **no `package.xml` references it**
      (orphan). Reconcile each (rename the `shared_module` or the xml) and add the
      missing `<module>gstnet</module>` (or drop the module if unused).

17. **`packages/blox/gtk` is mis-gated + a duplicate Blox provider. [consistency]** It's
    the GTK-2 Blox backend, `<provides>Blox</provides>` (same as the maintained
    `blox/tk`), builds no C module, and was **not** touched by the Tk 9.0 port. But the
    `blox` gate keys on **Tk** (`meson.build:334`), so it ships whenever Tk is present —
    two Blox providers at once. **Quarantine it** (or gate on `gtk+-3.0`) so only one
    Blox provider enables.

18. **Quarantine the SDL 1.2 satellites, don't delete. [decision]**
    `packages/sdl/{libsdl_gl,libsdl_image,libsdl_mixer,libsdl_net,libsdl_sound, libsdl_ttf,cairo}`
    are still SDL-1.2 (their `<library>` names are the SDL 1.2 satellite libs;
    `<prereq>LibSDL</prereq>` now resolves to the SDL 3 core, so they can't load).
    Already hard-disabled (`meson.build:349-352`) but still live on disk. They're the
    **porting reference** for SDL3_image/mixer/ttf/net, so move them under
    `packages/sdl/attic/` (or a README) rather than delete. Same for the GTK-2
    `blox/gtk` (item 17).

19. **`packages/gtk/testplacer.c` — remove. [dead]** Standalone placer test harness,
    built by nothing (only `placer.c` compiles) and referenced by no codegen script.
    *(The awk codegen scripts `cpp/structs/funcs/mk_enums/mk_sizeof/mkorder.awk` ARE
    live — keep. `mk_enums.awk` is oddly 113 KB; glance to confirm no blob got
    committed, but it's in use.)*

20. **`packages/gtk/example_*.st` (8 GTK-2 demos) — stale. [cosmetic/decision]** Shipped
    via `<file>` entries, not updated for GTK 3, untested. Keep-but-flag, or drop if the
    GTK 3 binding renamed the classes they use.

______________________________________________________________________

## E. Cosmetic bulk sweeps (zero functional risk, large blast radius)

21. **Old FSF postal address in license headers.** Several hundred files carry a
    pre-2005 FSF mailing address — "59 Temple Place" (~337 files, incl. 122 in
    `kernel/`) and the 2005-era "51 Franklin Street" form (~152 in `libgst/`+
    `lib-src/`, ~201 across `packages/`). FSF now recommends the one-line
    `http://www.gnu.org/licenses/` boilerplate (or an SPDX tag). One mechanical sweep.
    No `$Id$`/CVS keyword tags remain (already clean).

______________________________________________________________________

## F. Decisions required (scope reductions — explicit yes needed)

- **Drop Windows/Cygwin support?** `libgst/sysdep/win32/` (7 files) and `sysdep/cygwin/`
  (7 files) are dead on Linux, and `sysdep.c:63-88` + scattered
  `WIN32`/`_WIN32`/`__CYGWIN__`/`MSDOS` guards (libgst: WIN32×25, \_WIN32×15,
  \_\_CYGWIN\_\_×6, MSDOS×4) across `sockets.c`, `events.c`, `files.c`, `dict.c`,
  `save.c`, `gst.h` collapse to the POSIX arm. Big simplification **if** we commit to
  Linux-only.
- **Remove the vendored JIT (`lightning/`)?** (item 1) — gives up ever reviving it.
- **Swap bundled libs for system ones?** `lib-src/regex.c` (105 KB, used by `re.c` —
  needs checking `re.c` doesn't rely on GNU `re_syntax`/`re_registers` internals),
  `getopt`, `lock.c` (pthread wrapper). Each needs verification, not mechanical.

______________________________________________________________________

## Confirmed already clean (don't re-hunt)

- `-fcommon` is gone; no remaining tentative-definition duplicate globals force it.
- `-Wno-error=incompatible-pointer-types`/`implicit-function-declaration` live only in
  `packages/meson.build` (module glue) — libgst/lib-src compile clean.
- No `$Id$`/CVS tags, no `.cvsignore`/`autogen.sh`/`configure`/`config.{sub,guess}`/
  `Makefile.am`/`aclocal.m4`/`m4/`/`po/`, no `*.orig|rej|bak|~|.swp|.DS_Store`, no empty
  dirs, no generated `.info/.html/.pdf` checked into `doc/`. `build-meson/` is
  gitignored (its 26 MB isn't committed). Generated GTK `.st` + `libs.def` are
  gitignored and untracked. The Makefile target set matches the container template.

## Suggested order (if approved)

1. **Pure deletions, zero risk:** `lightning/`, the ~42 dead `lib-src` files +
   `mathl.h`/`obstack.*`, `Makefile.frag`/`stamp-classes`/`.travis.yml`/autotest
   `.at`+`.m4`, `testplacer.c`, `winewrapper.c`/`gsticon.ico`/`Doxyfile`,
   `unsupported/`. Rebuild + `make check` after — must stay 43/43.
2. **Build-file hygiene:** stale comments, `.gitignore` trim, dependency-probe dedup,
   narrow `pkg_c_args`, Dockerfile grouping.
3. **Package consistency:** module-name reconciliation, quarantine satellites +
   `blox/gtk`.
4. **C modernization:** `#if 0` prune, `xlat.h` prototypes, `PTR`/`__STDC__` shims,
   header guards, `register`/`ansidecl.h`.
5. **Cosmetic sweep:** FSF address, ChangeLogs.
6. **Decisions:** Windows/Cygwin drop, JIT removal, system-lib swaps — one at a time.

Each step is independently verifiable (rebuild + `make check` 43/43, and the GUI smoke
tests for anything touching the bindings). </content>
