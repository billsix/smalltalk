# Lean image for nested-podman builds — what "minimal" means for smalltalk

**Status:** proposed — research done 2026-09-10 (survey of the Dockerfile + Makefile
from the runClaudeInContainer sandbox); **implementation needs go-ahead**. One of the
per-project children of runClaudeInContainer
`tasks/minimal-image-for-nested-podman-standard.md` (the convention: every
optional-feature build flag defaults to its lean value when `NESTED_PODMAN=1`); the
fleet-wide findings table is runClaudeInContainer
`tasks/reference/minimal-nested-images.md`. Created 2026-09-10 at the maintainer's
request (William Emerison Six <billsix@gmail.com>: "go through all of my projects with
CLAUDE.md … research what a minimal nested podman container would be for them").

**Priority:** 5

**Difficulty:** 2

## BLUF

Make `make image` inside a sandbox (which exports `NESTED_PODMAN=1`) build a lean image
that fits the nested RAM store and still runs this project's gate, while a host
`make image` stays byte-identical — via the idiom
`FLAG ?= $(if $(filter 1,$(NESTED_PODMAN)),0,1)` on each optional-feature flag (the
`PODMAN_RUN_FLAGS` pattern applied to build flags; reference implementation:
runCrushInContainer `client/Makefile`, `FULL_TOOLCHAIN`). Done = the flags below carry
the nested-aware default, a nested `make image` builds and passes the gate, both image
sizes are measured and recorded here and in `CLAUDE.md`.

## Context — read first

- runClaudeInContainer `tasks/reference/minimal-nested-images.md` — the standard, the
  idiom, the rules (a project's *gates* and *product build deps* are never trimmed; only
  editors, docs toolchains, notebooks, GUI extras), and every project's row.
- This repo's `Dockerfile`, `Makefile` (flag block + `image` target),
  `entrypoint/*install*.sh`.
- The flag-coverage rule (cross-project `CLAUDE.md` › "Verification gates in nested
  containers"): a lean build verifies nothing about the layers it skips — when a change
  touches what a skipped layer consumes, build with that flag ON.

## Findings (2026-09-10)

**What the image installs today.** Flag `USE_EMACS` (Makefile `USE_EMACS=1`, plain `=`;
Dockerfile ARG 0) gates emacs + clang + clang-tools-extra + the MELPA batch install.
Unconditional: the GNU Smalltalk build dependencies
(gcc/meson/bison/flex/gmp/libffi/readline/… plus the GUI-package deps
gtk3/tk/cairo/SDL3-devel), and `build.sh` builds gst at image time — the gate.

**What "minimal" is here.** `USE_EMACS` → 0 when nested. The GUI dev libraries are build
deps of gst's bundled packages (VisualGST, tk, SDL bindings), so they stay unless a
'core-only' gst configure is introduced — out of scope.

**Notes.** `clang`/`clang-tools-extra` ride with `USE_EMACS` today (for clangd);
`format.sh` uses clang-format — check it still runs lean, or move clang-tools-extra to
the base list.

## Plan

- [x] Makefile: `USE_EMACS ?= $(if $(filter 1,$(MINIMAL_IMAGE)),0,1)`, done 2026-12-18
  by `tasks/archive/2026/12/18/makefile-dockerfile-contract.md`. The standard keys the
  lean image on `MINIMAL_IMAGE` now, not `NESTED_PODMAN` (runClaudeInContainer
  `tasks/reference/minimal-nested-images.md`), so a nested `make image` builds full and
  `make image MINIMAL_IMAGE=1` builds lean. `format.sh` skips clang-format in the lean
  image, which has none.
- [ ] Measure both images; `CLAUDE.md`.
- [ ] Record both sizes (host full vs nested lean) here and in `CLAUDE.md`; add the
  standard's one-line rule to `CLAUDE.md` ("nested = lean image automatically; `FLAG=1`
  overrides").

## Open questions

None — the standard's decisions (dnf-only, gates never trimmed) were the maintainer's on
2026-09-10; anything project-specific to decide is flagged inline above.
