# C-extension package modules (task 5, milestone 6b). Each enabled BUILT_PACKAGE
# compiles C into a loadable module that gst dlopen's; undefined _gst_* symbols
# resolve from the -export-dynamic driver at load time (so we don't link libgst).
# Output <name>.so (name_prefix '') — autotools adds a -release version + symlink,
# a packaging detail deferred to install (milestone 7). Vendored/relic C here is
# not in task-4's C23 scope, so demote the GCC-14+ pointer errors like snprintfv.
pkg_c_args = ['-Wno-error=incompatible-pointer-types',
              '-Wno-error=implicit-function-declaration']

# external libraries (were GST_PACKAGE_ENABLE / PKG_CHECK_MODULES gates)
sqlite3_dep = dependency('sqlite3', required : false)
gdbm_dep    = cc.find_library('gdbm', required : false, has_headers : 'gdbm.h')
expat_dep   = dependency('expat', required : false)
gnutls_dep  = dependency('gnutls', required : false)

# always-buildable modules (no external lib, or libc-provided)
pkg_modules = [
  {'name' : 'iconv',   'src' : ['iconv/iconv.c'],                    'deps' : []},
  {'name' : 'digest',  'src' : ['digest/digest.c', 'digest/md5.c',
                                 'digest/sha1.c'],                   'deps' : []},
  {'name' : 'i18n',    'src' : ['i18n/i18n.c', 'i18n/localcharset.c'], 'deps' : [],
   'cargs' : ['-DLOCALEDIR="' + (get_option('prefix') / get_option('localedir')) + '"',
              '-DLIBDIR="' + (get_option('prefix') / get_option('libdir')) + '"']},
  {'name' : 'netlink', 'src' : ['netlink/netlink.c'],               'deps' : []},
]
if sqlite3_dep.found()
  pkg_modules += {'name' : 'sqlite', 'src' : ['dbd-sqlite/sqlite3.c'], 'deps' : [sqlite3_dep]}
endif
if gdbm_dep.found()
  pkg_modules += {'name' : 'gdbm', 'src' : ['gdbm/gdbm.c'], 'deps' : [gdbm_dep]}
endif
if expat_dep.found()
  pkg_modules += {'name' : 'xmlparser', 'src' : ['xml/expat/expat.c'], 'deps' : [expat_dep]}
endif
if gnutls_dep.found()
  pkg_modules += {'name' : 'gstnet', 'src' : ['net/gnutls-wrapper.c'], 'deps' : [gnutls_dep]}
endif

built_modules = []
foreach m : pkg_modules
  built_modules += shared_module(m['name'],
    files(m['src']),
    name_prefix : '',
    include_directories : common_inc,
    dependencies : m['deps'],
    c_args : pkg_c_args + m.get('cargs', []),
    install : false)
endforeach

# ---- GUI/graphics modules (task 9): built only when their libs are present ----
# glut + opengl are clean modules over the system GL stack.  (gtk needs a codegen
# sub-build, sdl needs the gone SDL 1.2 — both are task 10.)  Their sources use
# `#include GL_GL_H` etc. — config macros autotools set to the platform GL header;
# on Linux they are just the standard <GL/*.h> paths.
gl_hdr_args = ['-DGL_GL_H=<GL/gl.h>', '-DGL_GLU_H=<GL/glu.h>', '-DGL_GLUT_H=<GL/glut.h>']
gl_lib   = cc.find_library('GL',   required : false, has_headers : 'GL/gl.h')
glu_lib  = cc.find_library('GLU',  required : false, has_headers : 'GL/glu.h')
glut_lib = cc.find_library('glut', required : false, has_headers : 'GL/glut.h')
m_lib    = cc.find_library('m',    required : false)

if gl_lib.found() and glu_lib.found()
  built_modules += shared_module('gstopengl',
    files('opengl/gstopengl.c', 'opengl/gstGl.c', 'opengl/gstGlu.c',
          'opengl/gstGluNurbs.c', 'opengl/gstGluTess.c'),
    name_prefix : '', include_directories : common_inc,
    dependencies : [gl_lib, glu_lib, m_lib], c_args : pkg_c_args + gl_hdr_args, install : false)
endif

if glut_lib.found() and gl_lib.found()
  built_modules += shared_module('gstglut',
    files('glut/gstGlut.c'),
    name_prefix : '', include_directories : common_inc,
    dependencies : [glut_lib, gl_lib, glu_lib, m_lib], c_args : pkg_c_args + gl_hdr_args,
    install : false)
