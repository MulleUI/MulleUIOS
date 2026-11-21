#define _GNU_SOURCE

#import "import-private.h"

#if defined( __has_include)
# if __has_include( <mulle-aex-gl/gl_es2_impl.h>)
#  include <mulle-aex-gl/gl_es2_impl.h>
#  define HAVE_MULLE_AEX_GL 1
# endif
#endif

#if defined( MULLE_CG_USE_AEX_GL) && defined( HAVE_MULLE_AEX_GL)

#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define W      320
#define H      240
#define GAP    16
#define MARGIN 16
#define LABEL  28
#define CW     (W * 2 + GAP + MARGIN * 2)
#define CH     (H + LABEL + MARGIN * 2)

static float   s_rawVertices[] =
{
   -1.0f, -1.0f, 0.0f,
    3.0f, -1.0f, 0.0f,
   -1.0f,  3.0f, 0.0f
};

static char   s_rawVertexSource[] =
   "attribute vec3 vert;\n"
   "varying vec2 fragTexCoord;\n"
   "void main() {\n"
   "   fragTexCoord = vert.xy * 0.5 + 0.5;\n"
   "   gl_Position  = vec4( vert, 1.0);\n"
   "}\n";

static char   s_rawFragmentSource[] =
   "precision mediump float;\n"
   "varying vec2 fragTexCoord;\n"
   "void main() {\n"
   "   float bands = 0.5 + 0.5 * sin( (fragTexCoord.x + fragTexCoord.y) * 20.0);\n"
   "   vec3  color = mix( vec3( 0.04, 0.18, 0.40),\n"
   "                      vec3( 0.95, 0.42, 0.12), bands);\n"
   "   color *= 0.45 + 0.55 * fragTexCoord.y;\n"
   "   gl_FragColor = vec4( color, 1.0);\n"
   "}\n";

static char   s_filterVertexSource[] =
   "attribute vec3 vert;\n"
   "varying vec2 fragTexCoord;\n"
   "void main() {\n"
   "   fragTexCoord = vert.xy * 0.5 + 0.5;\n"
   "   gl_Position  = vec4( vert, 1);\n"
   "}\n";

static char   s_filterFragmentSource[] =
   "precision mediump float;\n"
   "uniform sampler2D u_tex0;\n"
   "varying vec2 fragTexCoord;\n"
   "void main() {\n"
   "   vec2  uv = fragTexCoord;\n"
   "   vec2  d  = uv - 0.5;\n"
   "   float r  = texture2D( u_tex0, uv + d * 0.015).r;\n"
   "   float g  = texture2D( u_tex0, uv).g;\n"
   "   float b  = texture2D( u_tex0, uv - d * 0.015).b;\n"
   "   float vignette = 1.0 - smoothstep( 0.30, 0.72, length( d));\n"
   "   gl_FragColor = vec4( vec3( r, g, b) * vignette, 1.0);\n"
   "}\n";

static struct CGShaderUTF8Sources   s_rawSources =
{
   "raw-gradient",
   s_rawVertexSource,
   s_rawFragmentSource,
   NULL,
   NULL
};

static struct CGShaderUTF8Sources   s_filterSources =
{
   "split-vignette",
   s_filterVertexSource,
   s_filterFragmentSource,
   NULL,
   NULL
};

struct DemoState
{
   CGFontID     fontID;
   GLint        rawVertexLocation;
   GLuint       rawVBO;
   CGShaderID   rawShader;
};

struct ComparisonInfo
{
   CGFontID   fontID;
   CGImage    *filtered;
   CGImage    *scene;
};

