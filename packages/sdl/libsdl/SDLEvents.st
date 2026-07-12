"======================================================================
|
|   Smalltalk SDL 3 binding — events (task 11).
|
|   SDL_Event is a 128-byte union whose field offsets vary by SDL version, so
|   the buffer lives on the C side (gst_SDL_NewEvent) and the union fields are
|   read through gst-sdl.c accessors.  Poll in a loop:
|
|       | ev |
|       ev := SdlEvent new.
|       [ev poll] whileTrue: [
|           ev type = SdlEvent quit ifTrue: [ ... ]].
|
 ======================================================================"

CObject subclass: SdlEvent [
    <category: 'LibSDL-Events'>
    <comment: 'A reusable SDL_Event buffer.  #poll fills it from the queue and
answers whether an event was pending; the accessors then read the union.'>

    SdlEvent class >> new [
        "Allocate a fresh SDL_Event buffer (freed with #free)."
        <category: 'instance creation'>
        <cCall: 'gst_SDL_NewEvent' returning: #{SdlEvent} args: #()> ]

    free [
        <category: 'finalization'>
        <cCall: 'gst_SDL_FreeEvent' returning: #void args: #(#self)> ]

    poll [
        "Fill the receiver from the head of the event queue; answer true if an
         event was pending, false if the queue was empty."
        <category: 'polling'>
        <cCall: 'gst_SDL_PollEvent' returning: #boolean args: #(#self)> ]

    type [
        <category: 'accessing'>
        <cCall: 'gst_SDL_EventType' returning: #uInt args: #(#self)> ]

    keyScancode [
        "The physical key (SDL_Scancode) for a key event."
        <category: 'accessing-key'>
        <cCall: 'gst_SDL_KeyScancode' returning: #uInt args: #(#self)> ]

    keyKeycode [
        "The virtual key (SDL_Keycode) for a key event."
        <category: 'accessing-key'>
        <cCall: 'gst_SDL_KeyKeycode' returning: #uInt args: #(#self)> ]

    mouseButton [
        <category: 'accessing-mouse'>
        <cCall: 'gst_SDL_MouseButton' returning: #int args: #(#self)> ]

    mouseX [
        <category: 'accessing-mouse'>
        <cCall: 'gst_SDL_MouseX' returning: #int args: #(#self)> ]

    mouseY [
        <category: 'accessing-mouse'>
        <cCall: 'gst_SDL_MouseY' returning: #int args: #(#self)> ]

    "SDL 3 event-type constants (SDL_EVENT_*)."
    SdlEvent class >> quit            [ <category: 'constants'> ^16r100 ]
    SdlEvent class >> keyDown         [ <category: 'constants'> ^16r300 ]
    SdlEvent class >> keyUp           [ <category: 'constants'> ^16r301 ]
    SdlEvent class >> mouseMotion     [ <category: 'constants'> ^16r400 ]
    SdlEvent class >> mouseButtonDown [ <category: 'constants'> ^16r401 ]
    SdlEvent class >> mouseButtonUp   [ <category: 'constants'> ^16r402 ]

    "Common SDL 3 key codes (SDLK_*)."
    SdlEvent class >> keyEscape [ <category: 'constants'> ^16r1B ]
    SdlEvent class >> keyReturn [ <category: 'constants'> ^16r0D ]
    SdlEvent class >> keySpace  [ <category: 'constants'> ^16r20 ]
    SdlEvent class >> keyLeft   [ <category: 'constants'> ^16r40000050 ]
    SdlEvent class >> keyRight  [ <category: 'constants'> ^16r4000004F ]
]
