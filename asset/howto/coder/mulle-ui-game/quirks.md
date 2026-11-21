<!-- keywords: game, quirks, framerate, UIWindowFrameRateAsync, polling, input, CGContext -->
# Quirks

## Layers must not reference their owning view

`CGGraphicsLayer` subclasses must NOT hold a pointer to their `UIView`. The
layer ↔ view relationship is one-way: views own layers, not the reverse.
This will be enforced in the future by process separation. If a layer needs
to signal a state change, use a callback or flag that the view polls.

```objc
// WRONG — layer holds view reference
@implementation HUDLayer
- (void) setScore:(NSInteger) score
{
   _score = score;
   [_ownerView setNeedsDisplay];  // NO! layer must not know about its view
}
@end
```

## Do not retain or release views that are in the view hierarchy

Views in a superview are retained by the hierarchy. Do not `retain`/`release`
them yourself — just `addSubview:` and `removeFromSuperview`. Extra retains
create ownership confusion and crash-prone over-releases.

## Keep the game object alive at the owner boundary

Factory methods such as `+gameWithWindow:` return an autoreleased object. Keep
that object in an owning reference: a `@property( retain) Game *game;` on the
app/controller, or an explicit `retain` in `main` that is balanced in the
owner's `-dealloc`.

A `retain` property declared inside `Game.h` only controls what `Game` owns.
It does not keep `Game` itself alive. Likewise, `userInfo` and layer
back-pointers are storage; check the actual header before treating them as
ownership.

MulleObjC default for object properties: use `copy` when the class supports
`NSCopying`, otherwise `retain`. Use `assign` only for primitives and
non-retaining relationships. Reference:
<https://www.mulle-kybernetik.com/de-re-property/attributes.html>

## Factor out duplicated code into a shared helper

If two methods contain the same logic, extract it into a single helper and
call it from both. Do not copy-paste code between methods.

## Never call -release outside of -dealloc

Use `autorelease` if you must relinquish ownership outside of `dealloc`.
Calling `release` directly risks dangling pointers if the object is still
referenced elsewhere in the current scope or call stack.

## Do not reimplement inherited methods that add nothing

If a superclass already provides a method (e.g. `+layerWithFrame:`), do not
redefine it in your subclass unless the override changes behaviour. Redundant
reimplementations mask the actual class hierarchy and confuse readers.

## Run mulle-sde reflect after file changes

Adding, deleting, or splitting files leaves generated umbrella headers stale
until `mulle-sde reflect` runs. A clean `mulle-sde check` can still fail at
runtime with `unknown class` when a declared class has no compiled
implementation. Run the app after refactors.

## Sprite textures replicate border pixels when scaled

OpenGL stretches the outermost pixels of a texture when drawing it larger than
its native size. This causes visible colored edges on sprites. Add a 1-pixel
transparent border around your sprite pixel data to avoid fringing.

## UIView frame rounds to integer pixels

`setFrame:` and `frame` round coordinates to integer pixels for crisp UI
rendering. For sub-pixel game physics and animation, use `rawFrame` /
`setRawFrame:` instead — these bypass the rounding.

## viewWithFrame: calls initWithFrame:, not init

`+viewWithFrame:` allocates and calls `initWithFrame:`. Put per-view seeding
(arrays, defaults, caches) in `initWithFrame:` or it may never run.

## Root content view needs an autoresizing mask

A window's root/content view must use `UIViewAutoresizingScaleToFill` or
`UIViewAutoresizingFlexibleSize`; `UIWindow -setView:` asserts otherwise.
The template's `GameView` sets it in `initWithFrame:`. If you replace the root
view, set the same mask in your initializer.

## Reset the context before direct overlay drawing

If you draw a HUD, target zone, or end-screen directly after
`UIWindowDefaultRenderViews`, call `[context reset]` first. The context still
carries the last view's render state; without the reset, text and shapes are
scaled and translated into the wrong place.

