#!/bin/sh
# Meson test runner for GNU Smalltalk's regression tests (task 5 — replaces the
# autotools autotest `make check`). Mirrors testsuite.at's AT_CHECK_GST for the
# simple .st/.ok cases: run `gst -r <name>.st` (regression mode) with stdout+stderr
# merged, from the tests/ dir, and diff against <name>.ok.
# Usage: run-test.sh <gst> <gst.im> <kernel-dir> <tests-dir> <name>
set -u
# Meson passes the gst/gst.im paths relative to the build dir (this script's
# initial CWD); resolve to absolute BEFORE cd-ing into tests/ (same gotcha as
# build-star.sh).
build_pwd=$(pwd)
abspath() { case "$1" in /*) printf '%s' "$1" ;; *) printf '%s/%s' "$build_pwd" "$1" ;; esac; }
GST=$(abspath "$1"); IMAGE=$(abspath "$2"); KERNEL="$3"; TESTDIR="$4"; NAME="$5"

cd "$TESTDIR" || exit 99
actual=$("$GST" --image-file="$IMAGE" --kernel-directory="$KERNEL" -r "$NAME.st" 2>&1)

# diff expected (.ok) against actual; \r stripped to match the autotest harness
printf '%s\n' "$actual" | tr -d '\r' | diff -u "$NAME.ok" - >&2
