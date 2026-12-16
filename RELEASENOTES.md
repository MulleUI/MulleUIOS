## 0.2.0









* document the headless CPU **Cairo** backend (`CairoOSWindow`, `CGCairoGraphicsContext`): draws through the normal MulleCG API into a Cairo image surface and writes PNG screenshots via `writePNGUTF8String:` / `writeScreenshotToPNGUTF8String:`
* document the headless software-GL **aex-gl** backend (`AexOSWindow`), which initializes a software GLES2 framebuffer and presents through the regular MulleCG/NanoVG pipeline
* document the expanded build-time configs: `cairo`, `osmesa`, `aex-gl`, `sdl-aex-gl` alongside the existing `glfw`, `sdl`, `sdl-d3d11`, `glfw-metal`
* document `CAOpenGLLayer`'s new `CGRenderStateBoundary` conformance and `restoresRenderState` property (with legacy `restoresOpenGLState` / `setRestoresOpenGLState:` accessors) that publishes a known GL baseline around guest OpenGL drawing
* rework the "Add" section to show FetchContent-based use as a cmake subproject (with `#include `<MulleUIOS/MulleUIOS.h>``), keeping `mulle-sde add` as the alternative



* headless `cairo` config is now documented as planned rather than working
* `aex-gl` config no longer depends on MulleCGNanovg directly


feature: add no-draw null context and headless fast-forward support

* UIWindow can now supply a null graphics context, so fast-forward runs execute the full draw sequence without rasterizing anything
* add an aex-gl + NanoVG shader-filter demo: raw GL scene, a single filter shader pass, and pixel-verified PNG output
* add headless tests covering retained on-main-thread windows, Cairo default-context class selection, infinite idle-event waits, and tick-stamped event replay


feature: add Cairo framebuffer readback and fix headless Cairo profile

* CGCairoGraphicsContext now derives from CGCairoContext, giving the cairo profile a real Cairo rendering backend
* new -flushRender, -barrier, -framebufferBitmap, -readFramebufferBitmap:framebufferBitmapType:allocator: and -clearFramebufferBits:color: APIs
* UIWindow and UINullWindow now default to CGCairoGraphicsContext when the Cairo backend is present, so a plain UIWindow renders through Cairo without the caller naming the class
* **BREAKING** CGCairoGraphicsContext's superclass changed from CGContext to CGCairoContext
* headless aex-gl and cairo run loops block at the assumed refresh rate on infinite waits instead of busy-spinning at 100% CPU
* AexOSWindow now implements -haveGraphicsContext


### 0.1.1

Various small improvements

## 0.1.0



feature: add Metal graphics backend support and version API

* new `CG_METAL` backend for macOS using a `GLFW_NO_API` window rendered via CAMetalLayer
* new `glfw-metal` build configuration for the Metal backend
* new `MulleUIOSGetVersion()` API returning the MulleUIOS version
* no-draw windows now always route to a CGNullContext regardless of window style


### 0.0.1

Various small improvements
