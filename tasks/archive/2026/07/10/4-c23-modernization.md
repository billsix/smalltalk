# Task 4 — incremental C23 modernization

**Status:** in progress — started 2026-07-10
**Roadmap:** [[roadmap]] task 4 of 5
**Depends on the study:** [[2-study-source]] (hazard inventory), [[3-build-system]].

## Goal / definition of done

Get the whole build to compile under **`-std=gnu2x`** (GNU-dialect C23 — we KEEP the
load-bearing GCC extensions: computed goto, `register`+asm pinning, `__builtin_*`)
**without the task-1 crutches** `-Wno-error=incompatible-pointer-types
-Wno-error=implicit-function-declaration -Wno-error=implicit-int
-Wno-error=int-conversion` (and, stretch, without `-fcommon`). Keep the legacy
`make image` (and `make example`) green at every slice; commit per slice.

## Measurement (2026-07-10, `-std=gnu2x -fcommon` + `make -k`)

Far smaller than the ~359 raw empty-paren count suggested — most `()` decls are
harmless (become `(void)` and are only ever called with no args). Real hard errors:
**36 errors, 123 warnings.**

| Category | Count | Where | Fix |
|---|---|---|---|
| **A. empty-paren K&R calls** ("too many arguments") | 23 | **all in `lib-src/regex.c`** | its `_(args)` proto macro is gated on undefined `HAVE_PROTOTYPES` → strips to `()`. Fix the guard (mirror the `PARAMS` macro above it). |
| **B. keyword-as-enum-constant** | 11 | `libgst/gst.h:110` (`mst_Boolean {false,true}`), `libgst/genvm.h:65` (`enum{false,true}`) | C23 makes `true`/`false`/`bool` keywords → use native `bool` on C23, keep the enum only for pre-C23. |
| **C. conflicting types** | 2 | `packages/i18n/i18n.c` (`buildArray`, `loadLocale`: `nl_item*` vs `int*`) | real type mismatch in an optional package. |
| **D. warnings** (demoted) | 123 | incompatible-pointer (iconv, i18n…), implicit-func, int-conversion | fix per-file; many in optional packages. |

## Slices (ordered: core + biggest first, safest edits)

1. **`mst_Boolean` → C23 `bool`** (core, `gst.h` + `genvm.h`) — kills category B (11).
   The C++ branch already used `bool`; extend to C23. Pre-C23 keeps the enum. ← doing
2. **`regex.c` `_()` prototype macro** — one-guard fix kills category A (23).
3. **Re-measure under gnu2x with NO `-Wno-error`** — see which of the 123 warnings
   become hard errors; fix by subsystem (core `libgst` first, then packages).
4. **`packages/i18n/i18n.c` conflicting types** (category C) — optional package.
5. **Flip the build to `-std=gnu2x`** in `entrypoint/build.sh`, dropping the
   `-Wno-error` crutches (and try dropping `-fcommon`). This is the done-signal.

Rule (from the study): **never edit generated `*.inl`/`match.h`** — edit the
`.def`/`.y`/`.l` generators. (None of slices 1–4 touch generated code.)

## Validation per slice

- **No regression:** legacy `make image USE_EMACS=0` + `make example
  PODMAN_RUN_FLAGS=--cgroups=disabled` stay green (these use `-std=gnu17`).
- **Progress:** the gnu2x `make -k` measurement error count drops.

## Progress log

- **Slices 1+2 done (2026-07-10).** `mst_Boolean`/`genvm.h` → native `bool` on
  C23 (keep enum pre-C23); `regex.c` `_()` proto macro fixed to fire on GCC/STDC.
  gnu2x hard errors **36 → 2** (both remaining are category C, `packages/i18n`).
  All 23 regex empty-paren + 11 enum-keyword errors cleared. Legacy `make image` +
  `make example` still green (gnu17 unaffected — falls to the enum/`__GNUC__`
  branches). Committed.
- **Slice 4 done (2026-07-10).** Cleared the remaining hard errors + the two
  default-error incompatible-pointer cases (all in gst's own code, not vendored
  libs): `i18n.c` (real prototypes for buildArray/loadLocale, `locale_charset(void)`);
  `iconv.c` (cast POSIX iconv's non-const `char**` 2nd arg); `xml/expat/expat.c`
  (`gst_SkippedEntityHandler` gained the `int is_parameter_entity` param that
  modern expat's `XML_SkippedEntityHandler` typedef requires); `sysdep.h`
  (`SigHandler` typedef `()` → `(int)` — signal handlers take the signal number;
  was breaking every `_gst_set_signal_handler` call across `sysdep/`).

### METHODOLOGY FIX (important) — `-k -j` under-reports; use serial `-k`

The first measurements used `make -k -j`. **That silently hid errors:** under the
legacy build's `-j` race, files whose *generated-header* prereqs (`vm.inl`,
`prims.inl`, `match.h`) weren't ready yet were **skipped, not compiled**, so they
reported no errors — a false "0 errors." The whole `libgst/sysdep/` tree (18 real
incompatible-pointer errors from the `SigHandler` typedef) was invisible until a
**serial** pass compiled it. Reliable oracle = **`make -k` with NO `-j`**: serial
guarantees every generated header exists so every file actually compiles, and
`-k` collects them all. (This is the "collect the whole truth" principle biting
back when the collection tool itself was lossy.)

- **Complete serial `-k` gnu2x measurement:** with `sysdep.h` fixed, **0 compile
  errors** under pure `-std=gnu2x -fcommon`, and `gst` builds + runs basic
  Smalltalk correctly. The C is clean C23. ✓ (compile-wise)

### RUNTIME REGRESSION found + fixed — `mst_Boolean` must stay int-width

Flipping `build.sh` to gnu2x, `gst` runs simple code fine but **`gst-doc` crashes
(SIGABRT, core dumped)** with a Smalltalk stack trace — and gnu17 `gst-doc` works.
Root cause: my slice-1 change made `mst_Boolean` a native **`bool` (1 byte)** on
C23, but the historical `enum {false,true}` is **int-width (4 bytes)** and the VM
stores/passes `mst_Boolean` assuming that width — the size change corrupts state
under heavy reflection (gst-doc walks every class). Fix: C23 path uses
**`typedef int mst_Boolean`** (still legal — `true`/`false` are builtin — and
size-stable), not `bool`. Pre-C23 keeps the enum; C++ keeps `bool`.
(verifying with a rebuild + gst-doc run.)

> **NOTE FOR BILL (morning):** I chose `int` over `bool` for mst_Boolean on C23 to
> preserve the 4-byte width and avoid the runtime crash — the safe, ABI-stable
> call. A *fuller* C23 cleanup could migrate the whole VM to real `bool` (1 byte)
> everywhere and audit every place mst_Boolean's width is assumed (struct layouts,
> casts, the object/image format), but that's a much larger, riskier change than
> "get it compiling under C23" — I left it as `int`. Flag if you'd rather I pursue
> the full `bool` migration as its own task.

