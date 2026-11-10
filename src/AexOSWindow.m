//
//  AexOSWindow.m
//  MulleUIOS
//
//  Copyright (c) 2026 Nat! - Mulle kybernetiK.
//  All rights reserved.
//
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  Redistributions of source code must retain the above copyright notice, this
//  list of conditions and the following disclaimer.
//
//  Redistributions in binary form must reproduce the above copyright notice,
//  this list of conditions and the following disclaimer in the documentation
//  and/or other materials provided with the distribution.
//
//  Neither the name of Mulle kybernetiK nor the names of its contributors
//  may be used to endorse or promote products derived from this software
//  without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
//  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
//  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
//  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
//  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
//  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
//  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
//  POSSIBILITY OF SUCH DAMAGE.
//
#import "AexOSWindow.h"

#import "import-private.h"

#if defined( HAVE_INCLUDE_MULLE__AEX__GL) && ! defined( HAVE_IMPORT__MULLE_SDL) && ! defined( HAVE_IMPORT__MULLE_GLFW) && ! defined( HAVE_IMPORT__MULLE_CG_CAIRO)

#include <mulle-aex-gl/gl_es2_impl.h>


@interface UINullOSWindow( AexOSWindowInit)

- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask
                 graphicsHints:(UIOSWindowGraphicsHints) hints
                 sharingWindow:(id <UIOSWindow>) sharingWindow;

@end


static int   aex_window_init( AexOSWindow *self, int *width, int *height)
{
   struct UIOSWindowInfo   info;
   CGPixelSize             size;
   int                     h;
   int                     rc;
   int                     w;

   [self getOSWindowInfo:&info];
   size = UIOSWindowInfoGetFramebufferSize( &info);

   w = (int) size.width;
   h = (int) size.height;
   if( w < 1 || h < 1)
      return( -1);

   if( w == *width && h == *height)
      return( 0);

   rc = aex_gl_es2_context_init( 32, 16, 32, w, h);
   if( rc)
   {
      mulle_fprintf( stderr, "aex_gl_es2_context_init failed: %d\n", rc);
      *width  = 0;
      *height = 0;
      return( -1);
   }

   *width  = w;
   *height = h;
   return( 0);
}


@implementation AexOSWindow

+ (instancetype) windowWithFrame:(CGRect) frame
                 titleUTF8String:(char *) title
                       styleMask:(NSUInteger) styleMask
{
   AexOSWindow   *window;

   window = [self alloc];
   window = [window initWithFrame:frame
                  titleUTF8String:title
                        styleMask:styleMask];
   return( [window autorelease]);
}


- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask
{
   return( [self initWithFrame:frame
               titleUTF8String:title
                     styleMask:styleMask
                 graphicsHints:(UIOSWindowGraphicsHints) { 0 }
                 sharingWindow:nil]);
}


- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask
                 graphicsHints:(UIOSWindowGraphicsHints) hints
                 sharingWindow:(id <UIOSWindow>) sharingWindow
{
   self = [super initWithFrame:frame
               titleUTF8String:title
                     styleMask:styleMask
                 graphicsHints:hints
                 sharingWindow:sharingWindow];
   if( self)
      _contextLock = [[NSLock alloc] init];
   return( self);
}


- (void) dealloc
{
   [_contextLock release];
   [super dealloc];
}


+ (NSUInteger) effectiveWindowStyleMask:(NSUInteger) styleMask
                          graphicsHints:(UIOSWindowGraphicsHints) hints
{
   MULLE_C_UNUSED( hints);

   //
   // The aex backend has one process-wide software context. Avoid the
   // threaded retained path, which would initialize the context on the render
   // thread and then try to read it back on the main thread.
   //
   return( styleMask & ~UIWindowStyleRetained);
}


- (UIGraphicsBackend) backend
{
   return( UIGraphicsBackendGLES2);
}


- (BOOL) haveGraphicsContext
{
   return( YES);
}


- (Class) osGraphicsContextClass
{
   return( [CGContext class]);
}


- (BOOL) os_tryActivateGraphicsContext
{
   int   rc;

   if( ! [_contextLock tryLock])
      return( NO);

   rc = aex_window_init( self, &_framebufferWidth, &_framebufferHeight);
   [_contextLock unlock];
   return( rc == 0);
}


- (void) os_activateGraphicsContext
{
   [_contextLock lock];
   aex_window_init( self, &_framebufferWidth, &_framebufferHeight);
   [_contextLock unlock];
}


- (void) os_deactivateGraphicsContext
{
}


- (void) os_swapBuffers
{
   [super os_swapBuffers];
}

@end

#endif
