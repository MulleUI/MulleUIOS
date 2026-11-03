#import <MulleUIOS/MulleUIOS.h>

#if defined( HAVE_INCLUDE_MULLE__AEX__GL) && ! defined( HAVE_IMPORT__MULLE_SDL) && ! defined( HAVE_IMPORT__MULLE_GLFW) && ! defined( HAVE_IMPORT__MULLE_CG_CAIRO)

#define W  32
#define H  32


enum
{
   ModeSubrect,
   ModeAlpha,
   ModeGradient
};


@interface AexNoClearDelegate : NSObject <UIWindowFrameDelegate>
{
   int   _mode;
}
- (void) setMode:(int) mode;
@end


@implementation AexNoClearDelegate

- (void) setMode:(int) mode
{
   _mode = mode;
}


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
   CGContext   *cgContext;
   CGRect      full;
   int         mode;

   MULLE_C_UNUSED( window);
   MULLE_C_UNUSED( info);

   cgContext = (CGContext *) context;
   full      = CGRectMake( 0.0, 0.0, W, H);
   mode      = _mode;

   CGContextFillRectWithColor( cgContext,
                               full,
                               CGColorMakeWithRGB( 0.0, 0.0, 1.0));

   switch( mode)
   {
   case ModeSubrect :
      CGContextFillRectWithColor( cgContext,
                                  CGRectMake( 0.0, 0.0, W / 2, H),
                                  CGColorMakeWithRGB( 1.0, 0.0, 0.0));
      break;

   case ModeAlpha :
      CGContextFillRectWithColor( cgContext,
                                  full,
                                  CGColorMakeWithRGBA( 1.0, 0.0, 0.0, 0.5));
      break;

   case ModeGradient :
      CGContextFillLinearGradient( cgContext,
                                   CGPointMake( 0.0, 0.0),
                                   CGColorMakeWithRGB( 1.0, 0.0, 0.0),
                                   CGPointMake( W, 0.0),
                                   CGColorMakeWithRGB( 0.0, 1.0, 0.0));
      CGContextBeginPath( cgContext);
      CGContextRect( cgContext, full);
      CGContextFill( cgContext);
      break;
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


static int   checkSubrect( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   NSUInteger      blue;
   NSUInteger      i;
   NSUInteger      n;
   NSUInteger      red;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-noclear: bad readback bitmap\n");
      return( 1);
   }

   blue = 0;
   red  = 0;
   n    = (NSUInteger) W * (NSUInteger) H;
   for( i = 0; i < n; i++)
   {
      unsigned char   *p;

      p = &pixels[ i * 4];
      if( p[ 0] > 200 && p[ 1] < 50 && p[ 2] < 50)
         red++;
      else if( p[ 2] > 200 && p[ 0] < 50 && p[ 1] < 50)
         blue++;
   }

   if( red < 400 || blue < 400)
   {
      fprintf( stderr, "aex-noclear: subrect red=%tu blue=%tu\n", red, blue);
      return( 1);
   }
   return( 0);
}


static int   checkAlpha( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   NSUInteger      i;
   NSUInteger      n;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-noclear: bad readback bitmap\n");
      return( 1);
   }

   n = (NSUInteger) W * (NSUInteger) H;
   for( i = 0; i < n; i++)
   {
      unsigned char   *p;

      p = &pixels[ i * 4];
      if( p[ 0] < 80 || p[ 0] > 200 ||
          p[ 1] > 40 ||
          p[ 2] < 80 || p[ 2] > 200)
      {
         fprintf( stderr, "aex-noclear: alpha pixel %tu is %u,%u,%u,%u\n",
                         i, p[ 0], p[ 1], p[ 2], p[ 3]);
         return( 1);
      }
   }
   return( 0);
}


static int   checkGradient( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   NSUInteger      blue;
   NSUInteger      green;
   NSUInteger      i;
   NSUInteger      n;
   NSUInteger      red;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-noclear: bad readback bitmap\n");
      return( 1);
   }

   blue  = 0;
   green = 0;
   red   = 0;
   n     = (NSUInteger) W * (NSUInteger) H;
   for( i = 0; i < n; i++)
   {
      unsigned char   *p;

      p = &pixels[ i * 4];
      if( p[ 2] > p[ 0] && p[ 2] > p[ 1])
         blue++;
      else if( p[ 0] > p[ 1])
         red++;
      else if( p[ 1] > p[ 0])
         green++;
   }

   if( blue > 0 || red < 100 || green < 100)
   {
      fprintf( stderr, "aex-noclear: gradient red=%tu green=%tu blue=%tu\n",
                      red, green, blue);
      return( 1);
   }
   return( 0);
}


static int   checkBitmap( struct CGBitmap bitmap, int mode)
{
   if( mode == ModeSubrect)
      return( checkSubrect( bitmap));
   if( mode == ModeAlpha)
      return( checkAlpha( bitmap));
   return( checkGradient( bitmap));
}


int   main( void)
{
   AexNoClearDelegate   *delegate;
   UIApplication        *app;
   UIWindow             *window;
   struct CGBitmap      bitmap;
   NSUInteger           styleMask;
   int                  mode;
   int                  rc;

   app       = [UIApplication sharedInstance];
   styleMask = UIWindowStyleMaskDefault;
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleHidden, YES);

   window = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, W, H)
                      titleUTF8String:"aex-noclear"
                            styleMask:styleMask];
   if( ! window)
   {
      fprintf( stderr, "aex-noclear: could not create window\n");
      return( 1);
   }

   delegate = [[[AexNoClearDelegate alloc] init] autorelease];
   [window setFrameDelegate:delegate];
   [app addWindow:window];

   rc = 0;
   for( mode = ModeSubrect; mode <= ModeGradient; mode++)
   {
      [delegate setMode:mode];
      [window processOneFrame:0.0001];

      bitmap = [window screenshotBitmap];
      if( checkBitmap( bitmap, mode))
      {
         CGBitmapDone( bitmap);
         rc = 1;
         break;
      }
      CGBitmapDone( bitmap);
   }

   [app terminate];
   return( rc);
}

#else

int   main( void)
{
   return( 0);
}

#endif
