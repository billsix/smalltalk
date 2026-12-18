#!/bin/env bash
# Interactive dev shell. The image already built gst once at image-build time
# (/root/smalltalk/build-meson/gst present when the source isn't bind-mounted over
# it). For the modernization workflow, `make shell` bind-mounts the host repo here
# so your edits persist to the host — rebuild after editing with:
#
#     build.sh                        # full: meson setup (if needed) + compile
#     meson compile -C build-meson    # fast, parallel-safe: recompile after an edit
#
# set -e guards this setup only; the exec'd bash below is a fresh process.
set -e

cd /root/smalltalk || exit 1

# clangd reads build-meson/compile_commands.json (named by the repo's .clangd).
# Meson records absolute paths, so a build dir configured outside this
# container (another mount path) gives clangd paths that do not exist here.
# Configure one for this mount when it is missing, was set up elsewhere, or
# has no database; configuring writes compile_commands.json without compiling.
build_source=$(sed -n 's/.*"source": *"\([^"]*\)".*/\1/p' \
    build-meson/meson-info/meson-info.json 2>/dev/null || true)
if [ "$build_source" != "/root/smalltalk" ] ||
    [ ! -f build-meson/compile_commands.json ]; then
    if [ -n "$build_source" ] && [ "$build_source" != "/root/smalltalk" ]; then
        echo "shell.sh: build-meson was configured for $build_source;" \
            "reconfiguring it for /root/smalltalk" >&2
        rm -rf build-meson
    fi
    meson setup build-meson >/dev/null ||
        echo "shell.sh: configuring build-meson failed; clangd has no compile database" >&2
fi
exec bash "$@"
