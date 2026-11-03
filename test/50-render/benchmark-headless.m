#import <MulleUIOS/MulleUIOS.h>

#include <stdio.h>
#include <stdlib.h>
#include <sys/time.h>

#define W       512
#define H       512

#if defined( HAVE_INCLUDE_MULLE__AEX__GL)
# define BENCH_NAME "aex-gl"
#elif defined( HAVE_IMPORT__MULLE_CG_CAIRO)
# define BENCH_NAME "cairo"
#else
# define BENCH_NAME "other"
#endif


static int   env_int( char *name, int fallback)
{
   char   *s;

   s = getenv( name);
   return( s && *s ? atoi( s) : fallback);
}


static double   now_seconds( void)
{
   struct timeval   tv;

   gettimeofday( &tv, NULL);
   return( (double) tv.tv_sec + (double) tv.tv_usec / 1000000.0);
}


static int   compare_double( void const *a, void const *b)
{
   double   x;
   double   y;

   x = *(double const *) a;
   y = *(double const *) b;
   return( x < y ? -1 : x > y);
}


static void   draw_scene( CGContext *context, int frame, int shapes, int frames, int background)
{
   static int   frame_count;
   int         i;
   CGFloat     t;
   CGRect      r;
   CACircle    c;

   if( background)
      CGContextFillRectWithColor( context,
                                  CGRectMake( 0.0, 0.0, W, H),
                                  CGColorMakeWithRGB( 0.08, 0.10, 0.14));

   t = (CGFloat) (frame_count++ % frames) / (CGFloat) frames;
   for( i = 0; i < shapes; i++)
   {
      CGFloat   f;
      CGFloat   x;
      CGFloat   y;

      f = (CGFloat) i / (CGFloat) shapes;
      x = 8.0 + (CGFloat) (i % 32) * 15.25;
      y = 8.0 + (CGFloat) ((i * 7) % 32) * 15.25;

      r = CGRectMake( x, y, 11.0, 11.0);
      CGContextFillRoundedRectWithColor( context,
                                         r,
                                         2.0 + 2.0 * f,
                                         CGColorMakeWithRGB( 0.2 + 0.7 * f,
                                                             0.3 + 0.5 * (1.0 - f),
                                                             0.4 + 0.4 * t));

      c = CACircleMake( x + 5.5, y + 5.5, 2.0 + 3.0 * f);
      CGContextFillCircleWithColor( context,
                                    c,
                                    CGColorMakeWithRGB( 0.9 - 0.5 * f,
                                                        0.2 + 0.6 * t,
                                                        0.3 + 0.4 * f));

      CGContextStrokeCircleWithColor( context,
                                      c,
                                      0.75,
                                      CGColorMakeWithRGB( 0.95, 0.95, 0.95));

      if( (i & 3) == 0)
      {
         CGContextFillLinearGradient( context,
                                      CGPointMake( x, y),
                                      CGColorMakeWithRGB( 0.9, 0.2, 0.1),
                                      CGPointMake( x + 11.0, y + 11.0),
                                      CGColorMakeWithRGB( 0.1, 0.3, 0.9));
         CGContextBeginPath( context);
         CGContextRect( context, r);
         CGContextFill( context);
      }
   }
}


@interface BenchmarkDelegate : NSObject <UIWindowFrameDelegate>
{
   int   _frames;
   int   _shapes;
   int   _background;
}
@end


@implementation BenchmarkDelegate

- (instancetype) initWithShapes:(int) shapes
                         frames:(int) frames
                     background:(int) background
{
   self        = [super init];
   _shapes     = shapes;
   _frames     = frames;
   _background = background;
   return( self);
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
   MULLE_C_UNUSED( window);
   MULLE_C_UNUSED( info);

   draw_scene( (CGContext *) context, 0, _shapes, _frames, _background);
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


int   main( void)
{
   BenchmarkDelegate   *delegate;
   UIApplication       *app;
   UIWindow            *window;
   NSUInteger          styleMask;
   double              *times;
   double              started;
   double              elapsed;
   double              first;
   double              median;
   double              total;
   int                 background;
   int                 frames;
   int                 i;
   int                 shapes;
   int                 warmup;

   frames = env_int( "UIOS_BENCH_FRAMES", 120);
   shapes = env_int( "UIOS_BENCH_SHAPES", 64);
   warmup     = env_int( "UIOS_BENCH_WARMUP", 20);
   background = env_int( "UIOS_BENCH_BACKGROUND", 0);
   if( frames < 1)
      frames = 1;
   if( shapes < 0)
      shapes = 0;
   if( warmup < 0)
      warmup = 0;

   times = calloc( (size_t) frames, sizeof( double));
   if( ! times)
      return( 1);

#ifdef HAVE_IMPORT__MULLE_CG_CAIRO
   [UIWindow setOSGraphicsContextClass:[CGCairoGraphicsContext class]];
#endif

   app       = [UIApplication sharedInstance];
   styleMask = UIWindowStyleMaskNonRetained;
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleHidden, YES);

   window = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, W, H)
                      titleUTF8String:"headless-benchmark"
                            styleMask:styleMask];
   if( ! window)
   {
      fprintf( stderr, "could not create window\n");
      return( 1);
   }

   delegate = [[[BenchmarkDelegate alloc] initWithShapes:shapes
                                                  frames:frames
                                              background:background] autorelease];
   [window setFrameDelegate:delegate];
   [app addWindow:window];

   for( i = 0; i < warmup; i++)
      [window processOneFrame:0.0];

   started = now_seconds();
   for( i = 0; i < frames; i++)
   {
      double   frame_started;

      frame_started = now_seconds();
      [window processOneFrame:0.0];
      times[ i] = now_seconds() - frame_started;
   }
   elapsed = now_seconds() - started;

   first  = times[ 0];
   total  = 0.0;
   for( i = 0; i < frames; i++)
      total += times[ i];
   qsort( times, (size_t) frames, sizeof( double), compare_double);
   median = times[ frames / 2];

   printf( "backend=%s\n", BENCH_NAME);
   printf( "size=%dx%d shapes=%d frames=%d warmup=%d background=%d\n",
           W, H, shapes, frames, warmup, background);
   printf( "first_frame_ms=%.3f\n", first * 1000.0);
   printf( "median_frame_ms=%.3f\n", median * 1000.0);
   printf( "min_frame_ms=%.3f\n", times[ 0] * 1000.0);
   printf( "max_frame_ms=%.3f\n", times[ frames - 1] * 1000.0);
   printf( "total_ms=%.3f\n", elapsed * 1000.0);
   printf( "ms_per_frame=%.3f\n", elapsed * 1000.0 / (double) frames);
   printf( "shapes_per_second=%.1f\n",
           (double) shapes * (double) frames / elapsed);

   free( times);
   [app terminate];
   return( 0);
}
