#define _GNU_SOURCE

#include "include.h"

#import <MulleGraphics/MulleGraphics.h>

//
// CAIRO BACKEND KNOWN DIFFERENCE (2026-10-28)
//
// This golden .stdout was produced by the NanoVG/GLFW backend, which uses
// fontstash/stb_truetype and its bundled font. With Cairo/FreeType the
// single-line "VfL" result is identical (24 x 12), but the longest multi-line
// string measures differently:
//
//   Cairo:  Multi-line vbounds: -32 0.55 63 44
//   Golden: Multi-line vbounds: -31 0.55 61.5 44
//
// This is a font-rasterizer metric difference, not a layout failure. Do not
// update this .stdout with the Cairo numbers. Fix or normalize the text
// metrics in the Cairo backend if exact cross-backend output is required.
//

int   main( void)
{
   CATextLayer       *layer;
   CGLayoutContext   *context;
   CGSize            textSize;
   CGRect            vbounds;
   
   layer   = [CATextLayer instance];
   context = [CGLayoutContext instance];
   
   [layer setFrame:CGRectMake( 0, 0, 200, 100)];
   [layer setFontPixelSize:16.0f];
   [layer prepareLayoutContext:context];
   
   printf( "=== Size to Fit ===\n");
   
   // Single line
   [layer setTextUTF8String:"VfL"];
   vbounds = [layer visualBoundsWithContext:context];
   printf( "\"VfL\" vbounds: %s\n", CGRectUTF8String( vbounds));
   printf( "\"VfL\" size: %g x %g\n", vbounds.size.width, vbounds.size.height);
   
   // Multi-line
   [layer setTextUTF8String:"VfL\nBochum\n1848"];
   vbounds = [layer visualBoundsWithContext:context];
   printf( "Multi-line vbounds: %s\n", CGRectUTF8String( vbounds));
   printf( "Multi-line size: %g x %g\n", vbounds.size.width, vbounds.size.height);
   
   return( 0);
}
