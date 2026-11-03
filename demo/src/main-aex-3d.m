//
//  main-aex-3d.m
//  demo
//
//  Headless 3D demo using CAOpenGLLayer through the aex-gl backend.
//  Build and run with the "aex-gl" configuration:
//
//     mulle-sde config switch aex-gl
//     mulle-sde craft
//     ./kitchen/Debug/aex-3d
//
#define _GNU_SOURCE

#import "import-private.h"
#import "CAOpenGLLayer.h"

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


@interface AexGL3DOSWindow : NSObject <UIOSGraphicsContext>
@end


@implementation AexGL3DOSWindow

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


static int   checkTriangle( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   NSUInteger      x, y, colored;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-3d: bad readback bitmap\n");
      return( 1);
   }

   colored = 0;
   for( y = 0; y < H; y++)
      for( x = 0; x < W; x++)
      {
         unsigned char   *p;

         p = &pixels[ (y * W + x) * 4];
         if( p[ 0] > 32 || p[ 1] > 32 || p[ 2] > 32)
            colored++;
      }

   if( colored < (W * H) / 20)
   {
      fprintf( stderr, "aex-3d: only %lu colored pixels\n",
                      (unsigned long) colored);
      return( 1);
   }

   return( 0);
}


static void   draw3D( CGContext *context, CGSize size, void *userinfo)
{
   CAOpenGLLayer   *layer;

   MULLE_C_UNUSED( userinfo);

   glEnable( GL_DEPTH_TEST);
   glDepthFunc( GL_LESS);
   glDepthMask( GL_TRUE);

   layer = [[CAOpenGLLayer alloc] initWithFrame:CGRectMake( 0, 0, size.width, size.height)];
   [layer drawOpenGLInContext:context];
   [layer release];
}


int   main( int argc, char *argv[])
{
   AexGL3DOSWindow     *window;
   CGContext           *context;
   CGFramebuffer       *framebuffer;
   UIBitmapImage       *image;
   struct CGBitmap     bitmap;
   int                 rc;

   rc = 1;
   @autoreleasepool
   {
      window = [AexGL3DOSWindow instance];
      [window os_activateGraphicsContext];

      context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                                      shareID:[window shareID]
                                                      options:UIGraphicsEdgeAntiAliasing |
                                                              UIGraphicsUseStencilStrokes] autorelease];
      if( ! context)
      {
         fprintf( stderr, "aex-3d: could not create CGContext\n");
         goto done;
      }

      framebuffer = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( W, H)
                                              backgroundColor:CGColorMakeWithRGB( 0.0, 0.0, 0.0)
                                                 textureFlags:CGImageFlagDepth
                                                 drawFunction:draw3D
                                                     userInfo:NULL
                                               nameUTF8String:"aex-3d"
                                                      context:context];
      if( ! framebuffer)
      {
         fprintf( stderr, "aex-3d: could not create CGFramebuffer\n");
         goto done;
      }

      bitmap = [framebuffer RGBABytesBitmap:NULL];
      if( checkTriangle( bitmap))
      {
         if( bitmap.allocator)
            mulle_allocator_free( bitmap.allocator, bitmap.bytes);
         goto done;
      }

      image = [UIBitmapImage imageWithBitmap:bitmap
                                freeWhenDone:YES];
      bitmap = CGBitmapNull;

      if( ! [image writeToPNGUTF8String:"aex-3d.png"])
      {
         fprintf( stderr, "aex-3d: could not write aex-3d.png\n");
         goto done;
      }

      fprintf( stderr, "aex-3d: rendered CAOpenGLLayer\n");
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
