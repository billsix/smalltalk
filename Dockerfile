FROM registry.fedoraproject.org/fedora:45

# Lean by default (bare `podman build`); the Makefile passes --build-arg USE_EMACS=1.
# USE_EMACS installs the Emacs binary + clang/clangd only. Emacs's packages are never
# installed here: they are vendored in entrypoint/dotfiles/.emacs.d/elpa, `make shell`
# mounts that elpa/, and init.el byte-compiles it on Emacs's first start.
ARG USE_EMACS=0

COPY entrypoint/build.sh /usr/local/bin
COPY entrypoint/shell.sh /usr/local/bin
COPY entrypoint/format.sh /usr/local/bin
COPY entrypoint/visualgst.sh /usr/local/bin
COPY entrypoint/entrypoint.sh /
COPY entrypoint/dotfiles/.emacs.d/init.el /root/.emacs.d/init.el
COPY entrypoint/dotfiles/.emacs.d/helm.el /root/.emacs.d/helm.el
COPY entrypoint/dotfiles/.emacs.d/preferences.el /root/.emacs.d/preferences.el
COPY .clang-format /root

RUN  --mount=type=cache,target=/var/cache/libdnf5 \
     --mount=type=cache,target=/var/lib/dnf \
     sed -i -e "s@tsflags=nodocs@#tsflags=nodocs@g" /etc/dnf/dnf.conf && \
     echo "keepcache=True" >> /etc/dnf/dnf.conf && \
     dnf upgrade -y && \
     if [ "$USE_EMACS" = "1" ]; then \
       dnf install -y emacs clang clang-tools-extra && \
       echo "alias ls='ls --color=auto'" >> ~/.bashrc ; \
     fi ; \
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
                 which && \
    echo "PS1='\[\e[36m\]┌─(\t) \[\e[32m\]\u@\h:\w\n\[\e[36m\]└─λ \[\e[0m\]'" >> ~/.bashrc && \
    echo "build.sh" >> ~/.bash_history

# Build gst at image-build time so the image ships a working interpreter. build.sh
# now drives the Meson build (task 5) — config.h, codegen, libgst, gst/gst-tool,
# gst.im, .star packages, C modules. .dockerignore keeps .git, build*/, tasks/ out
# of the COPY; edits during `make shell` bind-mount the host repo back over it.
COPY . /root/smalltalk
RUN /usr/local/bin/build.sh /root/smalltalk

ENTRYPOINT ["/entrypoint.sh"]

# mdformat, the Markdown formatter `make format-markdown` runs (entrypoint/format-markdown.sh),
# in its own pinned venv: github.com/billsix/runClaudeInContainer
# tasks/reference/soft-line-length.md.
RUN --mount=type=bind,source=entrypoint/install-mdformat.sh,target=/usr/local/bin/install-mdformat.sh \
    --mount=type=bind,source=entrypoint/mdformat-requirements.txt,target=/usr/local/bin/mdformat-requirements.txt \
    /usr/local/bin/install-mdformat.sh
