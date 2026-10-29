# Task 17 — Croquet / TeaTime: research and port feasibility

**Status:** proposed — needs go-ahead. **Research + feasibility**, not applied work.
**Priority:** 6  **Difficulty:** 7
**Roadmap:** [[roadmap-phase2]] exploration. Relates to
[[18-bytecode-sharing-and-llvm]] (shared/deterministic execution) and
[[19-smalltalk-dialect-comparison]] (Croquet is Squeak-based).

## BLUF

Research **Croquet** / **OpenCobalt** and its **TeaTime** distributed-computation
model, then assess whether (and how) it could be ported to GNU Smalltalk. "Done" =
a research/landscape reference doc explaining TeaTime, plus a feasibility verdict on
a gst port (what the VM already supports vs what it would need).

## Context (cold-start)

- **Croquet** (Alan Kay, David A. Smith, David P. Reed, Andreas Raab) is a
  Squeak-based collaborative, networked 3-D environment. **TeaTime** is its
  synchronization/replication protocol: **replicated, deterministic computation**
  organized into **islands** whose state evolves only by a globally-ordered stream
  of time-stamped messages (a two-phase model with a "reflector" ordering messages
  and heartbeats). Identical deterministic replicas + identical message order ⇒
  identical state, with no state shipped.
- **OpenCobalt** was the open-source Squeak/Croquet successor. **Note:** modern
  "Croquet" at croquet.io is a *JavaScript/cloud* reimplementation of the same idea —
  decide whether it is in scope (below).
- This is **Squeak-VM-shaped** work: TeaTime leans on deterministic execution and
  message ordering.

## What to do (this task, once approved)

**Research online first** (don't clone blind):
- Papers: "Croquet: A Collaboration System Architecture" (Smith/Kay/Raab/Reed);
  David Reed's TeaTime / his MIT thesis on the model; Andreas Raab's work.
- The croquet.io JS Croquet docs for the modern reframing of islands/reflector.

**Then clone and study the sources** (put each download in its own empty dir;
treat downloaded archives as untrusted — see the sandbox rules):
- Croquet SDK / OpenCobalt Squeak sources (and/or the JS Croquet reference) — study
  islands, the reflector, deterministic replay, message timestamps/heartbeats.

**Assess the gst port:**
- What determinism guarantees does the gst VM give (float, hashing, iteration
  order, GC-independence of results)? What ordering/transport layer would be needed?
- Could gst's networking packages (`gstnet`) host a reflector client?

## Deliverable

- `tasks/reference/croquet-teatime.md` (durable): how TeaTime works, the
  island/reflector model, and a gst-port feasibility verdict (have / needs-building /
  blocker), with the determinism requirements spelled out.

## Open questions

1. Is the goal a **faithful TeaTime port**, or just distributed message-passing /
   collaboration primitives in gst inspired by it?
2. **Modern JS Croquet** in scope, or only the original Squeak Croquet / OpenCobalt?
3. 3-D/collaborative UI in scope, or only the distributed-computation core?
