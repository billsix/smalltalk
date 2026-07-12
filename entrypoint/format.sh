#!/bin/env bash
# Format the VM's C sources with clang-format. Scoped to the code we actually
# edit during modernization (libgst/ + the top-level drivers); the bundled relic
# libraries (lib-src/, lightning/, snprintfv/) are left alone. No-op if
# clang-format isn't installed (USE_EMACS=0 lean image).
command -v clang-format >/dev/null 2>&1 || { echo "clang-format not installed; skipping"; exit 0; }
cd /root/smalltalk
find libgst \( -iname '*.c' -o -iname '*.h' \) -print0 | xargs -0 -r clang-format -i
clang-format -i main.c gst-tool.c 2>/dev/null || true
