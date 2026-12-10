# MulleUIOS Library Documentation for AI
<!-- Keywords: platform, graphics, GLFW, SDL, OpenGL, Metal, Cairo, aex-gl, headless -->
## 1. Introduction & Purpose

MulleUIOS is the platform integration layer that wires the MulleUICore UIWindow/CALayer hierarchy to the underlying OS window system and graphics rendering stack. It acts as the glue between abstract UI concepts (UIWindow, UIView) and concrete platform implementations (GLFW/SDL for windowing, CGContext/NanoVG for rendering). The library is thin by design—it is composed of Objective-C categories that configure backend classes at class-load time, and a single `CAOpenGLLayer` class for embedding raw OpenGL drawing within the layer tree.

**Key features:**
- Platform-specific window system integration via GLFW or SDL (selectable at build time)
- Graphics context binding via MulleCGNanovg with multiple backends (OpenGL GL3/GLES2/GLES3, Direct3D 11, Metal)
- Metal backend (CG_METAL) on macOS: GLFW `GLFW_NO_API` window rendered via `CAMetalLayer` (from `MulleCGNanovgMTL`), experimental
- Headless/offscreen rendering support through `UINullWindow` and `UINullOSWindow`
- Headless CPU rendering (Cairo config, `HAVE_IMPORT__MULLE_CG_CAIRO`): `CairoOSWindow` selects `CGCairoGraphicsContext`, a Cairo image surface drawn through the normal MulleCG API and writable as a PNG screenshot
- Headless software-GL backend (aex-gl config, `HAVE_INCLUDE_MULLE__AEX__GL`): `AexOSWindow` initializes a software GLES2 framebuffer and draws through the normal MulleCG/NanoVG pipeline
- `CAOpenGLLayer` for embedding raw OpenGL drawing within the UIView/CALayer hierarchy
- Build-time config switching: `mulle-sde config switch glfw,sdl,sdl-d3d11,glfw-metal,cairo,osmesa,aex-gl,sdl-aex-gl`
- Version API: `MULLE_UI_OS_VERSION` macro and `MulleUIOSGetVersion()` return the library version
- Central per-thread layout context via `CGLayoutContext` (provided by MulleUICore)

## 2. Key Concepts & Design Philosophy

### Category-Based Architecture

MulleUIOS uses Objective-C categories to extend classes from dependencies without modifying their source. Categories are conditionally compiled based on which backends are available (`#ifdef HAVE_IMPORT__MULLE_GLFW`, `#ifdef HAVE_IMPORT__MULLE_CG`, etc.).

### Consolidated Backend Implementation

Rather than scattered per-backend files, all backend wiring lives in a small set of consolidation files:

- **`UIWindow+MulleUIOS.m`** — `UIWindow( OSWindowClass)` selects the OS window class for GLFW, SDL, Cairo or aex-gl via `#ifdef` guards. It conforms `UIWindow` to `<UIEventReceiver>`, and provides `+osGraphicsHints` mapped from the active NanoVG backend.

- **`UINullWindow+MulleUIOS.m`** — `UINullWindow( OSWindowMulleUIOS)` defaults to `[CairoOSWindow class]`, `[AexOSWindow class]` or the unconditional `[UINullOSWindow class]` fallback for headless use.

- **`UIWindow+CG.m`** — `UIWindow( OSGraphicsContextClass)` defaults to `[CGContext class]` (or `[CGCairoGraphicsContext class]` under Cairo) for the graphics context. Guarded by `#ifdef HAVE_IMPORT__MULLE_CG`.

- **`UINullWindow+CG.m`** — `UINullWindow( OSWindowCG)` mirrors the CG context configuration for null windows. Guarded by `#ifdef HAVE_IMPORT__MULLE_CG`.

### Backend Selection Pattern

Class methods `+setOSWindowClass:` and `+setOSGraphicsContextClass:` on both `UIWindow` and `UINullWindow` allow runtime backend overrides. Defaults are per-platform but can be changed (e.g., `[UINullOSWindow class]` for headless tests, `Nil` for `osGraphicsContextClass` to skip CGContext creation). **These must be called before any window is created;** changing backends mid-run is not supported.

