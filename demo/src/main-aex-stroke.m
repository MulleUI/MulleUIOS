//
//  main-aex-stroke.m
//  demo
//
//  Headless nanovg stencil-stroke demo through the aex-gl backend.
//  This exercises NVG_STENCIL_STROKES (UIGraphicsUseStencilStrokes) and the
//  stencil renderbuffer that nanovg attaches to its CGFramebuffer.
//
//     mulle-sde config switch aex-gl
//     mulle-sde craft
//     ./kitchen/Debug/aex-stroke
//
#define _GNU_SOURCE

#import "import-private.h"

#if defined( __has_include)
# if __has_include( <mulle-aex-gl/gl_es2_impl.h>)
#  include <mulle-aex-gl/gl_es2_impl.h>
#  define HAVE_MULLE_AEX_GL 1
# endif
#endif

#if defined( MULLE_CG_USE_AEX_GL) && defined( HAVE_MULLE_AEX_GL)

#include <stdio.h>
#include <stdlib.h>

#define W  64
#define H  64


@interface AexGLStrokeOSWindow : NSObject <UIOSGraphicsContext>
@end


@implementation AexGLStrokeOSWindow

- (UIGraphicsBackend) backend
{
   return( UIGraphicsBackendGLES2);
}


- (NSInteger) shareID
{
   return( 1);
}


- (NSThread *) activeThread
{
   return( [NSThread currentThread]);
}


- (void) os_activateGraphicsContext
{
   aex_gl_es2_context_init( 32, 16, 32, W, H);
}


- (void) os_deactivateGraphicsContext
{
}

@end


static int   checkStroke( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   unsigned char   *center;
   NSUInteger      x, y, white;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-stroke: bad readback bitmap\n");
      return( 1);
   }

   center = &pixels[ ((H / 2) * W + (W / 2)) * 4];
   if( center[ 0] < 200 || center[ 1] > 8 || center[ 2] > 8)
   {
      fprintf( stderr, "aex-stroke: center is %u,%u,%u,%u\n",
                      center[ 0], center[ 1], center[ 2], center[ 3]);
      return( 1);
   }

   white = 0;
   for( y = 0; y < H; y++)
      for( x = 0; x < W; x++)
      {
         unsigned char   *p;

         p = &pixels[ (y * W + x) * 4];
         if( p[ 0] > 200 && p[ 1] > 200 && p[ 2] > 200)
            white++;
      }

   if( white < 50)
   {
      fprintf( stderr, "aex-stroke: only %lu white pixels\n",
                      (unsigned long) white);
      return( 1);
   }

   return( 0);
}


static void   drawStroke( CGContext *context, CGSize size, void *userinfo)
{
   MULLE_C_UNUSED( size);
   MULLE_C_UNUSED( userinfo);

   CGContextBeginPath( context);
   CGContextCircle( context,
                    CACircleMakeWithCenterAndRadius( CGPointMake( W / 2.0, H / 2.0),
                                                     W / 2.0 - 8.0));
   CGContextStrokeColor( context, CGColorMakeWithRGB( 1.0, 1.0, 1.0));
   CGContextStrokeWidth( context, 4.0);
   CGContextStroke( context);
}


int   main( int argc, char *argv[])
{
   AexGLStrokeOSWindow *window;
   CGContext           *context;
   CGFramebuffer       *framebuffer;
   UIBitmapImage       *image;
   struct CGBitmap     bitmap;
   int                 rc;

   rc = 1;
   @autoreleasepool
   {
      window = [AexGLStrokeOSWindow instance];
      [window os_activateGraphicsContext];

      context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                                      shareID:[window shareID]
                                                      options:UIGraphicsEdgeAntiAliasing |
                                                              UIGraphicsUseStencilStrokes] autorelease];
      if( ! context)
      {
         fprintf( stderr, "aex-stroke: could not create CGContext\n");
         goto done;
      }

      framebuffer = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( W, H)
                                              backgroundColor:CGColorMakeWithRGB( 1.0, 0.0, 0.0)
                                                 drawFunction:drawStroke
                                                     userInfo:NULL
                                               nameUTF8String:"aex-stroke"
                                                      context:context];
      if( ! framebuffer)
      {
         fprintf( stderr, "aex-stroke: could not create CGFramebuffer\n");
         goto done;
      }

      bitmap = [framebuffer RGBABytesBitmap:NULL];
      if( checkStroke( bitmap))
      {
         if( bitmap.allocator)
            mulle_allocator_free( bitmap.allocator, bitmap.bytes);
         goto done;
      }

      image = [UIBitmapImage imageWithBitmap:bitmap
                                freeWhenDone:YES];
      bitmap = CGBitmapNull;

      if( ![image writeToPNGUTF8String:"aex-stroke.png"])
      {
         fprintf( stderr, "aex-stroke: could not write aex-stroke.png\n");
         goto done;
      }

      fprintf( stderr, "aex-stroke: wrote aex-stroke.png\n");
      rc = 0;

   done:
      ;
   }

   return( rc);
}

#else

int   main( int argc, char *argv[])
{
   return( 0);
}

#endif
