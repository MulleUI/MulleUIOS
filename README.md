# MulleUIOS

#### Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.


This project is the entry point that binds a window system, graphics context
and drawing library together. In theory this could be on top of some kind of
ncurses windowing, with an ASCII renderer. In practice it's this:

OS      | Windows | Drawing      | State
--------|---------|--------------|-------
android | ???     | nanovg       | Planned
darwin  | GLFW    | nanovg.metal | Experimental
ios     | ???     | nanovg.metal | Planned
linux   | GLFW    | nanovg.gl3   | Works
windows | GLFW    | nanovg.gl3   | Works
windows | SDL2    | nanovg.d3d11 | Planned


The project itself contains little more than glue code, for instance
CALayer is made a UILayer in MulleUIOS. It also contains quite a few leak and
functionality tests.


## Build the demo

The `demo/` folder is a [mulle-sde](//github.com/mulle-sde) project:

``` sh
cd demo
mulle-sde craft
```



| Release Version                                       | Release Notes  | AI Documentation
|-------------------------------------------------------|----------------|---------------
| ![Mulle kybernetiK tag](https://img.shields.io/github/tag/MulleUI/MulleUIOS.svg) [![Build Status](https://github.com/MulleUI/MulleUIOS/workflows/CI/badge.svg)](//github.com/MulleUI/MulleUIOS/actions) | [RELEASENOTES](RELEASENOTES.md) | [DeepWiki for MulleUIOS](https://deepwiki.com/MulleUI/MulleUIOS)




## Documentation & Guides

* [API Summary](asset/dox/api/toc)
* [Coder Guide](asset/howto/coder/mulle-ui-game)
* [Debugger Guide](asset/howto/debugger/mulle-ui-game)
* [Verifier Guide](asset/howto/verifier/mulle-uios)



## Configuration

MulleUIOS selects its window system, renderer and backend at build time via
**sourcetree configs**. The three dimensions are orthogonal:

```
Window system  : MulleGLFW, MulleSDL, (none/headless)
Renderer core  : MulleCGNanovg, (MulleCGCairo — planned)
Backend        : MulleCGNanovgGL, MulleCGNanovgD3D11 (planned)
```

### Sourcetree Config

```sh
mulle-sde config switch glfw        # GLFW + OpenGL/nanovg (default)
mulle-sde config switch sdl         # SDL2 + OpenGL/nanovg
mulle-sde config switch sdl-d3d11   # SDL2 + Direct3D 11 (Windows, planned)
```

Config       | Window    | Renderer      | Backend          | Status
-------------|-----------|---------------|------------------|--------
`glfw`       | MulleGLFW | MulleCGNanovg | MulleCGNanovgGL  | Works
`sdl`        | MulleSDL  | MulleCGNanovg | MulleCGNanovgGL  | Works
`sdl-d3d11`  | MulleSDL  | MulleCGNanovg | MulleCGNanovgD3D11 | Planned
`sdl-cairo`  | MulleSDL  | MulleCGCairo  | (image built-in) | Planned
`cairo`      | (none)    | MulleCGCairo  | (image built-in) | Planned

### GLFW Display Backend (Linux)

GLFW itself has sub-configs for the display system. The default is X11.
To use Wayland:

```sh
mulle-sde -f config switch -d MulleGLFW wayland
mulle-sde craft
```

Restore X11:

```sh
mulle-sde -f config switch -d MulleGLFW x11
mulle-sde craft
```

### Windows Cross-Compilation

To build for Windows (requires MinGW cross-compiler and Wine for testing):

```sh
mulle-sde env set MULLE_CRAFT_PLATFORMS '${MULLE_UNAME}:windows'
mulle-sde env set MULLE_SOURCETREE_PLATFORMS '${MULLE_UNAME}:windows'
mulle-sde env set MULLE_CRAFT_TOOLCHAIN__WINDOWS 'toolchain--linux-windows--x86_64-w64-mingw32--mulle-clang'
mulle-sde env set MULLE_CRAFT_CROSS_COMPILER_ROOT__WINDOWS '/opt/mulle-clang-project-windows/latest'
mulle-sde env set MULLE_EMULATOR__WINDOWS 'WINEDEBUG=fixme-all,err-all wine'
mulle-sde craft
```

### Anti-Aliasing

Controlled by `UIWindowStyleAntiAlias` in the window styleMask (on by default
via `UIWindowStyleMaskDefault`). The actual mode depends on the platform:

Platform        | Mode
----------------|----------------------------------------------
Linux/GLES      | EdgeAA (software nanovg — MSAA not available with GLES)
Windows/GL      | MSAA4 (hardware, via GLFW)

The other platforms from the table above (darwin, android, ios) have no mode
yet: their backends are still Experimental or Planned.

To disable anti-aliasing:

```objc
styleMask = UIWindowStyleMaskDefault & ~UIWindowStyleAntiAlias;
```

To force software EdgeAA regardless of platform:

```objc
styleMask = (UIWindowStyleMaskDefault & ~UIWindowStyleAntiAlias)
          | UIWindowStyleForceEdgeAntiAlias;
```


### Build with Debug Mesa OpenGL (Linux)

Use [this gist](https://gist.github.com/mulle-nat/344cc74f2e9f36a47e50f7194290b884)
to build a debug OpenGL Mesa library with drivers.

Then set:

``` bash
mulle-sde env --this-user-host set CMAKE_PREFIX_PATH '/opt/mesa/debug/26.2.0-devel/:${CMAKE_PREFIX_PATH}'
mulle-sde env --this-user-host set LD_LIBRARY_PATH '/opt/mesa/debug/26.2.0-devel/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH}'
```

The `CMAKE_PREFIX_PATH` environment will use the custom debug Mesa libraries
for use with cmake.
The `LD_LIBRARY_PATH` will ensure the debug drivers are found during runtime.



### You are here

![Overview](overview.dot.svg)





## Add





### Add MulleUIOS as a cmake subproject

In your code include its header:

``` c
#include <MulleUIOS/MulleUIOS.h>
```

Add MulleUIOS and its dependencies to your `CMakeLists.txt` with
[FetchContent](https://cmake.org/cmake/help/latest/module/FetchContent.html):

``` cmake
include( FetchContent)

include_directories( SYSTEM "${CMAKE_BINARY_DIR}/include")

set( MULLEUIOS_TAG "master" CACHE STRING "branch or tag to fetch MulleUIOS from")

FetchContent_Declare( MULLEUIOS
   GIT_REPOSITORY https://github.com/MulleUI/MulleUIOS.git
   GIT_TAG        "${MULLEUIOS_TAG}")
FetchContent_MakeAvailable( MULLEUIOS)

target_link_libraries( ${PROJECT_NAME} PUBLIC MulleUIOS)
```

Or add to your mulle-sde project with:

``` sh
mulle-sde add github:MulleUI/MulleUIOS
```

## Install

Use [mulle-sde](//github.com/mulle-sde) to build and install MulleUIOS and all dependencies:

``` sh
mulle-sde install --prefix /usr/local \
   https://github.com/MulleUI/MulleUIOS/archive/latest.tar.gz
```

### Manual Installation

Install the requirements:

| Requirements                                 | Description
|----------------------------------------------|-----------------------
| [MulleUICore](https://github.com/MulleUI/MulleUICore)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [MulleCGNanovg](https://github.com/MulleUI/MulleCGNanovg)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [MulleCGNanovgGL](https://github.com/MulleUI/MulleCGNanovgGL)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [MulleGLFW](https://github.com/MulleUI/MulleGLFW)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [mulle-objc-tools](https://github.com/mulle-objc/mulle-objc-tools)             | 📒 Lists mulle-objc runtime information contained in executables.

Download the latest [tar](https://github.com/MulleUI/MulleUIOS/archive/refs/tags/latest.tar.gz) or [zip](https://github.com/MulleUI/MulleUIOS/archive/refs/tags/latest.zip) archive and unpack it.

Install **MulleUIOS** into `/usr/local` with [cmake](https://cmake.org):

``` sh
PREFIX_DIR="/usr/local"
cmake -B build                               \
      -DMULLE_SDK_PATH="${PREFIX_DIR}"       \
      -DCMAKE_INSTALL_PREFIX="${PREFIX_DIR}" \
      -DCMAKE_PREFIX_PATH="${PREFIX_DIR}"    \
      -DCMAKE_BUILD_TYPE=Release &&
cmake --build build --config Release &&
cmake --install build --config Release
```


## Author

[Nat!](https://mulle-kybernetik.com/weblog) for Mulle kybernetiK  



