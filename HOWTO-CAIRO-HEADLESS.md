# HOWTO: Headless Cairo

Status: headless Cairo is implemented in `MulleCGCairo` and wired into the
`MulleUIOS` `cairo` sourcetree configuration.

This document covers the working path today and the MulleUIOS configuration.

## Prerequisites

Install Cairo and its development headers:

```sh
# Debian/Ubuntu
sudo apt install libcairo2-dev pkg-config
```

Cairo is used through `pkg-config`; no GPU, display, GLFW, EGL, or dmabuf is
required.

## Quick start

In the `MulleUIOS` project:

```sh
mulle-sde config switch cairo
mulle-sde clean tidy
mulle-sde reflect
mulle-sde craft
```

If `MulleUIOS` is a dependency of your project:

```sh
mulle-sde config switch -d MulleUIOS cairo
mulle-sde clean tidy
mulle-sde craft
```

That gives you a headless CPU build. The window layer uses `CairoOSWindow`
(no native window, no events) and `CGCairoGraphicsContext` for drawing.
Restore another backend with, for example:

```sh
mulle-sde config switch glfw
```

## Current working path: MulleCGCairo

`MulleCGCairo` provides two headless pieces:

- `CGCairoTarget` — a `CGBitmap` in `CGBitmapEncodingNativeARGB32` with a Cairo
  image surface written directly over its bytes.
- `CGCairoBitmapContext` — a `CGContext` subclass that draws through the normal
  MulleCG API into that target.

### Build and run the demo

```sh
cd MulleCGCairo/demo
mulle-sde craft
mulle-sde run cairo-headless
```

This writes `frames/cairo-headless-00.png` through `frames/cairo-headless-29.png`
without opening a window.

### Use it in an application

Add `MulleCGCairo` to the project:

```sh
mulle-sde add github:MulleUI/MulleCGCairo
```

Then create a headless context and draw:

```objc
#import <MulleCGCairo/MulleCGCairo.h>
#import <MulleCG/CGContext+Drawing.h>

int   main( void)
{
   CGCairoBitmapContext   *context;

   context = [CGCairoBitmapContext contextWithPixelSize:CGPixelSizeMake( 640, 480)
                                         nameUTF8String:"headless"];
   if( ! context)
      return( 1);

   CGContextFillColor( context, CGColorMake( 1.0, 1.0, 1.0, 1.0));
   CGContextBeginPath( context);
   CGContextRect( context, CGRectMake( 0.0, 0.0, 640.0, 480.0));
   CGContextFill( context);

   if( ![context writePNGUTF8String:"frame.png"])
      return( 1);

   return( 0);
}
```

Use the normal MulleCG drawing calls (`CGContextBeginPath`, `CGContextMoveTo`,
`CGContextFill`, gradients, images, text, and so on). `CGCairoBitmapContext`
installs `CGCairoFunctionTable` and `CGCairoBackendFunctionTable`; no NanoVG
category should be involved.

### Resize

```objc
if( ![context resizeToPixelSize:CGPixelSizeMake( 1920, 1080)])
{
   // keep using the previous size
}
```

Resize is only allowed outside a render lifecycle.

### Get the pixels

```objc
struct CGBitmap   bitmap;

bitmap = [context bitmap];
// bitmap is owned by the context; do not free it separately
```

The bitmap encoding is `CGBitmapEncodingNativeARGB32`:

- little endian: BGRA bytes, premultiplied alpha
- big endian: ARGB bytes, premultiplied alpha

Use `CGBitmapWriteToPNGFile` or `[context writePNGUTF8String:]` rather than
passing the bytes directly to a straight-RGBA consumer. The PNG writer
unpremultiplies and normalizes the channel order.

### Fonts

Cairo has its own text and font implementation. `MulleCGCairo` provides the
complete `CGFontFunctionTable`, using Cairo's font API and, when available,
`cairo-ft` for file or memory font faces.

`CGLayoutContext` font-name lookup is supplied by a Cairo-specific category.
It resolves system fonts through `CGSystemFont` (fontconfig on Linux) and falls
back to Cairo's name-based font lookup. That means `-useDefaultFont`, regular
text drawing, and text measurement work without NanoVG or a separate
mulle-freetype font manager.

## MulleUIOS configuration

The `cairo` configuration is available:

```sh
mulle-sde config switch cairo
mulle-sde clean tidy
mulle-sde reflect
mulle-sde craft
```

The `cairo` profile selects:

- `MulleCGCairo`
- no `MulleCGNanovg`
- no `MulleCGNanovgGL`
- no `MulleGLFW` / `MulleSDL` window backend

MulleUIOS provides two small pieces for this profile:

- `CairoOSWindow` — a null OS window. It creates no native window, handles no
  events and presents nothing. Its only job is to select the Cairo context.
