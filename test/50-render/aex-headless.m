#import <MulleUIOS/MulleUIOS.h>

#if defined( HAVE_INCLUDE_MULLE__AEX__GL) && ! defined( HAVE_IMPORT__MULLE_SDL) && ! defined( HAVE_IMPORT__MULLE_GLFW) && ! defined( HAVE_IMPORT__MULLE_CG_CAIRO)

#include <mulle-aex-gl/gl_es2_impl.h>

#define W  32
#define H  32


@interface AexHeadlessDelegate : NSObject <UIWindowFrameDelegate>
@end


@implementation AexHeadlessDelegate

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
   MULLE_C_UNUSED( window);
   MULLE_C_UNUSED( info);

   /* The first two fills are both full-view clears. Only the red clear and
    * the green square drawn afterwards may remain visible. */
   CGContextFillRectWithColor( (CGContext *) context,
                               CGRectMake( 0.0, 0.0, W, H),
                               CGColorMakeWithRGB( 0.0, 0.0, 1.0));
   CGContextFillRectWithColor( (CGContext *) context,
                               CGRectMake( 0.0, 0.0, W, H),
                               CGColorMakeWithRGB( 1.0, 0.0, 0.0));
   CGContextFillRectWithColor( (CGContext *) context,
                               CGRectMake( 12.0, 12.0, 8.0, 8.0),
                               CGColorMakeWithRGB( 0.0, 1.0, 0.0));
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


static int   checkStencil( void)
{
   gl_es2_int   bits;

   bits = -1;
   aex_gl_es2_GetIntegerv( GL_ES2_STENCIL_BITS, &bits);
   if( bits != 16)
   {
      fprintf( stderr, "aex-headless: stencil bits %d\n", (int) bits);
      return( 1);
   }

   if( aex_gl_es2_GetError() != GL_ES2_NO_ERROR)
   {
      fprintf( stderr, "aex-headless: glGetError failed after clear\n");
      return( 1);
   }
   return( 0);
}


static int   checkPattern( struct CGBitmap bitmap)
{
   unsigned char   *pixels;
   NSUInteger      i;
   NSUInteger      n;
   NSUInteger      green;
   NSUInteger      red;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-headless: bad readback bitmap\n");
      return( 1);
   }

   green = 0;
   red   = 0;
   n     = (NSUInteger) W * (NSUInteger) H;
   for( i = 0; i < n; i++)
   {
      unsigned char   *p;

      p = &pixels[ i * 4];
      if( p[ 2] > p[ 0] && p[ 2] > p[ 1])
      {
         fprintf( stderr, "aex-headless: blue pixel %tu is %u,%u,%u,%u\n",
                         i, p[ 0], p[ 1], p[ 2], p[ 3]);
         return( 1);
      }
      if( p[ 1] > p[ 0] && p[ 1] > p[ 2])
         green++;
      else
         red++;
   }

   if( green < 36 || green > 100 || red < 900)
   {
      fprintf( stderr, "aex-headless: red=%tu green=%tu\n", red, green);
      return( 1);
   }
   return( 0);
}


int   main( void)
{
   AexHeadlessDelegate   *delegate;
   UIApplication         *app;
   UIWindow              *window;
   struct CGBitmap       bitmap;
   NSUInteger            styleMask;
   int                   rc;

   app       = [UIApplication sharedInstance];
   styleMask = UIWindowStyleMaskDefault;
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleHidden, YES);

   window = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, W, H)
                      titleUTF8String:"aex-headless"
                            styleMask:styleMask];
   if( ! window)
   {
      fprintf( stderr, "aex-headless: could not create window\n");
      return( 1);
   }

   delegate = [[[AexHeadlessDelegate alloc] init] autorelease];
   [window setFrameDelegate:delegate];
   [app addWindow:window];

   [window processOneFrame:0.0001];

   rc    = 1;
   bitmap = [window screenshotBitmap];
   if( ! checkPattern( bitmap))
      rc = 0;
   if( checkStencil())
      rc = 1;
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
