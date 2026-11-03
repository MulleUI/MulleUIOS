//
//  main-aex-cg.m
//  demo
//
//  Headless MulleCG demo using the aex-gl backend from mulle-aex-gl.
//  Build and run with the "aex-gl" configuration:
//
//     mulle-sde config switch aex-gl
//     mulle-sde craft
//     ./kitchen/Debug/aex-cg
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


@interface AexGLOSWindow : NSObject <UIOSGraphicsContext>
@end


@implementation AexGLOSWindow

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


static int   checkRed( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   NSUInteger      x, y;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-cg: bad readback bitmap\n");
      return( 1);
   }

   for( y = 1; y < H - 1; y++)
      for( x = 1; x < W - 1; x++)
      {
         unsigned char   *p;

         p = &pixels[ (y * W + x) * 4];
         if( p[ 0] < 200 || p[ 1] > 8 || p[ 2] > 8)
         {
            fprintf( stderr, "aex-cg: pixel %lu,%lu is %u,%u,%u,%u\n",
                            (unsigned long) x, (unsigned long) y,
                            p[ 0], p[ 1], p[ 2], p[ 3]);
            return( 1);
         }
      }

   return( 0);
}


int   main( int argc, char *argv[])
{
   AexGLOSWindow       *window;
   CGContext           *context;
   CGFramebuffer       *framebuffer;
   UIBitmapImage       *image;
   struct CGBitmap     bitmap;
   int                 rc;

   rc = 1;
   @autoreleasepool
   {
      window = [AexGLOSWindow instance];
      [window os_activateGraphicsContext];

      context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                                      shareID:[window shareID]
                                                      options:UIGraphicsEdgeAntiAliasing |
                                                              UIGraphicsUseStencilStrokes] autorelease];
      if( ! context)
      {
         fprintf( stderr, "aex-cg: could not create CGContext\n");
         goto done;
      }

      framebuffer = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( W, H)
                                              backgroundColor:CGColorMakeWithRGB( 1.0, 0.0, 0.0)
                                                 drawFunction:NULL
                                                     userInfo:NULL
                                               nameUTF8String:"aex-cg"
                                                      context:context];
      if( ! framebuffer)
      {
         fprintf( stderr, "aex-cg: could not create CGFramebuffer\n");
         goto done;
      }

      bitmap = [framebuffer RGBABytesBitmap:NULL];
      if( checkRed( bitmap))
      {
         if( bitmap.allocator)
            mulle_allocator_free( bitmap.allocator, bitmap.bytes);
         goto done;
      }

      image = [UIBitmapImage imageWithBitmap:bitmap
                                freeWhenDone:YES];
      bitmap = CGBitmapNull;

      if( ! [image writeToPNGUTF8String:"aex-cg.png"])
      {
         fprintf( stderr, "aex-cg: could not write aex-cg.png\n");
         goto done;
      }

      fprintf( stderr, "aex-cg: wrote aex-cg.png\n");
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
