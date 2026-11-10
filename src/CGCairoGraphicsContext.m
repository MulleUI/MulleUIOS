//
//  CGCairoGraphicsContext.m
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
#import "CGCairoGraphicsContext.h"

#import "import-private.h"

#ifdef HAVE_IMPORT__MULLE_CG_CAIRO

#import <MulleCG/CGContext+CGFramebuffer.h>
#import <MulleCG/CGContext+Drawing.h>
#import <MulleCG/CGContext+Render.h>

#include <assert.h>
#include <cairo/cairo.h>


@implementation CGCairoGraphicsContext

- (void) _bindTarget
{
   _cgBackend.context          = CGCairoTargetGetCairoContext( &_target);
   _cgBackend.functions        = CGCairoFunctionTable;
   _cgBackend.backendFunctions = CGCairoBackendFunctionTable;
   _fontContext                = _cgBackend.context;
}


- (BOOL) _replaceTarget:(CGPixelSize) size
{
   struct CGCairoTarget   target;

   if( size.width < 1 || size.height < 1)
      return( NO);

   if( ! CGCairoTargetIsNull( &_target) &&
       CGPixelSizeEqualToPixelSize( size, _targetSize))
      return( YES);

   if( CGCairoTargetInit( &target, size, NULL))
      return( NO);

   CGCairoTargetDone( &_target);

   _target     = target;
   _targetSize = size;
   [self _bindTarget];
   return( YES);
}


- (instancetype) initWithOSGraphicsContext:(id <UIOSGraphicsContext>) osContext
                            nameUTF8String:(char *) nameUTF8String
                                   shareID:(NSUInteger) shareID
                                   options:(UIGraphicsOptions) options
{
   CGPixelSize   size;

   self = [super initWithOSGraphicsContext:osContext
                           nameUTF8String:nameUTF8String
                                  shareID:shareID
                                  options:options];
   if( ! self)
      return( nil);

   size = CGPixelSizeMake( 1, 1);
   if( [(id) osContext respondsToSelector:@selector( os_framebufferSize)])
      size = [(id) osContext os_framebufferSize];

   if( ![self _replaceTarget:size])
   {
      [self release];
      return( nil);
   }

   if( _backend == UIGraphicsBackendNone)
      _backend = UIGraphicsBackendTerminal;
   return( self);
}


- (void) dealloc
{
   CGCairoTargetDone( &_target);
   [super dealloc];
}


- (void) _initNanoVGWithGraphicsOptions:(UIGraphicsOptions) options
                        nameUTF8String:(char *) nameUTF8String
{
   (void) options;
   (void) nameUTF8String;

   [self _replaceTarget:CGPixelSizeMake( 1, 1)];
}


- (void) _initFontBackend
{
   _fontFunctions = CGCairoFontFunctionTable;
}


- (void) _doneGraphicsBackend
{
   CGCairoTargetDone( &_target);
   _cgBackend.context = NULL;
   _fontContext       = NULL;
   _fontFunctions     = (CGFontFunctionTable) { 0 };
}


//
// Safety net for hosts without any usable font. The Cairo font category
// normally supplies a default font, but the window pipeline should not abort
// merely because no font is installed.
//
- (void) useDefaultFont
{
   CGFont   *font;

   font = [self defaultFont];
   if( font)
      [self useFont:font];
}


- (CGPixelSize) pixelSize
{
   return( _targetSize);
}


- (cairo_t *) cairoContext
{
   return( CGCairoTargetGetCairoContext( &_target));
}


- (struct CGBitmap) bitmap
{
   return( CGCairoTargetGetBitmap( &_target));
}


- (void) flushRender
{
   CGCairoTargetFlush( &_target);
}


- (void) barrier
{
   [self flushRender];
}


- (struct CGBitmap) framebufferBitmap
{
   CGPixelRect   rect;

   rect.origin.x = 0;
   rect.origin.y = 0;
   rect.size     = _targetSize;

   return( [self readFramebufferBitmap:rect
                 framebufferBitmapType:CGFramebufferRGBABytes
                             allocator:NULL]);
}


- (struct CGBitmap) readFramebufferBitmap:(CGPixelRect) rect
                    framebufferBitmapType:(CGFramebufferBitmapType) fType
                                allocator:(struct mulle_allocator *) allocator
{
   return( CGCairoTargetReadFramebufferBitmap( &_target,
                                               _targetSize,
                                               rect,
                                               fType,
                                               allocator));
}


- (void) clearFramebufferBits:(NSUInteger) bits
                        color:(CGColor) color
{
   [self clearFramebufferWithColor:color];
}


- (BOOL) writePNGUTF8String:(char *) path
{
   return( CGCairoTargetWritePNGFile( &_target, path) == 0);
}


- (BOOL) writeScreenshotToPNGUTF8String:(char *) path
{
   return( [self writePNGUTF8String:path]);
}


- (void) resumeRender
{
   CGPixelSize   size;
   cairo_t       *context;

   assert( _isRendering);
   assert( CGContextIsActiveInCurrentThread( self));

   size = _currentFrameInfo.window.framebufferSize;
   if( ![self _replaceTarget:size])
      return;

   context = CGCairoTargetGetCairoContext( &_target);
   cairo_set_operator( context, CAIRO_OPERATOR_SOURCE);
   cairo_set_source_rgb( context, 0.0, 0.0, 0.0);
   cairo_paint( context);
   cairo_set_operator( context, CAIRO_OPERATOR_OVER);

   if( _cgBackend.functions.beginFrame)
      _cgBackend.functions.beginFrame( _cgBackend.context,
                                       CGSizeMake( (CGFloat) size.width,
                                                   (CGFloat) size.height),
                                       1.0);
}


- (void) suspendRender
{
   if( ! _cgBackend.context)
      return;

   if( _cgBackend.functions.endFrame)
      _cgBackend.functions.endFrame( _cgBackend.context);

   CGCairoTargetFlush( &_target);
}


- (void) changeRender:(struct CGFrameInfo *) info
{
   assert( info);

   _currentFrameInfo = *info;
   if( info->window.pixelRatio != 0.0)
      [self _replaceTarget:info->window.framebufferSize];
}


- (struct CGContextFramebuffer) bindFramebuffer:(struct CGContextFramebuffer) fb
{
   struct CGContextFramebuffer   old;

   old                 = _currentFramebuffer;
   _currentFramebuffer = fb;
   return( old);
}


- (void) clearFramebufferWithHexColor:(NSUInteger) hexColor
{
   [self clearFramebufferWithColor:CGColorMakeWithHexColor( hexColor)];
}


- (void) clearFramebufferWithColor:(CGColor) color
{
   cairo_t   *context;

   context = CGCairoTargetGetCairoContext( &_target);
   if( ! context)
      return;

   cairo_save( context);
   cairo_set_operator( context, CAIRO_OPERATOR_SOURCE);
   cairo_set_source_rgba( context, color.r, color.g, color.b, color.a);
   cairo_paint( context);
   cairo_restore( context);
}


- (void) clearFramebuffer
{
   [self clearFramebufferWithHexColor:0x000000FF];
}


- (void) clearFramebufferNoColor
{
   // Cairo has only the color image surface, no separate depth/stencil.
}

@end

#endif
