# Upgrade the container base from Fedora 44 to Fedora 45 (done)

Done 2026-11-05 (William Emerison Six <billsix@gmail.com>). Part of a fleet-wide
Fedora 44 → 45 bump.

## What changed

- `Dockerfile`: `registry.fedoraproject.org/fedora:44` → `fedora:45`.

No source changes. `make image` green nested on the 45 base: it builds **GNU
Smalltalk from source** (meson via `build.sh` — config.h, codegen, libgst,
gst/gst-tool, gst.im, .star packages) and all the `-devel` deps
(GTK3/SDL3/tcl-tk/cairo/…) installed from the Fedora 45 repos with no renames.
Image `localhost/gnu-smalltalk:latest`.

gst compiled clean under **GCC 16** (the main risk for an older C codebase) and
runs — smoke test `(6 * 7) printNl.` → `42` via the build-tree
`/root/smalltalk/build-meson/gst`.

(`commit.gpgsign` was already `false` in this repo before the work and is left
false.)