static void   drawScene( CGContext *context, CGSize size, void *userinfo)
{
   struct DemoState   *state;
   GLuint             program;

   state   = userinfo;
   program = (GLuint) (uintptr_t) state->rawShader;

   CGContextSetupForEffectRender( context);

   glUseProgram( program);

   glBindBuffer( GL_ARRAY_BUFFER, state->rawVBO);
   glVertexAttribPointer( (GLuint) state->rawVertexLocation,
                          3, GL_FLOAT, GL_FALSE, 0, (void *) 0);
   glEnableVertexAttribArray( (GLuint) state->rawVertexLocation);
   glDrawArrays( GL_TRIANGLES, 0, 3);
   glDisableVertexAttribArray( (GLuint) state->rawVertexLocation);
   glBindBuffer( GL_ARRAY_BUFFER, 0);
   glUseProgram( 0);

   CGContextBeginPath( context);
   CGContextRect( context, CGRectMake( 24.0, 24.0, size.width - 48.0, 84.0));
   CGContextFillColor( context, CGColorMakeWithRGBA( 0.0, 0.0, 0.0, 0.28));
   CGContextFill( context);

   CGContextBeginPath( context);
   CGContextCircle( context,
                    CACircleMakeWithCenterAndRadius( CGPointMake( size.width * 0.74,
                                                                 size.height * 0.63),
                                                    42.0));
   CGContextStrokeColor( context, CGColorMakeWithRGB( 1.0, 1.0, 1.0));
   CGContextStrokeWidth( context, 5.0);
   CGContextStroke( context);

   CGContextFontFaceId( context, state->fontID);
   CGContextTextColor( context, CGColorMakeWithRGB( 1.0, 1.0, 1.0));
   CGContextFontSize( context, 28.0);
   CGContextText( context, CGPointMake( 36.0, 58.0), "raw GL", (size_t) -1);
   CGContextFontSize( context, 18.0);
   CGContextText( context, CGPointMake( 36.0, 86.0), "NanoVG overlay", (size_t) -1);
}


static void   drawComparison( CGContext *context, CGSize size, void *userinfo)
{
   struct ComparisonInfo   *info;
   CGDrawableOptions       options;
   CGRect                  leftRect;
   CGRect                  rightRect;

   MULLE_C_UNUSED( size);

   info      = userinfo;
   options   = CGDrawableOptionsMakeScaleToFit();
   leftRect  = CGRectMake( MARGIN, MARGIN + LABEL, W, H);
   rightRect = CGRectMake( MARGIN + W + GAP, MARGIN + LABEL, W, H);

   [info->scene drawRect:leftRect
                 options:&options
                 context:context];
   [info->filtered drawRect:rightRect
                    options:&options
                    context:context];

   CGContextFontFaceId( context, info->fontID);
   CGContextFontSize( context, 16.0);
   CGContextTextColor( context, CGColorMakeWithRGB( 0.85, 0.90, 1.0));
   CGContextText( context, CGPointMake( leftRect.origin.x, MARGIN + 18.0),
                  "raw GL + NanoVG", (size_t) -1);
   CGContextText( context, CGPointMake( rightRect.origin.x, MARGIN + 18.0),
                  "one shader pass", (size_t) -1);
}


static int   initRawGL( CGContext *context, struct DemoState *state)
{
   GLint   location;

   state->rawShader = [context compileShaderWithShaderSources:&s_rawSources];
   CGContextCheckBackendError( context, "after raw shader compile");
   if( ! state->rawShader)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: could not compile raw shader\n");
      return( 1);
   }

   location = glGetAttribLocation( (GLuint) (uintptr_t) state->rawShader, "vert");
   CGContextCheckBackendError( context, "after glGetAttribLocation");
   if( location < 0)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: shader attribute 'vert' missing\n");
      return( 1);
   }
   state->rawVertexLocation = location;

   glGenBuffers( 1, &state->rawVBO);
   CGContextCheckBackendError( context, "after glGenBuffers");
   if( ! state->rawVBO)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: could not create VBO\n");
      return( 1);
   }

   glBindBuffer( GL_ARRAY_BUFFER, state->rawVBO);
   glBufferData( GL_ARRAY_BUFFER,
                 sizeof( s_rawVertices), s_rawVertices, GL_STATIC_DRAW);
   glBindBuffer( GL_ARRAY_BUFFER, 0);
   CGContextCheckBackendError( context, "after raw VBO setup");
   return( 0);
}


