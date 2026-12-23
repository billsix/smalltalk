.DEFAULT_GOAL := help

# Optional features a lean image drops: `make image MINIMAL_IMAGE=1` (a small export)
# turns these off; otherwise they default on. USE_EMACS installs Emacs + clang/clangd
# (the C LSP) and clang-format, which `make format` needs. Convention:
# runClaudeInContainer tasks/reference/minimal-nested-images.md.
USE_EMACS ?= $(if $(filter 1,$(MINIMAL_IMAGE)),0,1)

CONTAINER_CMD ?= $(shell command -v podman >/dev/null 2>&1 && echo podman || echo docker)
# The image tag names the product (GNU Smalltalk), not the directory.
CONTAINER_NAME = gnu-smalltalk

# Extra flags for every container `run`. Auto-set when running nested inside a
# runClaudeInContainer/runCrushInContainer sandbox (which exports NESTED_PODMAN=1,
# making --cgroups=disabled apply so podman-in-podman works); empty — and
# byte-identical behavior — on a normal host. Overridable:
#   make shell PODMAN_RUN_FLAGS='--cgroups=disabled --network=host'
# On `run` lines only, never `build` (podman build rejects --cgroups). Convention:
# runClaudeInContainer tasks/reference/nested-podman-design.md.
# Only where the cgroup tree is read-only (an older host stack); elsewhere a nested run keeps
# its cgroup, so --memory, --cpus, --pids-limit and podman stats work.
PODMAN_RUN_FLAGS ?= $(if $(filter 1,$(NESTED_PODMAN)),$(if $(shell test -w /sys/fs/cgroup/cgroup.subtree_control || echo ro),--cgroups=disabled))

TMUX_FILE := $(HOME)/.tmux.conf
TMUX_REAL_PATH := $(shell readlink -f $(TMUX_FILE))
TMUX_MOUNT := $(shell if [ -f $(TMUX_REAL_PATH) ]; then echo "-v $(TMUX_REAL_PATH):/root/.tmux.conf:Z" ; fi)

# In-container repo path. The Dockerfile bakes the source here, and meson's
# build-meson/, .clangd and the entrypoint scripts all name it.
REPO_MOUNT = /root/smalltalk

# `make shell` bind-mounts the whole host repo over the image's copy so edits to
# the C/Smalltalk source persist to the host (and can be committed). Rebuild in
# the shell with `build.sh`. The image's prebuilt build-meson/ is shadowed by this
# mount — that's intended; `make example` runs WITHOUT the mount so it uses the
# image's prebuilt gst. Absolute host paths ($(CURDIR)), which both podman and
# docker accept.
FILES_TO_MOUNT = -v $(CURDIR):$(REPO_MOUNT):Z \
                 $(TMUX_MOUNT)

# USE_EMACS=1 (the default) bind-mounts the vendored elpa/ package tree into the
# container so an interactive `make shell` can USE the packages (:U chowns to the
# container user, :z relabels for SELinux); init.el byte-compiles them into this mount
# on Emacs's first start (the .elc files are gitignored). The rest of .emacs.d
# (init.el, helm.el, preferences.el) is baked by the Dockerfile, so an edit to those
# needs `make image`. USE_EMACS=0 skips the mount. To REFRESH the vendored packages,
# use `make update-emacs-packages`.
ifeq ($(USE_EMACS),1)
  ELPA_MOUNT = -v $(CURDIR)/entrypoint/dotfiles/.emacs.d/elpa:/root/.emacs.d/elpa:U,z
else
  ELPA_MOUNT =
endif

# Display passthrough for the graphical targets (shell, visualgst).  Same idiom as
# runClaudeInContainer: X11 forwards $DISPLAY over the /tmp/.X11-unix socket (its
# SELinux label is set with a type rather than relabeling the shared socket), and
# Wayland forwards its socket.  Each is left out when its env var is unset, so a
# headless host still gets a working (GUI-less) shell.  GUI apps that fail with
# "cannot open display" usually need a one-time `xhost +SI:localuser:root` on the
# host (the container runs as root).
X_FLAGS_FOR_CONTAINER = $(if $(DISPLAY),-e DISPLAY=$(DISPLAY) \
	-v /tmp/.X11-unix:/tmp/.X11-unix \
	--security-opt label=type:container_runtime_t)
