<!-- keywords: game, draw-callback, input, mouse, keyboard, polling, CGContext, CGGraphicsLayer, UIView, collision, quadtree, framerate -->
# MulleUI game development

Use this when building a game on top of MulleUI. Games use a fixed-rate
rendering loop with a `CGGraphicsLayer` for drawing and `UIView` for input
handling and collision detection.

## Prerequisites

- Read `mulle-sde howto cat mulle-ui-app-construction` first to understand the
  framerate decision tree. Games are **continuous-rendering** apps (not
  "timer-driven" — there is no NSTimer involved).
- The project template `mulle-ui/game-developer` provides the skeleton. Use
  `mulle-sde init -m mulle-ui/game-developer` to start a new game project.
- Use this bundle in order: `drawing-api.md` → `patterns.md` → `quirks.md` →
  `faq.md` (last resort).

## Local references

- `src/CAOpenGLLayer.h` — OpenGL layer lifecycle
- `demo/src/main-glfw-cglayer.m` — CGFramebuffer write to BMP
- `demo/src/main-glfw-draw-simple.m` — raw GLFWOSWindow + CGContext
- `demo/src/main-glfw-draw-offscreen.m` — offscreen render-to-texture
- `demo/src/main-glfw-two-windows.m` — multi-window frame rate demo
- `demo/src/main-arc-nanovg.m` — arc/curve drawing demo
- `demo/src/main-line-nanovg.m` — pixel-center line rendering
- `demo/src/main-cg-demo.m` — kitchen-sink NanoVG demo port
- `demo/src/main-image-desaturate.m` — image manipulation
- `test/10-first/noleak-cgcontext.m` — graphics context lifetime
- `test/10-first/nullwindow-cgcontext.m` — headless context activation
- `test/20-paint/catextlayer-render.m` — CATextLayer rendering with dummy OS context

## Understand first

```bash
mulle-sde api cat MulleCG
mulle-sde api cat MulleUIView
mulle-sde api cat MulleUIWindow
mulle-sde api cat CAOpenGLLayer
mulle-sde api apropos quadtree
mulle-sde api apropos hitTest
mulle-sde code search UIApplicationRunDrawCallbackHz
mulle-sde code search mouseLocation
mulle-sde code search buttonStates
```

## Architecture guidance

Prefer `CGGraphicsLayer` + `UIView` over a raw draw callback:

| Concern | Use | Why |
| --- | --- | --- |
| Drawing | `CGGraphicsLayer` subclass with `drawInContext:` | Composable, testable, can be headless-verified |
| Drawing (raw OpenGL) | `CAOpenGLLayer` with `drawOpenGLInContext:` | Direct GL calls in a layer, viewport/scissor managed |
| Offscreen | `CGFramebuffer` via `setRendersOffScreen:` | GPU-side render-to-texture, then composite |
| Input | `UIView` with `mouseDown:`/`mouseUp:`/`mouseDragged:`/`keyDown:` | Responder chain, hit testing, tracking areas |
| Collision | `UITrackingArea` + `getTrackingAreasIntersectingRect:areas:maxAreas:` | Quadtree-backed, efficient rect-vs-rect queries |
| Animation | `CAAnimation` on `CGGraphicsLayer` properties | Interpolation, timing, auto-lifts framerate |
| Sound | MulleAudio PCM voices | Self-contained, no file dependencies |
| Scripted input / CI | `UIEventPlayer` + `UIWindowStyleNoDrawing` | Deterministic replay, headless verification |
| Simple prototype | `UIApplicationRunDrawCallbackHz` draw callback | Fast to start, but mixes all concerns into one function |

Even for a simple game, consider one `UIView` backed by one `CGGraphicsLayer`.
This gives you proper input handling and the option to use the view hierarchy's
quadtree-based hit testing for collision detection between game objects.

## Start with the complete demo

The `mulle-ui/game-developer` template is a small complete game, not just a
physics sandbox: three balls, a 120 second timer, a netted goal, score, win/lose,
and Space to restart. The whole game state and rules are in `Game.h` and
`Game.m`; read those first. It shows the smallest useful shape for session
state, timers, scoring, collision, overlays, and restart without introducing a
framework. Keep a new game at this scale before adding systems.

