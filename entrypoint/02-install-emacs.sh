#!/usr/bin/env bash
#
# 02-install-emacs.sh -- Emacs, plus clang and clang-tools-extra: clangd is the C
# language server Emacs uses, and clang-format is what `make format` runs. Corresponds to
# the Dockerfile's USE_EMACS flag; the Dockerfile runs this only when USE_EMACS=1.
# Emacs's packages are NOT installed here: they are vendored in
# entrypoint/dotfiles/.emacs.d/elpa, `make shell` mounts elpa/, and init.el byte-compiles
# it on Emacs's first start. No options -- see 01-install-base.sh for the design.
#
# Single dnf call, so its own exit status is this script's exit status.
set -uo pipefail

dnf install -y \
    emacs \
    clang \
    clang-tools-extra
