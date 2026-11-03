#import <MulleUIOS/MulleUIOS.h>

#include <stdio.h>

#if defined( HAVE_INCLUDE_MULLE__AEX__GL) && ! defined( HAVE_IMPORT__MULLE_SDL) && ! defined( HAVE_IMPORT__MULLE_GLFW) && ! defined( HAVE_IMPORT__MULLE_CG_CAIRO)

#include <mulle-aex-gl/gl_es2_impl.h>


static int   expectInt( char *name, gl_es2_enum pname, gl_es2_int expected)
{
   gl_es2_int   value;

   value = -1;
   aex_gl_es2_GetIntegerv( pname, &value);
   if( value != expected)
   {
      fprintf( stderr, "aex-gles-state: %s is %d, expected %d\n",
                      name, (int) value, (int) expected);
      return( 1);
   }
   return( 0);
}


static int   expectFloat( char *name, gl_es2_enum pname, gl_es2_float expected)
{
   gl_es2_float   value;

   value = -1.0f;
   aex_gl_es2_GetFloatv( pname, &value);
   if( value < expected - 0.001f || value > expected + 0.001f)
   {
      fprintf( stderr, "aex-gles-state: %s is %f, expected %f\n",
                      name, (double) value, (double) expected);
      return( 1);
   }
   return( 0);
}


static int   expectTextureInt( char *name, gl_es2_enum pname, gl_es2_int expected)
{
   gl_es2_int   value;

   value = -1;
   aex_gl_es2_GetTexParameteriv( GL_ES2_TEXTURE_2D, pname, &value);
   if( value != expected)
   {
      fprintf( stderr, "aex-gles-state: %s is %d, expected %d\n",
                      name, (int) value, (int) expected);
      return( 1);
   }
   return( 0);
}


static int   checkEnabled( gl_es2_enum cap, char *name, int enabled)
{
   if( aex_gl_es2_IsEnabled( cap) != (enabled ? GL_ES2_TRUE : GL_ES2_FALSE))
   {
      fprintf( stderr, "aex-gles-state: %s enable state is wrong\n", name);
      return( 1);
   }
   return( 0);
}


static int   checkError( char *where)
{
   gl_es2_enum   error;

   error = aex_gl_es2_GetError();
   if( error != GL_ES2_NO_ERROR)
   {
      fprintf( stderr, "aex-gles-state: %s returned error 0x%04x\n",
                      where, (unsigned int) error);
      return( 1);
   }
   return( 0);
}


