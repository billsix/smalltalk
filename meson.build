# Meson build for GNU Smalltalk — task 5 (migration from autotools).
#
# WORK IN PROGRESS. Milestone ladder is in tasks/5-meson-migration.md. This file
# currently implements MILESTONE 1: generate a config.h equivalent to the one
# autotools produces on this platform (Fedora 44 / GCC 16, LP64). The autotools
# build (configure.ac + build.sh) remains the shipped path until Meson reaches
# full parity; the Meson build dir (build-meson/) is separate and gitignored.
#
# Verify milestone 1:  meson setup build-meson  &&  diff a normalized
# build-meson/config.h against scratchpad/reference-config.h (see the task doc).

project('gnu-smalltalk', 'c',
  version : '3.2.92',
  meson_version : '>= 1.1',
  # -O2 -g matches the autotools build's CFLAGS (Meson defaults to -O0 'debug').
  default_options : ['c_std=gnu2x', 'optimization=2', 'debug=true',
                     'warning_level=1'])

cc = meson.get_compiler('c')
conf = configuration_data()

# ---- package identity (autotools AC_INIT / GST_REVISION) --------------------
conf.set_quoted('PACKAGE', 'smalltalk')
conf.set_quoted('PACKAGE_NAME', 'GNU Smalltalk')
conf.set_quoted('PACKAGE_TARNAME', 'smalltalk')
conf.set_quoted('PACKAGE_VERSION', meson.project_version())
conf.set_quoted('PACKAGE_STRING', 'GNU Smalltalk ' + meson.project_version())
conf.set_quoted('PACKAGE_BUGREPORT', 'help-smalltalk@gnu.org')
conf.set_quoted('PACKAGE_URL', 'http://smalltalk.gnu.org/')
conf.set_quoted('PACKAGE_GIT_REVISION', '')
conf.set_quoted('VERSION', meson.project_version())
conf.set_quoted('MAINTAINER', 'bonzini@gnu.org')
ver = meson.project_version().split('.')
conf.set('ST_MAJOR_VERSION', ver[0])
conf.set('ST_MINOR_VERSION', ver[1])
conf.set('ST_EDIT_VERSION', ver[2])

# ---- headers (HAVE_*_H) -----------------------------------------------------
check_headers = [
  'alloca.h', 'arpa/inet.h', 'dlfcn.h', 'execinfo.h', 'fcntl.h', 'inttypes.h',
  'limits.h', 'linux/netlink.h', 'linux/rtnetlink.h', 'netdb.h', 'netinet/in.h',
  'poll.h', 'stddef.h', 'stdint.h', 'stdio.h', 'stdlib.h', 'strings.h',
  'string.h', 'sys/file.h', 'sys/ioctl.h', 'sys/mman.h', 'sys/param.h',
  'sys/resource.h', 'sys/select.h', 'sys/stat.h', 'sys/timeb.h', 'sys/time.h',
  'sys/types.h', 'sys/utsname.h', 'sys/wait.h', 'termios.h', 'unistd.h',
  'utime.h', 'wchar.h',
]
foreach h : check_headers
  if cc.has_header(h)
    conf.set('HAVE_' + h.underscorify().to_upper(), 1)
  endif
endforeach

# ---- libc functions (HAVE_<func>) — real functions only; the custom
#      feature-flag HAVE_* (GMP, LIGHTNING, INTPTR_T, …) are computed below -----
check_functions = [
  'accept4', 'acosl', 'alarm', 'asinl', 'atanl', 'ceill', 'chown',
  'clock_gettime', 'cosl', 'endgrent', 'endpwent', 'expl', 'floorl', 'fork',
  'frexpl', 'ftruncate', 'getaddrinfo', 'getdtablesize', 'getgrnam',
  'gethostname', 'getpagesize', 'getpwnam', 'getrusage', 'gettimeofday',
  'grantpt', 'inet_ntop', 'ldexpl', 'logl', 'lrint', 'lrintf', 'lrintl',
  'lstat', 'madvise', 'memcpy', 'memmove', 'mkdtemp', 'mkstemp', 'mprotect',
  'nanosleep', 'nl_langinfo', 'popen', 'powl', 'pread', 'putenv', 'pwrite',
  'readlink', 'select', 'setenv', 'setsid', 'sighold', 'sigsetmask', 'sinl',
  'sqrtl', 'strchr', 'strdup', 'strerror', 'strpbrk', 'strsep', 'strsignal',
  'strstr', 'symlink', 'tanl', 'timer_create', 'trunc', 'truncf', 'truncl',
  'uname', 'usleep', 'utime', 'utimes', 'waitpid',
]
foreach f : check_functions
  if cc.has_function(f)
    conf.set('HAVE_' + f.to_upper(), 1)
  endif