# The host's Wayland socket, by itself, in a runtime directory of the container's own.  Never
# the host's whole XDG_RUNTIME_DIR: it also holds the ssh and gpg agents' sockets.  realpath
# follows WSL's link into /mnt/wslg, and is empty when there is no socket; programs then use X11.
CONTAINER_RUNTIME_DIR := /run/user/0
host_socket = $(if $(and $(XDG_RUNTIME_DIR),$(1)),$(realpath $(XDG_RUNTIME_DIR)/$(1)))
WAYLAND_SOCKET := $(call host_socket,$(WAYLAND_DISPLAY))
WAYLAND_FLAGS_FOR_CONTAINER = -e XDG_RUNTIME_DIR=$(CONTAINER_RUNTIME_DIR) \
	--tmpfs $(CONTAINER_RUNTIME_DIR):rw,mode=0700 \
	$(if $(WAYLAND_SOCKET),-e WAYLAND_DISPLAY=wayland-0 -v $(WAYLAND_SOCKET):$(CONTAINER_RUNTIME_DIR)/wayland-0)
DISPLAY_FLAGS = $(X_FLAGS_FOR_CONTAINER) $(WAYLAND_FLAGS_FOR_CONTAINER)

.PHONY: all
all: shell ## Build the image and get a shell in it

.PHONY: image
image: ## Build the podman image (builds gst inside at image-build time)
	$(CONTAINER_CMD) build \
	                 -t $(CONTAINER_NAME) \
	                 --build-arg USE_EMACS=$(USE_EMACS) \
	                 .

# --- shell / shell-exec share ONE container invocation, so the two targets can never
# drift. Scoped to this pair only. shell.sh runs from the repo mount, so an edit to it
# takes effect without `make image`. Design: runClaudeInContainer
# tasks/reference/shell-exec-and-container-template.md.
SHELL_RUN_FLAGS = \
		--entrypoint /bin/bash \
		$(FILES_TO_MOUNT) \
		$(ELPA_MOUNT) \
		$(DISPLAY_FLAGS)

# shell-exec payload: cd to the repo root (independent of shell.sh's own cd), then
# run the inline CMD, else the repo-relative SCRIPT. Prefers CMD when both are set.
SHELL_EXEC_ARGS = -c 'cd $(REPO_MOUNT) && $(if $(CMD),$(CMD),exec bash $(SCRIPT))'

# First line of a target that runs in the image and must not build it: say what to run
# when the image is absent.
REQUIRE_IMAGE = @$(CONTAINER_CMD) image exists $(CONTAINER_NAME) || \
	{ echo "no '$(CONTAINER_NAME)' image: run 'make image' first"; exit 2; }

.PHONY: shell
shell: image ## Dev shell with the host repo mounted (edit + rebuild inside; GUI-capable)
	$(CONTAINER_CMD) run $(PODMAN_RUN_FLAGS) -it --rm $(SHELL_RUN_FLAGS) $(CONTAINER_NAME) $(REPO_MOUNT)/entrypoint/shell.sh

.PHONY: shell-exec
shell-exec: ## Run a script/command in the container env (no TTY): make shell-exec SCRIPT=path | CMD='...'
	$(if $(strip $(SCRIPT)$(CMD)),,$(error usage: make shell-exec SCRIPT=<repo-relative path> | CMD="..."))
	$(REQUIRE_IMAGE)
	$(CONTAINER_CMD) run $(PODMAN_RUN_FLAGS) --rm $(SHELL_RUN_FLAGS) $(CONTAINER_NAME) $(REPO_MOUNT)/entrypoint/shell.sh $(SHELL_EXEC_ARGS)

