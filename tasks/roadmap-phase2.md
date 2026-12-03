# Roadmap — phase 2 (post-migration follow-ups Bill requested 2026-07-11)

The original 5-task roadmap (containerize → study → build-system → C23 → Meson) is
**done** (see `roadmap.md`). Bill then asked for these follow-ups. Branch
`modernization`; same conventions (task doc per item, archive when green, commit).

## The tasks

- **Rip out snprintfv** (\[[remove-snprintfv]\],
  `tasks/archive/2026/07/11/remove-snprintfv.md`) — replace the bundled snprintfv printf
  library with the system libc. gst uses it for a custom `%O` specifier (print a
  Smalltalk object) + `filprintf` (printf to its buffer type). glibc's
  `register_printf_specifier` + `open_memstream`/`asprintf` cover both, and glibc's
  printf has no float bug (the one the tests caught was *in* snprintfv). Trade-off: ties
  formatting to glibc (fine for this Linux fork).

- **Gate `.star` to the original build's decisions** (\[[star-gating]\],
  `tasks/archive/2026/07/11/star-gating.md`) — today Meson archives all 70 packages; the
  autotools build gated to 53 via `GST_PACKAGE_ENABLE` (deleted, but in git history).
  Replicate that dependency-gating in Meson so the enabled set matches upstream's
  intent.

- **Port the GUI/graphics bindings as-is where the libs still exist**
  (\[[gui-bindings]\], `tasks/archive/2026/07/11/gui-bindings.md`) — Fedora 44 status:
  **gtk2-devel 2.24 present** (GTK binding buildable as-is),
  cairo/freeglut/glib2/gobject-introspection present, but **SDL 1.2 is gone** (only
  SDL3) so the SDL binding can't build as-is. Build what's reasonable (GTK2, Cairo,
  OpenGL/GLUT, Blox/GTK) + their generated `.st` and C modules; leave SDL for
  \[[modernize-gui-bindings]\].

- **Modernize the GUI bindings to current libraries** (\[[modernize-gui-bindings]\],
  `tasks/modernize-gui-bindings.md`) — the future upgrade task Bill asked for: GTK 2 →
  3/4, SDL 1.2 → 3, and any other EOL deps. Larger, separate effort; keep
  \[[gui-bindings]\]'s as-is builds working meanwhile.

## Suggested order

\[[star-gating]\] (tractable, sets up which packages build) → \[[gui-bindings]\] (GUI
as-is, builds on the gating) → \[[remove-snprintfv]\] (snprintfv rip-out —
biggest/riskiest, do with the full test suite as the net); \[[modernize-gui-bindings]\]
is a standing future doc.
