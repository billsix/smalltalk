# Task 16 — can the ImGui backend run as WebAssembly?

**Status:** proposed — needs go-ahead. **Depends on [[15-imgui-gui-backend]]**
(a positive feasibility verdict). **Investigation / feasibility**, not applied work.
**Priority:** 6  **Difficulty:** 9
**Roadmap:** [[roadmap-phase2]] GUI direction. **Depends on:** [[15-imgui-gui-backend]].
Relates to [[13-jit-lightning]] (JIT is off — a help here).

## BLUF

If an ImGui backend is feasible ([[15-imgui-gui-backend]]), investigate compiling
**GNU Smalltalk + the ImGui IDE to WebAssembly** so it runs in a browser — the way
`github.com/billsix/towersofhanoi` `cpp/` compiles its native ImGui app to wasm.
"Done" = a feasibility report on wasm-compiling the VM + UI, with the blockers
named. The hard part is **the VM**, not ImGui.

## Context (cold-start)

- **Precedent:** towersofhanoi `cpp/` = Emscripten → WebGL-ES3 + ImGui, same UI as
  native. Reuse its Emscripten toolchain and shell.
- **The VM is the risk.** GNU Smalltalk is a C bytecode VM (`libgst/`, ~46 KLOC)
  with a hand-written generational GC, an image-file bootstrap (`gst.im`, a
  snapshot of object memory), dynamic C-extension loading (`.so`), `setjmp`/`longjmp`
  on the interpreter/signal path (~20 sites), signals, and `mmap`. Several of those
  are awkward under wasm.
- **JIT is off** (interpreter-only; the lightning JIT is parked and x86-64-broken —
  [[13-jit-lightning]]). That is **good** for wasm: no native codegen to port.

## What to investigate

1. **Compile `libgst` under Emscripten** (clang→wasm): what breaks (syscalls,
   `mmap`, `dlopen`, signal use)?
2. **The image file:** bundle `gst.im` as an Emscripten preloaded/embedded file;
   confirm the bootstrap reads it from the virtual FS. Size budget for the web.
3. **Module loading:** wasm has no `dlopen` by default. Plan to **static-link** a
   fixed set of C-extension modules (the ImGui UI module + essentials) instead of
   runtime `.star`/`.so` loading. Which modules must be in the web build?
4. **`setjmp`/`longjmp`:** Emscripten supports it (via a flag, with a cost) — confirm
   the interpreter's use is covered, and measure the cost.
5. **ImGui host:** Emscripten's SDL port + WebGL (as towersofhanoi does); reuse the
   SDL 3 host from [[15-imgui-gui-backend]].
6. **Persistence:** can the browser image be snapshotted back (IndexedDB), or is the
   web build read-only-image?

## Deliverable

- `tasks/reference/wasm-vm-feasibility.md` (durable): per-blocker verdict (compiles /
  needs-work / blocker), the static-link module plan, the image-bundling approach,
  and a rough effort estimate.

## Open questions

1. Acceptable to ship the web build with a **fixed, statically-linked module set**
   (no runtime package loading)? (Recommendation: yes — it is the only realistic
   wasm path.)
2. Read-only image in the browser, or image persistence via IndexedDB?
3. Image-size budget for a browser download?
