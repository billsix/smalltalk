#!/bin/env bash
#
# Build GNU Smalltalk with **Meson** (task 5 migration, done through milestone 7).
# Meson generates config.h, runs the genbc/genvm/genprims codegen, builds libgst +
# gst/gst-tool + the gst.im image, the .star packages, and the C-extension modules
# — all with exact dependency tracking (so, unlike the old autotools build, it is
# `-j`-safe: no clean-serial fallback needed).
#
# The autotools files (configure.ac, Makefile.am, build-aux/*.m4) still live in the
# tree for now (deletion pending Bill's go-ahead) but Meson is the shipped build.
#
# Runs at image-build time (Dockerfile) and interactively (`make shell`, then
# re-run this — or just `meson compile -C build-meson` — after editing source).
set -euo pipefail

SRC="${1:-/root/smalltalk}"
cd "$SRC"

# c_std=gnu2x (GNU-dialect C23 — the task-4 modernization); keep the load-bearing
# GCC extensions. Configure once; recompiles are incremental + parallel-safe.
if [ ! -d build-meson ]; then
  meson setup build-meson
fi
meson compile -C build-meson

echo
echo "=== build complete: $SRC/build-meson/gst ==="
./build-meson/gst --version | head -1