For input-driven paths, read `mulle-sde howto cat mulle-ui-event-replay/coder`.
It is the supported alternative to temporary game-state cheats for capture,
rescue, menu, and key-sequence verification.

## Timers: frames vs seconds

`CGFrameInfo.now` is an absolute timestamp. The template turns it into a
frame-scaled delta:

```objc
dtFrames = (now - lastTime) * 60.0;   // ~1.0 at 60 Hz
seconds  = dtFrames / 60.0;
```

Use `dtFrames` for movement that is expressed in frames, and `seconds` for
wall-clock timers, cooldowns, fade times, and state durations. Do not mix the
two. If you see a 2-second timer firing after two frames, it is using
`dtFrames` where it needs `seconds`.

## The draw callback (simple path)

The template provides:

```objc
CGGraphicsLayer   *layer;
UIWindow          *window;
NSUInteger         styleMask;

layer = [CGGraphicsLayer layerWithFrame:CGRectMake( 0, 0, 800, 600)];
[layer setDrawCallback:draw];

[UIApplication sharedInstance];

styleMask = UIWindowStyleMaskNonRetained;
styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStylePlanes, NO);
styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleInputPolling, YES);

window = [UIWindow windowWithLayer:layer
                   titleUTF8String:"Game"
                         styleMask:styleMask];
[window setFrameRateSynced];

return( [app runWindow:window]);
```

- `UIWindowStyleMaskNonRetained` runs single-threaded. Objects created in
  `main` are directly usable in the draw callback without MulleObject concerns.
- `UIWindowStyleInputPolling` enables `[context mouseLocation]` /
  `[context buttonStates]` inside the callback.
- `setFrameRateSynced` locks to monitor refresh. Use `setFrameRateHz:` for a
  fixed rate.
- Return `YES` from the draw callback to continue, `NO` to quit.

## Input polling (inside draw callback)

When using the simple draw-callback path without a view hierarchy:

```objc
static BOOL   draw( CGGraphicsLayer *layer, CGContext *context)
{
   CGPoint   mouse;
   int       buttons;

   mouse   = [context mouseLocation];
   buttons = [context buttonStates];

   if( buttons & 1)  // left button
   {
      // handle click at mouse.x, mouse.y
   }

   return( YES);
}
```

## Structured path (recommended for non-trivial games)

```objc
@interface GameLayer : CGGraphicsLayer
@end

@implementation GameLayer

- (void) drawInContext:(CGContext *) context
{
   [super drawInContext:context];
   // draw game objects using [self canvas] for bounds
}

@end
```

`drawInContext:` is clipped to the layer's own canvas. For beams, trails, or
other effects larger than the owner view, use a dedicated view/layer sized to
the effect; a small view cannot draw outside its bounds.

```objc
// The boss view is 64x48, so a 200px beam belongs in its own view.
beamView = [TractorBeamView viewWithFrame:beamRect];
[contentView addSubview:beamView];
// update beamRect and setHidden: every frame from the game update
```

```objc
@interface GameView : UIView
@end

@implementation GameView

- (void) mouseDown:(UIEvent *) event
{
   CGPoint   point;

   point = [[self window] mouseLocationOutsideOfEventStream];
   // handle click
   [self setNeedsDisplay];
}

@end
```

Wire them together:

```objc
UIWindow   *window;
GameView   *view;

window = [UIWindow windowWithFrame:CGRectMake( 0, 0, 800, 600)
                   titleUTF8String:"Game"
                         styleMask:UIWindowStyleMaskDefault];
[window setFrameRateSynced];
view = [GameView viewWithFrame:[window bounds]];
[[window contentView] addSubview:view];
```

## MulleCG is not Apple CoreGraphics

`mulle-sde api cat MulleCG` is authoritative. These Apple names do not exist:

| Apple | MulleCG |
| --- | --- |
| `CGContextSaveGState(context)` | `CGContextSave(context)` |
| `CGContextRestoreGState(context)` | `CGContextRestore(context)` |
| `CGContextScale(context, sx, sy)` | `CGContextScale(context, CGVectorMake(sx, sy))` |
| `CGContextTranslate(context, x, y)` | `CGContextTranslate(context, CGPointMake(x, y))` |
| `CGContextRotate(context, radians)` | `CGContextRotate(context, turns)` — `CARotation` is turns, positive clockwise |
| `M_PI` / `M_PI_f` | define a local constant |

