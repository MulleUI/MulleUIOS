#import <MulleUIOS/MulleUIOS.h>

#include <stdio.h>
#include <stdlib.h>

#if defined( HAVE_INCLUDE_MULLE__AEX__GL) && ! defined( HAVE_IMPORT__MULLE_SDL) && ! defined( HAVE_IMPORT__MULLE_GLFW) && ! defined( HAVE_IMPORT__MULLE_CG_CAIRO)

#define W      288
#define H       32
#define TILE    32
#define COLUMNS  9


@interface AexKitchenSinkDelegate : NSObject <UIWindowFrameDelegate>
@end


static CGTextureID   checkerTexture;
static int           checkerCreated;


static void   makeChecker( unsigned char *data)
{
   unsigned char   *p;
   int             x;
   int             y;

   for( y = 0; y < 4; y++)
      for( x = 0; x < 4; x++)
      {
         p = &data[ (y * 4 + x) * 4];
         if( (x ^ y) & 1)
         {
            p[ 0] = 0;
            p[ 1] = 255;
            p[ 2] = 0;
         }
         else
         {
            p[ 0] = 255;
            p[ 1] = 0;
            p[ 2] = 0;
         }
         p[ 3] = 255;
      }
}


@implementation AexKitchenSinkDelegate

- (void)   window:(id) window
   willBeginFrame:(struct CGFrameInfo *) info
  graphicsContext:(id <UIGraphicsContext>) context
{
   MULLE_C_UNUSED( window);
   MULLE_C_UNUSED( info);
   MULLE_C_UNUSED( context);
}


- (void)   window:(id) window
     didEndFrame:(struct CGFrameInfo *) info
  graphicsContext:(id <UIGraphicsContext>) context
{
   MULLE_C_UNUSED( window);
   MULLE_C_UNUSED( info);
   MULLE_C_UNUSED( context);
}


