# Convert GNU Smalltalk's own Emacs modes to lexical binding

**Status:** proposed — needs go-ahead

**Priority:** 7 (no warning appears in this project's container, which loads the
packaged `smalltalk-mode` from `elpa/`; it shows only for someone loading these files)

**Difficulty:** 3 (1,618 lines of Emacs Lisp from 1988 onward; the work is the hazard
review and a test of the modes, not the cookie)

**Created:** 2026-12-04 (agent, during the fleet sweep
github.com/billsix/runClaudeInContainer
`tasks/archive/2026/12/04/emacs-lexical-binding-cookies-fleet.md`, which left these
files alone on purpose).

## BLUF

Emacs 31.1 warns at load about an Emacs Lisp file whose line 1 has no `lexical-binding`
cookie, and wants every file converted. Three of the Emacs Lisp files this repository
ships have no cookie: `smalltalk-mode.el` (1,210 lines), `gst-mode.el.in` (389) and
`smalltalk-mode-init.el.in` (19). This task reviews them for code that depends on
dynamic binding, fixes what it finds, adds the cookie as line 1, and tests both modes.
Done means `emacs -Q --batch` loads each file with no warning, the byte compiler reports
no new warnings, and editing a `.st` file and running `gst-mode` behave as before.

## Context

- **The rule:** github.com/billsix/runClaudeInContainer
  `tasks/reference/coding-standards/emacs-lisp-coding-standard.md`. Read its "Converting
  an existing file to lexical binding" section first. These are library-style files, so
  the cookie goes into the existing `;;; smalltalk-mode.el --- …` header line, not on a
  new line.
- **The container is unaffected:** `entrypoint/dotfiles/.emacs.d/init.el` loads the
  MELPA `smalltalk-mode` from `elpa/smalltalk-mode-4.0/`, whose header already reads
  `-*- lexical-binding:t -*-`. Compare its code with this repository's
  `smalltalk-mode.el` before converting. Upstream may have done the conversion already,
  and its diff would show how.
- **Why not converted in the sweep:** the files contain 54 `let` forms and older idioms,
  and the sweep converted only config files whose bindings it had checked. The
  maintainer owns this tree (the personal overlay lists smalltalk as maintained), so the
  change is his to make, but it needs a mode test.

## Open questions

1. Should these files be converted here, or replaced by the MELPA `smalltalk-mode`
   (which already uses lexical binding) if it turns out to be the same code?
   Recommended: compare the two first, then decide.