## Use M_PI_f, not a local constant

`M_PI` is not ISO C and is not guaranteed by `<math.h>`. The geometry headers
define `M_PI_f`, `M_PI_2f`, and `M_PI` in `<mulle-geometry/CGBase.h>`. Include
that header if it is not already visible and use `M_PI_f`. Do not add a
`GAME_PI` constant.

## Coordinate system is top-left origin, Y-down

Both UIView frames and CGContext drawing use screen coordinates: origin (0,0)
is at the top-left corner, Y increases downward. This applies everywhere —
views, layers, and drawing calls. Do not assume OpenGL conventions.

## Foundation collection classes are not available

`NSArray`, `NSDictionary`, `NSSet` and other Foundation collection classes are
not part of MulleObjC. Use mulle-container C types instead:
`mulle_pointerarray`, `mulle_array`, `mulle_map`. To get Foundation collections,
migrate your project to MulleFoundation.

## `UIWindowFrameRateAsync` is the silent game-killer

The default framerate is `INFINITY`. With this setting, the window only
presents a frame when a display event fires. For a game that updates every
frame, **nothing will ever render** unless you explicitly set a framerate.

There is no error, no log, no assertion. The draw callback runs, game logic
executes, everything looks correct — except no frame reaches the screen.

Fix: call `[window setFrameRateSynced]` or `[window setFrameRateHz:60.0]`
before entering the run loop. `UIApplicationRunDrawCallbackHz` handles this
for you via its last parameter.

## Input polling is only valid inside the draw callback

`[context mouseLocation]` and `[context buttonStates]` reflect the state at
the time of the current frame. Do not cache the context or call these outside
the draw callback — the values are undefined.

## The draw callback does not receive events

The draw callback is a render opportunity, not an event handler. If you need
event-granularity input (e.g. distinguishing a click from a drag, detecting
double-clicks), use the `UIView` responder chain path instead of polling.

## CGGraphicsLayer vs raw CGContext

Inside `drawInContext:`, use `[self canvas]` for the drawable bounds. Do not
assume the context size matches the layer frame — transforms and scaling may
differ.

## drawInContext: is clipped to the layer canvas

A layer cannot draw outside its own bounds. A 56×56 boss view cannot render a
300px tractor beam. Give oversized effects (beams, trails) their own view and
layer, sized and positioned each frame.

## setNeedsDisplay and setNeedsLayout are not needed in games

In a game loop that sets
`displayBits |= UIWindowDisplayNeedsLayout|UIWindowDisplayNeedsRedraw` in the
frame callback, all layers are relayouted and redrawn every frame. Do not call
`setNeedsDisplay`; it is obsolete here.

`setNeedsDisplay` is a `UIView` method, not a `CGGraphicsLayer` method, and in
continuous-render game mode it is a no-op — the frame already redraws
everything.

## No NSTimer in game loops

MulleUI games do not use `NSTimer` to drive rendering. The window's framerate
setting drives the display loop directly. The run loop order is:
DrawAndSwap → FireTimers → PollEvents(sleep). Timers fire *between* frames,
not as frame triggers.

## Retained vs non-retained: prefer non-retained for games

Non-retained (`UIWindowStyleMaskNonRetained`) is the template default and the
simpler game path: single-threaded, with no cross-thread autorelease-pool
issues. Retained (`UIWindowStyleMaskDefault`) spawns a separate render thread;
use `MulleObject` or explicit thread-safe patterns if you choose it.

Frame dumping works in all three window modes: volatile/non-retained dumps the
freshly rendered back buffer before the swap; retained and retained-on-main
dump the offscreen framebuffer in `refresh`. Use 30 frames because a single
frame can exit before the PNG is flushed. Do not switch to retained just to
get a screenshot.

`UIWindowStyleRetainedOnMainThread` is a debugging probe. Frame dumping works
there too via the same-thread framebuffer path, but prefer the non-retained
default or plain retained (`UIWindowStyleMaskDefault`) for normal use.

