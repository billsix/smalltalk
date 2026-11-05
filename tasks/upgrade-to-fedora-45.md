# Upgrade the container base from Fedora 44 to Fedora 45

**Status:** in progress
**Priority:** 3
**Difficulty:** 5

## BLUF

Bump `Dockerfile` from `registry.fedoraproject.org/fedora:44` to `fedora:45` and
get `make image` green nested. The image builds **GNU Smalltalk from source**
(meson via `build.sh`) at image-build time, so that compile is the gate. "Done"
= the image builds on the 45 base.

## Context (read first)

Part of a fleet-wide Fedora 44 → 45 bump (William Emerison Six
<billsix@gmail.com>, 2026-11-05). Fedora 45 ships **GCC 16.2, glibc 2.44**.
Primary risk: compiling GNU Smalltalk (an older C codebase) under **GCC 16** —
newer GCC major versions default more warnings to hard errors (e.g.
implicit-function-declaration, incompatible-pointer-types), which old C can trip.
Secondary: one of the many `-devel` packages (GTK3/SDL3/tcl-tk/cairo/…) renamed
or dropped in Fedora 45.

Note: this repo's `commit.gpgsign` was already `false` before this work — leave
it false at completion (do not set it to true).

## Plan

1. `Dockerfile`: `fedora:44` → `fedora:45`.
2. `make image` nested; on a gst compile failure, research the specific GCC 16
   diagnostic and fix minimally (discretion; log here). On a `dnf` failure, find
   the 45 package name.
3. Re-run until green; stage by path; archive (leave gpgsign false).

## Notes / findings

(appended as the build runs)
