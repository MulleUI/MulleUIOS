<!-- keywords: game, draw-callback, input, mouse, keyboard, polling, CGContext, CGGraphicsLayer, UIView, collision, quadtree, framerate -->
# MulleUI game development

Fixed-step game loop: `UIGame` simulation ticks, CGGraphicsLayer drawing,
UIView input, quadtree.

Use this when building a game on top of MulleUI. The game template derives from
`UIGame`, which runs the simulation in fixed ticks and renders the latest state
with `CGGraphicsLayer` and `UIView` input handling.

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
mulle-sde code symbol --dependencies --methods --scope MulleAudio | grep -i voice
mulle-sde code symbol --dependencies | grep -i setNeedsDisplay
```

Exact symbol lookup is `mulle-sde code symbol --dependencies` (ctags over
crafted headers; add `--methods`, `--classes`, or `--scope <Class>` to narrow).
`mulle-sde api apropos` is for topics, not signatures.

## Architecture guidance

Prefer `CGGraphicsLayer` + `UIView` over a raw draw callback:

| Concern | Use | Why |
| --- | --- | --- |
| Simulation | `UIGame` subclass with `updateAtTick:` | Fixed tick, deterministic replay, catch-up |
| Drawing | `CGGraphicsLayer` subclass with `drawInContext:` | Composable, testable, can be headless-verified |
| Drawing (raw OpenGL) | `CAOpenGLLayer` with `drawOpenGLInContext:` | Direct GL calls in a layer, viewport/scissor managed |
| Offscreen | `CGFramebuffer` via `setRendersOffScreen:` | GPU-side render-to-texture, then composite |
| Input | `UIView` with `mouseDown:`/`mouseUp:`/`mouseDragged:`/`keyDown:` | Responder chain, hit testing, tracking areas |
| Collision | `UITrackingArea` + `getTrackingAreasIntersectingRect:areas:maxAreas:` | Quadtree-backed, efficient rect-vs-rect queries |
| Animation | `CAAnimation` on `CGGraphicsLayer` properties | Interpolation, timing, auto-lifts framerate |
| Sound | MulleAudio PCM voices | Self-contained, no file dependencies |
| Scripted input / CI | `UIEventPlayer` tick scripts + `UIWindowStyleNoDrawing` | Deterministic replay, headless verification |
| Tick-loop self test | `mulle-sde run -- --selftest` | Drives `advanceTicks:`/`advanceToTick:` and checks game rules, exits immediately |
| Scenario state | `mulle-sde run -- --scenario win` | Deterministic `goal`, `win`, or `lose` setup |
| Simple prototype | `UIApplicationRunDrawCallbackHz` draw callback | Fast to start, but mixes all concerns into one function |

Even for a simple game, consider one `UIView` backed by one `CGGraphicsLayer`.
This gives you proper input handling and the option to use the view hierarchy's
quadtree-based hit testing for collision detection between game objects.

Decide the draw path once, before writing gameplay code:

- **Views** — subviews live in `[window contentView]`; set your game view as the
  content view and add everything there.
- **Overlay** — `UIGame -drawInContext:` is drawn *after*
  `UIWindowDefaultRenderViews`, i.e. on top of all views. Use it for HUD,
  banners, and effects that must cover the whole scene. In the game template,
  continuous rendering redraws every frame, so `setNeedsDisplay` is not needed.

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

## Simulation ticks

The template derives from `UIGame`. `UIGame` accumulates wall-clock time and
calls `updateAtTick:` in whole simulation steps. The default step is `1/60`
second. Live play catches up after a slow frame, while replay and capture step
exactly one tick at a time.

```objc
- (void) updateAtTick:(uint64_t) tick
{
   CGFloat   dtFrames;
   CGFloat   seconds;

   dtFrames = [self simulationStep] * 60.0;
   seconds  = [self simulationStep];

   // advance game state with dtFrames or seconds
}

- (void) drawInContext:(CGContext *) context
{
   // read-only drawing; no simulation updates here
}
```

Use `dtFrames` for movement expressed in frames and `seconds` for durations.
Do not read `CGFrameInfo.now` in simulation code. `-resetGame` resets gameplay
only; it must not reset the tick counter. `-reset` resets both gameplay and the
simulation clock.

`CGContext` exposes the current simulation values through
`CGContext+Simulation`: `mulleuiSimulationTick`, `mulleuiSimulationTime`,
`mulleuiSimulationStep`, and `mulleuiInterpolationAlpha`. Use
`mulleuiAnimationFactorForTickDuration:` for animation that must repeat on a
tick boundary instead of the render rate.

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
   // handle click; no setNeedsDisplay needed, the game redraws every frame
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
| `M_PI` / `M_PI_f` | use `M_PI_f` from `<mulle-geometry/CGBase.h>` |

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
   --mulleui-dump-frames 20..50
ls -t refresh-image*.png | head -1
```