`CGColorMakeWithRGBA` asserts if alpha is outside `[0, 1]`. Clamp computed
alpha before creating the color. Use `mulle-sde code search <name>` to confirm
a signature before writing a call; a missing Apple name gives no hint.

## Collision detection via UITrackingArea

The `UIWindow` uses a quadtree internally for tracking areas. You can leverage
this for game-object collision detection:

- Attach a `UITrackingArea` to each collidable game object
- Query intersections with `getTrackingAreasIntersectingRect:areas:maxAreas:`
- The quadtree makes this efficient for up to ~500-1000 active objects

```objc
UITrackingArea   *areas[16];
NSUInteger        count;
CGRect            playerRect;

playerRect = CGRectMake( playerX, playerY, playerW, playerH);
count      = [window getTrackingAreasIntersectingRect:playerRect
                                               areas:areas
                                            maxAreas:16];
for( NSUInteger i = 0; i < count; i++)
{
   // areas[i] intersects the player — handle collision
}
```

This is efficient for moderate numbers of objects (hundreds). For thousands
of rapidly moving objects (bullet-hell, particle simulations), a spatial hash
or sweep-and-prune broad phase would be more appropriate — but for most games
the tracking area quadtree is a good fit.

## Keyboard input in games

There are three approaches to keyboard input. Choose based on your game's needs:

| Approach | When to use | Limitations |
| --- | --- | --- |
| Keyboard polling (`pressedKeys:count:`) | Draw-callback games needing held-key state | Only available inside frame callback, no event granularity |
| Event-based (`keyDown:`/`keyUp:`) | Held-key movement with event granularity | Requires first responder, manual key state booleans |
| Modifier polling (`[context keyModifiers]`) | Shift-to-sprint, Ctrl-to-crouch | Only modifier keys (Shift, Ctrl, Alt, Super), not WASD/arrows |

### Keyboard polling (inside draw/frame callback)

The OSWindow maintains a `UIKeyboardState` that tracks all currently pressed
keys from events, resyncing from the OS on focus regain. Query it with
`pressedKeys:count:`:

```objc
static UIWindowDisplayBits   display( UIPureWindow *window,
                                      id <UIGraphicsContext> context,
                                      struct CGFrameInfo *frameInfo,
                                      UIWindowDisplayBits displayBits)
{
   NSUInteger   keys[ 32];
   NSUInteger   count;

   count = [(id <UIOSWindow>) [context OSWindow] pressedKeys:keys
                                                       count:32];

   for( NSUInteger i = 0; i < count; i++)
   {
      switch( keys[ i])
      {
      case UIEventKeyW:
      case UIEventKeyUp:    playerY -= speed; break;
      case UIEventKeyS:
      case UIEventKeyDown:  playerY += speed; break;
      case UIEventKeyA:
      case UIEventKeyLeft:  playerX -= speed; break;
      case UIEventKeyD:
      case UIEventKeyRight: playerX += speed; break;
      }
   }
   return( displayBits);
}
```

This is the simplest approach for draw-callback games — no first responder,
no manual booleans. Multiple simultaneous keys are handled automatically.

### Event-based key tracking (structured path)

For the `UIView` responder chain path, or when you need event granularity
(distinguishing press from repeat, detecting specific key sequences):

#### Step 1: Make your view accept keyboard focus

```objc
@interface GameView : UIView
{
   BOOL   _keyUp;
   BOOL   _keyDown;
   BOOL   _keyLeft;
   BOOL   _keyRight;
}
@end

@implementation GameView

- (BOOL) canBecomeFirstResponder
{
   return( YES);
}
```

#### Step 2: Track key state in keyDown:/keyUp:

