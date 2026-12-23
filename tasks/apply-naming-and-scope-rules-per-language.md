# Apply the naming and scope rules, per language (C++, C, bash)

**Completed:** 2026-12-23 (William Emerison Six <billsix@gmail.com>), by the agent in an
overnight batch. Created 2026-11-25 (William Emerison Six <billsix@gmail.com>: "make a
task in all of my repos for my projects in /mnt/sda1 to apply them, per language").

**Source:** github.com/billsix/towersofhanoi
`tasks/apply-naming-and-scope-rules-per-language-across-repositories.md` (the fleet task
that wrote this one).

## The rules

Five naming and scope rules, written per language in the coding standards of
github.com/billsix/runClaudeInContainer `tasks/reference/` (`c-coding-standard.md` and
`cpp-coding-standard.md`, "Locals and helpers"; `shell-and-gate-scripts.md`, "Names and
scope in bash"): inline a binding used once; a binding used twice does not automatically
earn a name; declare at the point of use; keep a one-caller helper next to its caller;
shadow deliberately where the language allows it (not in C, C++ or bash).

## Decisions

The maintainer left open questions to the agent's discretion (William Emerison Six
<billsix@gmail.com>, 2026-12-23).

1. **Whose code.** The VM and the packages are the work of Paolo Bonzini and the other
   GNU Smalltalk authors. A C or C++ lead was in scope when `git blame -w` with
   `.git-blame-ignore-revs` gave its line to the maintainer **and** he wrote or rewrote
   the code around it. The C23 sweep and the 2026-12-03 reformat did not count.
2. **In scope:** `libgst/gstprintf.{c,h}`, `packages/sdl/libsdl/gst-sdl.c`, the
   functions he added to `packages/blox/tk/BloxTK.c` and `packages/gtk/placer.c`, and
   `build-aux-meson/*.sh`.
3. **Out of scope:** `superops/` (all the C++ here, none of it his), `lib-src/`,
   `lightning/`, the rest of `libgst/` and `packages/`, and `entrypoint/*.sh` (surveyed
   in the 2026-11-26 fleet pass).

## What was done

The survey (`survey_names_and_scope.py` from runClaudeInContainer's `tasks/reference/`,
with `elpa`, `tasks/`, `entrypoint/`, `lightning/` and `lib-src/` excluded) listed about
590 leads. Blame gave 18 of those lines to the maintainer: none in C++, 9 in C, 9 in
bash.

**Changed (bash):** `build-aux-meson/install-extras.sh` named its three positional
parameters, and the only use of each name renamed it
(`star_dir="$dest/$pkgdatadir_rel"`). It now reads `star_dir="$dest/$1"`; the usage line
says what the parameters are.

**Left alone:**

- **C (9 leads), no change.** `gst_tcl_eval` and `gst_tcl_get_string_result` are
  registered by address; `filcat` and `filccat` are the buffer's public functions; `n`
  in `filprintf` is assigned before `va_end` and returned after it; `rect` in
  `gst_SDL_FillRect` has its address passed; `was_visible` in `placer.c` sits in
  upstream's function; two leads are assignments through out-parameters.
- **bash, positional parameters and settings.** `build-star.sh` and `run-test.sh`
  resolve theirs to absolute paths before a `cd` (`build_pwd` saves the directory for
  the same reason). `gen-gtk.sh`'s block names seven parameters with defaults.
  `gen-libsdef.sh` names its one parameter.

## Verification

- `sh -n` and shellcheck clean on the changed script; the executable bit is kept.
- In the existing `gnu-smalltalk` image, through `make shell-exec`: a full Meson build
  of the tree, then `meson install` once with the new script and once with the old.
  `diff -r` found the two installed trees identical (205 files, among them 62 `.star`
  archives, 15 modules and `gst.im`).
- Not run: `make image` and `make check`. No C, Smalltalk or Meson file changed.
