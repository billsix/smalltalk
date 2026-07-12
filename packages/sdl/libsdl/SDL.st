"======================================================================
|
|   Smalltalk SDL 3 binding — core (init / quit / error / timing).
|
 ======================================================================"

"======================================================================
|
| Copyright 2026 Free Software Foundation, Inc.
| Written for the SDL 1.2 -> SDL 3 rewrite (task 11).
|
| This file is part of GNU Smalltalk.
|
| GNU Smalltalk is free software; you can redistribute it and/or modify it
| under the terms of the GNU General Public License as published by the Free
| Software Foundation; either version 2, or (at your option) any later version.
|
| GNU Smalltalk is distributed in the hope that it will be useful, but WITHOUT
| ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
| FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more details.
|
 ======================================================================"

Object subclass: Sdl [
    <category: 'LibSDL-Core'>
    <comment: 'Entry points to the SDL 3 library: subsystem init/quit, the last
error string, and millisecond timing.  See SdlWindow / SdlRenderer / SdlEvent for
the rest of the minimal binding.'>

    "SDL 3 subsystem flags (SDL_INIT_*)."
    Sdl class >> initAudio      [ <category: 'constants'> ^16r00000010 ]
    Sdl class >> initVideo      [ <category: 'constants'> ^16r00000020 ]
    Sdl class >> initJoystick   [ <category: 'constants'> ^16r00000200 ]
    Sdl class >> initHaptic     [ <category: 'constants'> ^16r00001000 ]
    Sdl class >> initGamepad    [ <category: 'constants'> ^16r00002000 ]
    Sdl class >> initEvents     [ <category: 'constants'> ^16r00004000 ]
    Sdl class >> initEverything [
        <category: 'constants'>
        ^self initAudio + self initVideo + self initJoystick + self initEvents ]

    Sdl class >> init: flags [
        "Initialise the given SDL subsystems.  Answer 0 on success, -1 on
         failure (see #getError).  Registers SDL_Quit via atexit."
        <category: 'C call-outs'>
        <cCall: 'SDL_Init' returning: #int args: #(#uInt)> ]

    Sdl class >> quit [
        <category: 'C call-outs'>
        <cCall: 'SDL_Quit' returning: #void args: #()> ]

    Sdl class >> getError [
        "Answer the last SDL error message (a String)."
        <category: 'C call-outs'>
        <cCall: 'SDL_GetError' returning: #string args: #()> ]

    Sdl class >> delay: milliseconds [
        <category: 'C call-outs'>
        <cCall: 'SDL_Delay' returning: #void args: #(#uInt)> ]
]
