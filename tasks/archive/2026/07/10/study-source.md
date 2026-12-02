# Study the GNU Smalltalk source in depth

**Status:** DONE — 2026-07-10

**Roadmap:** \[[roadmap]\] task 2 of 5

## Goal

Understand the source before touching it: the layout, what kind of C the VM is, the
object model, the interpreter, how the image is built, and the codegen — so the C23
modernization (task 4) and Meson migration (task 5) are planned, not blind.

## Repo shape (Fedora 44, GCC 16.1.1)

| Area | Files | Size | What it is |
| -- | -- | -- | -- |
| `libgst/` | 28 `.c` + 34 `.h` | **~42 K LoC C** | the VM (this is the C we modernize) |
| `main.c`, `gst-tool.c` | 2 | ~1 K LoC | the `gst` driver + CLI tools |
| `kernel/` | 123 `.st` | ~55 K LoC | Smalltalk kernel classes → compiled into `gst.im` |
| `packages/` | 46 pkgs, 1077 files | — | optional Smalltalk+C add-ons (SDL, GTK, DBI, seaside…) |
| `lib-src/` | 70 | — | **bundled gnulib-style compat** (regex, getopt, alloca, long-double math, inet_ntop…) — the ancient relics |
| `lightning/` | 25 | — | GNU lightning JIT, arch dirs `i386/ ppc/ sparc/` (no x86-64 → JIT off) |
| `snprintfv/` | 85 | — | bundled printf implementation |
| `tests/` | 98 | — | `make check` testsuite (autotest) |
| `doc/`,`examples/`,`scripts/`,`build-aux/` | — | — | docs, demos, helpers, autotools aux |

## VM architecture (`libgst/`)

**Layering (dependency spine = three headers):**

- `gst.h` — shared type vocabulary: `OOP` (`struct oop_s *`), `struct object_s`, tagging
  predicates `IS_INT`/`IS_OOP`, the `PTR` macro, `mst_Boolean` enum.
- `gstpub.h`/`gstpub.c` — the **public** C-extension API, a `struct VMProxy` vtable of
  function pointers (the only surface an embedder touches).
- `gstpriv.h` — the **master private include**: pulls `config.h`, system headers,
  `gst.h`, every subsystem header, then the `.inl` inline bodies. Every libgst `.c`
  includes it and sees the whole VM. Owns the tagged-int / stack macros.

| Layer | Files |
| -- | -- |
| Public embedding API | `gstpub`, `callin`, `cint` (C interfacing) |
| Interpreter / scheduler | `interp.c` + `interp-bc.inl`/`interp-jit.inl`, `xlat.c` (JIT) |
| Object memory / GC | `oop`, `alloc`, `heap`, `save` |
| Class/method dicts | `dict`, `sym` (symbols) |
| Compiler | `comp`, `opt` (optimizer), `byte` (bytecode assembly) |
| Parser front-end | `gst-parse`, `lex`, `tree`, `input` |
| Numerics/other | `mpz` (bignums), `real`, `re` (regex), `print` |

**Object model.** An `OOP` is an *indirect* pointer into a global object table
(`_gst_mem.ot`); each slot is `{ data pointer, flags }`. Objects start with a 2-word
header (size, class). SmallIntegers are **tagged, not boxed** (low bit = 1;
`FROM_INT`/`TO_INT` shift by 1). `nil`/`true`/`false`/Characters live at fixed negative
table indices. Lives in `oop.c` (2358 LoC).

**GC = generational hybrid.** Newspace (eden + 2 survivor spaces) is collected by a
**Cheney copying scavenger**; survivors are **tenured** to oldspace. Oldspace is
**incremental mark-sweep**, a few OOPs swept per allocation. A **write barrier** tracks
dirtied oldspace pages ("grey pages") via a **libsigsegv** page-fault handler (→ why
`libsigsegv-devel` is a build dep). Liveness is in the flag bits (`F_OLD`,
`F_REACHABLE`, `F_WEAK`, `F_EPHEMERON`, survivor-half bits).

**Interpreter = token-threaded computed-`goto` (GCC extension).** Core loop
`_gst_interpret` in `interp-bc.inl`; dispatch is `goto *dispatch_vec[*ip]`, **no
switch**. A second `monitored_byte_codes` vector is swapped in to service async
signals/preemption at sequence points. Heavy `register`-pinned locals (perf model). A
parallel **JIT** path (`interp-jit.inl` + `xlat.c`, 3927 LoC) exists but is off here
(`--disable-jit`; lightning has no x86-64 backend anyway).

**Primitives** are declared in `prims.def` and dispatched via a function-pointer table
`_gst_primitive_table[]`, keyed by a method's primitive index, fronted by a
method-lookup cache.

**Image (`gst.im`) bootstrap — the "cold build":**

1. **C genesis:** `dict.c:_gst_init_dictionary` hand-builds the primordial object graph
   in C (Smalltalk, Processor, symbol table, the built-in class hierarchy from a static
   `class_info[]` table), then tenures it.
