# Regression tests (task 5 — the Meson replacement for the autotools autotest
# `make check`). Each tests/<name>.st has an expected-output tests/<name>.ok; the
# runner does `gst -r <name>.st 2>&1` and diffs. Enumerated at configure time
# (Meson has no glob) via a shell listing of the .st that have a matching .ok.
run_test = find_program('../build-aux-meson/run-test.sh')

test_names = run_command('sh', '-c',
  'cd "' + meson.current_source_dir() + '" && ' +
  'for f in *.st; do [ -f "${f%.st}.ok" ] && echo "${f%.st}"; done',
  check : true).stdout().strip().split('\n')

foreach t : test_names
  test(t, run_test,
    args : [gst, gst_im, meson.project_source_root() / 'kernel',
            meson.current_source_dir(), t],
    suite : 'regression',
    timeout : 120)
endforeach
