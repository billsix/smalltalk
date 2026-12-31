# C modernization sweep to the maintainer's C standard

**Status:** proposed — needs go-ahead. **Priority:** 3 **Difficulty:** 6

**Roadmap:** \[[roadmap-phase2]\]. Builds on archived `c23-modernization` and
`c23-idiom-sweeps`; coordinates with \[[cleanup-unmaintained-code]\] §B. (Researched
2026-10-29 by reading the maintainer's C standard + surveying the tree — William
Emerison Six <billsix@gmail.com>.)

## BLUF

Bring the hand-written C (`libgst/` ~46 KLOC, `main.c`, `gst-tool.c`, `packages/` glue)
up to the maintainer's C coding standard: **add the tier-(a) tooling the repo still
lacks** (a scoped `.clang-tidy` + `lint.sh` + `make lint`, Cppcheck, a raised warning
set, an ASan/UBSan `make check` variant) and run the behavior-preserving tier-(b) idiom
sweeps — **on top of** the already-done C23 compile-clean and `-fcommon` drop. "Done" =
`make image` + `make check` **43/43** green after each step, and `make lint` clean
(scoped). This changes **source quality, not runtime behavior** — the contract is
behavior-preservation (`c-modernization-sweep.md`).

## Context — what is already done (do NOT redo)

- **Archived `c23-modernization`:** the whole tree compiles clean under `-std=gnu2x`
  (GNU C23), **no `-Wno-error` crutches**; real prototypes for the empty-paren decls the
  core needed; `static_assert` invariants guard the object model (OOP/word-size/header
  layout).
- **Archived `c23-idiom-sweeps`:** **`-fcommon` dropped** (verified: 0 multiple-
  definition errors without it); the `nullptr`-for-`NULL` sweep (scoped to gst's own
  code, not the relics/generated `.inl`); `ATTRIBUTE_*` → C23 `[[gnu::…]]`.
- **Build:** Meson, `meson.build` `default_options: c_std=gnu2x, warning_level=1`.
  `packages/meson.build` keeps a scoped `-Wno-error=incompatible-pointer-types`/
  `implicit-function-declaration` on the module glue only; `libgst`/`lib-src` compile
  clean.
- **\[[cleanup-unmaintained-code]\] §B** already scouted the specific K&R remnants with
  file:line lists (see "Inventory" below). This task is the \*\*tooling + warning
  - sanitizer + sweep execution\*\*; §B's C items should be done here (see Open Q 3).

## The maintainer's C standard — the gaps (from `~/.claude/reference/coding-standards/c-coding-standard.md`)

Tier (a) is "treat a green format/lint/build as authority." The repo has the format
half; it is missing the lint/warning/sanitizer half:

| Standard wants | Repo today | Action |
| -- | -- | -- |
| `.clang-format` (google, `SortIncludes: Never`) + `make format` | **present** | keep |
| `.clang-tidy` + `lint.sh` + `make lint` (bugprone/cert/misc/readability/clang-analyzer) | **absent** | add, scoped to hand-written `libgst/` |
| Cppcheck `--enable=warning,style,performance,portability` | **absent** | add |
| `-Wall -Wextra -Wpedantic` **+** `-Wconversion -Wsign-conversion -Wshadow -Wvla -Wwrite-strings -Wstrict-prototypes -Wold-style-definition -Wcast-align -Wformat=2` | `warning_level=1` (≈`-Wall`) only | raise as an **audit**, not a gate flip (see below) |
| ASan/UBSan test build | **absent** | add `-Db_sanitize=…` `make check` variant |
| pin `-std` | `c_std=gnu2x` | already pinned ✓ |

- **`.clang-tidy` must be scoped.** `HeaderFilterRegex` and the run target cover
  **hand-written `libgst/` + drivers + `packages/` glue only**. **Exclude** generated
  `vm.inl`/`prims.inl`/`match.h`/`interp-{bc,jit}.inl`/`superop{1,2}.inl`, the vendored
  `lib-src/` gnulib relics, and `lightning/`. Model the narrow, reasoned suppressions on
  the existing scoped `-Wno-deprecated-declarations` on gtk.
- **Raise warnings as an audit, not a `-Werror` flip.** A 46 KLOC legacy VM under
  `-Wconversion`/`-Wsign-conversion` emits a large worklist; triage **per integer
  boundary**, not per site, using the maintainer's integer-types method: build under
  those flags for a per-site list, use `clang -Xclang -ast-dump` / `clang-query` on
  `implicitCastExpr`/`CastKind` to see the implicit casts, decide a policy per
  type-pair. **Do not add tree-wide `-Werror`** — the project deliberately runs no
  `-Wno-error` crutches, and error-on would force them. Confirm each new `-Wxxx`
  actually reached the compile (`compile_commands.json`) — meson's `cc.has_argument`
  probe can silently no-op under a wrapper (`c-modernization-sweep.md`).
- **Sanitizers are high value here:** ~179 `malloc`/`free` sites + a hand-written
  generational GC. Add a `-Db_sanitize=address,undefined` variant and run `make check`
  under it. **Caveat (inline, at the step):** a custom allocator / conservative or
  moving GC can confuse ASan (false positives on its own pools) — expect to need an
  ASan-aware build or suppressions; **UBSan is the cleaner first win**, do it first.

