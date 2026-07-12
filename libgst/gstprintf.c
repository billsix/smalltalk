/* Growable-string-buffer + printf helper — replaces the bundled snprintfv
   (task 7).  See gstprintf.h.  Self-contained; depends only on the C library.  */

#include "gstprintf.h"

#include <stdlib.h>
#include <string.h>
#include <stdio.h>

struct filament
{
  char *buf;			/* NUL-terminated accumulated text */
  size_t len;			/* bytes used (excluding the NUL) */
  size_t cap;			/* allocated bytes */
};

Filament *
filnew (const char *init, size_t len)
{
  Filament *fil = malloc (sizeof *fil);
  fil->cap = (len + 1 > 32) ? len + 1 : 32;
  fil->buf = malloc (fil->cap);
  fil->len = 0;
  if (init && len)
    {
      memcpy (fil->buf, init, len);
      fil->len = len;
    }
  fil->buf[fil->len] = '\0';
  return fil;
}

static void
fil_ensure (Filament *fil, size_t extra)
{
  if (fil->len + extra + 1 > fil->cap)
    {
      while (fil->len + extra + 1 > fil->cap)
	fil->cap *= 2;
      fil->buf = realloc (fil->buf, fil->cap);
    }
}

int
filvprintf (Filament *fil, const char *format, va_list ap)
{
  va_list ap2;
  va_copy (ap2, ap);
  /* Two-pass: measure, grow, then format.  glibc invokes any registered custom
     specifier (our `%O`) in both passes; printing an object has no side effects,
     so measuring it twice is harmless.  */
  int n = vsnprintf (NULL, 0, format, ap2);
  va_end (ap2);
  if (n < 0)
    return n;
  fil_ensure (fil, (size_t) n);
  vsnprintf (fil->buf + fil->len, (size_t) n + 1, format, ap);
  fil->len += (size_t) n;
  return n;
}

void
filcat (Filament *fil, const char *str)
{
  size_t n = strlen (str);
  fil_ensure (fil, n);
  memcpy (fil->buf + fil->len, str, n);
  fil->len += n;
  fil->buf[fil->len] = '\0';
}

void
filccat (Filament *fil, int c)
{
  fil_ensure (fil, 1);
  fil->buf[fil->len++] = (char) c;
  fil->buf[fil->len] = '\0';
}

int
filprintf (Filament *fil, const char *format, ...)
{
  va_list ap;
  va_start (ap, format);
  int n = filvprintf (fil, format, ap);
  va_end (ap);
  return n;
}

char *
fildelete (Filament *fil)
{
  char *result = fil->buf;	/* caller takes ownership */
  free (fil);
  return result;
}