### Conditional Compilation & Configs

Categories are wrapped in `#ifdef HAVE_IMPORT__MULLE_GLFW` / `#ifdef HAVE_IMPORT__MULLE_SDL` / `#ifdef HAVE_IMPORT__MULLE_CG` / `#ifdef HAVE_IMPORT__MULLE_CG_CAIRO` / `#if defined( HAVE_INCLUDE_MULLE__AEX__GL) && ...` (aex-gl is active only when SDL, GLFW and Cairo are all absent). Build-time configs (`glfw`, `sdl`, `sdl-d3d11`, `glfw-metal`, `cairo`, `osmesa`, `aex-gl`, `sdl-aex-gl`) select which dependencies are pulled in, determining which conditional blocks are active. Switch via `mulle-sde config switch <name>`.

The `glfw-metal` config (darwin-only) pulls in `MulleCGNanovgMTL` instead of `MulleCGNanovgGL`. When the active NanoVG backend is `CG_METAL`, `+osGraphicsHints` returns `GLFWGraphicsHintsNone`, which makes `GLFWOSWindow` attach a `CAMetalLayer` instead of creating a GL context; the Metal CG backend renders into it via `-backendMetalLayer`.

## 3. Core API & Data Structures

### 3.1. `MulleUIOS.h` — Main Public Header

#### Version API

```c
#define MULLE_UI_OS_VERSION   ((0UL << 20) | (2 << 8) | 0)
```

- **Purpose:** Encodes the MulleUIOS version as `major<<20 | minor<<8 | patch`. Currently `0.2.0`.
- **Accessor:** The implementation defines `NSUInteger MulleUIOSGetVersion( void)` in `MulleUIOS.m` returning `MULLE_UI_OS_VERSION`. Note: it is defined but not declared in the public header.

#### `@interface UIWindow( OSWindowClass) <UIEventReceiver>`

**Purpose:** Declares `UIWindow` as conforming to `<UIEventReceiver>` and provides class methods for configuring the OS window backend.

**Class Configuration Methods:**
- `+ (void) setOSWindowClass:(Class) cls` — Override the default OS window class. Call before first window creation.
- `+ (Class) osWindowClass` — Returns the currently configured OS window class. Defaults to `[GLFWOSWindow class]` (under `#ifdef HAVE_IMPORT__MULLE_GLFW`), `[SDLOSWindow class]` (under `#ifdef HAVE_IMPORT__MULLE_SDL`), `[CairoOSWindow class]` (under `#ifdef HAVE_IMPORT__MULLE_CG_CAIRO`), `[AexOSWindow class]` (under the aex-gl guards), or `ClassStatic.windowClass` (may be `Nil`) if no backend is compiled in.

**Platform Graphics Hints (implementation-only, in `UIWindow+MulleUIOS.m`, not declared in public header):**
- `+ (UIOSWindowGraphicsHints) osGraphicsHints` — Returns a `UIOSWindowGraphicsHints` struct with platform-specific GL context settings (version, profile). Derived from `[CGContext nanoVGBackend]` and mapped to GLFW or SDL hint constants. For GLFW: `CG_GL3`/`CG_GL3_2`/`CG_GLES2`/`CG_GLES3`/`CG_GLES3_2` map to the respective `GLFWGraphicsHints*`; `CG_METAL` maps to `GLFWGraphicsHintsNone` (a `GLFW_NO_API` window hosting a `CAMetalLayer`). For SDL: `CG_D3D11` maps to `SDLGraphicsHintsD3D11`. Returns a zeroed struct if neither backend is compiled.

#### `@interface UIWindow( OSGraphicsContextClass)`

**Purpose:** Provides class configuration for the graphics context class used by the window.

- `+ (void) setOSGraphicsContextClass:(Class) cls` — Override the default graphics context class. Set to `Nil` for headless/vibecoding mode without CGContext creation.
- `+ (Class) osGraphicsContextClass` — Returns the configured class or `[CGContext class]` (or `[CGCairoGraphicsContext class]` under `#ifdef HAVE_IMPORT__MULLE_CG_CAIRO`).

### 3.2. `CAOpenGLLayer.h` — OpenGL Layer

