#!/bin/env bash
# Format the VM's C sources with clang-format. Scoped to the code we actually
# edit during modernization (libgst/ + the top-level drivers); the bundled
# third-party libraries (lib-src/, lightning/) are left alone. No-op if
# clang-format isn't installed (USE_EMACS=0 lean image).
#
# Runs every step and exits non-zero if any failed, so one run reports all of them.
command -v clang-format >/dev/null 2>&1 || { echo "clang-format not installed; skipping"; exit 0; }
cd /root/smalltalk || exit 1
status=0
find libgst \( -iname '*.c' -o -iname '*.h' \) -print0 | xargs -0 -r clang-format -i || status=1
clang-format -i main.c gst-tool.c || status=1
exit $status
