# Bind-mount build-only install scripts into their RUN instead of COPYing them

**Created:** 2026-11-26 (William Emerison Six <billsix@gmail.com>). **Done:**
2026-12-04, overnight batch, branch `overnight-2026-12-04`.

**Source:** github.com/billsix/runClaudeInContainer
`tasks/reference/build-time-bind-mounts-for-install-scripts.md` (the rule and its
measurements)

## What was done

A build-only script (or input file) that a `COPY` put in the image is now a
`RUN --mount=type=bind` on the `RUN` that uses it, so the image no longer keeps it and
the layer's cache keys on the file. Converted with
github.com/billsix/runClaudeInContainer `tools/convert_install_copy_to_bind_mount.py`
where its forms fit, by hand otherwise, then read line by line.

- **Nothing to convert.** The one candidate, `entrypoint/build.sh` (copied to
  `/usr/local/bin`), is not build-only. A `RUN` builds gst with it at image-build time,
  but the shell runs it too: the Makefile says to rebuild in `make shell` with
  `build.sh`, and the Dockerfile puts `build.sh` in the shell's history. So its `COPY`
  stays and the Dockerfile is unchanged.

## Check

No build was needed, since the Dockerfile did not change.