- `CGCairoGraphicsContext` — a `CGContext` that draws through the regular
  MulleCG API into a Cairo image surface.

A minimal window-pipeline use looks like this. The graphics context is only
valid between `beginRender:` and `endRender:`, so the drawing and the
screendump happen in a frame delegate callback:

```objc
#import <MulleUIOS/MulleUIOS.h>

@interface Scribbler : NSObject < UIWindowFrameDelegate>
@end

@implementation Scribbler

- (void)  window:(id) window
    didDrawFrame:(struct CGFrameInfo *) info
 graphicsContext:(id <UIGraphicsContext>) context
{
   CGContext   *cgContext;

   cgContext = (CGContext *) context;

   CGContextFillColor( cgContext, CGColorMake( 0.9, 0.3, 0.1, 1.0));
   CGContextBeginPath( cgContext);
   CGContextRect( cgContext, CGRectMake( 0, 0, 640, 480));
   CGContextFill( cgContext);

   // headless screendump of the current window framebuffer
   [(id) context writeScreenshotToPNGUTF8String:"frame.png"];
}

// window:willBeginFrame:graphicsContext:,
// window:didEndFrame:graphicsContext: and
// window:willDrawFrame:graphicsContext: must exist but can be empty

@end

int   main( void)
{
   UIApplication   *app;
   UIWindow        *window;
   Scribbler       *scribbler;
   NSUInteger      styleMask;

   styleMask = UIWindowStyleMaskDefault;
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleRetained, NO);

   app    = [UIApplication sharedInstance];
   window = [UIWindow windowWithFrame:CGRectMake( 0, 0, 640, 480)
                       titleUTF8String:"Headless"
                             styleMask:styleMask];

   scribbler = [[Scribbler new] autorelease];
   [window setFrameDelegate:scribbler];

   [app addWindow:window];
   [window processOneFrame:0.016];
   return( 0);
}
```

`-renderGraphicsContext` returns the active context as well, but only while
the window is rendering. Called after `-processOneFrame:` it aborts by design.

You can also use `CairoOSWindow` and `CGCairoGraphicsContext` directly without
`UIWindow`, as the smoke test does.

Use `-[CGCairoGraphicsContext writePNGUTF8String:]` (or the compatibility
spelling `-writeScreenshotToPNGUTF8String:`) to write the current surface as a
PNG. The image is resized to the window framebuffer size at render time, so no
manual surface management is needed.

This is a headless CPU build. A future `sdl-cairo` profile would add a window
backend separately.

## Test status

As of 2026-10-28:

- `MulleCGCairo`: 26/26 tests pass, including text layout, text parity, and the
  offscreen `CGFramebuffer` texture demo.
- `MulleUIOS` with `cairo`: 30/32 tests pass. GLFW remains 32/32 on the same
  host.

Remaining `MulleUIOS` differences:

- `test/50-layoutcontext/edgecases.m`
- `test/50-layoutcontext/sizetofit.m`

These are font-rasterizer metric differences (Cairo/FreeType vs NanoVG's
stb_truetype/fontstash), not layout failures. Rows, glyph positions, alignment,
line height, and visual bounds are now produced correctly; the remaining deltas
are sub-pixel widths and a few fallback-font cases such as the soccer emoji.

## Notes

- The Cairo profile can be used directly through `CGCairoGraphicsContext`, or
  through the normal `UIWindow` pipeline via `CairoOSWindow`. The latter is a
  null OS window: it has no native presentation and no event source.
- `UIApplication+Cairo` supplies the no-op event backend. Finite event waits
  sleep; infinite waits return immediately, as the GLFW backend does.
- `UIPureWindow` still has no CPU presentation backend. Screendumps come from
  the Cairo graphics context, not from the window.
- `CGCairoBitmapContext` makes itself active on the calling thread. It is not
  intended for concurrent drawing from multiple threads.
- `CGCairoTarget` owns the bitmap allocation and the Cairo image surface;
  `CGCairoTargetDone` releases both.
- The existing `MulleUIPureWindow` Cairo demos still use NanoVG or a GL
  presenter for presentation. They are not the headless path.
- The MulleUIOS window/backend selection is documented in `README.md`; the
  `cairo` row is **Works (headless)**, `sdl-cairo` remains **Planned**.

## See also

- `MulleCGCairo/ANALYSIS-CAIRO-WINDOW-BACKEND.md`
- `MulleCGCairo/CAIRO-DEPENDENCY.md`
- `MulleCGCairo/demo/src/main-cairo-headless.m`
- `MulleCGCairo/src/CGCairoBitmapContext.h`
- `MulleCGCairo/src/CGCairoTarget.h`
- `MulleCGCairo/src/CGLayoutContext+CGFont+cairo.m`
- `src/CairoOSWindow.h`
- `src/CGCairoGraphicsContext.h`
- `src/UIApplication+Cairo.m`