- (void)   window:(id) window
  willDrawFrame:(struct CGFrameInfo *) info
  graphicsContext:(id <UIGraphicsContext>) context
{
   unsigned char   checker[ 4 * 4 * 4];
   CGContext       *cgContext;
   CACircle        circle;
   CGRect          full;
   CGRect          tile;
   int             column;

   MULLE_C_UNUSED( window);
   MULLE_C_UNUSED( info);

   cgContext = (CGContext *) context;
   full      = CGRectMake( 0.0, 0.0, W, H);

   CGContextFillRectWithColor( cgContext,
                               full,
                               CGColorMakeWithRGB( 0.2, 0.2, 0.2));

   if( ! checkerCreated)
   {
      makeChecker( checker);
      checkerTexture = CGContextCreateImageRGBA( cgContext,
                                                 CGPixelSizeMake( 4, 4),
                                                 CGImageFlagNearest |
                                                 CGImageFlagRepeatX |
                                                 CGImageFlagRepeatY,
                                                 checker);
      checkerCreated = 1;
   }

   for( column = 0; column < COLUMNS; column++)
   {
      tile = CGRectMake( (CGFloat) column * TILE, 0.0, TILE, H);

      CGContextSave( cgContext);
      switch( column)
      {
      case 0 :
         CGContextFillRectWithColor( cgContext,
                                     tile,
                                     CGColorMakeWithRGB( 1.0, 0.0, 0.0));
         break;

      case 1 :
         CGContextFillRectWithColor( cgContext,
                                     tile,
                                     CGColorMakeWithRGB( 1.0, 0.0, 0.0));
         CGContextFillRectWithColor( cgContext,
                                     tile,
                                     CGColorMakeWithRGBA( 1.0, 1.0, 1.0, 0.5));
         break;

      case 2 :
         CGContextFillLinearGradient( cgContext,
                                      CGPointMake( CGRectGetMinX( tile), 0.0),
                                      CGColorMakeWithRGB( 1.0, 0.0, 0.0),
                                      CGPointMake( CGRectGetMaxX( tile), 0.0),
                                      CGColorMakeWithRGB( 0.0, 1.0, 0.0));
         CGContextBeginPath( cgContext);
         CGContextRect( cgContext, tile);
         CGContextFill( cgContext);
         break;

      case 3 :
         circle = CACircleMakeWithCenterAndRadius( CGPointMake( CGRectGetMidX( tile), H / 2.0),
                                                   14.0);
         CGContextFillRadialGradient( cgContext,
                                      circle,
                                      CGColorMakeWithRGB( 0.0, 0.0, 1.0),
                                      2.0,
                                      CGColorMakeWithRGB( 1.0, 0.0, 0.0));
         CGContextBeginPath( cgContext);
         CGContextRect( cgContext, tile);
         CGContextFill( cgContext);
         break;

      case 4 :
         CGContextSetFillImagePattern( cgContext,
                                       checkerTexture,
                                       CGRectMake( CGRectGetMinX( tile),
                                                   0.0,
                                                   8.0,
                                                   8.0),
                                       0.0,
                                       1.0);
         CGContextBeginPath( cgContext);
         CGContextRect( cgContext, tile);
         CGContextFill( cgContext);
         break;

      case 5 :
         CGContextScissor( cgContext,
                           CGRectMake( CGRectGetMinX( tile), 0.0, TILE / 2.0, H));
         CGContextFillRectWithColor( cgContext,
                                     tile,
                                     CGColorMakeWithRGB( 1.0, 0.0, 0.0));
         CGContextResetScissor( cgContext);
         break;

      case 6 :
         CGContextTranslate( cgContext,
                             CGPointMake( CGRectGetMidX( tile), H / 2.0));
         CGContextRotate( cgContext, 0.7853981634f);
         CGContextFillRectWithColor( cgContext,
                                     CGRectMake( -10.0, -3.0, 20.0, 6.0),
                                     CGColorMakeWithRGB( 0.0, 1.0, 0.0));
         break;

      case 7 :
         circle = CACircleMakeWithCenterAndRadius( CGPointMake( CGRectGetMidX( tile), H / 2.0),
                                                   10.0);
         CGContextStrokeCircleWithColor( cgContext,
                                         circle,
                                         3.0,
                                         CGColorMakeWithRGB( 1.0, 1.0, 1.0));
         break;

      case 8 :
         CGContextFillRectWithColor( cgContext,
                                     tile,
                                     CGColorMakeWithRGB( 1.0, 1.0, 0.0));
         CGContextGlobalCompositeOperation( cgContext,
                                            CGCompositeOperationCopy);
         CGContextFillRectWithColor( cgContext,
                                     tile,
                                     CGColorMakeWithRGB( 0.0, 0.0, 1.0));
         break;
      }
      CGContextRestore( cgContext);
   }
}


- (void)   window:(id) window
   didDrawFrame:(struct CGFrameInfo *) info
  graphicsContext:(id <UIGraphicsContext>) context
{
   MULLE_C_UNUSED( window);
   MULLE_C_UNUSED( info);
   MULLE_C_UNUSED( context);
}

@end


static unsigned char   *pixelAt( struct CGBitmap bitmap, NSUInteger x, NSUInteger y)
{
   return( &((unsigned char *) bitmap.bytes)[ (y * W + x) * 4]);
}


static int   writePPM( struct CGBitmap bitmap, char *filename)
{
   unsigned char   *pixels;
   FILE            *fp;
   NSUInteger      x;
   NSUInteger      y;

   pixels = bitmap.bytes;
   fp     = fopen( filename, "wb");
   if( ! fp)
      return( 1);

   fprintf( fp, "P6\n%lu %lu\n255\n", (unsigned long) W, (unsigned long) H);
   for( y = H; y > 0; y--)
      for( x = 0; x < W; x++)
         fwrite( &pixels[ ((y - 1) * W + x) * 4], 1, 3, fp);

   fclose( fp);
   return( 0);
}