endforeach

# ---- HAVE_DECL_* (autotools AC_CHECK_DECLS: defined to 1 or 0) ---------------
decls = {
  'ENVIRON' : '#include <unistd.h>',
  'FDATASYNC' : '#include <unistd.h>',
  'FREEADDRINFO' : '#include <netdb.h>',
  'GAI_STRERROR' : '#include <netdb.h>',
  'GETADDRINFO' : '#include <netdb.h>',
  'GETNAMEINFO' : '#include <netdb.h>',
}
foreach name, prologue : decls
  have = cc.has_header_symbol(prologue.split('<')[1].split('>')[0], name.to_lower())
  conf.set('HAVE_DECL_' + name, have ? 1 : 0)
endforeach

# ---- sizes / alignments -----------------------------------------------------
conf.set('SIZEOF_INT', cc.sizeof('int'))
conf.set('SIZEOF_LONG', cc.sizeof('long'))
conf.set('SIZEOF_OFF_T', cc.sizeof('off_t', prefix : '#include <sys/types.h>'))
conf.set('SIZEOF_WCHAR_T', cc.sizeof('wchar_t', prefix : '#include <wchar.h>'))
conf.set('SIZEOF_OOP', cc.sizeof('void *'))   # an OOP is a pointer
conf.set('ALIGNOF_DOUBLE', cc.alignment('double'))
conf.set('ALIGNOF_LONG_DOUBLE', cc.alignment('long double'))
conf.set('ALIGNOF_LONG_LONG', cc.alignment('long long'))

# ---- custom feature checks (were GST_*/gnulib m4 macros) --------------------
foreach t : ['intmax_t', 'uintmax_t', 'intptr_t', 'uintptr_t']
  if cc.has_type(t, prefix : '#include <stdint.h>')
    conf.set('HAVE_' + t.to_upper(), 1)
  endif
endforeach
if cc.has_type('long long int')
  conf.set('HAVE_LONG_LONG_INT', 1)
endif
if cc.has_type('unsigned long long int')
  conf.set('HAVE_UNSIGNED_LONG_LONG_INT', 1)
endif
if cc.has_header_symbol('langinfo.h', 'CODESET')
  conf.set('HAVE_LANGINFO_CODESET', 1)
endif
if cc.has_header_symbol('unistd.h', 'environ', args : ['-D_GNU_SOURCE'])
  conf.set('HAVE_ENVIRON_DECL', 1)
endif
# alloca: glibc provides it via alloca.h / as a builtin (AC_FUNC_ALLOCA)
if cc.has_header('alloca.h') or cc.has_function('alloca')
  conf.set('HAVE_ALLOCA', 1)
endif
# POSIX rwlocks (AC_CHECK_FUNCS pthread_rwlock*)
if cc.has_type('pthread_rwlock_t', prefix : '#include <pthread.h>')
  conf.set('HAVE_PTHREAD_RWLOCK', 1)
endif
# GST_C_HIDDEN_VISIBILITY
if cc.compiles('int __attribute__((visibility("hidden"))) f(void){return 0;} int main(){return f();}',
               name : 'visibility("hidden")')
  conf.set('HAVE_VISIBILITY_HIDDEN', 1)
endif
if cc.has_type('struct addrinfo', prefix : '#include <netdb.h>')
  conf.set('HAVE_STRUCT_ADDRINFO', 1)
endif
if cc.has_member('struct stat', 'st_mtim.tv_nsec', prefix : '#include <sys/stat.h>')
  conf.set('HAVE_STRUCT_STAT_ST_MTIM_TV_NSEC', 1)
