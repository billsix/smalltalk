# Bring the Makefile and Dockerfile up to the container-template contract

**Completed:** 2026-12-18, by the agent, at the request of William Emerison Six
<billsix@gmail.com> ("make it follow the makefile/dockerfile contract, with all
targets"). Branch `makefile-dockerfile-contract`, commits unsigned.

The contract is the personal overlay's template half,
`ai-coding-conventions.personal.template.md` in github.com/billsix/dotfiles; the model
project was github.com/billsix/spimulator.

## What changed

Makefile:

- `CONTAINER_CMD ?=` podman, else docker.
- `USE_EMACS ?= $(if $(filter 1,$(MINIMAL_IMAGE)),0,1)`: on unless
  `make image MINIMAL_IMAGE=1`.
- `REPO_MOUNT = /root/smalltalk` and `FILES_TO_MOUNT` (the repo, `:Z`, plus the host
  tmux config) replace `SRC_MOUNT`.
- **`make shell-exec SCRIPT=… | CMD=…`**, sharing `SHELL_RUN_FLAGS` (mounts, elpa,
  display) with `make shell`, with the empty-invocation guard, the `REPO_MOUNT`-pinned
  payload and `REQUIRE_IMAGE` in place of an `image` prerequisite.
- `shell`, `shell-exec`, `format` and `visualgst` run their scripts from
  `$(REPO_MOUNT)/entrypoint/`: the live mount for the first three, the baked source for
  `visualgst`, which mounts nothing.
- `-it` removed from `example`, `check` and `format`; kept on `shell` and `visualgst`.
- `TMUX_MOUNT` removed from the `podman build` line, where it mounted the host tmux
  config into `RUN` steps that read nothing from it.

Dockerfile:

- The packages moved to `entrypoint/01-install-base.sh` (`dnf upgrade` + the 39 base
  packages, `dnf` guarded, statuses accumulated) and `entrypoint/02-install-emacs.sh`
  (`emacs clang clang-tools-extra`), each bind-mounted into its own `RUN`. The base set
  is identical to the old inline list (a sorted diff of the two, 39 packages).
- `ARG USE_EMACS` sits just above the Emacs layer, so the base layer's cache does not
  depend on it.
- Layer order: base packages, Emacs, mdformat, dotfiles, `build.sh`/`entrypoint.sh`/
  `.clang-format`, then `COPY . /root/smalltalk` and the gst build. The script `COPY`s
  were above the package install, and the mdformat install was below the gst build, so
  an edit to `format.sh` re-ran the package install and any source edit re-ran the
  mdformat install.
- `COPY entrypoint/dotfiles/ /root/` with a new `entrypoint/dotfiles/.extrabashrc` (the
  prompt, and the `ls` alias that used to be set only with `USE_EMACS`), sourced from
  `~/.bashrc`. `shell.sh`, `format.sh` and `visualgst.sh` are no longer copied to
  `/usr/local/bin`.
- `.dockerignore`: a comment per entry, plus `**/*~` and `**/.cache`.

Entrypoint scripts: `shell.sh` starts `set -e` (it guards the setup; `exec bash "$@"`
starts a fresh shell); `format.sh` runs both clang-format steps and exits non-zero if
either failed (it used to end `|| true`).

Docs: `CLAUDE.md`'s container section (Fedora 45, `shell-exec`, `MINIMAL_IMAGE`, the
install scripts) and `README.md`'s command block. A separate commit applied the format
gate's fix to `libgst/sysdep/posix/files.c`, which was not format-clean before.

This finished `tasks/remove-tty-flag-from-batch-make-targets.md` (archived with this
task) and the Makefile line of `tasks/minimal-nested-image.md`, whose image-size
measurements are still open.

## Kept as deliberate variants

- `CONTAINER_NAME = gnu-smalltalk`, not the directory name: the tag names the product,
  and renaming it orphans existing images.
- The repo mounts at `/root/smalltalk`, not `/smalltalk`: meson's `build-meson/`,
  `.clangd` and every entrypoint script name that path.
- The meson build tree stays in the source tree (`build-meson/`), against the template's
  "keep the build tree outside the mount" gotcha; `shell.sh` reconfigures a build dir
  configured for another path. Moving it would touch the clangd setup and every script,
  so it was left out.
- No format-on-exit hook (`CLAUDE.md`: it would swamp the modernization diffs), and no
  `ci-local` (no CI files).

## Verification

All nested, one build at a time, with no terminal attached (`< /dev/null`):

- `make image` built from scratch (99 s), gst compiled inside; `make check`: meson test
  43 OK, 0 failed; `make example` printed the four results; `make format` exit 0.
- `make shell-exec CMD='pwd; ls build-meson/gst; test -t 0 …'` ran in `/root/smalltalk`,
  found the built gst, and had no TTY. `make shell-exec` with no image prints the
  `make image` hint (`REQUIRE_IMAGE`).
- Full image: `emacs`, `clang-tools-extra`, `gtk3-devel`, `SDL3-devel` installed;
  `/usr/local/bin` holds only `build.sh` and `mdformat`. `make image MINIMAL_IMAGE=1`:
  no `emacs`, no `clang-tools-extra`, no `clang-format` (`make format` then skips the C
  and still exits 0), `gtk3-devel` present.
- `make help` lists every target with its description; shellcheck is clean on the four
  edited or new scripts.