static int   checkSolid( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *p;

   p = pixelAt( bitmap, x * TILE + TILE / 2, H / 2);
   if( p[ 0] < 250 || p[ 1] > 5 || p[ 2] > 5)
   {
      fprintf( stderr, "aex-kitchensink: solid is %u,%u,%u\n", p[ 0], p[ 1], p[ 2]);
      return( 1);
   }
   return( 0);
}


static int   checkAlpha( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *p;

   p = pixelAt( bitmap, x * TILE + TILE / 2, H / 2);
   if( p[ 0] < 200 || p[ 1] < 80 || p[ 1] > 180 ||
       p[ 2] < 80 || p[ 2] > 180)
   {
      fprintf( stderr, "aex-kitchensink: alpha is %u,%u,%u\n", p[ 0], p[ 1], p[ 2]);
      return( 1);
   }
   return( 0);
}


static int   checkLinear( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *left;
   unsigned char   *right;

   left  = pixelAt( bitmap, x * TILE + 2, H / 2);
   right = pixelAt( bitmap, x * TILE + TILE - 3, H / 2);
   if( left[ 0] <= left[ 1] || right[ 1] <= right[ 0])
   {
      fprintf( stderr, "aex-kitchensink: linear is %u,%u and %u,%u\n",
                      left[ 0], left[ 1], right[ 0], right[ 1]);
      return( 1);
   }
   return( 0);
}


static int   checkRadial( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *center;
   unsigned char   *edge;

   center = pixelAt( bitmap, x * TILE + TILE / 2, H / 2);
   edge   = pixelAt( bitmap, x * TILE + TILE / 2, 1);
   if( center[ 0] <= center[ 2] || edge[ 2] <= edge[ 0])
   {
      fprintf( stderr, "aex-kitchensink: radial is %u,%u and %u,%u\n",
                      center[ 0], center[ 2], edge[ 0], edge[ 2]);
      return( 1);
   }
   return( 0);
}


static int   checkImage( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *p;
   NSUInteger      green;
   NSUInteger      red;
   NSUInteger      i;
   NSUInteger      y;

   green = 0;
   red   = 0;
   for( y = 0; y < H; y++)
      for( i = 0; i < TILE; i++)
      {
         p = pixelAt( bitmap, x * TILE + i, y);
         if( p[ 1] > 200 && p[ 0] < 50)
            green++;
         else if( p[ 0] > 200 && p[ 1] < 50)
            red++;
      }

   if( red < 200 || green < 200)
   {
      fprintf( stderr, "aex-kitchensink: image red=%tu green=%tu\n", red, green);
      return( 1);
   }
   return( 0);
}


static int   checkScissor( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *left;
   unsigned char   *right;

   left  = pixelAt( bitmap, x * TILE + 4, H / 2);
   right = pixelAt( bitmap, x * TILE + TILE - 4, H / 2);
   if( left[ 0] < 250 || left[ 1] > 5 ||
       right[ 0] < 40 || right[ 0] > 60 ||
       right[ 1] < 40 || right[ 1] > 60 ||
       right[ 2] < 40 || right[ 2] > 60)
   {
      fprintf( stderr, "aex-scissor: left %u,%u,%u right %u,%u,%u\n",
                      left[ 0], left[ 1], left[ 2],
                      right[ 0], right[ 1], right[ 2]);
      return( 1);
   }
   return( 0);
}


static int   checkTransform( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *center;
   unsigned char   *corner;

   center = pixelAt( bitmap, x * TILE + TILE / 2, H / 2);
   corner = pixelAt( bitmap, x * TILE + 1, 1);
   if( center[ 1] < 200 || center[ 0] > 50 || center[ 2] > 50 ||
       corner[ 0] < 40 || corner[ 0] > 60 ||
       corner[ 1] < 40 || corner[ 1] > 60 ||
       corner[ 2] < 40 || corner[ 2] > 60)
   {
      fprintf( stderr, "aex-kitchensink: transform center %u,%u,%u corner %u,%u,%u\n",
                      center[ 0], center[ 1], center[ 2],
                      corner[ 0], corner[ 1], corner[ 2]);
      return( 1);
   }
   return( 0);
}


