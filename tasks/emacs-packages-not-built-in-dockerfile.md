# Emacs packages are vendored, not installed or compiled in the Dockerfile

**Status:** in progress
**Priority:** 3
**Difficulty:** 3
Created 2026-11-08 (William Emerison Six <billsix@gmail.com> asked for it).
**Part of:** github.com/billsix/runClaudeInContainer `tasks/emacs-contract-conformance.md` (item 1, the
build-time MELPA install; item 5, the run-time compile; and the "no `ELPA_MOUNT` /
`update-emacs-packages`" item, which names smalltalk).

## BLUF

Under `USE_EMACS=1` the `Dockerfile` runs `emacs --batch --load install-melpa-packages.el`: a network
download + byte-compile of the MELPA set on every rebuild of that layer, and the only place smalltalk's
Emacs packages come from. Done = the packages are **vendored** in `entrypoint/dotfiles/.emacs.d/elpa`
(source only, refreshed by a new `make update-emacs-packages`), `make shell` mounts that `elpa/`, `init.el`
byte-compiles it on Emacs's first start, and the image installs only the Emacs binary (+ clang/clangd,
which `USE_EMACS` already gates).

## Context

- The Emacs contract: the `emacs-container-contract.md` reference doc in github.com/billsix/runClaudeInContainer
  `tasks/reference/`. Worked examples: github.com/billsix/Craft
  `tasks/archive/2026/11/08/emacs-packages-not-built-in-dockerfile.md` (elpa-only mount + baked config)
  and spimulator's `Makefile` `update-emacs-packages`.
- Today: the `Dockerfile` copies `init.el`, `helm.el`, `preferences.el` and `install-melpa-packages.el`
  into `/root/.emacs.d/`, then installs `emacs clang clang-tools-extra` and runs the MELPA install under
  `USE_EMACS`. There is no vendored `elpa/`, no Emacs mount, and no `update-emacs-packages` target.
  `make shell` mounts the repo at `/root/smalltalk`. `.gitignore` ignores `*.elc` but not `*.eln`.
  `COPY . /root/smalltalk` is trimmed by `.dockerignore`, which does not exclude `elpa/` (none exists yet).

## Decisions

- **Mount only `elpa/`.** The config files are already baked by the `Dockerfile`, so the contract's
  elpa-only `ELPA_MOUNT` fits as-is (a config edit needs `make image`, as today).
- **Keep the install inline.** smalltalk has no `0N-install-*.sh` group scripts; extracting them is a
  separate contract item. Only the `emacs --batch` step and its `install-melpa-packages.el` `COPY` go.
- **Vendoring adds ~3 MB of third-party Emacs Lisp to git** (the contract's rule for every project); it
  is what lets the image skip MELPA and makes `make shell` work offline.

## Plan

1. Makefile: `USE_EMACS`-gated `ELPA_MOUNT` (`elpa/` only) on `shell`; a `make update-emacs-packages`
   target (as spimulator's: mounts `elpa/` + `install-melpa-packages.el` read-only, wipes, reinstalls,
   strips `*.elc`/`*.eln`, `git add -f`).
2. `Dockerfile`: drop the `emacs --batch` step and the `install-melpa-packages.el` `COPY`.
3. `.dockerignore`: exclude `entrypoint/dotfiles/.emacs.d/elpa`; `.gitignore`: add `*.eln`, `eln-cache/`.
4. `init.el`: `(byte-recompile-directory package-user-dir 0)` after `(package-initialize)`.
5. Run `make update-emacs-packages` once to vendor `elpa/`; commit it source-only.
6. `CLAUDE.md`: describe it.

## Verification

- `make image` (default flags): no MELPA fetch; `/usr/bin/emacs` present; no `/root/.emacs.d/elpa`.
- Emacs in batch against the mount (`podman run … $(ELPA_MOUNT) … emacs --batch -l /root/.emacs.d/init.el`):
  exits 0, compiles `.elc` into the host `elpa/`, `git status` clean.
- `tools/check_helm_file_at_point.sh` (runClaudeInContainer): 7/7.

## Open questions

None.