- For `UIGame` apps, prefer simulation ticks over presented frames. The game
  template accepts `--mulleui-dump-tick 120` or
  `--mulleui-dump-ticks 20,60,120` after `--`. It advances to each tick,
  dispatches due replay events, renders once, writes `tick-N.png`, and exits.
  `--mulleui-dump-path NAME` and `--mulleui-advance-ticks N` are also
  executable arguments, so place them after `--` too.
- `--mulleui-advance-ticks N` advances without rendering before a live run.
- The frame dump still works for plain apps and all three window modes:
  volatile/non-retained dumps the freshly rendered back buffer before the swap;
  retained and retained-on-main dump the offscreen framebuffer in `refresh`.
- A frame dump selector wins over `UIWindowDebugDumpFrameToFile`. Use
  `--mulleui-dump-frames 20,40,60,160` for a sparse list; the runner skips to
  the first frame and stops after the last one. For a singular
  `--mulleui-dump-frame 20`, add `--mulleui-exit-after-dump` and `-t 0` so the
  run stops. Agent/vibecoding runs enable the exit-after-dump default and
  ignore `MULLE_SDE_RUN_TIMEOUT` when a dump selector is present.
- One frame can exit before the PNG is flushed. Use several frames and inspect
  the newest non-black frame.
- Inspect the PNG with the `read` tool. Use ImageMagick for dimensions,
  statistics, and contact sheets (`identify`, `montage`). Do not depend on PIL
  being installed. If `chafa` is available, render a quick terminal preview
  with `chafa -f symbols -s 80x40 refresh-image.png`; treat it as a fast
  sanity check, not a substitute for inspecting the real image. A black image
  means the capture failed; it is not an image-decoding problem.
- For input-driven paths, use `mulle-ui-event-replay/coder` and `UIEventPlayer`
  instead of temporary game-state overrides.
- Frame counters, absolute vs presented frame numbers, stale dump files, and
  fast-forward semantics are documented in
  `mulle-sde howto cat mulle-ui-pure-window/debugger`. In particular,
  fast-forward never injects input and skips event handling on the retained
  path, so input-driven spawns do not advance during the skip.
- If you added, deleted, or split files, run `mulle-sde reflect` before
  `check`. A clean check can still fail at runtime with `unknown class` when a
  declared class has no compiled implementation.
- Frame numbers continue across runs through `.mulle-refresh-image*-count`.
  Remove that file and old `refresh-image*.png` files when you want a fresh
  sequence, or dump into a fresh directory for a per-run contact sheet.
- A contact sheet makes long replays practical:
  `montage refresh-image*.png -tile 6x -geometry +2+2 contact.png`.

## Replay determinism

`UIEventPlayer` makes input timing deterministic; it does not make game
randomness deterministic. A replay is only reproducible if every source of
variation is controlled.

- Seed the session RNG once from a fixed value (constant or environment
  variable). Never seed with `time(NULL)`.
- Advance the RNG only from the simulation update. Do not call `rand()` from
  `drawInContext:`, event handlers, logging, or layout code; every extra call
  shifts the sequence and makes replays drift.
- Do not read wall-clock time in simulation logic. Use the simulated frame time
  or delta that the application provides.
- Use tick-stamped replay scripts (`tick 120 keyDown key=Space`) with
  `UIGame` and `--mulleui-dump-tick`. Tick replay does not use `NSTimer`, and
  events due during `--mulleui-advance-ticks` or a capture are dispatched at
  the exact tick boundary.
- Do not combine tick replay with the frame-based `--mulleui-fast-forward` or
  `--mulleui-dump-frames` options. Use tick capture instead.
- To reach a nontrivial state, add an explicit app test mode that installs a
  deterministic scenario or spawn table (for example via
  `-DMYGAME_TEST_SCENARIO=capture`). Do not add temporary forced-sequence hooks
  to the game source. If you use a temporary hook, remove it and rebuild before
  the final verification.
- The template's `--selftest` is a direct headless test mode. It drives the
  real fixed-tick loop with `-advanceTicks:` / `-advanceToTick:` and checks
  movement, bounds, scoring, win, restart, and scenarios. Make sure it exits
  immediately; use `--replay` for input-driven paths.
- Keep `mulle-sde` options before `--`; everything after `--` goes to the
  executable:

  ```bash
  mulle-sde run --timeout 90 -- --replay
  ```

See `mulle-ui-event-replay/coder` for the event script format and headless
recipe.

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
- `setNeedsDisplay` is a `UIView` method (not on `CGGraphicsLayer`), and in
  continuous-render game mode it is unnecessary: the frame redraws every time.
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
