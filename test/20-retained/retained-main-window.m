#import <MulleUIOS/MulleUIOS.h>


int   main( void)
{
   UIApplication   *app;
   UIWindow        *window;
   NSUInteger      styleMask;

   styleMask = UIWindowStyleMaskDefault;
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleRetained, NO);
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleRetainedOnMainThread, YES);
   styleMask = UIWindowStyleMaskBySetting( styleMask, UIWindowStyleHidden, YES);

   app    = [UIApplication sharedInstance];
   window = [UIWindow windowWithFrame:CGRectMake( 0, 0, 32, 32)
                      titleUTF8String:"retained-main"
                            styleMask:styleMask];
   if( ! window)
   {
      fprintf( stderr, "retained-main: windowWithFrame: failed\n");
      return( 1);
   }

   [app addWindow:window];
   [app terminate];

   return( 0);
}
