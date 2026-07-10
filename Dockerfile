FROM registry.fedoraproject.org/fedora:44

# Lean by default (bare `podman build`); the Makefile passes --build-arg USE_EMACS=1.
ARG USE_EMACS=0

COPY entrypoint/build.sh /usr/local/bin
COPY entrypoint/shell.sh /usr/local/bin
COPY entrypoint/format.sh /usr/local/bin
COPY entrypoint/entrypoint.sh /
COPY entrypoint/dotfiles/.emacs.d/init.el /root/.emacs.d/init.el
COPY entrypoint/dotfiles/.emacs.d/helm.el /root/.emacs.d/helm.el
COPY entrypoint/dotfiles/.emacs.d/preferences.el /root/.emacs.d/preferences.el
COPY entrypoint/dotfiles/.emacs.d/install-melpa-packages.el /root/.emacs.d/install-melpa-packages.el
COPY .clang-format /root

RUN  --mount=type=cache,target=/var/cache/libdnf5 \
     --mount=type=cache,target=/var/lib/dnf \
     sed -i -e "s@tsflags=nodocs@#tsflags=nodocs@g" /etc/dnf/dnf.conf && \
     echo "keepcache=True" >> /etc/dnf/dnf.conf && \
     dnf upgrade -y && \
     if [ "$USE_EMACS" = "1" ]; then \
       dnf install -y emacs clang clang-tools-extra && \
       emacs --batch --load /root/.emacs.d/install-melpa-packages.el && \
       echo "alias ls='ls --color=auto'" >> ~/.bashrc ; \
     fi ; \
     dnf install -y \
                 gcc \
                 make \
                 automake \
                 autoconf \
                 libtool \
                 libtool-ltdl-devel \
                 gettext-devel \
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
                 gawk \
                 m4 \
                 texinfo \
                 pkgconf-pkg-config \
                 zip \
                 unzip \
                 gdb \
                 git \
                 tmux \
                 which && \
    echo "PS1='\[\e[36m\]┌─(\t) \[\e[32m\]\u@\h:\w\n\[\e[36m\]└─λ \[\e[0m\]'" >> ~/.bashrc && \
    echo "build.sh" >> ~/.bash_history

# Build gst at image-build time so the image ships a working interpreter (see
# entrypoint/build.sh for the legacy-toolchain recipe). .dockerignore keeps .git,
# build/, tasks/ out of the COPY. This is the whole source tree; edits during
# `make shell` bind-mount the host repo back over it.
COPY . /root/smalltalk
RUN /usr/local/bin/build.sh /root/smalltalk

ENTRYPOINT ["/entrypoint.sh"]
