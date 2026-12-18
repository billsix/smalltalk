FROM registry.fedoraproject.org/fedora:45

# System packages live in per-group scripts (entrypoint/0N-install-*.sh), runnable on a
# Fedora host with no container runtime; WHICH optional groups run is decided by the
# ARG `if` blocks below. Each script is bind-mounted into the RUN that calls it, so the
# image holds no install scripts and an edited script re-runs only its own layer. The
# dnf cache mounts, the tsflags `sed` and keepcache stay here (build plumbing).
# Base packages: the build, the libraries gst and its packages link, shell tools; see
# entrypoint/01-install-base.sh.
RUN --mount=type=bind,source=entrypoint/01-install-base.sh,target=/usr/local/bin/01-install-base.sh \
    --mount=type=cache,target=/var/cache/libdnf5 \
    --mount=type=cache,target=/var/lib/dnf \
    sed -i -e "s@tsflags=nodocs@#tsflags=nodocs@g" /etc/dnf/dnf.conf && \
    echo "keepcache=True" >> /etc/dnf/dnf.conf && \
    /usr/local/bin/01-install-base.sh

# Lean by default (bare `podman build`); the Makefile passes USE_EMACS=1 unless
# MINIMAL_IMAGE=1. Declared here, just before the layer that reads it: a build-arg's
# value is part of every later layer's cache key. USE_EMACS installs the Emacs binary +
# clang/clangd/clang-format only; Emacs's packages are vendored in
# entrypoint/dotfiles/.emacs.d/elpa, `make shell` mounts that elpa/, and init.el
# byte-compiles it on Emacs's first start. See entrypoint/02-install-emacs.sh.
ARG USE_EMACS=0
RUN --mount=type=bind,source=entrypoint/02-install-emacs.sh,target=/usr/local/bin/02-install-emacs.sh \
    --mount=type=cache,target=/var/cache/libdnf5 \
    --mount=type=cache,target=/var/lib/dnf \
    if [ "$USE_EMACS" = "1" ]; then \
      /usr/local/bin/02-install-emacs.sh ; \
    fi

# mdformat, the Markdown formatter `make format-markdown` runs (entrypoint/format-markdown.sh),
# in its own pinned venv: github.com/billsix/runClaudeInContainer
# tasks/reference/soft-line-length.md.
RUN --mount=type=bind,source=entrypoint/install-mdformat.sh,target=/usr/local/bin/install-mdformat.sh \
    --mount=type=bind,source=entrypoint/mdformat-requirements.txt,target=/usr/local/bin/mdformat-requirements.txt \
    /usr/local/bin/install-mdformat.sh

# The dotfiles (.extrabashrc, .emacs.d without its elpa/, which .dockerignore leaves
# out) and the files the running container uses outside the repo mount: build.sh on
# the PATH, the image entrypoint, and the clang-format style for files outside the repo.
COPY entrypoint/dotfiles/ /root/
RUN echo "source ~/.extrabashrc" >> ~/.bashrc && \
    echo "build.sh" >> ~/.bash_history
COPY entrypoint/build.sh /usr/local/bin
COPY entrypoint/entrypoint.sh /
COPY .clang-format /root

# Build gst at image-build time so the image ships a working interpreter. build.sh
# drives the Meson build: config.h, codegen, libgst, gst/gst-tool, gst.im, .star
# packages, C modules. .dockerignore keeps .git, build*/, tasks/ out of the COPY;
# `make shell` bind-mounts the host repo back over it.
COPY . /root/smalltalk
RUN /usr/local/bin/build.sh /root/smalltalk

ENTRYPOINT ["/entrypoint.sh"]
