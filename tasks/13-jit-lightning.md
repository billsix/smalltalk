# Task 13 — the JIT (GNU lightning): parked, with resume notes

**Status:** parked — NOT being pursued. The opt-in build infrastructure is in place
(committed); the bundled JIT does not work on x86-64. This doc is the context to
pick it up later if we ever want to. Do not spend time on it unless we decide to.

**Roadmap:** grew out of [[12-cleanup-unmaintained-code]] item A.1 (the `lightning/`
"dead weight" question) — we chose to keep it behind a flag rather than delete it.

## TL;DR

- The interpreter is the shipped path and works (43/43). The JIT is **off by
  default**.
- A `-Djit=true` Meson option exists (commit `a7329db3`) that wires the whole JIT
  path up. On **x86-64 it deliberately errors at configure time** because the
  bundled GNU lightning's x86-64 instruction backend is **incomplete**.
- We are **not** fixing it now. Leave `lightning/`, `xlat.c`, the JIT `#ifdef`s and
  the build option exactly as they are.

## How the JIT is structured (so you don't have to re-derive it)

- **`libgst/xlat.c`** (~3900 LoC) — the dynamic translator: walks a compiled
  method's bytecodes and emits native code via GNU lightning macros. Compiles to a
  near-empty **stub** unless `ENABLE_JIT_TRANSLATION` is defined.
- **`libgst/interp.c`** — the interpreter loop. At the top it does
  `#ifdef ENABLE_JIT_TRANSLATION #include "interp-jit.inl" #else #include
  "interp-bc.inl"`. Both `.inl` are **checked in** (no codegen needed): `interp-bc.inl`
  = plain bytecode loop, `interp-jit.inl` = the loop that calls into native code via
  `_gst_run_native_code`.
- **`lightning/`** — the bundled GNU lightning **1.x** headers (macro-based code
  emitter). `lightning.h` includes generated `asm.h`/`core.h`/`fp.h`/`funcs.h`
  (arch-selected symlinks/wrappers). Arch dirs: `i386/` (has **both** 32-bit
  `*-32.h` and 64-bit `*-64.h` variants + the shared `*-i386.h`), `ppc/`, `sparc/`.
- Other `ENABLE_JIT_TRANSLATION` sites: `xlat.h`, `interp.h`, `opt.c`, `comp.c`,
  `prims.def`, `oop.inl`, `oop.h`, `gstpriv.h`, `jitpriv.h`.

## The build option (what `-Djit=true` does — already in place)

- `meson_options.txt` — the `jit` boolean (default false).
- `meson.build` (the "JIT" block after `HAVE_LIGHTNING`) — when true: sets
  `ENABLE_JIT_TRANSLATION`, runs the header generator, adds `-Ilightning`, and
  **`error()`s immediately on `x86_64`** with a pointer to this doc.
- `build-aux-meson/gen-lightning.sh` — writes `lightning/{asm,core,fp,funcs}.h` as
  wrapper `#include`s to the host arch's files (wrappers, not symlinks, so the nested
  relative `#include "asm-i386.h"` resolves from the physical `i386/` dir). Selects
  `-64`/`-32` by `host_machine.cpu_family()`.
- `libgst/meson.build` — feeds the generated headers + `-Ilightning` into `libgst`.
- `libgst/xlat.{h,c}` — real prototypes for the JIT-path empty-paren decls
  (`_gst_run_native_code(PTR)`, `_gst_return_from_native_code(PTR)`,
  `_gst_reset_inline_caches(void)`). These were the C23 hazard that was invisible
  while `xlat.c` built as a stub; **already fixed**, so a future port starts clean.

To see the current failure yourself: `meson setup b -Djit=true` → configure error
on x86-64. (On 32-bit x86 it would proceed to compile — see below.)

## Why it doesn't work on x86-64 (the actual finding)

The bundled **GNU lightning 1.x x86-64 backend is unfinished**. `lightning/i386/
asm-64.h` and `core-64.h` reference instruction-encoding helper macros —
**`_r8`, `_u32P`, `_s32P`, `_PSI`, and the `_qO_*` family (`_qO_Mrm`, `_qO_r_X`,
`_qOr_Q`, `_qO_r_XB`, `_qO_Mrm_L`, `_qOs_Mrm_sL`, …)** — that are **defined nowhere
in the tree** and are used **only** by the 64-bit files (the 32-bit `*-32.h` don't
touch them). `core-64.h:86` also expands to malformed syntax ("expected expression
before ')'"). So `xlat.c` cannot compile against the 64-bit backend.

This is why gst historically shipped `--disable-jit`: the files exist, but the
x86-64 port was a work-in-progress that lightning 1.x abandoned when it did the
incompatible 2.x rewrite. The **32-bit x86 / ppc / sparc** backends in the bundled
copy are complete.

## If we ever want a working JIT — the options, ranked

1. **Port `xlat.c` to GNU lightning 2.x** — the right way. lightning 2.x is the
   maintained rewrite with a solid x86-64 backend but a *different* API
   (`jit_new_state`, `jit_prolog`, new mnemonics). Means rewriting most of `xlat.c`'s
   codegen against it. Bounded but real work; yields a genuine, maintained JIT.
2. **Prove-of-life on 32-bit (cheap, ~1h, optional)** — a multilib build (`-m32` +
   `glibc/gmp/libffi/…​.i686`) would let `-Djit=true` compile and run on the complete
   32-bit backend, confirming `xlat.c`/`interp-jit.inl` are fundamentally sound and
   only the 64-bit encoders are the problem. A satisfying data point; 32-bit gst is
   not otherwise useful. (Would need to relax the `x86_64`-only `error()` — the guard
   is on `cpu_family()`, so a 32-bit build already skips it.)
3. **Do NOT** hand-complete the lightning 1.x x86-64 encoders (`_r8`/`_u32P`/…). It's
   error-prone x86-64 instruction-encoding work (REX/ModRM/SIB, immediate widths)
   that hard-crashes or silently miscompiles when subtly wrong — and it invests in a
   dead upstream. lightning itself abandoned this; so should we.

## What NOT to do while parked

Leave it alone. Don't delete `lightning/`, don't strip the JIT `#ifdef`s, don't try
to "fix" the encoders. The default build stays interpreter-only and green; the
option is just there so a future effort has a switch and this doc has the map.
