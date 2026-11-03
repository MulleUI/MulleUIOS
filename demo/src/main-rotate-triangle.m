#define _GNU_SOURCE

#import "import-private.h"

#ifndef HAVE_IMPORT__MULLE_GLFW
int  main( int argc, char *argv[])
{
   return( 0);
}
#else

#include <math.h>
#include <stdio.h>
#include <stdlib.h>

//
// Headless software OpenGL animation demo.
//
// Renders a triangle rotating one full revolution over 30 frames through
// MulleCG/nanovg on a null-platform OSMesa (llvmpipe) context. Each frame is
// written as a PNG. No display or GPU is required.
//
// Build and run with the "osmesa" configuration:
//
//    mulle-sde config switch osmesa
//    mulle-sde craft
//    unset DISPLAY WAYLAND_DISPLAY
//    mulle-sde run rotate-triangle
//

#define W       160
#define H       160
#define FRAMES  30
#define RADIUS  56.0
#define PI      3.14159265358979323846


static void   drawTriangle( CGContext *context, CGFloat angle)
{
   CGFloat   halfBase;

   halfBase = RADIUS * 0.8660254037844386;  // cos(30°)

   CGContextSave( context);
   {
      CGContextTranslate( context, CGPointMake( W / 2.0, H / 2.0));
      CGContextRotate( context, angle);

      CGContextBeginPath( context);
      {
         CGContextMoveTo( context, CGPointMake( 0.0, -RADIUS));
         CGContextLineTo( context, CGPointMake( halfBase, RADIUS * 0.5));
         CGContextLineTo( context, CGPointMake( -halfBase, RADIUS * 0.5));
         CGContextClosePath( context);
      }
      CGContextFillColor( context, CGColorMakeWithRGB( 1.0, 0.55, 0.1));
      CGContextFill( context);
   }
   CGContextRestore( context);
}


int   main( int argc, char *argv[])
{
   GLFWOSWindow          *window;
   CGContext             *context;
   CGFramebuffer         *framebuffer;
   UIBitmapImage         *image;
   struct CGBitmap       bitmap;
   struct CGFrameInfo    frameInfo;
   char                  filename[ 64];
   CGFloat               angle;
   int                   i;
   int                   rc;

   setenv( "MULLE_GLFW_PLATFORM", "null", 1);

   rc = 1;
   [UIApplication os_initialize];
   @autoreleasepool
   {
      window = [GLFWOSWindow windowWithFrame:CGRectMake( 0, 0, W, H)
                            titleUTF8String:"rotate-triangle"
                                  styleMask:UIWindowStyleHidden
                            graphicsHints:GLFWGraphicsHintsOSMesa];
      if( ! window)
      {
         fprintf( stderr, "rotate-triangle: could not create OSMesa window\n");
         goto done;
      }

      [window os_activateGraphicsContext];

      context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                                      shareID:[window shareID]
                                                      options:UIGraphicsDefaultOptions] autorelease];
      if( ! context)
      {
         fprintf( stderr, "rotate-triangle: could not create CGContext\n");
         goto deactivate;
      }

      framebuffer = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( W, H)
                                               textureFlags:0
                                                    context:context];
      if( ! framebuffer)
      {
         fprintf( stderr, "rotate-triangle: could not create CGFramebuffer\n");
         goto deactivate;
      }

      for( i = 0; i < FRAMES; i++)
      {
         angle     = 2.0 * PI * (CGFloat) i / (CGFloat) FRAMES;
         frameInfo = CGFrameInfoSFMake( CGRectMake( 0, 0, W, H),
                                        CGPixelSizeMake( W, H),
                                        1.0);

         [framebuffer _bindToContext];
         {
            [context beginRender:&frameInfo];
            {
               CGContextFillRectWithColor( context,
                                           CGRectMake( 0, 0, W, H),
                                           CGColorMakeWithRGB( 0.08, 0.09, 0.12));
               drawTriangle( context, angle);
            }
            [context endRender];
         }

         bitmap = [framebuffer RGBABytesBitmap:NULL];
         [framebuffer _unbindFromContext];

         image = [UIBitmapImage imageWithBitmap:bitmap
                                   freeWhenDone:YES];
         snprintf( filename, sizeof( filename), "triangle-%02d.png", i);
         if( ! [image writeToPNGUTF8String:filename])
         {
            fprintf( stderr, "rotate-triangle: could not write %s\n", filename);
            goto deactivate;
         }
         fprintf( stderr, "rotate-triangle: wrote %s\n", filename);
      }

      rc = 0;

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
