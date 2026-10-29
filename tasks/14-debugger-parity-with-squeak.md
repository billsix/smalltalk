# Task 14 — does the GTK debugger work like Squeak's?

**Status:** proposed — needs go-ahead. **Investigation**, not applied work.
**Priority:** 4  **Difficulty:** 3
**Roadmap:** [[roadmap-phase2]] GUI follow-on. Relates to [[10-modernize-gui-bindings]]
and the ImGui-backend investigation [[15-imgui-gui-backend]].

## BLUF

Find out whether GNU Smalltalk's GTK debugger (VisualGST `GtkDebugger`) gives a
**Squeak-class live debugging experience** — set breakpoints, single-step
(into/over), inspect and *edit* the running context, proceed/restart a frame,
and **highlight the statement currently executing** — then write down exactly
what works and what's missing. "Done" = a findings reference doc plus a verdict
on whether to improve the GTK debugger or get this from the ImGui backend
([[15-imgui-gui-backend]]).

## Context (cold-start)

- **VisualGST** is the GTK 3 IDE (`make visualgst` — see `CLAUDE.md`), with a
  class browser, code editor, and debugger. The GTK 3 binding is runtime-verified
  ([[10-modernize-gui-bindings]]).
- **Debugger sources to read first:**
  - `packages/visualgst/Debugger/GtkDebugger.st` — the GTK debugger window.
  - `packages/visualgst/Debugger/Extensions.st`, `packages/visualgst/Menus/DebuggerToolbar.st`,
    `packages/visualgst/Commands/SmalltalkMenus/DebugItCommand.st`.
  - `packages/blox/browser/Debugger.st` + `DebugSupport.st` — the older Blox/Tk debugger.
  - `packages/debug/debugger/MiniDebugger.st`, `packages/debug/DebugTools.st`,
    `packages/debug/DebuggerReentered.st` — the CLI/base debugging support and
    `ContextPart` stepping machinery.
- **GUI testing:** run under a throwaway `Xvfb :99` (never `:0`); VisualGST
  redirects `Transcript` into its own pane, so trace to a file — see the GUI-testing
  note in `CLAUDE.md`.

## What to investigate (concrete questions)

1. **Entry:** does `GtkDebugger` open automatically on an unhandled error / a
   `self halt`? (In Smalltalk `Object>>halt` is the breakpoint primitive.)
2. **Breakpoints:** can a breakpoint be set at a method or source line from the UI
   (Squeak-style), or only by editing `self halt` into the code? Is there any
   breakpoint-management UI?
3. **Stepping:** step-into / step-over / step-through / run-to-cursor — which exist?
   (Check what `ContextPart`/`DebugTools` stepping the GUI drives.)
4. **Live context:** inspect receiver/temps/args; *modify* a variable and continue;
   proceed with a value; **restart/return-from a frame**; and the Squeak signature —
   **edit a method in the debugger and continue** (re-compile + resume).
5. **Highlighting:** does the source pane highlight the current statement/bytecode
   (program counter) as you step?
6. **Blox/Tk vs GTK:** is the Blox debugger more/less capable than the GTK one?

## Reference bar

Squeak's debugger: pause-on-exception into a full stack, step/into/over/through,
inspect-and-edit live state, restart/return a frame, edit-and-continue, and
current-statement highlighting. Score GtkDebugger against that list.

## Deliverable

- A durable `tasks/reference/debugger-capabilities.md` (feature matrix:
  have / partial / missing, with the `.st` evidence) — this outlives the task.
- A verdict in this task: improve the GTK debugger, or treat Squeak-parity
  debugging as a goal of the ImGui backend ([[15-imgui-gui-backend]]).

## Open questions

1. Is the end goal Squeak **parity in the existing GTK debugger**, or is parity
   the job of the new ImGui backend ([[15-imgui-gui-backend]]) and this task is
   only a baseline survey? (Recommendation: run this survey first; it is cheap and
   it sizes both 14 and 15.)
2. Priority of this relative to [[15-imgui-gui-backend]]?
