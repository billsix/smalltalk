/******************************** -*- C -*- ****************************
 *
 *	libsdl bindings for GNU Smalltalk.
 *
 *
 ***********************************************************************/

/***********************************************************************
 *
 * Copyright 2008, 2009 Free Software Foundation, Inc.
 * Written by Paolo Bonzini.
 *
 * This file is part of GNU Smalltalk.
 *
 * GNU Smalltalk is free software; you can redistribute it and/or modify it
 * under the terms of the GNU General Public License as published by the Free
 * Software Foundation; either version 2, or (at your option) any later
 * version.
 *
 * Linking GNU Smalltalk statically or dynamically with other modules is
 * making a combined work based on GNU Smalltalk.  Thus, the terms and
 * conditions of the GNU General Public License cover the whole
 * combination.
 *
 * In addition, as a special exception, the Free Software Foundation
 * give you permission to combine GNU Smalltalk with free software
 * programs or libraries that are released under the GNU LGPL and with
 * independent programs running under the GNU Smalltalk virtual machine.
 *
 * You may copy and distribute such a system following the terms of the
 * GNU GPL for GNU Smalltalk and the licenses of the other code
 * concerned, provided that you include the source code of that other
 * code when and as the GNU GPL requires distribution of source code.
 *
 * Note that people who make modified versions of GNU Smalltalk are not
 * obligated to grant this special exception for their modified
 * versions; it is their choice whether to do so.  The GNU General
 * Public License gives permission to release a modified version without
 * this exception; this exception also makes it possible to release a
 * modified version which carries forward this exception.
 *
 * GNU Smalltalk is distributed in the hope that it will be useful, but WITHOUT
 * ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
 * FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
 * more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * GNU Smalltalk; see the file COPYING.	 If not, write to the Free Software
 * Foundation, 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301, USA.
 *
 ***********************************************************************/


#ifdef HAVE_CONFIG_H
#include "config.h"
#endif

#include "gst-sdl.h"
#include <stdlib.h>

VMProxy *vmProxy;

/* SDL 3's SDL_Init returns a bool (true == success); translate to the
   0-on-success / -1-on-failure convention the Smalltalk binding uses, and
   arrange for SDL_Quit at process exit.  */
int
gst_SDL_Init (Uint32 flags)
{
  if (!SDL_Init (flags))
    return -1;
  atexit (SDL_Quit);
  return 0;
}

/* --- Events -----------------------------------------------------------------
   SDL_Event is a 128-byte union whose field offsets vary by SDL version.  Keep
   the buffer on the C side (Smalltalk owns an opaque pointer) and expose typed
   accessors, so the Smalltalk binding never hard-codes a struct layout.  */

void *
gst_SDL_NewEvent (void)
{
  return calloc (1, sizeof (SDL_Event));
}

void
gst_SDL_FreeEvent (void *event)
{
  free (event);
}

int
gst_SDL_PollEvent (void *event)
{
  return SDL_PollEvent ((SDL_Event *) event) ? 1 : 0;
}

unsigned
gst_SDL_EventType (void *event)
{
  return ((SDL_Event *) event)->type;
}

unsigned
gst_SDL_KeyScancode (void *event)
{
  return ((SDL_Event *) event)->key.scancode;
}

unsigned
gst_SDL_KeyKeycode (void *event)
{
  return ((SDL_Event *) event)->key.key;
}

int
gst_SDL_MouseButton (void *event)
{
  return ((SDL_Event *) event)->button.button;
}

int
gst_SDL_MouseX (void *event)
{
  SDL_Event *e = event;
  return (int) (e->type == SDL_EVENT_MOUSE_MOTION ? e->motion.x : e->button.x);
}

int
gst_SDL_MouseY (void *event)
{
  SDL_Event *e = event;
  return (int) (e->type == SDL_EVENT_MOUSE_MOTION ? e->motion.y : e->button.y);
}

/* --- Drawing --------------------------------------------------------------- */

void
gst_SDL_FillRect (void *renderer, float x, float y, float w, float h)
{
  SDL_FRect rect = { x, y, w, h };
  SDL_RenderFillRect ((SDL_Renderer *) renderer, &rect);
}

/* Module initialization function.  */

void
gst_initModule (VMProxy * proxy)
{
  vmProxy = proxy;
  vmProxy->defineCFunc ("SDL_Init", gst_SDL_Init);
  vmProxy->defineCFunc ("gst_SDL_NewEvent", gst_SDL_NewEvent);
  vmProxy->defineCFunc ("gst_SDL_FreeEvent", gst_SDL_FreeEvent);
  vmProxy->defineCFunc ("gst_SDL_PollEvent", gst_SDL_PollEvent);
  vmProxy->defineCFunc ("gst_SDL_EventType", gst_SDL_EventType);
  vmProxy->defineCFunc ("gst_SDL_KeyScancode", gst_SDL_KeyScancode);
  vmProxy->defineCFunc ("gst_SDL_KeyKeycode", gst_SDL_KeyKeycode);
  vmProxy->defineCFunc ("gst_SDL_MouseButton", gst_SDL_MouseButton);
  vmProxy->defineCFunc ("gst_SDL_MouseX", gst_SDL_MouseX);
  vmProxy->defineCFunc ("gst_SDL_MouseY", gst_SDL_MouseY);
  vmProxy->defineCFunc ("gst_SDL_FillRect", gst_SDL_FillRect);
}