#### `@interface CAOpenGLLayer : CGGraphicsLayer <CGRenderStateBoundary>`

**Purpose:** A `CGGraphicsLayer` subclass that allows raw OpenGL drawing within the UIView/CALayer hierarchy. It computes viewport and scissor rects (y-flipped for OpenGL), suspends NanoVG rendering, executes OpenGL, then resumes NanoVG. Supports both deprecated (immediate mode) and modern (shader-based) OpenGL. It also conforms to `<CGRenderStateBoundary>` so a known GL baseline can be published around guest drawing.

**`CGRenderStateBoundary` protocol:** The backend-neutral part of the render-state contract lives in MulleCG (canonical in `<MulleCG/CGContext+Render.h>`, guarded by `MULLE_CG_RENDER_STATE_BOUNDARY`). This header provides a fallback declaration when that header is older:

```objc
@protocol CGRenderStateBoundary

@property( assign) BOOL   restoresRenderState;

@end
```

**Public Instance Variables:**
- `CGRect _viewPort` — Computed viewport in screen coordinates (y-flipped, integral). Read via `viewPort` property.
- `CGRect _scissor` — Computed scissor rect in screen coordinates (y-flipped, integral). Read via `scissor` property.

**Properties:**
- `@property( assign) CAOpenGLLayerViewPortCallback_t *viewPortDidChangeCallback` — Optional C callback invoked when the viewport changes (resize/move). Signature:

  `typedef void CAOpenGLLayerViewPortCallback_t( CAOpenGLLayer *layer, CGContext *context)`

- `@property( assign) BOOL restoresRenderState` — When set, the layer establishes a known GL baseline before `drawOpenGLInContext:` and again after `endOpenGLWithContext:` (only the layer-owned target, viewport and scissor are preserved across the guest; context resources such as VBOs, VAOs, programs, textures and FBOs are never lost, only bindings and modes are normalised). Default is `NO`, which keeps the historical behaviour.
- `@property( readonly) CGRect viewPort` — Readonly accessor for `_viewPort`.
- `@property( readonly) CGRect scissor` — Readonly accessor for `_scissor`.

**Legacy render-state accessors:**
- `- (void) setRestoresOpenGLState:(BOOL) flag` — GL-specific spelling of `restoresRenderState`; kept for source compatibility.
- `- (BOOL) restoresOpenGLState` — Returns `restoresRenderState`.

**Lifecycle:**
- `- (instancetype) initWithFrame:(CGRect) frame` — Sets canvas to `CGRectMake( -1.0, 1.0, 2.0, -2.0)`.
- `- (void) finalize` — Cleans up OpenGL resources (program, VBO, optionally VAO on non-GLES2).
- `- (id) copy` — Overrides to delegate to `[super copy]`.

**Core Methods:**
- `- (void) beginOpenGLWithContext:(CGContext *) context` — Sets `glViewport` and `glScissor`. For deprecated GL also configures MODELVIEW/PROJECTION identity matrices. Invokes `viewPortDidChange:` if viewport changed since last frame.
- `- (void) drawOpenGLInContext:(CGContext *) context` — Default draws a colored triangle using deprecated GL (`glBegin`/`glEnd`) or modern GL (compiled shaders + VAO/VBO). Override this for custom GL drawing.
- `- (void) endOpenGLWithContext:(CGContext *) context` — Calls `glFlush()` and disables `GL_SCISSOR_TEST`.
- `- (BOOL) drawsBackgroundWithAlpha:(CGFloat) alpha` — Returns `YES` (always, for proper stencil buffer behavior with texture mapping).
- `- (BOOL) drawInContext:(CGContext *) context` — Overrides super. Suspends NanoVG (`suspendRender`), runs begin/draw/end OpenGL, resumes NanoVG (`resumeRender`). Falls back to `drawNonOpenGLInContext:` if backend lacks OpenGL support.
- `- (void) viewPortDidChange:(CGContext *) context` — Invokes `viewPortDidChangeCallback` if set. Called from `beginOpenGLWithContext:`.

