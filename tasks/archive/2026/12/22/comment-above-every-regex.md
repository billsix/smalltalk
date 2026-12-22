# A comment above every regular expression

**Completed:** 2026-12-22, on branch `regex-comments-2026-12-22` (William Emerison Six
<billsix@gmail.com>, 2026-12-22: approved the fan-out,
`tasks/archive/2026/12/22/comment-above-every-regex-fan-out.md` in
github.com/billsix/runClaudeInContainer).

## What was done

The regular expressions in this repository's own tooling got a plain-words comment above
them, per "A regular expression gets a comment above it" in
github.com/billsix/runClaudeInContainer `tasks/reference/code-style-conventions.md`.
`tasks/adhoc/comment-above-every-regex/discover.sh` (the fan-out's discovery script,
plus `--extended-regexp` and the C, JavaScript and Emacs Lisp idioms) listed 162 sites
in `data/regex-sites.txt`; one comment was added. The script and its list were removed
when this task was archived; they are in the work commit.

This repository's site count was out of proportion (the inherited GNU Smalltalk tree),
so, as the fan-out task planned, only the maintainer's own tooling was commented and the
rest became a follow-up the maintainer declined,
`tasks/archive/2026/12/22/comment-above-every-regex-remaining.md` (the counts by area
are there).

- `discover.sh` here also lists the Smalltalk regex selectors (`asRegex`,
  `searchRegex:`, `copyReplacingAllRegex:` and the like).
- `Makefile`: the `help` target's `grep --extended-regexp` (which lists each target with
  a `## description` comment) got its comment above `.PHONY: help`, outside the recipe.
  `tools/`, `entrypoint/` and `tasks/adhoc/` have no regular expressions.
- Excluded beyond the fan-out's standing exclusions: `lib-src/` and `lightning/`
  (third-party, never formatted).

## Verification

`make help` still prints the target list. No code that runs was changed, so no image was
built.
