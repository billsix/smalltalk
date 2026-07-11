#!/bin/sh
# Build the .star package archives for the Meson migration (task 5, milestone 6).
#
# A .star is just a zip of the package's .st files (per its package.xml) — building
# one is dependency-free (prereqs matter at package *load* time, not archive time),
# so we can batch every package.xml. gst-package must run from the source root so
# its subcommand script (scripts/Package.st) and the packages/ tree resolve.
#
# Usage: build-star.sh <gst-tool> <gst.im> <out-dir> <src-root> <stamp> [pkg.xml...]
# If any package.xml paths are given (relative to src-root), only those are
# archived — this is how Meson passes the dependency-gated "enabled" set that
# mirrors the old configure's GST_PACKAGE_ENABLE decisions (task 8). With none,
# every package is archived (the pre-gating behaviour).
set -eu
# Meson passes the tool/image/out/stamp as paths relative to the build dir (this
# script's initial CWD); resolve them to absolute BEFORE cd-ing to the source root
# (needed so gst-package finds scripts/Package.st and the packages/ tree).
build_pwd=$(pwd)
abspath() { case "$1" in /*) printf '%s' "$1" ;; *) printf '%s/%s' "$build_pwd" "$1" ;; esac; }
GST_TOOL=$(abspath "$1"); IMAGE=$(abspath "$2"); OUTDIR=$(abspath "$3")
SRCROOT="$4"; STAMP=$(abspath "$5")
shift 5
package_list="$*"

cd "$SRCROOT"
[ -n "$package_list" ] || package_list=$(find packages -name package.xml | sort)
built=0; skipped=0
for px in $package_list; do
  if "$GST_TOOL" gst-package --kernel-dir kernel --image "$IMAGE" \
       --srcdir=. --target-directory="$OUTDIR" "$px" >/dev/null 2>&1; then
    built=$((built + 1))
  else
    skipped=$((skipped + 1))
    echo "  skip (build-time): $px" >&2
  fi
done
echo "gst-package: $built package.xml archived, $skipped skipped" >&2
: > "$STAMP"