2. **Kernel compile:** the driver reads `kernel/*.st`, each parsed (`gst-parse.c`) and
   compiled (`comp.c`) into real `CompiledMethod` objects installed into class method
   dictionaries; top-level statements run immediately.
3. **Snapshot:** `save.c:_gst_save_to_file` serializes the whole object table to
   `gst.im`; startup mmaps it, relocates/byte-order-fixes OOPs, and skips stages 1–2 on
   warm start. → This is why the build must generate `gst.im` (no prebuilt image ships)
   and why gst needs `--kernel-directory`/`--image-file` to bootstrap.

**Codegen — `.def` → `.inl` (IN the compile path).** Three little yacc+lex generator
programs transform declarative `.def` files into `#include`d C:

| Input | Generator | Output | Role |
| -- | -- | -- | -- |
| `byte.def` (47 KB) | `genbc` | `match.h` | `MATCH_BYTECODES` decoder macro (used by `byte.c`, `opt.c`, `xlat.c`) |
| `vm.def` (52 KB) | `genvm` | `vm.inl` | the **threaded interpreter** dispatch blocks + vectors (`#include`d by `interp-bc.inl`) |
| `prims.def` (142 KB) | `genprims` | `prims.inl` | each primitive → a C function + its table entry (`#include`d by `interp.c`) |

Plus `builtins.gperf`→`builtins.inl` (gperf hash) and checked-in `superop*.inl`.
**Critical for task 4:** `*.inl`/`match.h` are **build artifacts, not in the tree** —
regenerated every build. So **modernizing generated code means editing the
`.def`/`.y`/`.l` generators**, not the outputs, or the dialect regresses on rebuild.

## What kind of C is this? (feeds task 4)

Effectively **C89/ANSI with pre-standard declarations + bundled compat**, written to
still compile on pre-ANSI compilers. `configure.ac` is old: `AC_PREREQ(2.63)`,
deprecated `AC_PROG_LIBTOOL`, and it probes `AC_C_INLINE`/`AC_C_RESTRICT` (i.e. the code
guards `inline`/`restrict` for compilers that lack them).

**Modernization hazard inventory (categories, roughly severity-ordered):**

1. **Empty-paren declarations `foo ();`** — ~359 across `*.c/*.h`. In K&R this is
   "unspecified args"; **C23 reads `()` as `(void)`**, so every real call errors. *This
   is the crux Bill hit.* Mostly in headers (`gst.h`, `gstpriv.h`, `oop.h`, `genbc.h`)
   and static fwd-decls (`oop.c`, `interp.c`, `heap.c`). Many redeclare libc functions
   (`alloca`, `strdup`, `getpagesize`) modern headers already have — those can often
   just be deleted.
2. **`-Wincompatible-pointer-types` now a hard error** (GCC 14+): e.g.
   `packages/iconv/iconv.c` `const char **` vs glibc `char **restrict`.
3. **Implicit-int / implicit-function-declaration** fallout on strict compile.
4. **`PTR` macro** instead of `void *` (heavy in `xlat.c` 74×, `save.c`, `alloc.c`,
   `gstpub.h`) — mechanical replace.
5. **Home-grown `mst_Boolean {false,true}`** predating `<stdbool.h>`/C23 `bool`.
6. **Pre-ANSI conditional fallbacks:** `#if !defined(__STDC__)`,
   `#define inline __inline__`, `_MSC_VER` faking `__STDC__`, obstack
   function-pointer-through-long.
7. **Load-bearing GCC extensions to PRESERVE (not "modernize away"):** computed `goto`
   (the whole threaded interpreter), `register` + `__asm` register pinning
   (`md-config.h`), statement-exprs + inline `asm` (`add_with_check`),
   `__builtin_expect` (`COMMON`/`UNCOMMON`), `__builtin_prefetch`. C23 keeps these as
   GNU extensions under `-std=gnu2x`; the port must stay GNU-dialect, not ISO.

## Implications for later tasks

- **C23 modernization (\[[c23-modernization]\]):** target categories 1–6 above; keep 7.
  Edit **generators** (`.def`/`.y`/`.l`), not generated `.inl`. Land it in slices
  (headers first — the empty-paren prototypes — then per-subsystem), rebuilding green
  each slice. The bundled `lib-src/` relics are a separable sub-effort (could be dropped
  in favor of the platform's libc/gnulib where F44 provides it).
- **Meson migration (\[[meson-migration]\]):** the build must reproduce the `gen*` →
  `.inl` codegen, the gperf/awk post-passes, the two-stage image bootstrap (`gst.im`),
  libtool module builds for packages, and the `-j`-unsafe dependency edges (Meson makes
  these explicit, fixing the parallel race noted in task 1). `--disable-jit` keeps
  `xlat.c`/lightning out of scope initially.

## Method note

Structural metrics gathered by hand; the `libgst/` architecture deep-read done by a
sub-agent reading `gstpriv.h`, `oop.c`, `interp*.inl`, `comp.c`, `dict.c`, `save.c`, and
the `.def`/gen\* codegen. No source modified.