## UITrackingArea collision detection is for moderate object counts

The quadtree backing `getTrackingAreasIntersectingRect:areas:maxAreas:` handles
hundreds of tracking areas efficiently. For thousands of rapidly moving objects
(bullets, particles), a spatial hash or sweep-and-prune is more appropriate.
The tracking area quadtree is optimized for spatial queries on semi-static
geometry, not mass physics simulation.

## CAOpenGLLayer: viewport is flipped for OpenGL

`CAOpenGLLayer` automatically flips the Y axis in `drawInContext:` to convert
from top-left screen coordinates to OpenGL bottom-left coordinates. The
`_viewPort` and `_scissor` rects are set using `CGRectIntegral` after flipping.
Do not apply your own Y-flip inside `drawOpenGLInContext:`.

## CAOpenGLLayer: requires OpenGL backend at compile time

`CAOpenGLLayer` is only compiled when `MULLE_CG_BACKEND_OPENGL` is defined.
If the runtime backend does not support OpenGL, `drawOpenGLInContext:` is
skipped and `drawNonOpenGLInContext:` draws a fallback message instead. Check
`UIGraphicsBackendSupportsOpenGL( [context backend])` if you need runtime
detection.

## CAOpenGLLayer: always draws background with alpha

`drawsBackgroundWithAlpha:` always returns `YES`. The background is always
drawn (even as clear color), because textured elements do not show up
otherwise — the stencil buffer requires a non-zero color buffer. Do not
override this to return `NO`.

## CAOpenGLLayer: no GLES2 VAOs

On GLES2 (`MULLE_CG_GLVERSION == MULLE_CG_GLES2`), VAO objects are not
created — `glBindVertexArray` is skipped. Vertex data is bound directly via
`glBindBuffer` + `glVertexAttribPointer`.

## Raw GLFWOSWindow + CGContext requires manual activation

When using the low-level path (no UIWindow), you must manually activate and
deactivate the graphics context around creation and finalization:

```objc
[window os_activateGraphicsContext];
context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                                shareID:[window shareID]
                                                options:UIGraphicsDefaultOptions] autorelease];
[window os_deactivateGraphicsContext];
// ... later in -finalize ...
[window os_activateGraphicsContext];
[_context mullePerformFinalize];
[window os_deactivateGraphicsContext];
```

Failing to call `os_activateGraphicsContext`/`os_deactivateGraphicsContext`
around context creation will cause a crash or undefined behavior. See
`demo/src/main-glfw-draw-simple.m` for the full pattern.

## Offscreen rendering requires setRendersOffScreen: before beginRender:

To render to an offscreen framebuffer, call `[context setRendersOffScreen:YES]`
BEFORE `[context beginRender:]`. After `endRender`, suspend the context and
call `_endRender` to retrieve the `CGFramebuffer`. See
`demo/src/main-glfw-draw-offscreen.m`.

## CGColor is a struct, not a pointer

`CGColor` is `struct NVGcolor` — four floats (r, g, b, a) passed by value.
There is no `CGColorRef`. You cannot nil-check it. You cannot heap-allocate it.

```objc
// WRONG
CGColor  *color;                         // not a pointer type
if( ! color) ...                         // cannot nil-check a struct
CGColor  bg = CGColorMakeWithRGBA(...);  // cannot use in a static initializer

// RIGHT
CGColor  color;
if( color.a == 0.0f) ...                 // check transparency for "unset"
static CGColor  bg = CGColorDataWithRGBA( 0.2, 0.1, 0.3, 1.0);  // compile-time constant
```

Use `CGColorMakeWithRGBA()` at runtime, `CGColorDataWithRGBA()` for static/global
initializers. Use `mulle-sde code search CGColor` or `mulle-sde api cat MulleCG`
to discover the full API.