endif
# GCC overflow/sync builtins (GST_C_OVERFLOW_BUILTINS / GST_C_SYNC_BUILTINS)
if cc.compiles('int main(){int r; return __builtin_add_overflow(1,2,&r);}',
               name : '__builtin_*_overflow')
  conf.set('HAVE_OVERFLOW_BUILTINS', 1)
endif
if cc.compiles('int main(){int x=0; return __sync_add_and_fetch(&x,1);}',
               name : '__sync_* builtins')
  conf.set('HAVE_SYNC_BUILTINS', 1)
endif
# GST_C_GOTO_VOID_P — computed goto yields void* labels
if cc.compiles('int main(){void*l=&&x; goto *l; x: return 0;}',
               name : 'computed goto -> void*')
  conf.set('HAVE_GOTO_VOID_P', 1)
endif
# obstack (glibc)
if cc.has_header('obstack.h') and cc.has_function('_obstack_begin')
  conf.set('HAVE_OBSTACK', 1)
endif

# ---- external libraries (were GST_HAVE_* / PKG_CHECK_MODULES) ---------------
# Minimal-core set; package-specific deps (gtk, sdl, cairo…) come with milestone 6.
libm = cc.find_library('m', required : false)
if libm.found()
  conf.set('HAVE_LIBM', 1)
endif
gmp = dependency('gmp', required : false)
if not gmp.found()
  gmp = cc.find_library('gmp', required : false)
endif
if gmp.found()
  conf.set('HAVE_GMP', 1)
  conf.set('SIZEOF_MP_LIMB_T', cc.sizeof('mp_limb_t', prefix : '#include <gmp.h>',
           dependencies : gmp))
endif
foreach probe : [['ltdl', 'ltdl.h', 'lt_dlopen', 'HAVE_LIBLTDL'],
                 ['ncurses', 'ncurses.h', 'initscr', 'HAVE_LIBNCURSES'],
                 ['sqlite3', 'sqlite3.h', 'sqlite3_open', 'HAVE_LIBSQLITE3'],
                 ['expat', 'expat.h', 'XML_ParserCreate', 'HAVE_LIBEXPAT']]
  lib = cc.find_library(probe[0], required : false, has_headers : probe[1])
  if lib.found()
    conf.set(probe[3], 1)
  endif
endforeach
# libsigsegv (write barrier)
sigsegv = cc.find_library('sigsegv', required : false, has_headers : 'sigsegv.h')
if sigsegv.found()
  conf.set('HAVE_SIGSEGV_H', 1)
  conf.set('HAVE_LIBSIGSEGV', 1)
endif

# ---- socket family probes (GST_SOCKET_FAMILIES) -----------------------------
if cc.has_header_symbol('sys/socket.h', 'AF_INET')
  conf.set('HAVE_IPV4', 1)
endif
if cc.has_header_symbol('sys/socket.h', 'AF_INET6')
  conf.set('HAVE_IPV6', 1)
endif
conf.set('HAVE_SOCKETS', 1)
# lightning JIT sources are bundled in-tree, so autotools defines HAVE_LIGHTNING
# even for --disable-jit builds (the JIT itself is gated separately).
conf.set('HAVE_LIGHTNING', 1)

# ---- JIT (bundled GNU lightning), opt-in via -Djit=true --------------------
# When enabled we (a) #define ENABLE_JIT_TRANSLATION so interp.c pulls in
# interp-jit.inl and xlat.c compiles the real dynamic translator instead of a
# stub, and (b) generate the arch-selected lightning headers (asm/core/fp/funcs.h)
# that <lightning/lightning.h> includes.  The i386 backend covers x86 and x86-64.
enable_jit = get_option('jit')
jit_inc = []
lightning_gen = []
if enable_jit
  jit_cpu = host_machine.cpu_family()
  if not ['x86_64', 'x86', 'ppc', 'sparc'].contains(jit_cpu)
    error('-Djit=true: GNU lightning has no backend for CPU "' + jit_cpu + '"')
  endif
  # The bundled GNU lightning (1.x) x86-64 backend is INCOMPLETE: i386/asm-64.h and
  # core-64.h reference instruction-encoding helpers (_r8, _u32P, _s32P, _PSI, the
  # _qO_* forms) that are defined nowhere in the tree, and the 64-bit long ops don't
  # resolve — xlat.c cannot compile.  (lightning 1.x abandoned x86-64 for the 2.x
  # rewrite, which is a different API.)  Fail fast with a clear message instead of a
  # wall of compiler errors.  The 32-bit x86 / ppc / sparc backends are complete, and
  # this whole option is what a future lightning-2 port or a completed 64-bit backend
  # would switch on.
  if jit_cpu == 'x86_64'
    error('-Djit=true is not supported on x86-64: the bundled GNU lightning\'s ' +
          'x86-64 instruction backend is incomplete (undefined encoders in ' +
          'lightning/i386/{asm,core}-64.h).  See tasks/12-cleanup-unmaintained-code.md.')
  endif
  conf.set('ENABLE_JIT_TRANSLATION', 1)
  lightning_gen = custom_target('lightning-headers',
    output : 'lightning.stamp',
    command : [files('build-aux-meson/gen-lightning.sh'),
               meson.current_source_dir() / 'lightning', jit_cpu, '@OUTPUT@'])
  # xlat.c uses `#include "lightning.h"`; lightning.h then pulls <lightning/*.h>
  # off the repo root (already in common_inc).
  jit_inc = include_directories('lightning')
  message('JIT: enabled (GNU lightning, ' + jit_cpu + ' backend)')