```objc
- (UIInputEvent *) keyDown:(UIKeyboardEvent *) event
{
   switch( [event key])
   {
   case UIEventKeyW:
   case UIEventKeyUp:    _keyUp    = YES; break;
   case UIEventKeyS:
   case UIEventKeyDown:  _keyDown  = YES; break;
   case UIEventKeyA:
   case UIEventKeyLeft:  _keyLeft  = YES; break;
   case UIEventKeyD:
   case UIEventKeyRight: _keyRight = YES; break;
   }
   return( nil);  // consume event
}

- (UIInputEvent *) keyUp:(UIKeyboardEvent *) event
{
   switch( [event key])
   {
   case UIEventKeyW:
   case UIEventKeyUp:    _keyUp    = NO; break;
   case UIEventKeyS:
   case UIEventKeyDown:  _keyDown  = NO; break;
   case UIEventKeyA:
   case UIEventKeyLeft:  _keyLeft  = NO; break;
   case UIEventKeyD:
   case UIEventKeyRight: _keyRight = NO; break;
   }
   return( nil);
}

@end
```

#### Step 3: Activate first responder after window setup

```objc
UIView   *contentView;

contentView = [window contentView];
[contentView becomeFirstResponder];
```

Then read the key state booleans in your frame callback (via the game object
or directly from the view).

#### Key constants

Key codes are defined in `UIEvent.h` as `UIEventKey` enum values:
`UIEventKeyA`–`UIEventKeyZ`, `UIEventKeyUp`, `UIEventKeyDown`,
`UIEventKeyLeft`, `UIEventKeyRight`, `UIEventKeySpace`, `UIEventKeyEscape`,
etc.

## Event handling — deep dives

For the full story on input beyond what's shown here, see:

- `mulle-sde howto cat mulle-ui-event-handling/coder` — responder chain, first-responder contract, UIControl, return-nil-to-consume
- `mulle-sde howto cat mulle-ui-tracking/coder` — hover detection, mouseEntered/Exited, tracking area quadtree (also used for collision above)
- `mulle-sde howto cat mulle-ui-hit-testing/coder` — which view receives a click, z-order, excluded views
- `mulle-sde howto cat mulle-ui-event-replay/coder` — scripted replay for automated game testing with UINullWindow

## CAOpenGLLayer (raw OpenGL inside a layer)

For games that need direct OpenGL calls (custom shaders, 3D elements, compute
effects), use `CAOpenGLLayer` instead of the draw callback:

```objc
@interface GLLayer : CAOpenGLLayer
@end

@implementation GLLayer

- (void) drawOpenGLInContext:(CGContext *) context
{
   // OpenGL calls here — viewport and scissor already set
   glClearColor( 0.1, 0.1, 0.2, 1.0);
   glClear( GL_COLOR_BUFFER_BIT);
   // ... your GL drawing ...
}

@end
```

The lifecycle is: `beginOpenGLWithContext:` sets viewport/scissor →
`drawOpenGLInContext:` → `endOpenGLWithContext:` flushes. NanoVG rendering is
suspended during the OpenGL block via `suspendRender`/`resumeRender`.

See `src/CAOpenGLLayer.h` and `demo/src/main-glfw-cglayer.m` for a working
example that renders a stroked circle with NanoVG and reads back pixel data
to a BMP file.

## Backend selection

The default rendering backend is `UIGraphicsBackendDefault` (GL3). To override:

```objc
+ (UIGraphicsBackend) defaultBackend  // override on your GLFWOSWindow subclass
{
   return( UIGraphicsBackendGLES2);   // force GLES2
}
```

This must be set before the window and context are created. The `osGraphicsHints`
method on `UIWindow` maps the backend to the corresponding GLFW/SDL context
hints automatically. Demos like `demo/src/main-glfw-two-windows.m` show the
pattern: switch on the backend to select the correct hints constant.

## Verify

A clean build is not rendering proof. The working loop is check, craft when
needed, run the app, and inspect a real frame.

```bash
mulle-sde check
mulle-sde craft
rm -f refresh-image*.png .mulle-refresh-image*-count
mulle-sde -DUIWindowDebuggingFlags=0x08000000 run \
   --mulleui-frames 30 --mulleui-trace-off --timeout 60
ls -t refresh-image*.png | head -1
```

- The frame dump works in all three window modes: volatile/non-retained dumps
  the freshly rendered back buffer before the swap; retained and
  retained-on-main dump the offscreen framebuffer in `refresh`.
- One frame can exit before the PNG is flushed. Use 30 frames and inspect the
  newest non-black frame.
