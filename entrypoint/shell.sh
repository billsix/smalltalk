#!/bin/env bash
# Interactive dev shell. The image already built gst once at image-build time
# (/root/smalltalk/build-meson/gst present when the source isn't bind-mounted over
# it). For the modernization workflow, `make shell` bind-mounts the host repo here
# so your edits persist to the host — rebuild after editing with:
#
#     build.sh                        # full: meson setup (if needed) + compile
#     meson compile -C build-meson    # fast, parallel-safe: recompile after an edit
#
cd /root/smalltalk
exec bash