endif
if cc.has_header_symbol('pthread.h', 'PTHREAD_MUTEX_RECURSIVE')
  conf.set('HAVE_PTHREAD_MUTEX_RECURSIVE', 1)
endif

# ---- standard-ish flags autotools always sets on modern glibc ---------------
conf.set('STDC_HEADERS', 1)
conf.set('TIME_WITH_SYS_TIME', 1)
conf.set('USE_POSIX_THREADS', 1)
conf.set('ENABLE_DLD', 1)                 # dynamic loader (libltdl) available
conf.set('OPTIMIZE', 1)
conf.set('LOCALTIME_CACHE', 1)
conf.set('X_DISPLAY_MISSING', 1)          # --disable-jit / no-X minimal build
conf.set_quoted('HOST_SYSTEM', host_machine.cpu_family() + '-pc-' + host_machine.system() + '-gnu')
conf.set('RETSIGTYPE', 'void')
conf.set('ICONV_CONST', '')
conf.set_quoted('LT_OBJDIR', '.libs/')

# restrict keyword (AC_C_RESTRICT)
foreach kw : ['__restrict__', '__restrict', 'restrict']
  if cc.compiles('int foo(int *' + kw + ' p){return *p;} int main(){int x=0;return foo(&x);}',
                 name : 'restrict via ' + kw)
    if kw != 'restrict'
      conf.set('restrict', kw)
    endif
    break
  endif
endforeach

# install-relative path macros (finalized in milestone 7; placeholders for parity)
conf.set_quoted('PREFIX', '..')
conf.set_quoted('EXEC_PREFIX', '..')
conf.set_quoted('KERNEL_PATH', '../share/smalltalk/kernel')
conf.set_quoted('IMAGE_PATH', '../var/lib/smalltalk')
# Derive from libdir so it tracks lib vs lib64: the runtime search path
# (relative to bindir) must match where install-extras puts the .so modules
# (moduledir = libdir/smalltalk).  Hardcoding 'lib' broke module loading on
# lib64 systems (Fedora), where modules install to ../lib64/smalltalk.
conf.set_quoted('MODULE_PATH', '..' / get_option('libdir') / 'smalltalk')
conf.set_quoted('LIBEXEC_PATH', '../libexec/smalltalk')
conf.set_quoted('EXEEXT', '')
conf.set_quoted('ARGV_EXEEXT', '')

configure_file(output : 'config.h', configuration : conf)

# All TUs see config.h (autotools DEFS=-DHAVE_CONFIG_H) and the build root for it.
add_project_arguments('-DHAVE_CONFIG_H', language : 'c')
# NOTE: -fcommon was needed by the legacy build (GCC-10+ -fno-common vs old
# header tentative-definitions), but the task-4 C23 modernization added the real
# prototypes/externs, so the tree now links clean under the default -fno-common.
# (Verified: dropping -fcommon → 0 multiple-definition errors.) So it is gone.
# AC_USE_SYSTEM_EXTENSIONS: glibc gates accept4/mkdtemp/... behind _GNU_SOURCE.
# On the command line so they're set before any system header (config.h relies on
# being included first, which is more fragile).
add_project_arguments('-D_GNU_SOURCE', '-D_ALL_SOURCE', '-D__EXTENSIONS__',
                      '-D_POSIX_PTHREAD_SEMANTICS', language : 'c')
