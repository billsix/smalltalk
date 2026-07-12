#!/bin/env bash
#
# Build GNU Smalltalk on Fedora 44 / GCC 16. The source has been modernized to
# compile under -std=gnu2x (GNU-dialect C23) — see tasks/ (task 4) and CLAUDE.md.
# We keep the load-bearing GCC extensions (computed goto, register/asm pinning,
# __builtin_*), so it is gnu2x, not ISO c2x.
#
# Runs both at image-build time (Dockerfile) and interactively (`make shell` then
# re-run this after editing source). Out-of-tree: everything lands in ./build so
# the hand-written root Makefile is never clobbered by configure's generated one.
set -euo pipefail

SRC="${1:-/root/smalltalk}"
cd "$SRC"

# --disable-jit → interpreter-only (minimal) build; the bundled GNU lightning JIT
# wants executable memory / arch-specific paths and is out of scope here.
# -fcommon undoes GCC-10's -fno-common default (tentative-definition multiple-def
# links); dropping it is a later modernization slice.
CFLAGS_GST="-std=gnu2x -fcommon -g -O2"

configure_out_of_tree () {
  mkdir -p build
  cd build
  ../configure --disable-jit CFLAGS="$CFLAGS_GST"
}

# 1. Bootstrap autotools. -f (force) is required: plain `autoreconf -vi` dies in
#    autopoint ("Some files have been locally modified ... --force not specified").
#    Needs gettext-devel installed.
autoreconf -vfi

# 2. Configure + build. The legacy recursive make has undeclared inter-target
#    deps (generated headers vm.inl/prims.inl/match.h/genbc-decl.h vs the units
#    that #include them), so a cold `-j` build can race. Worse, a raced parallel
#    build leaves partial/corrupt artifacts (a bad gst.im, half-written .star)
#    that a same-dir serial retry happily *reuses* → gst core-dumps building
#    packages. So the reliable fallback is a **clean** serial rebuild in a fresh
#    dir, not `|| make`. (Proper parallel-safe deps come with the Meson migration.)
configure_out_of_tree
if make -j"$(nproc)"; then
  :
else
  echo ">>> parallel build raced (known legacy -j-unsafety); clean serial rebuild"
  cd "$SRC"
  rm -rf build
  configure_out_of_tree
  make
fi

echo
echo "=== build complete: $SRC/build/gst ==="
./gst --version | head -1
