.DEFAULT_GOAL := help

# Set to 0 for a leaner/quicker image without Emacs + the C LSP toolchain.
USE_EMACS=1

CONTAINER_CMD = podman
CONTAINER_NAME = gnu-smalltalk

# Extra flags for every container `run`. Auto-set when running nested inside a
# runClaudeInContainer/runCrushInContainer sandbox (which exports NESTED_PODMAN=1,
# making --cgroups=disabled apply so podman-in-podman works); empty — and
# byte-identical behavior — on a normal host. Overridable:
#   make shell PODMAN_RUN_FLAGS='--cgroups=disabled --network=host'
# On `run` lines only, never `build` (podman build rejects --cgroups). Convention:
# runClaudeInContainer tasks/reference/nested-podman-design.md.
PODMAN_RUN_FLAGS ?= $(if $(filter 1,$(NESTED_PODMAN)),--cgroups=disabled)

TMUX_FILE := $(HOME)/.tmux.conf
TMUX_REAL_PATH := $(shell readlink -f $(TMUX_FILE))
TMUX_MOUNT := $(shell if [ -f $(TMUX_REAL_PATH) ]; then echo "-v $(TMUX_REAL_PATH):/root/.tmux.conf:Z" ; fi)

# `make shell` bind-mounts the whole host repo over the image's copy so edits to
# the C/Smalltalk source persist to the host (and can be committed). Rebuild in
# the shell with `build.sh`. The image's prebuilt build/ is shadowed by this
# mount — that's intended; `make example` runs WITHOUT the mount so it uses the
# image's prebuilt gst.
SRC_MOUNT = -v $(CURDIR):/root/smalltalk:Z

# Display passthrough for the graphical targets (shell, visualgst).  Same idiom as
# runClaudeInContainer: X11 forwards $DISPLAY over the /tmp/.X11-unix socket (its
# SELinux label is set with a type rather than relabeling the shared socket), and
# Wayland forwards $WAYLAND_DISPLAY over $XDG_RUNTIME_DIR.  Each block is empty
# when its env var is unset, so a headless host still gets a working (GUI-less)
# shell.  GUI apps that fail with "cannot open display" usually need a one-time
# `xhost +SI:localuser:root` on the host (the container runs as root).
X_FLAGS_FOR_CONTAINER = $(if $(DISPLAY),-e DISPLAY=$(DISPLAY) \
	-v /tmp/.X11-unix:/tmp/.X11-unix \
	--security-opt label=type:container_runtime_t)
WAYLAND_FLAGS_FOR_CONTAINER = $(if $(WAYLAND_DISPLAY),-e WAYLAND_DISPLAY=$(WAYLAND_DISPLAY) \
	-e XDG_RUNTIME_DIR=$(XDG_RUNTIME_DIR) \
	-v $(XDG_RUNTIME_DIR):$(XDG_RUNTIME_DIR))
DISPLAY_FLAGS = $(X_FLAGS_FOR_CONTAINER) $(WAYLAND_FLAGS_FOR_CONTAINER)

.PHONY: all
all: shell ## Build the image and get a shell in it

.PHONY: image
image: ## Build the podman image (builds gst inside at image-build time)
	$(CONTAINER_CMD) build \
	                 -t $(CONTAINER_NAME) \
	                 --build-arg USE_EMACS=$(USE_EMACS) \
	                 $(TMUX_MOUNT) \
	                 .

.PHONY: shell
shell: image ## Dev shell with the host repo mounted (edit + rebuild inside; GUI-capable)
	$(CONTAINER_CMD) run -it --rm $(PODMAN_RUN_FLAGS) \
		--entrypoint /bin/bash \
		$(SRC_MOUNT) \
		$(TMUX_MOUNT) \
		$(DISPLAY_FLAGS) \
		$(CONTAINER_NAME) \
		/usr/local/bin/shell.sh

.PHONY: visualgst
visualgst: image ## Launch the VisualGST GTK IDE (class browser + editor; needs a display)
	$(CONTAINER_CMD) run -it --rm $(PODMAN_RUN_FLAGS) \
		--entrypoint /bin/bash \
		$(DISPLAY_FLAGS) \
		$(CONTAINER_NAME) \
		/usr/local/bin/visualgst.sh

.PHONY: example
example: image ## Run the image's prebuilt gst on the example Smalltalk program
	$(CONTAINER_CMD) run -it --rm $(PODMAN_RUN_FLAGS) \
		$(CONTAINER_NAME) /root/smalltalk/entrypoint/example.st

.PHONY: check
check: image ## Run the regression test suite (meson test) inside the image
	$(CONTAINER_CMD) run -it --rm $(PODMAN_RUN_FLAGS) \
		--entrypoint /bin/bash \
		$(CONTAINER_NAME) \
		-c 'meson test -C /root/smalltalk/build-meson'

.PHONY: format
format: image ## clang-format the VM's C sources (opt-in; not run on shell exit)
	$(CONTAINER_CMD) run -it --rm $(PODMAN_RUN_FLAGS) \
		--entrypoint /bin/bash \
		$(SRC_MOUNT) \
		$(CONTAINER_NAME) \
		/usr/local/bin/format.sh

.PHONY: image-export
image-export: ## export the OCI image to a timestamped tar in the repo root
	$(CONTAINER_CMD) save $(CONTAINER_NAME) -o $(CONTAINER_NAME)-$(shell date +%m-%d-%Y_%H-%M-%S).tar

.PHONY: image-import
image-import: ## import an OCI image tar: make image-import FILE=foo.tar
	$(CONTAINER_CMD) load -i $(FILE)

.PHONY: help
help:
	@grep --extended-regexp '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'