**Non-OpenGL Fallback:**
- `- (void) drawNonOpenGLInContext:(CGContext *) context` — Draws a placeholder text ("No compatible GL version available") via CGContext when the backend lacks OpenGL.

**Internals (subclassing awareness):**
- `- (void) compileDefaultShaders` — Compiles vertex/fragment shaders versioned per `MULLE_CG_GLVERSION` (GL3 `#version 150 core`, GLES2 `#version 100`, GLES3 `#version 300 es`). Called lazily by `drawOpenGLInContext:`.
- `- (void) setupDefaultVertexData` — Creates VBO (and VAO on non-GLES2) with triangle positions/colors.

### 3.3. `MulleObjCDeps+MulleUIOS.h` — Runtime Loader

#### `@interface MulleObjCDeps( MulleUIOS)`

**Purpose:** Declares mulle-objc runtime dependency chain for proper class initialization order.

- `+ (struct _mulle_objc_dependency *) dependencies` — Returns dependency array from generated `objc-deps.inc`. Users do not typically call this directly. Required by the mulle-objc runtime to ensure classes are loaded in dependency order.

### 3.4. `AexOSWindow.h` — Headless aex-gl OS Window

#### `@interface AexOSWindow : UINullOSWindow`

**Purpose:** A null OS window for the headless aex-gl backend. It creates no native window, handles no events and presents nothing. Its job is to select a regular `CGContext` and initialize the aex framebuffer on activation, after which the window layer draws through the normal MulleCG/NanoVG pipeline. Declared only under `#if defined( HAVE_INCLUDE_MULLE__AEX__GL) && ! defined( HAVE_IMPORT__MULLE_SDL) && ! defined( HAVE_IMPORT__MULLE_GLFW) && ! defined( HAVE_IMPORT__MULLE_CG_CAIRO)`.

**Public Instance Variables:**
- `NSLock *_contextLock`
- `int _framebufferWidth`
- `int _framebufferHeight`

**Methods:**
- `+ (instancetype) windowWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask`
- `- (instancetype) initWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask`
- `- (instancetype) initWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask graphicsHints:(UIOSWindowGraphicsHints) hints sharingWindow:(id <UIOSWindow>) sharingWindow`
- `- (Class) osGraphicsContextClass` — Returns `[CGContext class]`.

### 3.5. `CairoOSWindow.h` — Headless Cairo OS Window

#### `@interface CairoOSWindow : UINullOSWindow`

**Purpose:** A null OS window for the headless Cairo backend. It creates no native window, handles no events and presents nothing. Its only job is to select `CGCairoGraphicsContext` for the window layer, so normal MulleCG drawing ends up in a Cairo image surface that can be written out as a screenshot. Declared under `#ifdef HAVE_IMPORT__MULLE_CG_CAIRO`.

- `- (Class) osGraphicsContextClass` — Returns `[CGCairoGraphicsContext class]`.

### 3.6. `CGCairoGraphicsContext.h` — Cairo Graphics Context

#### `@interface CGCairoGraphicsContext : CGCairoContext`

**Purpose:** A CPU-only `CGContext` backed by a Cairo image surface. It draws through the regular MulleCG API and owns no OS window, GPU resource or presentation machinery; the window backend (`CairoOSWindow`) only selects it. Declared under `#ifdef HAVE_IMPORT__MULLE_CG_CAIRO`; imports `<MulleCGCairo/CGCairoContext.h>` and forward-declares `typedef struct _cairo cairo_t`.

**Public Instance Variables:**
- `struct CGCairoTarget _target`
- `CGPixelSize _targetSize`

**Methods:**
- `- (instancetype) initWithOSGraphicsContext:(id <UIOSGraphicsContext>) osContext nameUTF8String:(char *) nameUTF8String shareID:(NSUInteger) shareID options:(UIGraphicsOptions) options`
- `- (CGPixelSize) pixelSize`
- `- (cairo_t *) cairoContext`
- `- (struct CGBitmap) bitmap`
- `- (BOOL) writePNGUTF8String:(char *) path` — The current image surface as PNG (headless screendump facility).
- `- (BOOL) writeScreenshotToPNGUTF8String:(char *) path` — Screenshot spelling of `writePNGUTF8String:`.

