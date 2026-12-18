# Bring the Makefile and Dockerfile up to the container-template contract

**Status:** in progress

**Priority:** 4

**Difficulty:** 4

**Created:** 2026-12-18, by the agent, at the request of William Emerison Six
<billsix@gmail.com> ("make it follow the makefile/dockerfile contract, with all
targets").

## BLUF

The smalltalk `Makefile` and `Dockerfile` predate several fleet standards: there is no
`make shell-exec`, the batch targets carry `-it`, `CONTAINER_CMD` is hard-coded, the
packages are installed inline, and the entrypoint `COPY`s sit above the package install
so a `format.sh` edit re-runs it. Bring both files, and the entrypoint scripts they
drive, to the contract. Done = every item under "Plan" is done or recorded as a
deliberate variant, `make image` builds (gst built and its `meson test` run inside),
`make shell-exec`, `check`, `example` and `format` run with no terminal attached, and
`CLAUDE.md`'s container section matches the new files.

## Context

- The contract is the personal overlay's template half,
  `ai-coding-conventions.personal.template.md` ("Makefile contract", "Dockerfile
  contract", "Host-agnostic setup belongs in a script", "entrypoint contract", "Quick
  conformance check"), shipped by github.com/billsix/dotfiles. The model project, a C
  meson tree with vendored Emacs packages, is github.com/billsix/spimulator (`Makefile`,
  `Dockerfile`, `entrypoint/0N-install-*.sh`).
- `tasks/remove-tty-flag-from-batch-make-targets.md` (remove `-it` from `example`,
  `check`, `format`) is one item of this contract; this task does it.
- `tasks/minimal-nested-image.md` asks for a lean-image default on `USE_EMACS`, keyed on
  `NESTED_PODMAN`. The standard has since moved that key to `MINIMAL_IMAGE` (template,
  "`MINIMAL_IMAGE` idiom"); this task writes the `MINIMAL_IMAGE` form, and leaves that
  task's image-size measurements to it.

## Plan

Makefile:

1. `CONTAINER_CMD ?=` podman-else-docker detection.
2. `FILES_TO_MOUNT` holding the repo mount (`:Z`, as across the fleet) and
   `TMUX_MOUNT`.
3. `shell-exec` with `SHELL_RUN_FLAGS` shared with `shell`, `REPO_MOUNT`,
   `SHELL_EXEC_ARGS` and `REQUIRE_IMAGE`; `shell.sh` run from the repo mount so an edit
   to it is live.
4. `-it` off `example`, `check`, `format`; kept on `shell` and `visualgst`.
5. `USE_EMACS ?= $(if $(filter 1,$(MINIMAL_IMAGE)),0,1)`.
6. `TMUX_MOUNT` off the `podman build` line (it bind-mounted the host tmux config into
   the build's `RUN` steps, which use nothing from it).
7. `format` runs `entrypoint/format.sh` from the repo mount.

Dockerfile:

8. Package installs move to `entrypoint/01-install-base.sh` (base, `dnf` guarded) and
   `entrypoint/02-install-emacs.sh` (the `USE_EMACS` group), each bind-mounted into its
   `RUN`; the package set must not change.
9. `ARG USE_EMACS` declared just before the layer that reads it.
10. The entrypoint `COPY`s, the dotfiles and the mdformat install move below the package
    layers and above `COPY . /root/smalltalk`, so a script edit or a source edit
    re-runs only what depends on it.
11. `COPY entrypoint/dotfiles/ /root/` with a new `.extrabashrc` (the prompt and the
    `ls` alias the `RUN` used to append), sourced from `~/.bashrc`.
12. `.dockerignore` comments and `**/`-anchored patterns.

Entrypoint scripts:

13. `shell.sh` starts `set -e`.
14. `format.sh` reports every failed step and exits non-zero if any failed.

Docs: `CLAUDE.md`'s container section, and `README.md` if it quotes a recipe.

## Deliberate variants (kept)

- **`CONTAINER_NAME = gnu-smalltalk`, not `smalltalk`.** The image tag predates this
  task and names the product; renaming it orphans every existing image and changes
  nothing else.
- **The repo mounts at `/root/smalltalk`, not `/smalltalk`.** Meson's `build-meson/`
  records the path, as do `entrypoint.sh`, `visualgst.sh`, `build.sh` and `shell.sh`.
- **The meson build tree stays inside the source tree** (`build-meson/`). The template's
  "keep the build tree outside the mount" gotcha applies, and `shell.sh` already
  reconfigures a build dir configured for another path. Moving it touches the clangd
  setup and every script above, so it is a follow-up, not part of this task.
- **No format-on-exit hook.** `CLAUDE.md` records why: it would swamp the modernization
  diffs.
- **No `ci-local`:** the project has no CI files.

## Open questions

None.
