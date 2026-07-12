# Task 6 — C23 idiom sweeps (post-migration follow-ups)

**Status:** in progress — started 2026-07-11
**Context:** the task-4 C23 modernization applied the *tasteful* idioms; these are
the larger mechanical sweeps proposed there, which Bill asked for now. Safety net:
`make image` (0 errors) + `make check` (43/43 regression tests) after each sweep.

## The three sweeps

1. **Drop `-fcommon`** — real correctness, not just idiom. `-fcommon` masks the old
   K&R habit of defining a global in a *header* (tentative definition) that then
   gets one copy per TU; GCC-10+ `-fno-common` makes those multiple-definition
   *link* errors. Fix: `extern` in the header, one real definition in a `.c`.
2. **`nullptr` for `NULL`** — the flagship C23 pointer idiom (typed null; safe in
   variadic calls). Scope to gst's own code (`libgst/` hand-written + drivers +
   `packages/` glue), NOT the vendored relics (`lib-src`, `snprintfv`, `lightning`)
   or generated `.inl`.
3. **`ATTRIBUTE_*` macros → C23 `[[gnu::…]]`** — redefine the macro family in one
   header; risk is `[[…]]` placement rules differ from `__attribute__`.

## Progress log

- **Sweep 1 — `-fcommon` dropped (2026-07-11).** Turned out **not needed at all**:
  building without it → 0 multiple-definition errors. The task-4 C23 work (real
  prototypes/externs) already resolved the tentative-definition issues that
  originally required it. Just removed the flag. Verified: image + 43/43 tests.
- **Sweep 2 — `nullptr` (2026-07-11).** Used **clang-tidy `modernize-use-nullptr`
  `-fix`** (semantic-aware, via Meson's compile_commands.json — not sed, so strings
  and integer-0 are untouched) over `libgst/` + `main.c`/`gst-tool.c`, header-filter
  `libgst/.*\.h`. **599 `NULL`→`nullptr`** across 25 files; the ~238 left are
  non-pointer or in headers clang-tidy judged not-a-pointer (mixed is fine).
  Verified: image (0 errors) + 43/43 tests + example. Vendored code (`lib-src`,
  `snprintfv`, `lightning`) and generated `.inl` intentionally untouched.
- **Sweep 3 — `ATTRIBUTE_*` → `[[gnu::…]]`: SKIPPED (would silently break them).**
  The macros are used **postfix** (`foo(...) ATTRIBUTE_PURE;`). Tested under GCC 16
  / `-std=gnu2x`: `[[gnu::pure]]`/`[[gnu::visibility("hidden")]]` in that postfix
  position appertain to the return *type*, so GCC warns *"attribute does not apply
  to types" / "ignored on non-class types"* and **drops them** — the build still
  succeeds (exit 0) but functions silently lose `hidden` visibility and `pure`/
  `const` optimization hints. A *real* regression hidden behind a warning. Making
  it work would require relocating all 660+ usages to the prefix position — huge
  churn, high risk, and **no benefit** over the working `__attribute__` form
  (`gnu::` isn't more portable, just different syntax). The one standard-attribute
  win (`[[fallthrough]]`) was already taken in task 4. **Recommendation: leave the
  `ATTRIBUTE_*` macros as `__attribute__`.**

## Outcome

Sweeps 1 (`-fcommon` drop) + 2 (`nullptr`, 599 conversions) done and verified
(image + 43/43 tests). Sweep 3 skipped on inspection (net-negative). Still open,
Bill's call: fixed-underlying-type enums, full `mst_Boolean`→`bool` width audit.
