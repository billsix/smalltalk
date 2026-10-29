# Task 18 — shareable bytecode, and bytecode → LLVM for performance

**Status:** proposed — needs go-ahead. **Investigation / feasibility**, not applied work.
**Priority:** 5  **Difficulty:** 8
**Roadmap:** [[roadmap-phase2]] exploration. Relates to [[13-jit-lightning]] (the
parked JIT) and [[17-croquet-teatime-distributed]] (sharing/determinism).

## BLUF

Investigate two linked questions: **(a)** does GNU Smalltalk store compiled methods
as bytecode that could be **shared** between images/processes (a distribution or
exchange format)? and **(b)** could that bytecode be compiled to **LLVM IR** for
performance — an alternative to the parked GNU lightning JIT ([[13-jit-lightning]])?
"Done" = a findings doc on the bytecode format + a feasibility verdict on both.

## Context (cold-start)

- gst compiles `.st` → **bytecode** held in `CompiledMethod`/`CompiledBlock` objects,
  persisted inside **`gst.im`** (a ~4 MB snapshot of object memory). The interpreter
  is a **token-threaded computed-`goto`** loop over that bytecode (`interp-bc.inl`);
  the bytecode set is defined by the codegen (`libgst/*.def`, `genbc`). See the
  archived VM study `tasks/archive/2026/07/10/2-study-source.md`.
- The **JIT** (GNU lightning 1.x, `libgst/xlat.c` translating bytecode→native) is
  **parked** — the bundled x86-64 backend is incomplete ([[13-jit-lightning]]). The
  interpreter is the shipped path (43/43).

## What to investigate

**(a) Shareable bytecode:**
- The on-disk/in-image bytecode format (`*.def` + `genbc`; the `CompiledMethod`
  header/literals/bytecode layout). Is it **position-/image-independent** enough to
  serialize one method and load it into a *different* image?
- What gst already offers: `ObjectDumper` / `storeOn:` / the `.star` package format /
  the `.im` image — can any serve as a method-exchange format (compare to Pharo's
  Fuel, or Smalltalk `.sources`/`.changes`)?
- What "shared" means here — a distribution format (ship precompiled packages) vs
  inter-process / distributed exchange (ties to [[17-croquet-teatime-distributed]]).

**(b) Bytecode → LLVM:**
- Could a bytecode→LLVM-IR path (AOT over the image's methods, or JIT of hot methods
  via LLVM ORC/MCJIT) replace lightning? LLVM brings a complete modern x86-64 backend
  — exactly lightning 1.x's gap.
- What the lowering must model: tagged/immediate pointers (SmallInteger tagging), the
  object-memory/GC safepoints and read/write barriers, inline caches / send sites,
  non-local return (block `^`), `#become:`. Study how `xlat.c` already does these for
  lightning as the template.
- Cost: LLVM as a build/runtime dependency and its footprint vs the small-VM ethos.

## Deliverable

- `tasks/reference/bytecode-and-codegen.md` (durable): the bytecode format, whether
  it is shareable and how, and an LLVM feasibility verdict (AOT vs JIT, what must be
  modeled, the dependency cost) measured against the existing lightning design.

## Open questions

1. LLVM as **AOT** (compile the image's methods ahead of time) or **JIT** (hot
   methods only)?
2. Is adding **LLVM as a dependency** acceptable given the project's small-footprint,
   self-contained-image ethos?
3. Is "shared bytecode" meant as a **distribution** format or an **inter-process /
   distributed** one (→ [[17-croquet-teatime-distributed]])?
