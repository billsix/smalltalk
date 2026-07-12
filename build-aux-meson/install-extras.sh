#!/bin/sh
# Install the build byproducts Meson doesn't track as declared outputs (task 5,
# milestone 7): the .star package archives (built by the packages-star stamp
# target) and the C-extension .so modules. Meson runs install scripts with
# MESON_BUILD_ROOT / MESON_INSTALL_DESTDIR_PREFIX in the environment.
# Usage: install-extras.sh <pkgdatadir-rel> <moduledir-rel> <imagedir-rel>
set -eu
pkgdatadir_rel="$1"; moduledir_rel="$2"; imagedir_rel="$3"

dest="${MESON_INSTALL_DESTDIR_PREFIX:-$MESON_INSTALL_PREFIX}"
build="$MESON_BUILD_ROOT"

star_dir="$dest/$pkgdatadir_rel"
mod_dir="$dest/$moduledir_rel"
image_dir="$dest/$imagedir_rel"
mkdir -p "$star_dir" "$mod_dir" "$image_dir"

# the base image (a custom_target output; install it here rather than via the
# target's install:true, which doesn't fire reliably for custom_targets)
if [ -f "$build/gst.im" ]; then
  cp -p "$build/gst.im" "$image_dir/" && echo "install-extras: gst.im -> $image_dir"
fi

n_star=0
for s in "$build"/*.star; do
  [ -e "$s" ] || continue
  cp -p "$s" "$star_dir/" && n_star=$((n_star + 1))
done

n_mod=0
for m in "$build"/packages/*.so; do
  [ -e "$m" ] || continue
  cp -p "$m" "$mod_dir/" && n_mod=$((n_mod + 1))
done

echo "install-extras: $n_star .star -> $star_dir, $n_mod modules -> $mod_dir"