static int   checkStroke( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *center;
   unsigned char   *p;
   NSUInteger      i;
   NSUInteger      white;
   NSUInteger      y;

   center = pixelAt( bitmap, x * TILE + TILE / 2, H / 2);
   if( center[ 0] < 40 || center[ 0] > 60 ||
       center[ 1] < 40 || center[ 1] > 60 ||
       center[ 2] < 40 || center[ 2] > 60)
   {
      fprintf( stderr, "aex-kitchensink: stroke center is %u,%u,%u\n",
                      center[ 0], center[ 1], center[ 2]);
      return( 1);
   }

   white = 0;
   for( y = 0; y < H; y++)
      for( i = 0; i < TILE; i++)
      {
         p = pixelAt( bitmap, x * TILE + i, y);
         if( p[ 0] > 200 && p[ 1] > 200 && p[ 2] > 200)
            white++;
      }

   if( white < 100)
   {
      fprintf( stderr, "aex-kitchensink: stroke white=%tu\n", white);
      return( 1);
   }
   return( 0);
}


static int   checkCopy( struct CGBitmap bitmap, NSUInteger x)
{
   unsigned char   *p;

   p = pixelAt( bitmap, x * TILE + TILE / 2, H / 2);
   if( p[ 2] < 250 || p[ 0] > 5 || p[ 1] > 5)
   {
      fprintf( stderr, "aex-kitchensink: copy is %u,%u,%u\n", p[ 0], p[ 1], p[ 2]);
      return( 1);
   }
   return( 0);
}


static int   checkBitmap( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   int             rc;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-kitchensink: bad readback bitmap\n");
      return( 1);
   }

   rc = 0;
   rc |= checkSolid( bitmap, 0);
   rc |= checkAlpha( bitmap, 1);
   rc |= checkLinear( bitmap, 2);
   rc |= checkRadial( bitmap, 3);
   rc |= checkImage( bitmap, 4);
   rc |= checkScissor( bitmap, 5);
   rc |= checkTransform( bitmap, 6);
   rc |= checkStroke( bitmap, 7);
   rc |= checkCopy( bitmap, 8);
   return( rc);
}


int   main( void)
{
   AexKitchenSinkDelegate   *delegate;
   UIApplication            *app;
   UIWindow                 *window;
   struct CGBitmap          bitmap;
   char                     *ppmFilename;
   NSUInteger               styleMask;
   int                      rc;

   ppmFilename = getenv( "UIOS_KITCHENSINK_PPM");
   if( ppmFilename && ! *ppmFilename)
      ppmFilename = NULL;

   app       = [UIApplication sharedInstance];
   styleMask = UIWindowStyleMaskDefault;
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleHidden, YES);

   window = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, W, H)
                      titleUTF8String:"aex-kitchensink"
                            styleMask:styleMask];
   if( ! window)
   {
      fprintf( stderr, "aex-kitchensink: could not create window\n");
      return( 1);
   }

   delegate = [[[AexKitchenSinkDelegate alloc] init] autorelease];
   [window setFrameDelegate:delegate];
   [app addWindow:window];

   [window processOneFrame:0.0001];

   rc     = 1;
   bitmap = [window screenshotBitmap];
   if( ! checkBitmap( bitmap))
      rc = 0;

   if( ppmFilename && ! rc)
   {
      if( writePPM( bitmap, ppmFilename))
      {
         fprintf( stderr, "aex-kitchensink: could not write %s\n", ppmFilename);
         rc = 1;
      }
   }
   CGBitmapDone( bitmap);

   [app terminate];
   return( rc);
}

#else

int   main( void)
{
   return( 0);
}

#endif