### 3.7. Implementation-Only Categories (No Separate Headers)

These categories are implemented in `.m` files. Their method declarations are inherited from the main `MulleUIOS.h` header or from protocol conformance. They provide the actual backend wiring.

#### `UINullWindow( OSWindowMulleUIOS)` — in `UINullWindow+MulleUIOS.m`

- `+ (void) setOSWindowClass:(Class) cls` — Override the window class for null windows.
- `+ (Class) osWindowClass` — Returns the configured class, or `[CairoOSWindow class]` (under `#ifdef HAVE_IMPORT__MULLE_CG_CAIRO`), or `[AexOSWindow class]` (under the aex-gl guards), or `[UINullOSWindow class]` (unconditional fallback; no `#ifdef` gating unlike `UIWindow`'s variant).

#### `UINullWindow( OSWindowCG)` — in `UINullWindow+CG.m`

- `+ (void) setOSGraphicsContextClass:(Class) cls` — Override graphics context class for null windows. Set to `Nil` for fully headless operation.
- `+ (Class) osGraphicsContextClass` — Defaults to `[CGContext class]` (or `[CGCairoGraphicsContext class]` under `#ifdef HAVE_IMPORT__MULLE_CG_CAIRO`).

#### `UINullOSWindow( CG)` — in `UINullWindow+CG.m`

**Purpose:** Dictates which graphics context a `UINullOSWindow` (the headless OS window) uses. Because it owns no GPU backend, it always wants the no-draw context — regardless of whether the owning window is a `UINullWindow` or a regular `UIWindow` created with `UIWindowStyleNoDrawing` (both route to a `UINullOSWindow`).

- `- (Class) osGraphicsContextClass` — Returns `[CGNullContext class]`. GPU-backed OS windows do not implement this and the window layer falls back to its class default (`CGContext`).

## 4. Performance Characteristics

### Overhead

- **Near-zero runtime overhead:** Categories add no storage overhead; they only extend method dispatch tables at load time.
- **Graphics context hints:** `osGraphicsHints` is a class method run once during window creation. Its cost is negligible.

### Memory

- **No additional allocations:** Categories configure classes, they do not allocate objects.
- **CAOpenGLLayer:** Allocates OpenGL resources (shader program, VAO, VBO) lazily on first `drawOpenGLInContext:` call. Cleanup is done in `finalize`.

### Threading

- **Single-threaded UI model:** All UIWindow, UIView, and CAOpenGLLayer operations should occur on the main thread.
- **Graphics context:** CGContext and backend GL contexts are not thread-safe without external synchronization.

### Graphics Context Creation

- **Lazy initialization:** Graphics contexts are created on first use, not at window creation.
- **Backend selection:** Must be done before first window creation.

## 5. AI Usage Recommendations & Patterns

### Best Practices

1. **Backend Selection Early:** Call `[UIWindow setOSWindowClass:]` and `[UIWindow setOSGraphicsContextClass:]` before creating any windows.

2. **Headless Testing Setup:**
   ```objc
   [UIWindow setOSWindowClass:[UINullOSWindow class]];
   [UIWindow setOSGraphicsContextClass:Nil];
   ```

3. **Use Factory Methods:** Prefer `[UIWindow windowWithFrame:titleUTF8String:styleMask:]` over manual `initWithOSWindow:` construction. The factory method internally resolves the backend via `+osWindowClass`.

4. **Style Masks:** Use `UIWindowStyleMaskBySetting()` for clean flag toggling:
   ```objc
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleRetained, NO);
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleOffscreen, YES);
   ```

5. **Activate/Deactivate Pairing:** When using `activateWindowGraphicsContext`, always pair with `deactivateGraphicsContext:`.

6. **CAOpenGLLayer:** Override `drawOpenGLInContext:` for custom GL drawing. Call `[super drawInContext:context]` if overriding `drawInContext:`.

7. **Changing Configs:** Switch backend configs at build time with `mulle-sde config switch glfw,sdl,sdl-d3d11,glfw-metal,cairo,osmesa,aex-gl,sdl-aex-gl`. Each config has its own reflect directory and dependency set.

### Common Pitfalls

1. **Late Backend Selection:** Calling `setOSWindowClass:` after windows exist is undefined behavior.

2. **Backend Mismatch:** Do not mix SDL and GLFW in the same build run. Use conditional compilation or separate configs.

3. **OpenGL Version Compatibility:** CAOpenGLLayer uses different code paths for deprecated GL vs. modern GL (ES2/ES3/GL3). Ensure your GL version macros match the runtime backend.

4. **Set `osGraphicsContextClass` to `Nil` for vibecoding:** If no graphics are needed, set to `Nil`; otherwise `CGContext` defaults may try to create backends that fail in headless environments.

5. **UINullWindow has independent backend configuration:** `UINullWindow` has its own `+osWindowClass` (from `UINullWindow+MulleUIOS.m`) and `+osGraphicsContextClass` (from `UINullWindow+CG.m`), separate from `UIWindow`. Configure them independently if using `UINullWindow` directly.

6. **Category names have changed:** Old category names like `OSWindowGLFW`, `OSWindowSDL`, and `OSWindowCG` were consolidated into `OSWindowClass`, `OSWindowMulleUIOS`, `OSWindowCG`, and `OSGraphicsContextClass`. Code referencing the old names directly (rare) will not compile.

## 6. Integration Examples

### Example 1: Basic Window with GLFW (Default Config)

```objc
#import <MulleUIOS/MulleUIOS.h>

int   main( void)
{
   UIApplication   *app;
   UIWindow        *window;

   app    = [UIApplication sharedInstance];
   window = [UIWindow windowWithFrame:CGRectMake( 0, 0, 640, 480)
                      titleUTF8String:"My Application"
                            styleMask:UIWindowStyleMaskDefault];
   [app addWindow:window];
   [app run];

   return( 0);
}
```

### Example 2: Headless Testing with UINullWindow

```objc
#import <MulleUIOS/MulleUIOS.h>

int   main( void)
{
   UIApplication   *app;
   UIWindow        *window;
   NSUInteger      styleMask;

   [UIWindow setOSWindowClass:[UINullOSWindow class]];
   [UIWindow setOSGraphicsContextClass:Nil];

   app       = [UIApplication instance];
   styleMask = UIWindowStyleMaskDefault;
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleRetained, NO);
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleHidden, YES);

   window = [UIWindow windowWithFrame:CGRectMake( 0, 0, 100, 100)
                      titleUTF8String:NULL
                            styleMask:styleMask];
   [app addWindow:window];
   [window processOneFrame:0.016];
   [app terminate];

   return( 0);
}
```

### Example 3: Explicit UINullWindow Construction

```objc
#import <MulleUIOS/MulleUIOS.h>

int   main( void)
{
   UIApplication     *app;
   id <UIWindow>     window;
   UINullOSWindow    *osWindow;
   id <UIGraphicsContext>   context;

   app      = [UIApplication instance];
   osWindow = [[[UINullOSWindow alloc] initWithFrame:CGRectMake( 0, 0, 64, 64)
                                      titleUTF8String:NULL
                                            styleMask:UIWindowStyleMaskDefault] autorelease];
   window   = (id <UIWindow>) [[[UINullWindow alloc] initWithOSWindow:osWindow
                                                            styleMask:UIWindowStyleMaskDefault] autorelease];
   [app addWindow:window];
   context  = [window renderGraphicsContext];
   [app terminate];

   return( 0);
}
```

### Example 4: Offscreen Rendering

```objc
#import <MulleUIOS/MulleUIOS.h>

int   main( void)
{
   UIApplication   *app;
   UIWindow        *window;
   NSUInteger      styleMask;

   app       = [UIApplication instance];
   styleMask = UIWindowStyleMaskDefault;
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleRetained, NO);
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleOffscreen, YES);

   window = [UIWindow windowWithFrame:CGRectMake( 0, 0, 256, 256)
                      titleUTF8String:NULL
                            styleMask:styleMask];
   [app addWindow:window];
   [window processOneFrame:0.016];
   [app terminate];

   return( 0);
}
```

### Example 5: OpenGL Layer in a View

```objc
#import <MulleUIOS/MulleUIOS.h>

static void   viewPortDidChange( CAOpenGLLayer *layer, CGContext *context)
{
   MulleUILog( "Viewport changed to %g,%g %gx%g",
               [layer viewPort].origin.x,
               [layer viewPort].origin.y,
               [layer viewPort].size.width,
               [layer viewPort].size.height);
}

int   main( void)
{
   UIApplication   *app;
   UIWindow        *window;
   UIView          *view;
   CAOpenGLLayer   *layer;

   app    = [UIApplication sharedInstance];
   window = [UIWindow windowWithFrame:CGRectMake( 0, 0, 640, 480)
                      titleUTF8String:"OpenGL Demo"
                            styleMask:UIWindowStyleMaskDefault];

   view  = [UIView viewWithFrame:CGRectMake( 50, 50, 300, 300)];
   layer = [[[CAOpenGLLayer alloc] initWithFrame:[view frame]] autorelease];
   [layer setViewPortDidChangeCallback:viewPortDidChange];
   [view setMainLayer:layer];
   [[window contentView] addSubview:view];
   [app addWindow:window];
   [app run];

   return( 0);
}
```

## 7. Dependencies

Direct mulle-sde library dependencies per config (from `.mulle/etc/sourcetree/<config>`):

| Config       | Window System | Renderer Core | Backend           | Extra              |
|--------------|---------------|---------------|--------------------|--------------------|
| `glfw`       | MulleGLFW     | MulleCGNanovg | MulleCGNanovgGL    | —                  |
| `sdl`        | MulleSDL      | MulleCGNanovg | MulleCGNanovgGL    | —                  |
| `sdl-d3d11`  | MulleSDL      | MulleCGNanovg | (D3D11 craftinfo)  | craftinfo overlay  |
| `glfw-metal` | MulleGLFW     | MulleCGNanovg | MulleCGNanovgMTL   | darwin-only        |
| `cairo`      | — (headless)  | — (CPU)       | MulleCGCairo       | PNG screenshot     |
| `osmesa`     | MulleGLFW     | MulleCGNanovg | MulleCGNanovgGL    | osmesa craftinfo   |
| `aex-gl`     | — (headless)  | MulleCGNanovg | MulleCGNanovgGL    | aex-gl craftinfo   |
| `sdl-aex-gl` | MulleSDL      | MulleCGNanovg | MulleCGNanovgGL    | aex-gl craftinfo   |

Common to the NanoVG-based configs:
- **MulleUICore** — Core window/view hierarchy, event handling, application lifecycle, layout context
- **MulleCGNanovg** — NanoVG-based CGContext and CGGraphicsLayer rendering abstraction
- **mulle-objc-list** — Build-time runtime introspection tool (no-header, no-link)

The `sdl-d3d11` config uses a craftinfo overlay (`craftinfo/MulleCGNanovg-craftinfo.d3d11`) instead of `MulleCGNanovgGL`; this sets the `MULLE_CG_BACKEND` definition to compile for Direct3D 11. The `glfw-metal` config replaces `MulleCGNanovgGL` with `MulleCGNanovgMTL` (marked `only-platform-darwin`); it selects the `CG_METAL` backend, which drives the `GLFWGraphicsHintsNone`/`CAMetalLayer` path in `UIWindow+MulleUIOS.m`. The `cairo` config drops NanoVG entirely and pulls in **MulleCGCairo** instead (CPU image surface, PNG screenshots); it defines `HAVE_IMPORT__MULLE_CG_CAIRO`. The `aex-gl` and `sdl-aex-gl` configs add the **mulle-aex-gl** headless software-GL dependency plus a `craftinfo/MulleCGNanovgGL-craftinfo.aex-gl` overlay (they define `HAVE_INCLUDE_MULLE__AEX__GL`); `osmesa` keeps GLFW/NanoVG but uses the `craftinfo/MulleCGNanovgGL-craftinfo` overlay for a software (OSMesa) GL driver.

All dependencies cascade their own transitive dependencies (MulleObjC, mulle-core, mulle-allocator, etc.). For the full rendering pipeline architecture, see `asset/dox/RENDERING-SYSTEM.md`.