# DEFAULT_EXECUTABLE — autotools passes -DDEFAULT_EXECUTABLE="${bindir}/gst".
default_exe = get_option('prefix') / get_option('bindir') / 'gst'
add_project_arguments('-DDEFAULT_EXECUTABLE="' + default_exe + '"', language : 'c')

# ---------------------------------------------------------------------------
# MILESTONE 2 (in progress): lib-src — the bundled gnulib-style convenience lib.
# Decision-independent (needed whether snprintfv is ported or replaced) and it
# double-checks that the generated config.h actually compiles real source.
# On modern glibc the autotools @LTLIBOBJS@/@LTALLOCA@ replacement objects are
# empty (every function is present), so the source list is just these files.
# ---------------------------------------------------------------------------
libsrc_inc = include_directories('.', 'lib-src', 'libgst')
libsrc = static_library('gst-aux',
  files(
    'lib-src/getopt.c', 'lib-src/getopt1.c', 'lib-src/md5.c',
    'lib-src/avltrees.c', 'lib-src/rbtrees.c', 'lib-src/lock.c',
    'lib-src/strspell.c', 'lib-src/regex.c', 'lib-src/socketx.c',
    'lib-src/pointer-set.c',
    'libgst/gstprintf.c',   # the glibc-backed snprintfv replacement (task 7):
                            # so both the gen* tools and libgst link filprintf/Filament
  ),
  include_directories : libsrc_inc,
  dependencies : [cc.find_library('pthread', required : false)],
  install : false)

# Include roots shared by the gen* tools and libgst. From the project root:
# '.' -> repo root (source) + build root (config.h); 'libgst'/'lib-src' -> their
# headers (source + generated).
common_inc = include_directories('.', 'libgst', 'lib-src')

# MILESTONE 3-4: codegen (genbc/genvm/genprims) + the libgst VM library.
subdir('libgst')   # -> libgst, codegen_headers

# Install layout (milestone 7) — mirrors the autotools dirs.
pkgdatadir = get_option('datadir') / 'smalltalk'      # kernel + .star
imagedir   = get_option('localstatedir') / 'lib' / 'smalltalk'  # gst.im
moduledir  = get_option('libdir') / 'smalltalk'       # C-extension .so

# MILESTONE 5: the gst driver + gst-tool multiplexer, and the gst.im base image.
gst = executable('gst', 'main.c',
  include_directories : common_inc,
  link_with : [libgst, libsrc],
  dependencies : libgst_deps,
  export_dynamic : true,        # image callbacks resolve driver symbols
  install : true,               # -> bindir
  install_rpath : get_option('prefix') / get_option('libdir'))

gst_tool = executable('gst-tool', 'gst-tool.c',
  include_directories : common_inc,
  link_with : [libgst, libsrc],
  dependencies : libgst_deps,
  export_dynamic : true,
  install : true,
  install_dir : get_option('libexecdir') / 'smalltalk',
  install_rpath : get_option('prefix') / get_option('libdir'))

# gst.im: run the freshly built gst in image-build mode over the kernel .st.
# Autotools: `$(GST) -iQ /dev/null` with --kernel-dir kernel --image gst.im.
gst_im = custom_target('gst.im',
  output : 'gst.im',
  command : [gst, '--kernel-dir', meson.current_source_dir() / 'kernel',
             '--image', '@OUTPUT@', '-iQ', '/dev/null'],
  depends : gst,
  build_by_default : true)   # installed via install-extras.sh (custom_target
                             # install:true doesn't fire reliably)

# kernel .st sources install to pkgdatadir/kernel.
install_subdir('kernel', install_dir : pkgdatadir, exclude_files : ['stamp-classes'])

