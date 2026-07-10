#!/bin/env bash
# Interactive dev shell. The image already built gst once at image-build time
# (/root/smalltalk/build/gst present when the source isn't bind-mounted over it).
# For the modernization workflow, `make shell` bind-mounts the host repo here so
# your edits persist to the host — rebuild after editing with:
#
#     build.sh                 # full: autoreconf + configure + make (out-of-tree)
#     make -C build -j$(nproc)  # fast: just recompile after a source edit
#
cd /root/smalltalk
exec bash
