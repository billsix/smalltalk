# libgst/ — the VM. Milestone 3 of the Meson migration: the .def -> .inl codegen.
#
# genbc/genvm/genprims are little bison+flex compilers (build-machine tools) that
# turn the declarative byte.def/vm.def/prims.def into C that libgst #includes:
#   genbc  byte.def ... -> match.h        (bytecode matcher macro)
#   genvm  < vm.def      -> vm.inl         (threaded interpreter dispatch)
#   genprims < prims.def -> prims.inl      (primitive functions + table)
# Building the tools as explicit custom_targets with declared outputs is what
# removes the autotools -j race (task 1) — deps are exact.

bison = find_program('bison')
flex  = find_program('flex')

# bison: file has %defines, so emit the header explicitly; no -y (we name outputs).
bison_gen = generator(bison,
  output : ['@BASENAME@.c', '@BASENAME@.h'],
  arguments : ['--defines=@OUTPUT1@', '--output=@OUTPUT0@', '@INPUT@'])
flex_gen = generator(flex,
  output : '@BASENAME@.c',
  arguments : ['-o', '@OUTPUT@', '@INPUT@'])

# ---- genprims: genpr-parse.y + genpr-scan.l -> genprims ----
genpr_parse = bison_gen.process('genpr-parse.y')
genpr_scan  = flex_gen.process('genpr-scan.l')
genprims = executable('genprims',
  [genpr_parse, genpr_scan],
  include_directories : common_inc,
  link_with : libsrc,
  install : false)

# ---- genvm: genvm-parse.y + genvm-scan.l -> genvm ----
genvm_parse = bison_gen.process('genvm-parse.y')
genvm_scan  = flex_gen.process('genvm-scan.l')
genvm = executable('genvm',
  [genvm_parse, genvm_scan],
  include_directories : common_inc,
  link_with : libsrc,
  install : false)

# ---- genbc: genbc-decl.y + genbc-impl.y + genbc-scan.l + genbc.c -> genbc ----
genbc_decl = bison_gen.process('genbc-decl.y')   # decl_yyparse + genbc-decl.h
genbc_impl = bison_gen.process('genbc-impl.y')   # impl_yyparse + genbc-impl.h
genbc_scan = flex_gen.process('genbc-scan.l')
genbc = executable('genbc',
  [genbc_decl, genbc_impl, genbc_scan, 'genbc.c'],
  include_directories : common_inc,
  link_with : libsrc,
  install : false)

# ---- run the tools to produce the generated interpreter sources ----
# genvm reads vm.def on stdin, writes vm.inl on stdout, then an awk pass fixes
# __oline__ markers (Makefile.am).  Meson custom_target can't do a shell pipe
# directly, so wrap in `sh -c`.
vm_inl = custom_target('vm.inl',
  input : 'vm.def', output : 'vm.inl',
  command : ['sh', '-c',
    '@0@ < @INPUT@ | awk \'{ /^#/ && gsub(/__oline__/,NR+1); print }\' > @OUTPUT@'
      .format(genvm.full_path())],
  depends : genvm)

# genprims reads prims.def on stdin, writes prims.inl on stdout.
prims_inl = custom_target('prims.inl',
  input : 'prims.def', output : 'prims.inl',
  command : ['sh', '-c', '@0@ < @INPUT@ > @OUTPUT@'.format(genprims.full_path())],
  depends : genprims)

# genbc byte.def byte.c opt.c xlat.c > match.h
match_h = custom_target('match.h',
  input : ['byte.def', 'byte.c', 'opt.c', 'xlat.c'], output : 'match.h',
  command : ['sh', '-c',
    '@0@ @1@ @2@ @3@ @4@ > @OUTPUT@'.format(
      genbc.full_path(), meson.current_source_dir() / 'byte.def',
      meson.current_source_dir() / 'byte.c', meson.current_source_dir() / 'opt.c',
      meson.current_source_dir() / 'xlat.c')],
  depends : genbc)

# builtins.inl is the gperf perfect hash of builtins.gperf, but (unlike
# vm.inl/prims.inl/match.h) it is CHECKED IN — the committed libgst/builtins.inl
# is authoritative and gperf output is version-sensitive, so we use the committed
# copy rather than regenerate (matching how the tree ships it). To refresh it:
#   gperf -k'1-3,6,$' -r libgst/builtins.gperf > libgst/builtins.inl

# Expose the generated headers so libgst can depend on them.
codegen_headers = [vm_inl, prims_inl, match_h]

# ---------------------------------------------------------------------------
# MILESTONE 4: libgst — the VM shared library.  Consuming the generated .inl here
# is the definitive proof that the codegen is correct.  sysdep.c is a dispatcher
# that #includes the right sysdep/<platform>/*.c, so only the 28 top-level .c are
# listed.  xlat.c compiles to a stub (JIT off — config.h has no ENABLE_JIT_*).
# ---------------------------------------------------------------------------
libgst_sources = files(
  'gstpub.c', 'files.c', 'gst-parse.c', 'lex.c', 'str.c', 'tree.c', 'byte.c',
  'comp.c', 'sym.c', 'dict.c', 'oop.c', 'opt.c', 'save.c', 'cint.c', 'heap.c',
  'input.c', 'sysdep.c', 'callin.c', 'xlat.c', 'mpz.c', 'print.c', 'alloc.c',
  're.c', 'interp.c', 'real.c', 'sockets.c', 'events.c',
)

libgst_deps = [gmp, libm,
  cc.find_library('dl', required : false),
  cc.find_library('pthread', required : false),
  cc.find_library('sigsegv', required : false),
  cc.find_library('ltdl', required : false),
  cc.find_library('readline', required : false),
  cc.find_library('ncurses', required : false),
  dependency('libffi', required : false),
]

libgst = library('gst',
  libgst_sources,
  codegen_headers,            # generated .inl/match.h -> built first + on inc path
  lightning_gen,              # arch lightning headers (empty unless -Djit=true)
  include_directories : [common_inc, jit_inc],  # jit_inc adds -Ilightning when on
  link_with : libsrc,
  dependencies : libgst_deps,
  install : true)             # -> libdir (libgst.so)
