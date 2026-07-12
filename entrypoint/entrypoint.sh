#!/bin/env bash
# Image ENTRYPOINT. Runs the freshly built gst from the out-of-tree build dir.
# We pass an explicit --image-file (and --kernel-directory) so gst bootstraps its
# compiled kernel image regardless of the working directory — without them gst
# only finds gst.im when CWD is the build dir ("couldn't load 'Builtins.st' ...
# image bootstrap failed"). With no args, prints the version banner; otherwise
# passes args straight through (e.g. a .st file to run). Used by `make example`.
BUILD=/root/smalltalk/build-meson
GST="$BUILD/gst"
if [ "$#" -eq 0 ]; then
    exec "$GST" --version
fi
exec "$GST" --image-file="$BUILD/gst.im" \
            --kernel-directory=/root/smalltalk/kernel "$@"
