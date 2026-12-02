# Emacs packages are vendored, not installed or compiled in the Dockerfile

Done 2026-11-08 (William Emerison Six <billsix@gmail.com> asked for it). Part of
github.com/billsix/runClaudeInContainer `tasks/emacs-contract-conformance.md` (the
build-time MELPA install, the run-time compile, and the "no `ELPA_MOUNT` /
`update-emacs-packages`" items, which named smalltalk).

## What was wrong

Under `USE_EMACS=1` the `Dockerfile` ran
`emacs --batch --load install-melpa-packages.el`: a network download + byte-compile of
the MELPA set whenever that layer rebuilt, and the only source of smalltalk's Emacs
packages. There was no vendored `elpa/`, no Emacs mount, and no `update-emacs-packages`
target, so the image could not be rebuilt offline with Emacs.

## What changed

- **Vendored** the packages in `entrypoint/dotfiles/.emacs.d/elpa` (516 files, source
  only, in their own commit), installed once by the new `make update-emacs-packages`.
  That target mirrors spimulator's: it mounts `elpa/` + `install-melpa-packages.el`
  read-only, wipes, reinstalls from MELPA, strips `*.elc`/`*.eln`, and `git add -f`s the
  tree.
- Makefile: a `USE_EMACS`-gated `ELPA_MOUNT` mounts **only `elpa/`** on `make shell`;
  `init.el`, `helm.el` and `preferences.el` stay baked by the `Dockerfile`, as before
  (an edit to them needs `make image`).
- `Dockerfile`: the `emacs --batch` step and the `install-melpa-packages.el` `COPY` are
  gone; `USE_EMACS` installs `emacs clang clang-tools-extra` only. The install stays
  inline (smalltalk has no `0N-install-*.sh` group scripts; extracting them is a
  separate contract item).
- `.dockerignore` excludes `entrypoint/dotfiles/.emacs.d/elpa` (so
  `COPY . /root/smalltalk` never bakes it); `.gitignore` adds `*.eln` and `eln-cache/`
  (`*.elc` was already ignored).
- `init.el` runs `(byte-recompile-directory package-user-dir 0)` after
  `(package-initialize)`.
- `CLAUDE.md` "Container workflow" describes this.

## Verification (2026-11-08, nested podman in the runClaudeInContainer sandbox)

- `make image` (default flags) succeeded with no MELPA fetch; gst built
  (`GNU Smalltalk version 3.2.92`). The image has `/usr/bin/emacs`, the baked config,
  and no `/root/.emacs.d/elpa`.
- `make update-emacs-packages` exited 0 and staged 516 source files, no `.elc`.
- Emacs in batch with the Makefile's `elpa/` mount, `--network=none`
  (runClaudeInContainer `tasks/adhoc/emacs-no-build-time-compile/emacs-start-check.sh`):
  exit 0, 304 `.elc` in the host `elpa/`, all ignored (no untracked files).
- `tools/check_helm_file_at_point.sh` (runClaudeInContainer): 7/7.
- Found, not fixed: `init.el`'s `use-package clang-format` binds into `c-mode-base-map`
  before cc-mode loads (`Error (use-package): clang-format/:catch: … c-mode-base-map`);
  the contract's form is `:after cc-mode`.
