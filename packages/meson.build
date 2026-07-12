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
    dependencies : [snprintfv_dep] + m['deps'],
    c_args : pkg_c_args + m.get('cargs', []),
    install : false)
endforeach