### Build-reliability aside (the `-j` race, not C23)

`make image` (build.sh `make -j || make`) failed under gnu2x with a package
core-dump — traced to the **legacy `-j` race** corrupting the build dir, which the
serial `|| make` fallback then *reused* (stale/partial artifacts). A clean serial
build is fine. build.sh's fallback needs to rebuild **clean**, not resume a
polluted dir (fix pending). This is a pre-existing legacy-build defect (Meson/task
5 resolves parallelism properly); orthogonal to C23.

- **Slice 5 done (2026-07-10): flipped `build.sh` to `-std=gnu2x`, crutches gone.**
  `mst_Boolean=int` fixed gst-doc (32964-line classes.texi, exit 0). build.sh's
  fallback now does a **clean serial rebuild in a fresh dir** (not `|| make`) so a
  raced parallel build's corruption is never reused. **`make image` (gnu2x) exit 0,
  `make example` green.** The build compiles clean under C23 with no `-Wno-error`.
  Committed.

**C23 compile-clean: DONE.** default-flags gate (`USE_EMACS=1`) green under gnu2x.

## C23 style/idiom pass (Bill's "where would you use `match`" ask)

Surveyed core `libgst` for C23 idioms and applied the high-value, low-risk ones;
the large mechanical ones are proposals below (need Bill's call — big diffs).

**Applied (green, verified — 0 compile errors, static_asserts hold, gst-doc OK):**
- **`static_assert` (was 0 in the tree) — the standout win.** Added compile-time
  invariants in `gstpriv.h` pinning the object model's size/layout assumptions:
  `sizeof(OOP)==sizeof(void*)`; `sizeof(long)==sizeof(void*)` (the literal
  `FIXME, use uintptr_t` — tagged-int + `flags` assume it); object header ==2
  words no-padding; **`sizeof(mst_Boolean)==sizeof(int)`** — which would have
  caught the `bool` regression at compile time. This is the most valuable C23
  addition for a VM built on exact layout assumptions.
- **`[[fallthrough]]`** at the 2 genuine switch/case fall-throughs (`cint.c`,
  `opt.c`), replacing `/* fall through */` comments. (The 3 `mpz.c` "fall through"
  comments are if/else blocks, not switch — left as-is; the attribute is invalid
  there.)

**Proposals — bigger mechanical changes, deliberately NOT done autonomously:**
1. **`nullptr` for `NULL`** — 757 uses in `libgst/*.c` alone (more in packages).
   The flagship C23 pointer idiom and type-safe (esp. in variadic calls), but a
   huge, churny diff that catches ~no real bugs here (NULL is used correctly).
   Best as its own reviewable task, likely tree-wide + a `NULL`→`nullptr` sweep.
2. **`ATTRIBUTE_*` macros → `[[gnu::…]]`** — 660 `ATTRIBUTE_HIDDEN` + friends go
   through macros in `gstpriv.h`. Redefining the *macros* to C23 `[[gnu::visibility
   ("hidden")]]` etc. is centralized (4 macro edits, not 660 sites) BUT `[[…]]`
   placement rules differ from `__attribute__` — risky to flip under 660 existing
   placements without a careful audit. Recommend a dedicated task.
3. **Fixed-underlying-type enums** (`enum E : uint8_t { … }`) for ABI/space-
   sensitive flag enums — case-by-case; some are stored in fixed-width fields.
4. **`#elifdef`/`#elifndef`** — only 2 candidates; trivial, low value.
5. **`constexpr`** for a few numeric `#define`s — low value, skip unless wanted.

**Other stretches (separate from idioms):** drop `-fcommon` (fix the underlying
tentative-definition multiple-defs); full `mst_Boolean`→`bool` migration with a
width audit (see note above). Both are their own tasks.

## Status: task 4 goal achieved

"Get it up to C23" is done: whole build compiles clean under `-std=gnu2x` (no
`-Wno-error`), `make image`/`make example`/`gst-doc` green, and a judicious C23
idiom pass landed. Larger idiom migrations catalogued above as follow-ups.
