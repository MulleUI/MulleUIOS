# CAOpenGLLayer cannot render into an offscreen CGFramebuffer

## Summary

`CAOpenGLLayer -renderInContext:` does not work against an offscreen
`CGFramebuffer` created by the aex-gl backend (`mulle-aex-gl`) or
the high-level `CGFramebuffer` renderer. Two independent assumptions in the
layer/context contract are violated:

1. The scissor rectangle derived from the layer's `clipRect` is not clamped
   to the framebuffer and can be invalid, causing
   `GL_INVALID_VALUE` from `glScissor`.
2. `-renderInContext:` assumes it is called inside an active
   `CGContext -beginRender:` frame (`_isRendering == YES`), but the
   high-level `CGFramebuffer` render path is not such a frame; it asserts
   in `CGContext -changeRender:`/`-resumeRender:`.

The current workaround is to call `CAOpenGLLayer -drawOpenGLInContext:`
directly from the high-level `CGFramebuffer` draw callback, bypassing
`-renderInContext:`.

## Environment

- `MulleUIOS` with the `aex-gl` configuration
- `MulleCGNanovgGL` built with `MULLE_CG_GLVERSION=2` and
  `MULLE_CG_USE_AEX_GL=1`
- `mulle-aex-gl` backend
- Linux, 64-bit, no display

## Reproduction A — high-level CGFramebuffer

In `demo/src/main-aex-3d.m`, create the framebuffer with the
high-level API and call `-renderInContext:` from the draw callback:

```objc
framebuffer = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( W, H)
                                        backgroundColor:CGColorMakeWithRGB( 0.0, 0.0, 0.0)
                                           textureFlags:CGImageFlagDepth
                                           drawFunction:draw3D
                                               userInfo:NULL
                                         nameUTF8String:"aex-3d"
                                                context:context];
```

where `draw3D` does:

```objc
layer = [[CAOpenGLLayer alloc] initWithFrame:CGRectMake( 0, 0, size.width, size.height)];
[layer renderInContext:context];
[layer release];
```

Result:

```
aex-3d: .../MulleCGNanovg/src/CGContext+nanovg.m:116:
-[CGContext(nanovg) changeRender:]: Assertion `_isRendering' failed.
```

`CGContext -changeRender:` asserts `_isRendering`. The high-level
`CGFramebuffer` path calls `beginFBRenderWithBackgroundColor:` which binds
the FBO and starts a nanovg frame, but does not set `CGContext._isRendering`.
`CAOpenGLLayer -renderInContext:` then calls `-suspendRender` /
`-resumeRender`, which also assume `_isRendering`.

## Reproduction B — low-level bound CGFramebuffer

With the earlier low-level flow:

```objc
[framebuffer _bindToContext];
frameInfo = CGFrameInfoSFMake( CGRectMake( 0, 0, W, H),
                               CGPixelSizeMake( W, H),
                               1.0);
[context beginRender:&frameInfo];
layer = [[CAOpenGLLayer alloc] initWithFrame:CGRectMake( 0, 0, W, H)];
[layer renderInContext:context];
[layer release];
[context endRender];
[framebuffer _unbindFromContext];
```

Result:

```
UIGraphicsBackendGLES2 error <CGContext ...> GL_INVALID_VALUE( 0x501)
"A numeric argument was out of range": after glScissor
```

## Root cause A — invalid offscreen scissor

`CAOpenGLLayer -drawInContext:` computes:

- `_viewPort` from `[self bounds]` and the layer transform, then flips it
  using `info->window.framebufferSize.height`;
- `_scissor` from `[self clipRect]`, flips it the same way, and applies
  `CGRectIntegral`.

References:

- `src/CAOpenGLLayer.m:512` — `_viewPort = CGRectApplyAffineTransform(...)`
- `src/CAOpenGLLayer.m:522` — `_viewPort.origin.y = ...`
- `src/CAOpenGLLayer.m:525` — `_scissor = [self clipRect]`
- `src/CAOpenGLLayer.m:526` — `_scissor.origin.y = ...`
- `src/CAOpenGLLayer.m:423` — `glScissor(...)`

For an offscreen adapter, `clipRect` is not guaranteed to be a finite
rectangle inside the framebuffer. There is no clamping against the
framebuffer size before `glScissor`, so negative/oversized integer
coordinates reach the GL call and are rejected.

## Root cause B — render-state contract mismatch

`CAOpenGLLayer -drawInContext:` calls:

- `[context suspendRender]` (`src/CAOpenGLLayer.m:537`)
- `[context resumeRender]` (`src/CAOpenGLLayer.m:574`)

`CGContext+nanovg.m` asserts `_isRendering` in both `-changeRender:` and
`-resumeRender:`:

- `MulleCGNanovg/src/CGContext+nanovg.m:116`
- `MulleCGNanovg/src/CGContext+nanovg.m:134`

The high-level `CGFramebuffer` renderer is implemented by
`CGFramebuffer -beginFBRenderWithBackgroundColor:` in
`MulleCGNanovgGL/src/gpu/CGFramebuffer+GPU-opengl.m:40`. It clears and
binds the FBO and calls `nvgBeginFrame`, but it does not establish
`CGContext._isRendering` or a framebuffer-sized current frame info for the
callback. Consequently `CAOpenGLLayer -renderInContext:` cannot be used
from that callback.

## Expected behavior

`CAOpenGLLayer -renderInContext:` should work when the context is rendering
into an offscreen `CGFramebuffer`, including the high-level
`framebufferWithBitmapSize:backgroundColor:textureFlags:drawFunction:...`
path. `glScissor`/`glViewport` should always receive coordinates clamped to
the current framebuffer.

## Workaround

In `demo/src/main-aex-3d.m`, use the layer's draw hook directly:

```objc
layer = [[CAOpenGLLayer alloc] initWithFrame:CGRectMake( 0, 0, size.width, size.height)];
[layer drawOpenGLInContext:context];
[layer release];
```

This works, but bypasses `-renderInContext:` and the layer's
viewport/scissor setup.

## Suggested fixes

1. In `CAOpenGLLayer -drawInContext:`, clamp `_viewPort` and `_scissor` to
   the current framebuffer bounds. Treat `CGRectNull`/infinite clip rects
   as "no scissor" or the full framebuffer. Skip `glScissor` if the
   resulting width/height is zero or negative.
2. Make the high-level `CGFramebuffer` render path establish a proper
   render frame for its draw callback: set `_isRendering`, a framebuffer-
   sized `CGFrameInfo`, and the current framebuffer for the duration of
   `beginFBRender...`/`endFBRender:`. Alternatively, let
   `CAOpenGLLayer -renderInContext:` handle the "not inside a render frame"
   case without calling `-suspendRender`/`-resumeRender`.
3. Add a regression demo/test that renders `CAOpenGLLayer` via
   `-renderInContext:` into a high-level `CGFramebuffer` (ideally depth-
   enabled), and verifies a non-background pixel.
