#!/bin/sh
# Generate the arch-selected GNU lightning headers that <lightning/lightning.h>
# pulls in: asm.h / core.h / fp.h / funcs.h.  The autotools build symlinked these
# to the host arch's files; we emit tiny wrapper headers instead of symlinks, so
# the nested relative `#include "asm-i386.h"` inside asm-{32,64}.h resolves from
# the physical i386/ directory rather than from the wrapper's location.
#
# The i386 backend splits into 32- and 64-bit variants (asm-32.h / asm-64.h, …);
# funcs.h is shared.  ppc/ and sparc/ ship a single unsplit set.
#
# Usage: gen-lightning.sh <lightning-src-dir> <arch> <stamp>
#   arch = x86_64 | x86 | ppc | sparc  (Meson's host_machine.cpu_family())
set -eu
DIR="$1"; ARCH="$2"; STAMP="$3"

case "$ARCH" in
  x86_64) sub=i386; suf=-64 ;;
  x86)    sub=i386; suf=-32 ;;
  ppc)    sub=ppc;  suf=    ;;
  sparc)  sub=sparc; suf=   ;;
  *) echo "gen-lightning: no lightning backend for CPU '$ARCH'" >&2; exit 1 ;;
esac

for h in asm core fp; do
  printf '#include "%s/%s%s.h"\n' "$sub" "$h" "$suf" > "$DIR/$h.h"
done
# funcs.h has no 32/64 split in the i386 backend.
printf '#include "%s/funcs.h"\n' "$sub" > "$DIR/funcs.h"

: > "$STAMP"
