# Task 19 — compare Pharo, Squeak, Smalltalk-80, and GNU Smalltalk

**Status:** proposed — needs go-ahead. **Research + write-up**, not applied work.
**Priority:** 4  **Difficulty:** 3
**Roadmap:** [[roadmap-phase2]] exploration. Feeds the GUI/debugger direction
([[14-debugger-parity-with-squeak]], [[15-imgui-gui-backend]]) and the Croquet
investigation ([[17-croquet-teatime-distributed]]).

## BLUF

Research, compare, and contrast **Pharo**, **Squeak**, the original
**Smalltalk-80**, and **GNU Smalltalk** — what features each has and lacks — to map
where GNU Smalltalk stands and what is worth pursuing. "Done" = a comparison
reference doc: a feature matrix plus prose on gst's unique strengths and its gaps.

## Context (cold-start)

- **GNU Smalltalk** is a headless-/script-first ANSI Smalltalk: a C bytecode VM, a
  CLI `gst`, file-in/file-out, `.star` packages, with an *optional* GTK IDE
  (VisualGST). Interpreter-only on x86-64 (JIT parked — [[13-jit-lightning]]).
- **Squeak / Pharo** are **image-centric live environments**: Morphic UI, a rich
  IDE, debugger-driven development, modern JITs (Cog/Sista). **Smalltalk-80** is the
  Blue Book reference the others descend from.
- This comparison is the **reference bar** several other tasks cite (Squeak-class
  debugger, Squeak-class live IDE), so doing it well makes those tasks concrete.

## Axes to compare

- **Live programming / IDE:** Morphic, class browser, inspector, debugger (edit-and-
  continue, current-statement highlight), `become:`, "doesNotUnderstand"-driven
  development. gst's VisualGST vs Squeak/Pharo tools.
- **Language:** ANSI compliance, traits (Pharo), class extensions, blocks/closures,
  exceptions, reflection, FFI.
- **VM:** JIT (Cog/Sista vs gst interpreter + the parked lightning), GC, image
  format, 64-bit support.
- **Ecosystem / tooling:** package & version management (Metacello/Monticello,
  Iceberg/git in Pharo) vs gst `packages/.star`; headless/scripting (gst's strength);
  deployment footprint.
- **Reach:** web (Amber/wasm, Pharo-wasm efforts), embedding, C integration (gst's
  strength).

## What to produce

- `tasks/reference/smalltalk-dialect-comparison.md` (durable): a **feature matrix**
  (rows = features, columns = the four dialects, cells = have/partial/none + a note),
  then prose on **what gst uniquely offers** (CLI/scripting, small footprint, C
  embedding, ANSI focus) and **what it lacks** (live-IDE maturity, modern package
  management, a working JIT, Morphic-class UI).

## Open questions

1. Include additional dialects (Cuis, Dolphin, VA Smalltalk, Amber, Pharo-on-wasm)?
2. Is the goal to **prioritize gst improvements** from the identified gaps (feed a
   roadmap), or purely informational? (Recommendation: end the doc with a short
   "gaps worth closing in gst" list that other tasks can pull from.)
