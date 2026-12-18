# Remove `-it` from the batch `make` targets that run a container

**Created:** 2026-11-13 (William Emerison Six <billsix@gmail.com>)

**Completed:** 2026-12-18, by the agent, as part of
`tasks/archive/2026/12/18/makefile-dockerfile-contract.md`.

## What was done

`example`, `check` and `format` ran `podman run -it` for a batch job, so they failed
wherever no terminal is attached (CI, a cron job, `make format < /dev/null`: "the input
device is not a TTY" under docker), and the pty merged stderr into stdout. The `-it` was
removed from those three. `shell` keeps it (interactive), and so does `visualgst` (a
long-running GUI: without `-t`, Ctrl-C reaches only the container's PID 1 and the window
does not close). The new `shell-exec` target never had it.

Verified with no terminal attached: `make check`, `make example` and `make format`, each
run `< /dev/null` from a background job, exited 0.