static int   checkScene( struct CGBitmap bitmap)
{
   unsigned char   *p;
   unsigned char   *pixels;
   NSUInteger      x, y, colored, white;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != W || bitmap.info.size.height != H)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: bad scene bitmap\n");
      return( 1);
   }

   colored = 0;
   white   = 0;
   for( y = 0; y < H; y++)
      for( x = 0; x < W; x++)
      {
         p = &pixels[ (y * W + x) * 4];
         if( p[ 0] > 32 || p[ 1] > 32 || p[ 2] > 32)
            colored++;
         if( p[ 0] > 220 && p[ 1] > 220 && p[ 2] > 220)
            white++;
      }

   if( colored < (W * H) * 3 / 4)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: only %lu colored pixels\n",
                      (unsigned long) colored);
      return( 1);
   }

   if( white < 20)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: only %lu white overlay pixels\n",
                      (unsigned long) white);
      return( 1);
   }

   fprintf( stderr, "aex-gl-nanovg-filter: scene colored=%lu white=%lu\n",
                   (unsigned long) colored, (unsigned long) white);
   return( 0);
}


static int   checkComparison( struct CGBitmap bitmap)
{
   unsigned char   *left;
   unsigned char   *pixels;
   unsigned char   *right;
   NSUInteger      x, y, diff, leftColored, rightColored;

   pixels = bitmap.bytes;
   if( ! pixels || bitmap.info.size.width != CW || bitmap.info.size.height != CH)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: bad comparison bitmap\n");
      return( 1);
   }

   diff         = 0;
   leftColored  = 0;
   rightColored = 0;
   for( y = 0; y < H; y++)
      for( x = 0; x < W; x++)
      {
         left  = &pixels[ ((MARGIN + LABEL + y) * CW + (MARGIN + x)) * 4];
         right = &pixels[ ((MARGIN + LABEL + y) * CW +
                           (MARGIN + W + GAP + x)) * 4];

         if( abs( (int) left[ 0] - (int) right[ 0]) +
             abs( (int) left[ 1] - (int) right[ 1]) +
             abs( (int) left[ 2] - (int) right[ 2]) > 12)
            diff++;

         if( left[ 0] > 32 || left[ 1] > 32 || left[ 2] > 32)
            leftColored++;
         if( right[ 0] > 32 || right[ 1] > 32 || right[ 2] > 32)
            rightColored++;
      }

   if( leftColored < (W * H) / 2 || rightColored < (W * H) / 2)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: empty comparison half\n");
      return( 1);
   }

   if( diff < (W * H) / 20)
   {
      fprintf( stderr, "aex-gl-nanovg-filter: only %lu changed pixels\n",
                      (unsigned long) diff);
      return( 1);
   }

   fprintf( stderr, "aex-gl-nanovg-filter: comparison diff=%lu\n",
                   (unsigned long) diff);
   return( 0);
}


@interface AexGLNanoVGFilterOSWindow : NSObject <UIOSGraphicsContext>
@end


@implementation AexGLNanoVGFilterOSWindow

- (UIGraphicsBackend) backend
{
   return( UIGraphicsBackendGLES2);
}


- (NSInteger) shareID
{
   return( 1);
}


- (NSThread *) activeThread
{
   return( [NSThread currentThread]);
}


- (void) os_activateGraphicsContext
{
   aex_gl_es2_context_init( 32, 16, 32, W, H);
}


- (void) os_deactivateGraphicsContext
{
}

@end