# The .star package archives.  A .star is just a zip of a package's .st, so it
# builds regardless of deps — but to mirror the old configure's package decisions
# (task 8), we archive only the *enabled* set: a package whose directory needs an
# external library that isn't present is skipped (as GST_PACKAGE_ENABLE did).
# Each entry: [directory-prefix under packages/, the gating dependency].
pkg_gates = [
  ['gtk',            dependency('gtk+-3.0', required : false)],
  ['glib',           dependency('glib-2.0', required : false)],
  ['gir',            dependency('gobject-introspection-1.0', required : false)],
  ['cairo',          dependency('cairo', required : false)],
  ['opengl',         cc.find_library('GL', required : false)],
  ['glut',           cc.find_library('glut', required : false)],
  ['sdl',            dependency('sdl3', required : false)],   # SDL 3 (task 11)
  ['blox',           cc.find_library('tk', required : false)],
  ['dbd-postgresql', dependency('libpq', required : false)],
  ['dbd-mysql',      dependency('mysqlclient', required : false)],
]
disabled_prefixes = []
foreach g : pkg_gates
  if not g[1].found()
    disabled_prefixes += 'packages/' + g[0] + '/'
  endif
endforeach

# The SDL satellites (image/ttf/mixer/net/sound/gl bindings + the SDL-cairo glue)
# are still the SDL 1.2 code; task 11 rewrote only the core libsdl for SDL 3.  Keep
# them out of the build until they are ported (their SDL3_* libs aren't packaged on
# F44 yet anyway), so the enabled `sdl` gate doesn't drag them in.
disabled_prefixes += ['packages/sdl/libsdl_gl/', 'packages/sdl/libsdl_image/',
                      'packages/sdl/libsdl_mixer/', 'packages/sdl/libsdl_net/',
                      'packages/sdl/libsdl_sound/', 'packages/sdl/libsdl_ttf/',
                      'packages/sdl/cairo/']

# Enumerate every package.xml, drop those under a disabled prefix.
all_pkg_xml = run_command('sh', '-c',
  'cd "' + meson.project_source_root() + '" && find packages -name package.xml | sort',
  check : true).stdout().strip().split('\n')
enabled_pkg_xml = []
foreach px : all_pkg_xml
  keep = true
  foreach pref : disabled_prefixes
    if px.startswith(pref)
      keep = false
    endif
  endforeach
  if keep
    enabled_pkg_xml += px
  endif
endforeach
message('packages: @0@ of @1@ enabled (@2@ gated out by missing libs)'.format(
  enabled_pkg_xml.length(), all_pkg_xml.length(),
  all_pkg_xml.length() - enabled_pkg_xml.length()))

# GTK binding codegen (task 10): the GTK package ships no checked-in Structs.st /
# Enums.st / Funcs.st / libs.def — they are introspected from the installed GTK
# headers (was packages/gtk/Makefile.am; see build-aux-meson/gen-gtk.sh).  Runs
# only when GTK 2 is present, and must run *before* the .star is archived (the
# generated .st are gitignored files gst-package picks up from the source dir).
gtk3_dep = dependency('gtk+-3.0', required : false)
gtk_gen = []
if gtk3_dep.found()
  gtk_gen = custom_target('gtk-codegen',
    output : 'gtk-codegen.stamp',
    command : [files('build-aux-meson/gen-gtk.sh'),
               meson.current_source_dir() / 'packages' / 'gtk', '@OUTPUT@',
               'gtk+-3.0', 'gdk-3.0', 'gdk-pixbuf-2.0', 'gtk/gtk.h', 'gdk/gdk.h'],
    build_by_default : true)
endif

packages_star = custom_target('packages-star',
  output : 'packages.stamp',
  command : [files('build-aux-meson/build-star.sh'),
             gst_tool, gst_im, meson.current_build_dir(),
             meson.project_source_root(), '@OUTPUT@'] + enabled_pkg_xml,
  depends : [gst_tool, gst_im] + gtk_gen,
  build_by_default : true)

subdir('packages')   # milestone 6b: C-extension package modules (.so)
subdir('tests')      # regression tests -> `meson test` (replaces autotest check)

# Install the .star archives + C-extension .so (byproducts of the stamp/module
# targets) via a post-install script.
meson.add_install_script('build-aux-meson/install-extras.sh',
                         pkgdatadir, moduledir, imagedir)

message('gnu-smalltalk meson: milestones 1-7 wired (config.h..gst.im, .star, ' +
        'C modules, install rules). JIT (8) N/A on x86-64; then flip build.sh.')