endif

# ---- glib/gobject binding (task 9) — a gst-gobject helper lib (links libgst)
#      plus the gst-glib module; needs a generated libs.def (dlopen list) ----
glib_dep    = dependency('glib-2.0',    required : false)
gobject_dep = dependency('gobject-2.0', required : false)
gthread_dep = dependency('gthread-2.0', required : false)
if glib_dep.found() and gobject_dep.found()
  glib_libsdef = custom_target('glib-libs.def',
    output : 'libs.def',
    command : [files('../build-aux-meson/gen-libsdef.sh'), '@OUTPUT@'])
  glib_inc = [common_inc, include_directories('glib')]
  libgst_gobject = shared_library('gst-gobject',
    files('glib/gst-gobject.c'),
    include_directories : glib_inc,
    link_with : [libgst, libsrc],
    dependencies : [glib_dep, gobject_dep, gthread_dep],
    c_args : pkg_c_args, install : false)
  built_modules += shared_module('gst-glib',
    files('glib/gst-glib.c'), glib_libsdef,   # libs.def generated + on inc path
    name_prefix : '',
    include_directories : glib_inc,
    link_with : [libgst_gobject, libgst, libsrc],
    dependencies : [glib_dep, gobject_dep, gthread_dep],
    c_args : pkg_c_args, install : false)
endif

# ---- GTK binding (task 10): the gst-gtk module over the codegen'd binding.
#      Ported to GTK 3 — gst-gtk.c and placer.c (a custom container widget) were
#      migrated off GTK-2-only opaque-struct access / flag macros / the
#      size_request vfunc / GDK colormaps to GTK 3 accessors + get_preferred_*.
#      The generated Structs/Enums/Funcs.st + libs.def come from the top-level
#      gtk-codegen target; libs.def is #include'd by gst-gtk.c from this dir. ----
gtk_dep       = dependency('gtk+-3.0',       required : false)
gdkpixbuf_dep = dependency('gdk-pixbuf-2.0', required : false)
pango_dep     = dependency('pango',          required : false)
atk_dep       = dependency('atk',            required : false)
cairo_dep     = dependency('cairo',          required : false)
if gtk_dep.found() and is_variable('libgst_gobject')
  gtk_inc = [common_inc, include_directories('glib'), include_directories('gtk')]
  # order-only dep: force the codegen (libs.def, Funcs.st, …) before we compile.
  gtk_gen_dep = declare_dependency(sources : gtk_gen)
  built_modules += shared_module('gst-gtk',
    files('gtk/gst-gtk.c', 'gtk/placer.c'),
    name_prefix : '', include_directories : gtk_inc,
    link_with : [libgst_gobject, libgst, libsrc],
    dependencies : [gtk_dep, gdkpixbuf_dep, pango_dep, atk_dep, cairo_dep,
                    glib_dep, gobject_dep, gthread_dep, gtk_gen_dep],
    c_args : pkg_c_args + ['-Wno-deprecated-declarations'], install : false)
endif

# ---- Blox/Tk GUI backend (task 10): ported from Tcl/Tk 8.x to Tcl/Tk 9.0
#      (Tk_PhotoPutBlock interp+compRule args; Tcl_Eval -> Tcl_EvalEx shim) ----
tcl_lib = cc.find_library('tcl', required : false, has_headers : 'tcl.h')
tk_lib  = cc.find_library('tk',  required : false, has_headers : 'tk.h')
if tcl_lib.found() and tk_lib.found()
  built_modules += shared_module('blox-tk',
    files('blox/tk/BloxTK.c'),
    name_prefix : '', include_directories : common_inc,
    dependencies : [tcl_lib, tk_lib], link_with : libsrc,
    c_args : pkg_c_args + ['-DHAVE_TCLTK'], install : false)
endif

# ---- SDL binding (task 11): rewritten for SDL 3.  gst-sdl.c is a thin wrapper
#      (bool-returning SDL_Init, SDL_Event accessors, a fill-rect helper); the
#      rest of the binding is Smalltalk cCalls straight into libSDL3. ----
sdl3_dep = dependency('sdl3', required : false)
if sdl3_dep.found()
  built_modules += shared_module('sdl',
    files('sdl/libsdl/gst-sdl.c'),
    name_prefix : '', include_directories : common_inc,
    dependencies : [sdl3_dep], install : false)
endif
