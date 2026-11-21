#import <MulleUIOS/MulleUIOS.h>

#if (defined( HAVE_INCLUDE_MULLE__AEX__GL) && ! defined( HAVE_IMPORT__MULLE_SDL) && ! defined( HAVE_IMPORT__MULLE_GLFW) && ! defined( HAVE_IMPORT__MULLE_CG_CAIRO)) || defined( HAVE_IMPORT__MULLE_CG_CAIRO)

#include <math.h>
#include <stdio.h>
#include <sys/time.h>


static double   now_seconds( void)
{
   struct timeval   tv;

   gettimeofday( &tv, NULL);
   return( (double) tv.tv_sec + (double) tv.tv_usec / 1000000.0);
}


int   main( void)
{
   UIApplication   *app;
   double          elapsed;
   double          started;

   app     = [UIApplication sharedInstance];
   started = now_seconds();
   [app os_waitEventsWithTimeout:INFINITY];
   elapsed = now_seconds() - started;
   [app terminate];

   if( elapsed < 0.010)
   {
      fprintf( stderr, "headless-idle-wait: infinite wait returned immediately (%.6fs)\n",
                       elapsed);
      return( 1);
   }
   return( 0);
}

#else

int   main( void)
{
   return( 0);
}

#endif