- For input-driven paths, use `mulle-ui-event-replay/coder` and `UIEventPlayer`
  instead of temporary game-state overrides.
- If you added, deleted, or split files, run `mulle-sde reflect` before
  `check`. A clean check can still fail at runtime with `unknown class` when a
  declared class has no compiled implementation.
- Frame numbers continue across runs through `.mulle-refresh-image*-count`.
  Remove that file when you want a fresh sequence, or dump into a fresh
  directory for a per-run contact sheet.
- A contact sheet makes long replays practical:
  `montage refresh-image*.png -tile 6x -geometry +2+2 contact.png`.

## Replay determinism

`UIEventPlayer` makes input timing deterministic; it does not make game
randomness deterministic. Seed a session RNG once, advance it only from the
simulation update, and never call `rand()` from `drawInContext:` or other draw
code. A variable number of draw calls per frame changes RNG consumption and
makes replays drift.

## Property forwarding: View exposes Layer properties

When your `UIView` subclass needs to expose properties that are stored in its
layer, use `@property(forward, assign)` in the view header and `@dynamic` in
the implementation. The view forwards getter/setter calls to the layer
automatically — no boilerplate accessor code needed.

```objc
// EnemyLayer.h — the layer owns the storage
@interface EnemyLayer : CGGraphicsLayer
{
   int    _enemyType;
   BOOL   _alive;
}

@property( assign) int    enemyType;
@property( assign) BOOL   alive;

@end
```

```objc
// EnemyView.h — the view forwards to the layer
@interface EnemyView : UIView

@property( forward, assign) int    enemyType;
@property( forward, assign) BOOL   alive;

@end
```

```objc
// EnemyView.m
@implementation EnemyView

+ (Class) layerClass   { return( [EnemyLayer class]); }

@dynamic enemyType;
@dynamic alive;

@end
```

Now game code uses `[enemyView setEnemyType:2]` and the value lands in the
layer's `_enemyType` ivar. The layer reads it in `drawInContext:`.

Rules:
- The layer property name and the view property name must match exactly.
- Storage (the ivar) lives in the layer, not the view.
- Every forwarded property needs `@dynamic` in the view implementation.
  Omitting it produces a runtime unrecognized-selector failure, not a compile
  error.
- Works with all scalar types: `BOOL`, `int`, `CGFloat`, `CGColor`, etc.
- `setNeedsDisplay` is NOT automatic. If changing the property should trigger
  a redraw, override the setter on the layer side, or call
  `[view setNeedsDisplay]` from game code after setting the property.
- Do not use generic property names (`type`, `state`, `mode`). They collide
  with runtime selectors such as `-[UIMouseTrackingEvent setType:]` and
  `-[CGContextBase setState:]`. Prefix them: `alienType`, `bossState`,
  `playerMode`.
- The view and layer property types must match exactly, including signedness.
  Use `NSInteger` on both sides, not `NSInteger` on one and `NSUInteger` on the
  other.

## Custom view factories and ownership

Stateful views often need custom initializers. Add a factory that calls the
initializer and keep the factory result in a retained owner:

```objc
+ (instancetype) alienWithRow:(NSUInteger) row
                          col:(NSUInteger) col
                     alienType:(NSInteger) alienType
{
   return( [[[self alloc] initWithRow:row
                                  col:col
                            alienType:alienType] autorelease]);
}
```

`viewWithFrame:` and custom factories return autoreleased objects. If `Game`
owns the view, store it in a retained property or explicitly `retain` it, and
`release` it in `dealloc`. A `retain` property inside the view does not keep
the view itself alive.

## Tip: demo and test code in dependencies

Most MulleUI sub-projects ship with `demo/` and `test/` directories containing
working examples for their APIs. Use `mulle-sde stash-dir` to locate the
fetched dependency sources, then look for `demo/src/main-*.m` files. These are
often the fastest way to find a working usage pattern.

## Tip: asset and resource management

The default game template uses MulleObjC, which has no `NSBundle` or resource
path system. Embed assets as C arrays (see the sprite texturing pattern) or
load files via hardcoded paths.

For proper asset management via `NSBundle` (locating resources relative to the
executable at runtime), migrate your project from MulleObjC to MulleFoundation.
