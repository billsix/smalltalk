/* Small growable-string-buffer + printf helper — the in-tree replacement for the
   bundled snprintfv library (task 7).  A `Filament` is a malloc-backed growable
   buffer; `filprintf` appends printf-formatted text via glibc `vsnprintf`, which
   honours the custom `%O` (print-a-Smalltalk-object) specifier registered in
   print.c through glibc's register_printf_specifier.  */

#ifndef GST_PRINTF_H
#define GST_PRINTF_H

#include <stddef.h>
#include <stdarg.h>
/* Pulled in here because the codegen tools (gen*.y/.l) used to get them
   transitively through the old snprintfv headers this replaces.  */
#include <stdlib.h>
#include <string.h>

/* The codegen tools used these from snprintfv's headers; provide them here.  */
#ifndef MAX
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#endif
#ifndef MIN
#define MIN(a, b) ((a) < (b) ? (a) : (b))
#endif

typedef struct filament Filament;

/* Create a growable buffer, optionally seeded with INIT (LEN bytes).  */
extern Filament *filnew (const char *init, size_t len);

/* Append a NUL-terminated string / a single character to FIL.  */
extern void filcat (Filament *fil, const char *str);
extern void filccat (Filament *fil, int c);

/* Append printf-formatted text to FIL; returns bytes appended (or <0 on error). */
extern int filprintf (Filament *fil, const char *format, ...);
extern int filvprintf (Filament *fil, const char *format, va_list ap);

/* Return the accumulated NUL-terminated string (the caller then owns it, and
   frees it with free()) and destroy FIL.  */
extern char *fildelete (Filament *fil);

#endif /* GST_PRINTF_H */