int   main( void)
{
   gl_es2_int   viewport[ 4];
   gl_es2_int   value;
   gl_es2_uint  texture;
   int          rc;
   int          r;

   r = aex_gl_es2_context_init( 32, 16, 32, 32, 32);
   if( r)
   {
      fprintf( stderr, "aex-gles-state: context_init failed: %d\n", r);
      return( 1);
   }

   rc = 0;

   value = -1;
   aex_gl_es2_GetIntegerv( GL_ES2_MAX_VERTEX_ATTRIBS, &value);
   if( value < 4)
   {
      fprintf( stderr, "aex-gles-state: max vertex attribs %d\n", (int) value);
      rc = 1;
   }

   value = -1;
   aex_gl_es2_GetIntegerv( GL_ES2_MAX_TEXTURE_SIZE, &value);
   if( value < 64)
   {
      fprintf( stderr, "aex-gles-state: max texture size %d\n", (int) value);
      rc = 1;
   }

   viewport[ 0] = viewport[ 1] = -1;
   aex_gl_es2_GetIntegerv( GL_ES2_MAX_VIEWPORT_DIMS, viewport);
   if( viewport[ 0] < 64 || viewport[ 1] < 64)
   {
      fprintf( stderr, "aex-gles-state: max viewport %d,%d\n",
                      (int) viewport[ 0], (int) viewport[ 1]);
      rc = 1;
   }

   rc |= expectInt( "stencil bits", GL_ES2_STENCIL_BITS, 16);
   rc |= checkError( "limits");

   aex_gl_es2_GenTextures( 1, &texture);
   aex_gl_es2_BindTexture( GL_ES2_TEXTURE_2D, texture);

   aex_gl_es2_TexParameteri( GL_ES2_TEXTURE_2D, GL_ES2_TEXTURE_WRAP_S, GL_ES2_REPEAT);
   aex_gl_es2_TexParameteri( GL_ES2_TEXTURE_2D, GL_ES2_TEXTURE_WRAP_T, GL_ES2_MIRRORED_REPEAT);
   aex_gl_es2_TexParameteri( GL_ES2_TEXTURE_2D, GL_ES2_TEXTURE_MIN_FILTER, GL_ES2_NEAREST);
   aex_gl_es2_TexParameteri( GL_ES2_TEXTURE_2D, GL_ES2_TEXTURE_MAG_FILTER, GL_ES2_LINEAR);

   rc |= expectTextureInt( "texture wrap S", GL_ES2_TEXTURE_WRAP_S, GL_ES2_REPEAT);
   rc |= expectTextureInt( "texture wrap T", GL_ES2_TEXTURE_WRAP_T, GL_ES2_MIRRORED_REPEAT);
   rc |= expectTextureInt( "texture min filter", GL_ES2_TEXTURE_MIN_FILTER, GL_ES2_NEAREST);
   rc |= expectTextureInt( "texture mag filter", GL_ES2_TEXTURE_MAG_FILTER, GL_ES2_LINEAR);
   rc |= checkError( "texture parameters");

   aex_gl_es2_ActiveTexture( GL_ES2_TEXTURE0);
   rc |= expectInt( "active texture", GL_ES2_ACTIVE_TEXTURE, GL_ES2_TEXTURE0);

   aex_gl_es2_Enable( GL_ES2_BLEND);
   rc |= checkEnabled( GL_ES2_BLEND, "blend", 1);
   aex_gl_es2_Disable( GL_ES2_BLEND);
   rc |= checkEnabled( GL_ES2_BLEND, "blend", 0);

   aex_gl_es2_Enable( GL_ES2_DEPTH_TEST);
   rc |= checkEnabled( GL_ES2_DEPTH_TEST, "depth test", 1);
   aex_gl_es2_DepthFunc( GL_ES2_LEQUAL);
   aex_gl_es2_DepthMask( GL_ES2_FALSE);
   aex_gl_es2_DepthRangef( 0.25f, 0.75f);
   aex_gl_es2_ClearDepthf( 0.5f);
   aex_gl_es2_Disable( GL_ES2_DEPTH_TEST);
   rc |= checkEnabled( GL_ES2_DEPTH_TEST, "depth test", 0);

   aex_gl_es2_Enable( GL_ES2_STENCIL_TEST);
   rc |= checkEnabled( GL_ES2_STENCIL_TEST, "stencil test", 1);
   aex_gl_es2_StencilFunc( GL_ES2_EQUAL, 1, 0xFF);
   aex_gl_es2_StencilOp( GL_ES2_KEEP, GL_ES2_REPLACE, GL_ES2_INCR);
   aex_gl_es2_StencilMask( 0x0F);
   aex_gl_es2_ClearStencil( 3);
   rc |= expectInt( "stencil func", GL_ES2_STENCIL_FUNC, GL_ES2_EQUAL);
   rc |= expectInt( "stencil ref", GL_ES2_STENCIL_REF, 1);
   rc |= expectInt( "stencil value mask", GL_ES2_STENCIL_VALUE_MASK, 0xFF);
   rc |= expectInt( "stencil fail", GL_ES2_STENCIL_FAIL, GL_ES2_KEEP);
   rc |= expectInt( "stencil depth fail", GL_ES2_STENCIL_PASS_DEPTH_FAIL, GL_ES2_REPLACE);
   rc |= expectInt( "stencil depth pass", GL_ES2_STENCIL_PASS_DEPTH_PASS, GL_ES2_INCR);
   aex_gl_es2_Disable( GL_ES2_STENCIL_TEST);
   rc |= checkEnabled( GL_ES2_STENCIL_TEST, "stencil test", 0);

   aex_gl_es2_Enable( GL_ES2_SCISSOR_TEST);
   rc |= checkEnabled( GL_ES2_SCISSOR_TEST, "scissor test", 1);
   aex_gl_es2_Scissor( 1, 2, 3, 4);
   aex_gl_es2_Disable( GL_ES2_SCISSOR_TEST);
   rc |= checkEnabled( GL_ES2_SCISSOR_TEST, "scissor test", 0);

   aex_gl_es2_Enable( GL_ES2_CULL_FACE);
   rc |= checkEnabled( GL_ES2_CULL_FACE, "cull face", 1);
   aex_gl_es2_CullFace( GL_ES2_FRONT);
   aex_gl_es2_FrontFace( GL_ES2_CW);
   rc |= expectInt( "cull face mode", GL_ES2_CULL_FACE_MODE, GL_ES2_FRONT);
   rc |= expectInt( "front face", GL_ES2_FRONT_FACE, GL_ES2_CW);
   aex_gl_es2_Disable( GL_ES2_CULL_FACE);
   rc |= checkEnabled( GL_ES2_CULL_FACE, "cull face", 0);

   aex_gl_es2_Enable( GL_ES2_POLYGON_OFFSET_FILL);
   rc |= checkEnabled( GL_ES2_POLYGON_OFFSET_FILL, "polygon offset fill", 1);
   aex_gl_es2_PolygonOffset( 1.5f, 2.5f);
   rc |= expectFloat( "polygon offset factor", GL_ES2_POLYGON_OFFSET_FACTOR, 1.5f);
   rc |= expectFloat( "polygon offset units", GL_ES2_POLYGON_OFFSET_UNITS, 2.5f);
   aex_gl_es2_Disable( GL_ES2_POLYGON_OFFSET_FILL);
   rc |= checkEnabled( GL_ES2_POLYGON_OFFSET_FILL, "polygon offset fill", 0);

   aex_gl_es2_Enable( GL_ES2_SAMPLE_COVERAGE);
   rc |= checkEnabled( GL_ES2_SAMPLE_COVERAGE, "sample coverage", 1);
   aex_gl_es2_SampleCoverage( 0.25f, GL_ES2_FALSE);
   rc |= expectFloat( "sample coverage value", GL_ES2_SAMPLE_COVERAGE_VALUE, 0.25f);
   aex_gl_es2_Disable( GL_ES2_SAMPLE_COVERAGE);
   rc |= checkEnabled( GL_ES2_SAMPLE_COVERAGE, "sample coverage", 0);

   aex_gl_es2_LineWidth( 2.0f);
   rc |= expectFloat( "line width", GL_ES2_LINE_WIDTH, 2.0f);

   aex_gl_es2_PixelStorei( GL_ES2_PACK_ALIGNMENT, 1);
   aex_gl_es2_PixelStorei( GL_ES2_UNPACK_ALIGNMENT, 1);
   rc |= expectInt( "pack alignment", GL_ES2_PACK_ALIGNMENT, 1);
   rc |= expectInt( "unpack alignment", GL_ES2_UNPACK_ALIGNMENT, 1);

   aex_gl_es2_Hint( GL_ES2_GENERATE_MIPMAP_HINT, GL_ES2_FASTEST);

   aex_gl_es2_Viewport( 1, 2, 16, 17);
   viewport[ 0] = viewport[ 1] = viewport[ 2] = viewport[ 3] = -1;
   aex_gl_es2_GetIntegerv( GL_ES2_VIEWPORT, viewport);
   if( viewport[ 0] != 1 || viewport[ 1] != 2 ||
       viewport[ 2] != 16 || viewport[ 3] != 17)
   {
      fprintf( stderr, "aex-gles-state: viewport is %d,%d,%d,%d\n",
                      (int) viewport[ 0], (int) viewport[ 1],
                      (int) viewport[ 2], (int) viewport[ 3]);
      rc = 1;
   }

   rc |= checkError( "state operations");

   aex_gl_es2_DeleteTextures( 1, &texture);
   return( rc);
}

#else

int   main( void)
{
   return( 0);
}

#endif
