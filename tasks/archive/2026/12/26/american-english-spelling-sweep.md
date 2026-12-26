# Replace British English spellings with American English ones

**Completed:** 2026-12-26

**Source:** conversation, 2026-12-26

## What was done

The British spellings in this project's own prose were replaced with the American ones
of github.com/billsix/runClaudeInContainer
`tasks/reference/american-english-spelling.md`. The maintainer asked for the task in
every project and then for it to be done (William Emerison Six <billsix@gmail.com>,
2026-12-26).

- **Changed:** 11 files, 24 words. By top-level folder: libgst 11, tasks 9,
  build-aux-meson 2, packages 1, superops 1.
- **Most frequent:** behaviour 6, grey 6, greys 2, towards 2, honours 1, greyed 1,
  initialise 1, labelled 1, flavour 1, sizeable 1, colour 1, relabelled 1.
- **Searched:** `.`; left out: `lib-src`, `lightning`. The folders with a
  `.clang-format` that turns formatting off are third-party: `lib-src`, `lightning`.
  Never searched: `tasks/archive/`, `tasks/review/`, vendored Emacs packages, patches
  and license texts.

## What counts as prose

Markdown, reStructuredText and Org text outside code spans and code blocks, and the
comment lines of source files. A word was left alone when it touched a character that
joins the parts of a name, a path, a flag or a call, when it was in mixed case
(`wxColour`), or when it sat in a link or a slug.

## Left as it was

- **Identifiers and code** (open question 1, decided as recommended: prose only). Still
  spelled the British way in names and strings, most frequent first: `labelled` (14),
  `behaviour` (11), `walabelledformdialog` (5), `initialise` (3), `colour` (3),
  `testaddconditionlabelled` (1), `labelledformdialogexample` (1), `licence` (1).
  Renaming them is a change to the code, and for a published name a breaking one.
- **Docstrings and trailing comments.** Only whole comment lines were read.
- **Anchors.** A heading that changed has a new anchor; links to the old one were not
  looked for.

## Method and checks

- `tasks/adhoc/american-english-spelling-sweep/fix.py`, removed with this record's
  archive commit. Second run: no file changed.
- Changed Markdown: rewrapped with `mdformat`.
- Changed Python: none changed. Other source files: every one has as many lines added as
  removed, comment lines only.
- **Not run:** this project's own format gate and tests. The change is words inside
  comments and documents, none longer than the word it replaced.