int   main( int argc, char *argv[])
{
   AexGLNanoVGFilterOSWindow   *window;
   CGFramebuffer               *comparison;
   CGFramebuffer               *filtered;
   CGFramebuffer               *scene;
   CGContext                   *context;
   CGFontID                    font;
   CGShaderID                  filterShader;
   UIBitmapImage               *image;
   struct CGBitmap             bitmap;
   struct CGFrameInfo          frameInfo;
   struct ComparisonInfo       info;
   struct DemoState            state;
   int                         rc;

   rc = 1;
   window = nil;
   comparison = nil;
   @autoreleasepool
   {
      window = [AexGLNanoVGFilterOSWindow instance];
      [window os_activateGraphicsContext];

      context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                                      shareID:[window shareID]
                                                      options:UIGraphicsEdgeAntiAliasing |
                                                              UIGraphicsUseStencilStrokes] autorelease];
      if( ! context)
      {
         fprintf( stderr, "aex-gl-nanovg-filter: could not create CGContext\n");
         goto done;
      }

      memset( &state, 0, sizeof( state));

      frameInfo = CGFrameInfoFBMake( CGPixelSizeMake( W, H), 1.0, 1.0);
      [context beginRender:&frameInfo];
      {
         font = CGContextCreateFont( context, "sans", "Roboto-Regular.ttf");
         if( font == CGFontIDInvalid)
         {
            fprintf( stderr, "aex-gl-nanovg-filter: could not load font\n");
            goto end_render;
         }
         state.fontID = font;

         if( initRawGL( context, &state))
            goto end_render;

         filterShader = [context compileShaderWithShaderSources:&s_filterSources];
         CGContextCheckBackendError( context, "after filter shader compile");
         if( ! filterShader)
         {
            fprintf( stderr, "aex-gl-nanovg-filter: could not compile filter shader\n");
            goto end_render;
         }

         scene = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( W, H)
                                          backgroundColor:CGColorMakeWithRGB( 0.02, 0.02, 0.04)
                                             textureFlags:0
                                             drawFunction:drawScene
                                                 userInfo:&state
                                           nameUTF8String:"aex-gl-nanovg-scene"
                                                  context:context];
         if( ! scene)
         {
            fprintf( stderr, "aex-gl-nanovg-filter: could not create scene\n");
            goto end_render;
         }

         bitmap = [scene RGBABytesBitmap:NULL];
         if( checkScene( bitmap))
         {
            if( bitmap.allocator)
               mulle_allocator_free( bitmap.allocator, bitmap.bytes);
            goto end_render;
         }
         if( bitmap.allocator)
            mulle_allocator_free( bitmap.allocator, bitmap.bytes);

         filtered = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( W, H)
                                               textureFlags:0
                                                    context:context];
         if( ! filtered)
         {
            fprintf( stderr, "aex-gl-nanovg-filter: could not create target\n");
            goto end_render;
         }

         if( ! [context imageByRenderingImage:scene
                                  withShader:filterShader
                                    uniforms:NULL
                                       count:0
                                      target:filtered])
         {
            fprintf( stderr, "aex-gl-nanovg-filter: filter pass failed\n");
            goto end_render;
         }

         info.fontID   = font;
         info.scene    = scene;
         info.filtered = filtered;

         comparison = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( CW, CH)
                                               backgroundColor:CGColorMakeWithRGB( 0.06, 0.07, 0.09)
                                                  textureFlags:0
                                                  drawFunction:drawComparison
                                                      userInfo:&info
                                                nameUTF8String:"aex-gl-nanovg-filter"
                                                       context:context];
         if( ! comparison)
         {
            fprintf( stderr, "aex-gl-nanovg-filter: could not create comparison\n");
            goto end_render;
         }
      }
   end_render:
      [context endRender];

      if( ! comparison)
         goto done;

      bitmap = [comparison RGBABytesBitmap:NULL];
      if( checkComparison( bitmap))
      {
         if( bitmap.allocator)
            mulle_allocator_free( bitmap.allocator, bitmap.bytes);
         goto done;
      }

      image = [UIBitmapImage imageWithBitmap:bitmap
                                freeWhenDone:YES];
      if( ! [image writeToPNGUTF8String:"aex-gl-nanovg-filter.png"])
      {
         fprintf( stderr, "aex-gl-nanovg-filter: could not write PNG\n");
         goto done;
      }

      fprintf( stderr, "aex-gl-nanovg-filter: wrote aex-gl-nanovg-filter.png\n");
      rc = 0;

   done:
      [window os_deactivateGraphicsContext];
   }

   return( rc);
}

#else

int   main( int argc, char *argv[])
{
   return( 0);
}

#endif
