#!/bin/sh
# Generate the glib package's libs.def — the dlAddSearchDir/dlOpen calls the
# gst-glib module runs at init to pull in the GLib shared libraries.  This is the
# Meson replacement for packages/glib/Makefile.am's `libs.def` rule (which looped
# over the pkg-config link flags).  Usage: gen-libsdef.sh <output-file>
set -eu
out="$1"
for i in $(pkg-config --libs glib-2.0 gobject-2.0 gthread-2.0); do
  case "$i" in
    -L*) echo "_glib_vm_proxy->dlAddSearchDir(\"${i#-L}\");" ;;
    -lG* | -lg*) echo "_glib_vm_proxy->dlOpen(\"lib${i#-l}\", false);" ;;
  esac
done | sort -u > "$out"