## Inventory — legacy idioms remaining (grepped 2026-10-29, `libgst/`+`lib-src/`)

Raw counts (include some false positives; treat as scope, not a punch list):

- `register` storage class: **111** — strip (no-op in modern C). [§B.6]
- `for (;;)`: **34** — → `while (true)`. **Lint-invisible** — no clang-tidy check
  rewrites it, so grep for it explicitly (`c-modernization-sweep.md`). C23 `true` is a
  keyword, so it is a pure swap.
- empty-paren `foo()`: **577** raw — mostly zero-arg *calls*; the real empty-paren
  *prototypes* are few (`xlat.h` etc., §B.6) — give those real `(void)`.
- `#if 0` blocks: **18** (densest in `gst-parse.c`) — prune after reading each. [§B.8]
- `PARAMS(`/`__P(`: **6** — K&R wrappers, remove. [§B.6]
- `__STDC__`: **47** — dead shims under C23, normalize (`PTR`→`void *`, keep the `PTR`
  spelling — it is in public `gstpub.h`). [§B.7]
- header guards: `re.h` has none; `files.h` guard is mis-named `GST_LIB_H` — normalize
  to `GST_<NAME>_H`. [§B.9]
- `WIN32`/`__CYGWIN__`/`MSDOS`: **40** — the Windows-drop *decision* lives in
  \[[cleanup-unmaintained-code]\] §F, not here (needs an explicit yes).

## PRESERVATION HAZARDS — where the standard must NOT be applied

(From `c-modernization-sweep.md` + this VM's own documented lessons. Each is a place the
"obvious" modern fix silently breaks behavior.)

- **`mst_Boolean` stays int-width.** Converting it to a 1-byte `bool` *compiled fine but
  corrupted VM state at runtime* (gst-doc SIGABRT under reflection); it is
  `typedef int mst_Boolean` with a `static_assert(sizeof==sizeof(int))` guard in
  `gstpriv.h`. The standard's "use real `bool`" rule does **not** apply to this type.
- **Generated code — edit the generator, never the output.** `vm.inl`/`prims.inl`/
  `match.h` come from `.def`/`.y`/`.l` via genbc/genvm/genprims; `interp-{bc,jit}.inl`
  and `superop{1,2}.inl` are checked-in generated. Lint/format must not touch them, and
  a reformat can break a line-anchored generator — re-verify generators after any
  reformat.
- **Load-bearing GCC extensions.** The interpreter is a token-threaded computed-`goto`
  loop (labels-as-values); the `&&label` dispatch table is load-bearing — a declare-late
  / `while(true)` sweep must not disturb the threading.
- **`setjmp`/`longjmp` (~20 sites).** Do not move or `const` locals in any function that
  uses them (indeterminate value across the jump).
- **Correct domain typedefs are not a smell** — `OOP`, `mst_Object`, `mst_Boolean`, and
  the `size_t`/`intptr_t` object-model types stay as-is.
- **Vendored relics are out of scope** — `lib-src/` and `lightning/` are not swept; all
  lint/sweep scope is hand-written `libgst/` + drivers + `packages/` glue.

## Verification (per `c-modernization-sweep.md`)

Class-by-class; rebuild + `make check` **43/43** after each change. The build at the
raised warning level is the first gate. Grep explicitly for the two lint-invisible
transforms (`for (;;)` and top-of-function declaration blocks). The test suite is thin
(43 regression tests over a large VM) — for GC/allocator paths **state what went
unverified** rather than claim a runtime guarantee the tests did not give.

## Doc drift found during research (fix as part of this task)

`CLAUDE.md` (the "old C problem" section) still says **"`-fcommon` is still on"** — it
is **gone** (`meson.build:280-283` confirm; archived `c23-idiom-sweeps` dropped it;
\[[cleanup-unmaintained-code]\] "Confirmed already clean" agrees). Correct the CLAUDE.md
line in this task's work commit.

## Suggested order

1. Add `.clang-tidy` + `lint.sh` + `make lint` scoped to `libgst/`; baseline output.
2. Add Cppcheck (scoped the same way).
3. Run the safe tier-(b) sweeps clang-tidy/§B surface — rebuild + `make check` each:
   `register` strip, `for (;;)`→`while (true)`, `#if 0` prune, header-guard normalize,
   remaining empty-paren prototypes, `PARAMS`/`__P`, `__STDC__`/`PTR` shims.
4. Add the UBSan `make check` variant (then ASan, with GC caveat); fix real reports.
5. The `-Wconversion`/`-Wsign-conversion` integer audit as its own pass (large;
   per-boundary policy).
6. Fix the CLAUDE.md `-fcommon` drift.

## Open questions

1. Wire the sanitizer + clang-tidy gates into `make check`/CI, or keep them opt-in
   (`make lint`, `make check-asan`)? (Recommendation: **opt-in** — CI here is
   local-only, and the GC likely needs ASan tuning before it could gate.)
2. Is `-Wconversion` **tree-clean-ness** a goal, or **audit-and-fix-real-bugs-only**?
   (Recommendation: the latter for a 46 KLOC legacy VM.)
3. Move \[[cleanup-unmaintained-code]\] §B's C items into this task (one C-modernization
   owner), leaving task 12 as dead-code removal + build hygiene? (Recommendation:
   **yes**.)
