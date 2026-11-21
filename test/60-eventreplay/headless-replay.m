#import <MulleUIOS/MulleUIOS.h>
#import <MulleUIApplication/UIEventPlayer.h>
#import <MulleUIApplication/UINullOSWindow.h>
#import <MulleUIApplication/UINullWindow.h>

#include <stdio.h>
#include <sys/time.h>


static double   now_seconds( void)
{
   struct timeval   tv;

   gettimeofday( &tv, NULL);
   return( (double) tv.tv_sec + (double) tv.tv_usec / 1000000.0);
}


@interface ReplayProbe : NSObject <UIEventReceiver>
{
   NSUInteger   _count;
   NSUInteger   _lastType;
   double       _firstTime;
   double       _lastTime;
}
- (NSUInteger) count;
- (NSUInteger) lastType;
- (double) firstTime;
- (double) lastTime;
@end

@implementation ReplayProbe

- (NSUInteger) count { return( _count); }
- (NSUInteger) lastType { return( _lastType); }
- (double) firstTime { return( _firstTime); }
- (double) lastTime { return( _lastTime); }

- (void) receiveRetainedEvent:(UIEvent *) event
{
   double   now;

   now = now_seconds();
   if( ! _count)
      _firstTime = now;
   _lastTime = now;
   _count++;
   _lastType = (NSUInteger) [event eventType];
   [event release];
}

- (UIWindowEvent *) handleWindowEvent:(UIWindowEvent *) event
{
   return( event);
}

@end


int   main( void)
{
   UIApplication    *app;
   UINullWindow     *window;
   UINullOSWindow   *osWindow;
   UIEventPlayer    *player;
   ReplayProbe      *probe;
   double           started;
   double           span;

   app     = [UIApplication sharedInstance];
   probe   = [[[ReplayProbe alloc] init] autorelease];

   osWindow = [UINullOSWindow instance];
   [osWindow setEventsReceiver:probe];
   window = [[[UINullWindow alloc] initWithOSWindow:osWindow] autorelease];
   [app addWindow:window];

   //
   // First event is the "window 0" selector, so five events follow. The
   // 1.25s terminate keeps the loop running long enough to prove the timer
   // chain advances through the idle INFINITY wait of the headless window.
   //
   player = [UIEventPlayer instance];
   if( ![player loadScriptWithUTF8String:
            "window 0\n"
            "0.0 mouseMove x=10 y=10\n"
            "0.25 mouseDown button=Left x=10 y=10\n"
            "0.5 mouseUp button=Left x=10 y=10\n"
            "0.75 keyDown key=A\n"
            "1.0 unicode text=X\n"
            "1.25 terminate\n"])
      return( 1);

   [player setStopAction:UIEventPlayerTerminates];
   [app setEventPlayer:player];
   [player startPlayback];

   started = now_seconds();
   while( [app runLoopIteration] && [app numberOfWindows] > 0)
   {
      if( now_seconds() - started > 3.0)
      {
         fprintf( stderr, "replay: timeout\n");
         return( 2);
      }
   }
   span = [probe lastTime] - [probe firstTime];
   fprintf( stderr, "replay: %lu events, span %.3fs\n",
                    (unsigned long) [probe count], span);
   if( [probe count] != 5)
      return( 3);
   if( span < 0.8 || span > 1.4)
      return( 4);
   return( 0);
}
