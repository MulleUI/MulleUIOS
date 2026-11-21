#import <MulleUIOS/MulleUIOS.h>

#ifdef HAVE_IMPORT__MULLE_CG_CAIRO

#include <stdio.h>

#define W  32
#define H  32


static int   checkFutureMethods( void)
{
   static SEL   methods[] = {
      @selector( setViewport:),
      @selector( viewport),
      @selector( suspendRender),
      @selector( flushRender),
      @selector( resumeRender),
      @selector( changeRender:),
      @selector( reset),
      @selector( gpuTextureForImageID:),
      @selector( readFramebufferBitmap:framebufferBitmapType:allocator:),
      @selector( RGBABytesBitmapOfImage:allocator:),
      @selector( resolveMultiSampleImage:),
      @selector( barrier),
      @selector( framebufferBitmap),
      @selector( clearFramebufferBits:color:),
      @selector( bindGPUFramebuffer:),
      @selector( bindDefaultGPUFramebuffer),
      @selector( bindImage:toTextureUnit:),
      @selector( framebufferBitsWithColorBit:),
      @selector( bitmapSizeOfFramebuffer:)
   };
   Class        classes[] = { [CGCairoGraphicsContext class], [CGCairoBitmapContext class] };
   Class        cls;
   size_t       i;
   size_t       j;

   for( i = 0; i < sizeof( classes) / sizeof( classes[ 0]); i++)
   {
      cls = classes[ i];
      if( ![cls respondsToSelector:@selector( supportsAntiAliasing)])
      {
         fprintf( stderr, "cairo-default-context: class lacks +supportsAntiAliasing\n");
         return( 1);
      }

      for( j = 0; j < sizeof( methods) / sizeof( methods[ 0]); j++)
         if( ![cls instancesRespondToSelector:methods[ j]])
         {
            fprintf( stderr, "cairo-default-context: class lacks a future method\n");
            return( 1);
         }
   }
   return( 0);
}


int   main( void)
{
   UIApplication             *app;
   UIWindow                  *defaultWindow;
   UIWindow                  *window;
   struct CGBitmap           bitmap;
   Class                     contextClass;
   NSUInteger                styleMask;

   if( checkFutureMethods())
      return( 1);

   contextClass = [UIWindow osGraphicsContextClass];
   if( contextClass != [CGCairoGraphicsContext class])
   {
      fprintf( stderr, "cairo-default-context: default class is not CGCairoGraphicsContext\n");
      return( 1);
   }

   app           = [UIApplication sharedInstance];
   defaultWindow = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, W, H)
                              titleUTF8String:"cairo-default-context"
                                    styleMask:UIWindowStyleMaskDefault];
   if( ! defaultWindow)
   {
      fprintf( stderr, "cairo-default-context: could not create default window\n");
      return( 1);
   }

   styleMask = UIWindowStyleMaskDefault & ~UIWindowStyleRetained;
   window    = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, W, H)
                          titleUTF8String:"cairo-default-context"
                                styleMask:styleMask];
   if( ! window)
   {
      fprintf( stderr, "cairo-default-context: could not create render window\n");
      return( 1);
   }

   [app addWindow:window];
   [window processOneFrame:0.0001];

   bitmap = [window screenshotBitmap];
   if( ! bitmap.bytes ||
       bitmap.info.size.width != W ||
       bitmap.info.size.height != H)
   {
      fprintf( stderr, "cairo-default-context: could not render window\n");
      return( 1);
   }
   CGBitmapDone( bitmap);

   [app terminate];
   return( 0);
}

#else

int   main( void)
{
   return( 0);
}

#endif
