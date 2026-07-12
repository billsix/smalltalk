# Task 7 — rip out snprintfv (use the system libc)

**Status:** in progress — started 2026-07-11
**Roadmap:** [[roadmap-phase2]] task 7. Safety net: `make check` (43 tests).

## Why

snprintfv is a bundled printf library kept only for (a) custom format specifiers
and (b) portability that glibc now covers. It's also where the float-formatting
bug the test suite caught lived. Removing it drops ~6 vendored `.c` + a quirky
build, and moves float/number formatting onto well-tested glibc printf.

## Complete usage inventory (the whole surface to replace)

- **`print.c`** — registers a **`%O`** specifier (print a Smalltalk object) and has
  a `print_*_to_stream(STREAM*, OOP)` family using `stream_printf`. 24 `stream_printf`,
  18 `STREAM`, the registration (`register_printf_function('O', printf_generic,
  printf_oop_arginfo)`, `spec->user = printf_oop`, `snv_malloc/realloc/free`).
- **`gst-parse.c`** — a local `filprintf(Filament*, …)` (via `stream_new` +
  `stream_vprintf`) for parse-error messages; `filnew(nullptr,0)` … `fildelete`.
- **gen\* generators** (`genbc`/`genvm`/`genprims`, decls in `genprims.h` etc.) —
  `filprintf(Filament*, …)` to emit generated code.
- Headers pulling snprintfv: `gstpriv.h`, `print.c`, `genbc.h`, `genvm.h`,
  `genprims.h`.

## Replacement mapping (glibc)

- **`%O`** → glibc **`register_printf_specifier('O', printf_oop, printf_oop_arginfo)`**
  (`<printf.h>`). Handler signature changes: `printf_oop(FILE *fp, const struct
  printf_info*, const void *const *args)`; arginfo gains `int *size`. Since glibc
  makes the specifier work across the *entire* printf family, `%O` then works in
  `fprintf`/`vsnprintf`/etc. everywhere — no `STREAM` needed.
- **`print_*_to_stream(STREAM*)`** → **`(FILE *fp)`** + `fprintf` (they only chain
  into each other and are ultimately called from the `%O` handler, which gets a
  `FILE*`).
- **`Filament`/`filnew`/`filprintf`/`fildelete`** → a small self-contained
  growable-buffer in **`libgst/gstprintf.{c,h}`** backed by `vsnprintf` (which
  honors the registered `%O`). Added to the `gst-aux` static lib so both the
  generators and libgst link it. Drop `stream_new`/`snv_filputc`/`SNV_UNLIMITED`.
- **Float formatting** moves to glibc printf → the snprintfv `HAVE_LONG_DOUBLE`
  workaround (task 6-adjacent) goes away with snprintfv itself.

## Steps

1. `libgst/gstprintf.{c,h}` — Filament + filnew/filprintf/fildelete (glibc-backed).
2. Rewrite `print.c`: `%O` via `register_printf_specifier`, `STREAM`→`FILE*`.
3. `gst-parse.c`: reimplement its local `filprintf` on the new Filament.
4. Generators + `genprims.h`/`genvm.h`/`genbc.h`: use `gstprintf.h`, drop snprintfv.
5. `gstpriv.h`: drop snprintfv includes.
6. Meson: add `gstprintf.c` to `gst-aux`; remove the `snprintfv` subdir,
   `snprintfv_dep`, and its include paths from libgst/gen*/packages.
7. `git rm -r snprintfv/`.
8. Verify: `make image` + `make check` (43/43) + `make example`. The floatmath /
   strings tests are the key checks that number formatting still works on glibc.

## Progress log
- (starting) writing gstprintf + print.c rewrite.
