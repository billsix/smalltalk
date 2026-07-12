#!/bin/bash
# Generate the GTK binding's built sources (task 10) — the Meson replacement for
# the deleted packages/gtk/Makefile.am codegen rules.  The binding is produced by
# introspecting the installed GTK/GLib/Pango/ATK headers with a set of awk
# filters:
#
#   mkorder.awk  -> `order`         : the transitively-included header list, in
#                                     dependency order (honours pkg-config -I dirs)
#   cpp.awk      -> ./cpp           : an awk "preprocessor" that strips comments and
#                                     evaluates the #ifdef guards we care about
#                                     (skips G_PLATFORM_WIN32, deprecated blocks, …)
#   structs.awk  -> Structs.st      : CObject subclasses for the GTK structs
#   mk_sizeof.awk-> sizeof.c -> run  : appends the struct sizes to Structs.st
#   mk_enums.awk -> enums.c  -> run  : Enums.st (enumeration accessor methods)
#   funcs.awk    -> Funcs.st        : the <cCall:> call-out methods
#   (this script)-> libs.def        : the dlOpen list the gst-gtk module runs at init
#
# The generated files land in the *source* package dir (they are gitignored), so
# the existing gst-package/.star build picks them up like any hand-written .st —
# mirroring how other projects regenerate gitignored modules before packaging.
#
# Usage: gen-gtk.sh <gtk-src-dir> <stamp> [gtk-pc gdk-pc gdkpixbuf-pc gtk-hdr gdk-hdr]
# The pkg-config names default to the GTK 2 stack; pass the GTK 3 names to retarget.
set -eu

SRCDIR=$(cd "$1" && pwd)
STAMP="$2"
GTK=${3:-gtk+-2.0}
GDK=${4:-gdk-2.0}
GDKPIXBUF=${5:-gdk-pixbuf-2.0}
GTK_HDR=${6:-gtk/gtk.h}
GDK_HDR=${7:-gdk/gdk.h}

# awk codegen must run in the C locale (sort/format stability, as the old rule did)
export LANG=C LC_COLLATE=C LC_CTYPE=C LC_MESSAGES=C LC_MONETARY=C LC_NUMERIC=C LC_TIME=C
AWK=$(command -v gawk || command -v awk)

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

# 1. materialise the awk scripts (the shebang carries an @AWK@ token to fill in)
for s in cpp structs funcs mk_enums mk_sizeof; do
  sed -e "1s,@AWK@,$AWK," < "$SRCDIR/$s.awk" > "$s"
  chmod +x "$s"
done

# 2. order — the ordered header list.  gobject headers are kept, plain glib ones
#    dropped (they come from the GLib package), matching the old Makefile filter.
"$AWK" -vPKG_CONFIG=pkg-config \
  -v_prefixes='g atk pango' \
  -v_libs="gobject-2.0 $GDK $GDKPIXBUF pango $GTK atk" \
  -v_files="glib-object.h $GDK_HDR $GDKPIXBUF/gdk-pixbuf.h $GTK_HDR atk/atk.h pango/pango.h $SRCDIR/placer.h" \
  -f "$SRCDIR/mkorder.awk" | while read -r i; do
    case "$i" in
      error:*) echo "$i" >&2; exit 1 ;;
      */gobject/*) echo "$i" ;;
      */glib/*) ;;
      *) echo "$i" ;;
    esac
  done > order

# -I$SRCDIR so the compiled sizeof.c/enums.c find placer.h (we build in a tmpdir)
CFLAGS="-I$SRCDIR $(pkg-config --cflags "$GTK" atk pango "$GDKPIXBUF" cairo)"
LIBS=$(pkg-config --libs "$GTK" atk pango "$GDKPIXBUF" cairo gthread-2.0)

# 3. Structs.st = struct decls (cpp | structs) + struct sizes (compiled sizeof)
xargs ./cpp < order | ./structs > Structs.st
xargs ./cpp < order | ./mk_sizeof > sizeof.c
gcc $CFLAGS sizeof.c -o sizeof $LIBS
./sizeof >> Structs.st

# 4. Enums.st = compiled enum dumper
xargs ./cpp < order | ./mk_enums > enums.c
gcc $CFLAGS enums.c -o enums $LIBS
./enums > Enums.st

# 5. Funcs.st = the call-out methods
xargs ./cpp < order | ./funcs > Funcs.st

# 6. libs.def = the dlOpen list (was packages/gtk/Makefile.am's libs.def rule)
for i in $(pkg-config --libs "$GTK" "$GDKPIXBUF" pango atk cairo gthread-2.0); do
  case "$i" in
    -L*) echo "_gtk_vm_proxy->dlAddSearchDir(\"${i#-L}\");" ;;
    -lG* | -lg* | -lATK* | -latk* | -lPango* | -lpango*) echo "_gtk_vm_proxy->dlOpen(\"lib${i#-l}\", false);" ;;
  esac
done | sort -u > libs.def

# publish into the source package dir (gitignored generated files)
cp -p Structs.st Enums.st Funcs.st libs.def "$SRCDIR/"
echo "gen-gtk: Structs=$(wc -l <Structs.st) Enums=$(wc -l <Enums.st) Funcs=$(wc -l <Funcs.st) ($GTK)" >&2
: > "$STAMP"
