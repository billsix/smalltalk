#!/bin/env bash
#
# Build GNU Smalltalk with the *legacy* toolchain recipe established while
# containerizing this fork on Fedora 44 / GCC 16 (see tasks/1-podman-legacy-build.md
# and CLAUDE.md). This is the "get the old autotools build green" path — real C23
# modernization is a later task; here we only pin the C dialect and demote the
# GCC-14+ pointer/implicit hard-errors back to warnings so the pre-standard K&R C
# compiles.
#
# Runs both at image-build time (Dockerfile) and interactively (`make shell` then
# re-run this after editing source). Out-of-tree: everything lands in ./build so
# the hand-written root Makefile is never clobbered by configure's generated one.
set -euo pipefail

SRC="${1:-/root/smalltalk}"
cd "$SRC"

# 1. Bootstrap autotools. -f (force) is required: plain `autoreconf -vi` dies in
#    autopoint ("Some files have been locally modified ... --force not specified").
#    Needs gettext-devel installed.
autoreconf -vfi

# 2. Out-of-tree configure. --disable-jit → interpreter-only (minimal) build; the
#    bundled GNU lightning JIT wants executable memory and arch-specific paths and
#    is out of scope for the first green build.
mkdir -p build
cd build
../configure --disable-jit \
    CFLAGS="-std=gnu17 -fcommon -g -O2 \
            -Wno-error=incompatible-pointer-types \
            -Wno-error=implicit-function-declaration \
            -Wno-error=implicit-int \
            -Wno-error=int-conversion"

# 3. Build. -std=gnu17 restores K&R empty-paren "()" = unspecified-args semantics
#    (GCC's C23 default reads "()" as "(void)" and rejects every real call);
#    -fcommon undoes GCC-10's -fno-common (tentative-definition multiple-def links);
#    the -Wno-error=* demote GCC-14+'s now-default hard errors on the old code.
# Parallel first for speed, then a serial pass to finish. The legacy recursive
# build has undeclared inter-target dependencies (generated headers vm.inl /
# prims.inl / match.h vs the units that #include them), so a cold `-j` build can
# race and die; the serial `make` resumes and completes it deterministically.
# (Proper parallel-safe deps are a build-system concern for the Meson migration.)
make -j"$(nproc)" || make

echo
echo "=== build complete: $SRC/build/gst ==="
./gst --version | head -1
