# A comment above every regular expression: the GNU Smalltalk tree

**Status:** declined (William Emerison Six <billsix@gmail.com>, 2026-12-22)

**Priority:** 7

**Difficulty:** 5

**Follows:** `tasks/archive/2026/12/22/comment-above-every-regex.md` (this repository),
part of the fan-out `tasks/archive/2026/12/22/comment-above-every-regex-fan-out.md` in
github.com/billsix/runClaudeInContainer.

## BLUF

The fan-out commented the regular expressions in this repository's own tooling (the
`Makefile` `help` target; `tools/`, `entrypoint/` and `tasks/adhoc/` have none) and left
the inherited GNU Smalltalk tree, about 130 real sites, for a decision. Done means
either each of those sites has a plain-words comment above it, per "A regular expression
gets a comment above it" in github.com/billsix/runClaudeInContainer
`tasks/reference/code-style-conventions.md`, or the maintainer has scoped the tree out.

## Context

The fan-out's discovery (its `discover.sh`, with the Smalltalk regex selectors added; in
the archived task's work commit) listed 162 lines outside `lib-src/` and `lightning/`
(third-party, never edited); the `Makefile` `help` target was the one site commented.
Counts by area:

| Area | Lines | Notes |
| -- | -- | -- |
| `smalltalk-mode.el`, `gst-mode.el.in`, `smalltalk-mode-init.el.in` | 35 | Emacs modes: `looking-at`, `string-match` |
| `kernel/Regex.st` | 41 | the regex implementation: many are its own selectors and doc text, not uses |
| `tests/strings.st`, `packages/kernel-tests/kernel/RegexpTests.st` | 26 | tests of the regex classes |
| other Smalltalk (`.st` files in `kernel/`, `packages/`, `scripts/`, `examples/`; `examples/shell`) | 24 | `=~`, `searchRegex:`, `copyReplacingAllRegex:`, `asRegex` |
| `packages/vfs/deb`, `packages/vfs/mailfs` | 10 | Perl `=~` matches and substitutions |
| `ChangeLog`, `NEWS`, `doc/gst.texi` | 21 | prose and manual examples: out of scope |
| false positives (`packages/vfs/uzoo` `=~/`, `kernel/Symbol.st`, `libgst/re.c`) | 4 | no regular expression |

## Decision (William Emerison Six <billsix@gmail.com>, 2026-12-22)

No: the inherited GNU Smalltalk tree is not swept for regex comments. Only the
repository's own tooling carries them
(`tasks/archive/2026/12/22/comment-above-every-regex.md`); new code follows the rule as
it is written.
