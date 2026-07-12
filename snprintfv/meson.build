# snprintfv — bundled printf-formatting lib, ported for the Meson migration.
# Entered via subdir('snprintfv'); sources live in the nested snprintfv/snprintfv/.
# Only compat.h is generated (gen-compat.sh, verified byte-identical to autotools);
# filament/printf/stream.h are committed in-tree and used as-is (regeneration via
# the in-tree ./genproto is a later refinement — see tasks/5-meson-migration.md).

snprintfv_compat_h = custom_target('snprintfv-compat.h',
  input : 'snprintfv/compat.in',
  output : 'compat.h',                       # -> build-meson/snprintfv/compat.h
  command : ['sh', files('gen-compat.sh'), '@INPUT@'],
  capture : true)

# For snprintfv's own .c: their committed headers sit beside them (found via ""
# includes); compat.h is generated into this subdir's build dir, so add '.'.
libsnprintfv = static_library('snprintfv',
  files(
    'snprintfv/filament.c', 'snprintfv/format.c', 'snprintfv/printf.c',
    'snprintfv/mem.c', 'snprintfv/stream.c', 'snprintfv/custom.c',
  ),
  snprintfv_compat_h,
  include_directories : include_directories('..', '.', 'snprintfv'),
  # Vendored snprintfv is not part of the C23 modernization (task 4 fixed gst's
  # own code only). autotools built it via a separate laxer sub-configure where
  # GCC-14+'s pointer-type errors were warnings; match that so the strict
  # project-wide -std=gnu2x doesn't reject it. format.c passes `long double *`
  # to modf() (wants `double *`) — the real fix (modfl) is a snprintfv-
  # modernization follow-up, not this migration.
  # format.c prints floats correctly only via its long-double path
  # (`#ifdef HAVE_LONG_DOUBLE` → modfl/copysignl/isnanl/isinfl). With that off it
  # feeds long-double vars to the double `modf`, so floats format as 0.00000 /
  # garbage. glibc has all the *l math funcs, so enable the whole path — this is
  # the real fix for the float regression the meson tests caught.
  c_args : ['-Wno-error=incompatible-pointer-types',
            '-Wno-error=implicit-function-declaration',
            '-DHAVE_LONG_DOUBLE=1', '-DHAVE_MODFL=1', '-DHAVE_COPYSIGNL=1',
            '-DHAVE_ISNANL=1', '-DHAVE_ISINFL=1', '-DHAVE_FREXPL=1'],
  install : false)

# Consumers use this so the generated compat.h is built before anything that
# #includes a snprintfv header compiles (otherwise ninja can race and miss it).
snprintfv_dep = declare_dependency(
  link_with : libsnprintfv,
  sources : snprintfv_compat_h)
