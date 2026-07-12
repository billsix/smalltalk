#!/bin/env bash
# Launch the VisualGST GTK IDE (class browser + code editor + debugger).
#
# The image builds gst into build-meson/ but does not `meson install` it, and the
# GTK C-extension module (gst-gtk.so) is install:false — so the build-tree gst
# can't find it on its module search path.  Installing into the prefix puts gst,
# the .star packages (GTK, VisualGST, prereqs) and every .so module (incl.
# gst-gtk.so, via install-extras.sh) where the installed gst looks for them.
#
# Needs a display forwarded into the container (the `visualgst` Makefile target
# passes the X11 / Wayland flags).  If it dies with "cannot open display", run
#   xhost +SI:localuser:root
# on the host first — the container runs as root and your X server rejects it.
set -euo pipefail

cd /root/smalltalk
echo "Installing gst + packages into the prefix (first run only takes a moment)..."
meson install -C build-meson >/tmp/visualgst-install.log 2>&1 \
    || { echo "meson install failed:" >&2; tail -20 /tmp/visualgst-install.log >&2; exit 1; }

echo "Launching VisualGST..."
# GtkLauncher open builds + shows the IDE; Gtk main runs the event loop until the
# window is closed.  (VisualGST redirects the Transcript into its own GUI pane, so
# this terminal goes quiet once the window is up — that is expected.)  This gst has
# no -e flag, so feed the snippet as a script.
cat > /tmp/visualgst-launch.st <<'EOF'
PackageLoader fileInPackage: 'VisualGST'.
VisualGST.GtkLauncher open.
GTK.Gtk main.
EOF
exec gst /tmp/visualgst-launch.st
