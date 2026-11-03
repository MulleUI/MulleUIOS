#define _GNU_SOURCE

#import "import-private.h"

#ifndef HAVE_IMPORT__MULLE_GLFW
int  main( int argc, char *argv[])
{
   return( 0);
}
#else

#include <stdlib.h>
#include <stdio.h>

//
// Headless software OpenGL demo.
//
// Creates a GLFW window on the null platform with an OSMesa (llvmpipe)
// context, renders a red rectangle into a CGFramebuffer through
// MulleCG/nanovg, verifies the pixels and writes a PNG. No display or GPU
// is required.
//
// Build and run with the "osmesa" configuration:
//
//    mulle-sde config switch osmesa
//    mulle-sde craft
//    MULLE_GLFW_PLATFORM=null ./kitchen/Debug/main-offscreen-cg
//

#define W  64
#define H  64


static int   checkRed( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   NSUInteger      i, n;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "offscreen-cg: bad readback bitmap\n");
      return( 1);
   }

   n = (NSUInteger) W * (NSUInteger) H;
   for( i = 0; i < n; i++)
   {
      unsigned char   *p;

      p = &pixels[ i * 4];
      if( p[ 0] < 250 || p[ 1] > 5 || p[ 2] > 5 || p[ 3] < 250)
      {
         fprintf( stderr, "offscreen-cg: pixel %tu is %u,%u,%u,%u\n",
                         i, p[ 0], p[ 1], p[ 2], p[ 3]);
         return( 1);
      }
   }

   return( 0);
}


int   main( int argc, char *argv[])
{
   GLFWOSWindow          *window;
   CGContext             *context;
   CGFramebuffer         *framebuffer;
   UIBitmapImage         *image;
   struct CGBitmap       bitmap;
   struct CGFrameInfo    frameInfo;
   int                   rc;

   setenv( "MULLE_GLFW_PLATFORM", "null", 1);

   rc = 1;
   [UIApplication os_initialize];
   @autoreleasepool
   {
      window = [GLFWOSWindow windowWithFrame:CGRectMake( 0, 0, W, H)
                            titleUTF8String:"offscreen-cg"
                                  styleMask:UIWindowStyleHidden
                            graphicsHints:GLFWGraphicsHintsOSMesa];
      if( ! window)
      {
         fprintf( stderr, "offscreen-cg: could not create OSMesa window\n");
         goto done;
      }

      [window os_activateGraphicsContext];

      context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                                      shareID:[window shareID]
                                                      options:UIGraphicsDefaultOptions] autorelease];
      if( ! context)
      {
         fprintf( stderr, "offscreen-cg: could not create CGContext\n");
         goto deactivate;
      }

      framebuffer = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( W, H)
                                               textureFlags:0
                                                    context:context];
      if( ! framebuffer)
      {
         fprintf( stderr, "offscreen-cg: could not create CGFramebuffer\n");
         goto deactivate;
      }

      [framebuffer _bindToContext];
      {
         frameInfo = CGFrameInfoSFMake( CGRectMake( 0, 0, W, H),
                                        CGPixelSizeMake( W, H),
                                        1.0);
         [context beginRender:&frameInfo];
         {
            CGContextFillRectWithColor( context,
                                        CGRectMake( 0, 0, W, H),
                                        CGColorMakeWithRGB( 1.0, 0.0, 0.0));
         }
         [context endRender];
      }

      bitmap = [framebuffer RGBABytesBitmap:NULL];
      if( checkRed( bitmap))
         goto unbind;

      image = [UIBitmapImage imageWithBitmap:bitmap
                                freeWhenDone:YES];
      if( ! [image writeToPNGUTF8String:"offscreen-cg.png"])
      {
         fprintf( stderr, "offscreen-cg: could not write offscreen-cg.png\n");
         goto unbind;
      }

      fprintf( stderr, "offscreen-cg: wrote offscreen-cg.png\n");
      rc = 0;

   unbind:
      [framebuffer _unbindFromContext];
   deactivate:
      [window os_deactivateGraphicsContext];
      [window os_destroyWindow];
   done:
      ;
   }
   [UIApplication os_deinitialize];

   return( rc);
}

#endif /* HAVE_IMPORT__MULLE_GLFW */
