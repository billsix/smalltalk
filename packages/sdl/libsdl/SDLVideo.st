"======================================================================
|
|   Smalltalk SDL 3 binding — video: window + renderer (task 11).
|
|   SDL 3 replaced SDL 1.2's SDL_SetVideoMode / SDL_Surface / SDL_Flip model
|   with a window + accelerated-renderer model, mirrored here by SdlWindow and
|   SdlRenderer.  Both are CObject subclasses, so a cCall arg of #self passes
|   the underlying SDL_Window* / SDL_Renderer* pointer straight through.
|
 ======================================================================"

CObject subclass: SdlWindow [
    <category: 'LibSDL-Video'>
    <comment: 'An SDL_Window.  Create with #title:width:height:, get a renderer
with #createRenderer, and release with #destroy.'>

    SdlWindow class >> title: aString width: w height: h [
        "Create a resizable-less top-level window (SDL_WindowFlags 0)."
        <category: 'instance creation'>
        ^self primTitle: aString width: w height: h flags: 0 ]

    SdlWindow class >> primTitle: aString width: w height: h flags: aFlags [
        <category: 'C call-outs'>
        <cCall: 'SDL_CreateWindow' returning: #{SdlWindow}
            args: #(#string #int #int #uInt)> ]

    createRenderer [
        <category: 'renderer'>
        ^SdlRenderer forWindow: self ]

    destroy [
        <category: 'C call-outs'>
        <cCall: 'SDL_DestroyWindow' returning: #void args: #(#self)> ]
]

CObject subclass: SdlRenderer [
    <category: 'LibSDL-Video'>
    <comment: 'An SDL_Renderer bound to an SdlWindow.  Draw by setting a colour
(#setColorR:g:b:a:), #clear-ing, #fillX:y:w:h:-ing, and #present-ing.'>

    SdlRenderer class >> forWindow: anSdlWindow [
        <category: 'instance creation'>
        ^self primForWindow: anSdlWindow name: nil ]

    SdlRenderer class >> primForWindow: anSdlWindow name: aString [
        <category: 'C call-outs'>
        <cCall: 'SDL_CreateRenderer' returning: #{SdlRenderer}
            args: #(#cObject #string)> ]

    setColorR: r g: g b: b a: a [
        "Set the draw colour (0-255 components)."
        <category: 'drawing'>
        <cCall: 'SDL_SetRenderDrawColor' returning: #boolean
            args: #(#self #uChar #uChar #uChar #uChar)> ]

    clear [
        <category: 'drawing'>
        <cCall: 'SDL_RenderClear' returning: #boolean args: #(#self)> ]

    fillX: x y: y w: w h: h [
        "Fill an axis-aligned rectangle with the current draw colour."
        <category: 'drawing'>
        <cCall: 'gst_SDL_FillRect' returning: #void
            args: #(#self #float #float #float #float)> ]

    present [
        <category: 'drawing'>
        <cCall: 'SDL_RenderPresent' returning: #boolean args: #(#self)> ]

    destroy [
        <category: 'C call-outs'>
        <cCall: 'SDL_DestroyRenderer' returning: #void args: #(#self)> ]
]
