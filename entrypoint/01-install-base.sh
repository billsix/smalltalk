#!/usr/bin/env bash
#
# 01-install-base.sh -- the always-needed Fedora packages: what GNU Smalltalk builds
# with, the libraries its GUI and graphics packages bind (GTK 3, Tk, SDL 3, OpenGL,
# cairo), and a few shell tools.
#
# One package group per script, no options: WHICH optional groups also get installed is
# decided by the Dockerfile's ARG `if` blocks (or by a human choosing which scripts to
# run). Same packages during `podman build`, on a bare Fedora host, or in a guest with
# no container runtime. Run base first, then any 0N-install-*.sh group you want.
#
# Two dnf calls (upgrade + install), so accumulate a non-zero exit if either fails.
set -uo pipefail

if ! command -v dnf >/dev/null 2>&1; then
    echo "01-install-base.sh: needs 'dnf' (this installs Fedora packages), not found." >&2
    echo "Run on a Fedora host/guest, or inside the project's Fedora-based image." >&2
    exit 1
fi

status=0

dnf upgrade -y || status=1

# The build (meson + its codegen), then the libraries the VM and its packages link,
# then the GUI/graphics bindings' libraries, then tools for the shell.
dnf install -y \
    gcc \
    make \
    meson \
    ninja-build \
    gperf \
    libtool-ltdl-devel \
    bison \
    flex \
    gmp-devel \
    libffi-devel \
    libsigsegv-devel \
    readline-devel \
    ncurses-devel \
    gdbm-devel \
    expat-devel \
    sqlite-devel \
    mesa-libGL-devel \
    mesa-libGLU-devel \
    freeglut-devel \
    cairo-devel \
    glib2-devel \
    gobject-introspection-devel \
    gnutls-devel \
    tcl-devel \
    tk-devel \
    gtk3-devel \
    gdk-pixbuf2-devel \
    atk-devel \
    pango-devel \
    SDL3-devel \
    gawk \
    m4 \
    pkgconf-pkg-config \
    zip \
    unzip \
    gdb \
    git \
    tmux \
    which || status=1

exit $status