.PHONY: visualgst
visualgst: image ## Launch the VisualGST GTK IDE (class browser + editor; needs a display)
	$(CONTAINER_CMD) run -it --rm $(PODMAN_RUN_FLAGS) \
		--entrypoint /bin/bash \
		$(DISPLAY_FLAGS) \
		$(CONTAINER_NAME) \
		$(REPO_MOUNT)/entrypoint/visualgst.sh

.PHONY: example
example: image ## Run the image's prebuilt gst on the example Smalltalk program
	$(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) \
		$(CONTAINER_NAME) $(REPO_MOUNT)/entrypoint/example.st

.PHONY: check
check: image ## Run the regression test suite (meson test) inside the image
	$(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) \
		--entrypoint /bin/bash \
		$(CONTAINER_NAME) \
		-c 'meson test -C $(REPO_MOUNT)/build-meson'

.PHONY: format
format: image ## clang-format the VM's C sources (opt-in; not run on shell exit)
	$(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) \
		--entrypoint /bin/bash \
		$(FILES_TO_MOUNT) \
		$(CONTAINER_NAME) \
		$(REPO_MOUNT)/entrypoint/format.sh
	$(MAKE) format-markdown

# Refresh the vendored Emacs packages. Forces USE_EMACS=1 and rebuilds the image
# first. Then, in the container, wipes the elpa/ tree and reinstalls from MELPA into
# the host's bind-mounted entrypoint/dotfiles/.emacs.d/elpa (the current
# install-melpa-packages.el is mounted read-only, so edits to it take effect without a
# rebuild). Finally strips compiled *.elc/*.eln (machine-specific; init.el recompiles
# them on the next Emacs start) and force-stages the elpa tree. Needs network.
.PHONY: update-emacs-packages
update-emacs-packages: ## USE_EMACS=1: rebuild image, wipe+reinstall elpa, strip *.elc/*.eln, git add -f
	$(MAKE) image USE_EMACS=1
	mkdir -p $(CURDIR)/entrypoint/dotfiles/.emacs.d/elpa
	$(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) \
		-v $(CURDIR)/entrypoint/dotfiles/.emacs.d/elpa:/root/.emacs.d/elpa:U,z \
		-v $(CURDIR)/entrypoint/dotfiles/.emacs.d/install-melpa-packages.el:/root/.emacs.d/install-melpa-packages.el:ro,z \
		--entrypoint /bin/bash \
		$(CONTAINER_NAME) \
		-c 'set -e; find /root/.emacs.d/elpa -mindepth 1 -delete; \
		    emacs --batch --load /root/.emacs.d/install-melpa-packages.el'
	cd $(CURDIR)/entrypoint/dotfiles/.emacs.d/elpa && \
		find . \( -iname '*.elc' -o -iname '*.eln' \) -delete && \
		git add -A -f .
	@echo "Done: reinstalled packages, stripped *.elc/*.eln, staged elpa -- review and commit."

.PHONY: image-export
image-export: ## export the OCI image to a timestamped tar in the repo root
	$(CONTAINER_CMD) save $(CONTAINER_NAME) -o $(CONTAINER_NAME)-$(shell date +%m-%d-%Y_%H-%M-%S).tar

.PHONY: image-import
image-import: ## import an OCI image tar: make image-import FILE=foo.tar
	$(CONTAINER_CMD) load -i $(FILE)

# Lists each target whose line carries a "## description" comment, such as
# "image: ## Build the image". The pattern matches a target name (letters, digits,
# "_", "-") and a colon, then "## " and the text; awk splits each match at
# ":...## " into the name and the description.
.PHONY: help
help:
	@grep --extended-regexp '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

.PHONY: format-markdown
format-markdown: image ## Rewrap the repo's Markdown to 88 columns (mdformat in the image; .mdformat.toml)
	$(CONTAINER_CMD) run $(PODMAN_RUN_FLAGS) --rm --entrypoint /bin/bash \
		-v $(CURDIR):/markdown:z -w /markdown $(CONTAINER_NAME) \
		entrypoint/format-markdown.sh
