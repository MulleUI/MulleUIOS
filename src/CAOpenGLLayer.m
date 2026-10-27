//
//  CAOpenGLLayer.m
//  MulleUIOS
//
//  Copyright (c) 2026 Nat! - Mulle kybernetiK.
//  All rights reserved.
//
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  Redistributions of source code must retain the above copyright notice, this
//  list of conditions and the following disclaimer.
//
//  Redistributions in binary form must reproduce the above copyright notice,
//  this list of conditions and the following disclaimer in the documentation
//  and/or other materials provided with the distribution.
//
//  Neither the name of Mulle kybernetiK nor the names of its contributors
//  may be used to endorse or promote products derived from this software
//  without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
//  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
//  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
//  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
//  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
//  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
//  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
//  POSSIBILITY OF SUCH DAMAGE.
//
#import "CAOpenGLLayer.h"

#import "import-private.h"

#import <MulleCGNanovg/_MulleCGBackend.h>
#import <MulleGraphics/CGGraphicsLayer+MulleGraphics.h>

#ifdef MULLE_CG_BACKEND_OPENGL

#ifndef MULLE_CG_GLVERSION
# error "MULLE_CG_GLVERSION is undefined"
#endif

#if ! defined( MULLE_CG_HAVE_DEPRECATED_OPENGL) && ! defined( MULLE_CG_HAVE_MODERN_OPENGL)
# warning "Neither MULLE_CG_HAVE_DEPRECATED_OPENGL nor MULLE_CG_HAVE_MODERN_OPENGL is defined, CAOpenGLLayer will not be functional"
#endif



// so ur ""
//#ifdef __APPLE__
//# pragma clang diagnostic ignored "-W#warnings"
//# include <OpenGL/gl.h>
//#endif

@implementation CAOpenGLLayer

- (instancetype) initWithFrame:(CGRect) frame
{
   self = [super initWithFrame:frame];

   [self setCanvas:CGRectMake( -1.0, 1.0, 2.0, -2.0)];

   return( self);
}


#ifdef MULLE_CG_HAVE_MODERN_OPENGL

- (void) finalize
{
    if( _program)
    {
        glDeleteProgram( _program);
        _program = 0;
    }

    if( _vbo)
    {
        glDeleteBuffers( 1, &_vbo);
        _vbo = 0;
    }
    [super finalize];
}


// nothing to copy, yet we need to implement this otherwise we are
// in world of pain ;)
- (id) copy
{
   return( [super copy]);
}



- (void) compileDefaultShaders
{
    GLint   success;
    GLchar  infoLog[512];

    const char *vertexShaderSource =
#if MULLE_CG_GLVERSION == MULLE_CG_GL3
      "#version 150 core\n"
      "layout (location = 0) in vec3 aPos;\n"
      "layout (location = 1) in vec3 aColor;\n"
      "out vec3 fragColor;\n"
      "void main()\n"
      "{\n"
      "    gl_Position = vec4(aPos.x, aPos.y, aPos.z, 1.0);\n"
      "    fragColor = aColor;\n"
      "}\n";
#elif MULLE_CG_GLVERSION == MULLE_CG_GLES2
      "#version 100\n"
      "attribute vec3 aPos;\n"
      "attribute vec3 aColor;\n"
      "varying vec3 fragColor;\n"
      "void main()\n"
      "{\n"
      "    gl_Position = vec4(aPos.x, aPos.y, aPos.z, 1.0);\n"
      "    fragColor = aColor;\n"
      "}\n";
#else // if MULLE_CG_GLVERSION == MULLE_CG_GLES3
      "#version 300 es\n"
      "layout (location = 0) in vec3 aPos;\n"
      "layout (location = 1) in vec3 aColor;\n"
      "out vec3 fragColor;\n"
      "void main()\n"
      "{\n"
      "    gl_Position = vec4(aPos.x, aPos.y, aPos.z, 1.0);\n"
      "    fragColor = aColor;\n"
      "}\n";
#endif

    const char *fragmentShaderSource =
#if MULLE_CG_GLVERSION == MULLE_CG_GL3
      "#version 150 core\n"
      "precision mediump float;\n"
      "in vec3 fragColor;\n"
      "out vec4 FragColor;\n"
      "void main()\n"
      "{\n"
      "    FragColor = vec4(fragColor, 1.0);\n"
      "}\n";
#elif MULLE_CG_GLVERSION == MULLE_CG_GLES2
      "#version 100\n"
      "precision mediump float;\n"
      "varying vec3 fragColor;\n"
      "void main()\n"
      "{\n"
      "    gl_FragColor = vec4(fragColor, 1.0);\n"
      "}\n";
#else // if MULLE_CG_GLVERSION == MULLE_CG_GLES3
      "#version 300 es\n"
      "in vec3 fragColor;\n"
      "out vec4 FragColor;\n"
      "void main()\n"
      "{\n"
      "    FragColor = vec4(fragColor, 1.0);\n"
      "}\n";
#endif

    GLuint vertexShader = glCreateShader(GL_VERTEX_SHADER);
    glShaderSource( vertexShader, 1, &vertexShaderSource, NULL);
    glCompileShader( vertexShader);
    glGetShaderiv( vertexShader, GL_COMPILE_STATUS, &success);
    if( ! success)
    {
       glGetShaderInfoLog(vertexShader, 512, NULL, infoLog);
       MulleUILog( "Vertex shader compilation failed: %s", infoLog);
    }

    GLuint fragmentShader = glCreateShader(GL_FRAGMENT_SHADER);
    glShaderSource( fragmentShader, 1, &fragmentShaderSource, NULL);
    glCompileShader( fragmentShader);
    glGetShaderiv( vertexShader, GL_COMPILE_STATUS, &success);
    if( ! success)
    {
       glGetShaderInfoLog(vertexShader, 512, NULL, infoLog);
       MulleUILog( "Vertex shader compilation failed: %s", infoLog);
    }

    _program = glCreateProgram();
    glAttachShader( _program, vertexShader);
    glAttachShader( _program, fragmentShader);
    glLinkProgram( _program);

    glDeleteShader( vertexShader);
    glDeleteShader( fragmentShader);
}


- (void) setupDefaultVertexData
{
    static const GLfloat vertices[] =
    {
        // positions         // colors
        -0.9f, -0.9f, 0.0f,  0.0f, 0.9f, 0.0f,
         0.0f,  0.9f, 0.0f,  0.9f, 0.0f, 0.0f,
         0.9f, -0.9f, 0.0f,  0.0f, 0.0f, 0.9f
    };

#if MULLE_CG_GLVERSION != MULLE_CG_GLES2
    glGenVertexArrays(1, &_vao);
    glBindVertexArray(_vao);
#endif

    glGenBuffers(1, &_vbo);
    glBindBuffer(GL_ARRAY_BUFFER, _vbo);
    glBufferData(GL_ARRAY_BUFFER, sizeof(vertices), vertices, GL_STATIC_DRAW);

    glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, 6 * sizeof(GLfloat), (void*)0);
    glEnableVertexAttribArray(0);

    glVertexAttribPointer(1, 3, GL_FLOAT, GL_FALSE, 6 * sizeof(GLfloat), (void*)(3 * sizeof(GLfloat)));
    glEnableVertexAttribArray(1);

#if MULLE_CG_GLVERSION != MULLE_CG_GLES2
    glBindVertexArray(0);
#endif

    glBindBuffer(GL_ARRAY_BUFFER, 0);
}



#endif

// default draw implementation
- (void) drawOpenGLInContext:(CGContext *) context
{
#ifdef MULLE_CG_HAVE_DEPRECATED_OPENGL
   if( UIGraphicsBackendSupportsDeprecatedOpenGL( [context backend]))
   {
      glBegin( GL_TRIANGLES);
         glColor3f( 0.0f, 0.9f, 0.0f ); // green color
         glVertex3f( -0.9f, -0.9f, 0.0f );
 
         glColor3f( 0.9f, 0.0f, 0.0f ); // red color
         glVertex3f( 0.0f, 0.9f, 0.0f );
 
         glColor3f( 0.0f, 0.0f, 0.9f ); // blue color
         glVertex3f( 0.9f, -0.9f, 0.0f );
      glEnd();
      CGContextCheckBackendError( context, "after draw triangle");
   }
   else
#endif
#ifdef MULLE_CG_HAVE_MODERN_OPENGL
   {
      if( ! _program)
      {
         [self compileDefaultShaders];
         [self setupDefaultVertexData];
      }

      glUseProgram( _program);
#if MULLE_CG_GLVERSION != MULLE_CG_GLES2
      glBindVertexArray( _vao);
#endif
      glDrawArrays(GL_TRIANGLES, 0, 3);
   }
#endif
}


/*
 * GL state that nanovg's nvg__renderFlush mutates. Saving and restoring
 * exactly this set is what makes "nanovg BOUNDARY game BOUNDARY nanovg"
 * work: after our draw, nanovg finds the state it set up itself.
 *
 * The list is taken from nanovg_gl.h glnvg__renderFlush:
 *
 *    glUseProgram, glEnable/glCullFace/glFrontFace, glEnable(GL_BLEND),
 *    glDisable(GL_DEPTH_TEST), glDisable(GL_SCISSOR_TEST), glColorMask,
 *    glStencilMask, glStencilOp, glStencilFunc, glActiveTexture,
 *    glBindTexture
 *
 * plus the buffer/VAO bindings it changes. Depth mask is included because
 * stencil fills toggle it on some drivers.
 */
typedef struct
{
   GLint    program;
   GLint    vertexArray;
   GLint    arrayBuffer;
   GLint    activeTexture;
   GLint    texture2D;
   GLint    blendSrcRGB, blendDstRGB, blendSrcAlpha, blendDstAlpha, blendEquation;
   GLint    depthFunc;
   GLint    cullFaceMode;
   GLint    frontFace;
   GLint    stencilFunc, stencilFuncRef, stencilFuncMask;
   GLint    stencilOpFail, stencilOpPass, stencilOpZFail;
   GLint    colorMask[4];
   GLint    viewport[4];
   GLint    scissorBox[4];
   GLint    framebuffer;
   GLboolean depthMask;
   GLboolean blendEnabled, depthEnabled, cullEnabled, scissorEnabled, stencilEnabled;
} CAOpenGLState;


static void   CAOpenGLStateSave( CAOpenGLState *state)
{
   glGetIntegerv( GL_CURRENT_PROGRAM, &state->program);
#if MULLE_CG_GLVERSION != MULLE_CG_GLES2
   glGetIntegerv( GL_VERTEX_ARRAY_BINDING, &state->vertexArray);
#else
   state->vertexArray = 0;
#endif
   glGetIntegerv( GL_ARRAY_BUFFER_BINDING, &state->arrayBuffer);
   glGetIntegerv( GL_ACTIVE_TEXTURE, &state->activeTexture);
   glGetIntegerv( GL_TEXTURE_BINDING_2D, &state->texture2D);

   glGetIntegerv( GL_BLEND_SRC_RGB, &state->blendSrcRGB);
   glGetIntegerv( GL_BLEND_DST_RGB, &state->blendDstRGB);
   glGetIntegerv( GL_BLEND_SRC_ALPHA, &state->blendSrcAlpha);
   glGetIntegerv( GL_BLEND_DST_ALPHA, &state->blendDstAlpha);
   glGetIntegerv( GL_BLEND_EQUATION, &state->blendEquation);

   glGetIntegerv( GL_DEPTH_FUNC, &state->depthFunc);
   glGetBooleanv( GL_DEPTH_WRITEMASK, &state->depthMask);

   glGetIntegerv( GL_CULL_FACE_MODE, &state->cullFaceMode);
   glGetIntegerv( GL_FRONT_FACE, &state->frontFace);

   glGetIntegerv( GL_STENCIL_FUNC, &state->stencilFunc);
   glGetIntegerv( GL_STENCIL_REF, &state->stencilFuncRef);
   glGetIntegerv( GL_STENCIL_VALUE_MASK, &state->stencilFuncMask);
   glGetIntegerv( GL_STENCIL_FAIL, &state->stencilOpFail);
   glGetIntegerv( GL_STENCIL_PASS_DEPTH_PASS, &state->stencilOpPass);
   glGetIntegerv( GL_STENCIL_PASS_DEPTH_FAIL, &state->stencilOpZFail);

   glGetBooleanv( GL_COLOR_WRITEMASK, (GLboolean *) state->colorMask);
   glGetIntegerv( GL_VIEWPORT, state->viewport);
   glGetIntegerv( GL_SCISSOR_BOX, state->scissorBox);
   glGetIntegerv( GL_FRAMEBUFFER_BINDING, &state->framebuffer);

   state->blendEnabled   = glIsEnabled( GL_BLEND);
   state->depthEnabled   = glIsEnabled( GL_DEPTH_TEST);
   state->cullEnabled    = glIsEnabled( GL_CULL_FACE);
   state->scissorEnabled = glIsEnabled( GL_SCISSOR_TEST);
   state->stencilEnabled = glIsEnabled( GL_STENCIL_TEST);
}


static void   CAOpenGLStateRestore( CAOpenGLState *state)
{
   glUseProgram( state->program);
#if MULLE_CG_GLVERSION != MULLE_CG_GLES2
   glBindVertexArray( state->vertexArray);
#endif
   glBindBuffer( GL_ARRAY_BUFFER, state->arrayBuffer);
   glActiveTexture( state->activeTexture);
   glBindTexture( GL_TEXTURE_2D, state->texture2D);

   glBlendFuncSeparate( state->blendSrcRGB, state->blendDstRGB,
                        state->blendSrcAlpha, state->blendDstAlpha);
   glBlendEquation( state->blendEquation);

   glDepthFunc( state->depthFunc);
   glDepthMask( state->depthMask);

   glCullFace( state->cullFaceMode);
   glFrontFace( state->frontFace);

   glStencilFunc( state->stencilFunc, state->stencilFuncRef, state->stencilFuncMask);
   glStencilOp( state->stencilOpFail, state->stencilOpZFail, state->stencilOpPass);

   glColorMask( state->colorMask[0], state->colorMask[1],
                state->colorMask[2], state->colorMask[3]);
   glViewport( state->viewport[0], state->viewport[1],
               state->viewport[2], state->viewport[3]);
   glScissor( state->scissorBox[0], state->scissorBox[1],
              state->scissorBox[2], state->scissorBox[3]);
   glBindFramebuffer( GL_FRAMEBUFFER, state->framebuffer);

   if( state->blendEnabled)   glEnable( GL_BLEND);       else glDisable( GL_BLEND);
   if( state->depthEnabled)   glEnable( GL_DEPTH_TEST);  else glDisable( GL_DEPTH_TEST);
   if( state->cullEnabled)    glEnable( GL_CULL_FACE);   else glDisable( GL_CULL_FACE);
   if( state->scissorEnabled) glEnable( GL_SCISSOR_TEST);else glDisable( GL_SCISSOR_TEST);
   if( state->stencilEnabled) glEnable( GL_STENCIL_TEST);else glDisable( GL_STENCIL_TEST);
}


- (void) setRestoresOpenGLState:(BOOL) flag
{
   _restoresOpenGLState = flag;
}


- (BOOL) restoresOpenGLState
{
   return( _restoresOpenGLState);
}


//
// using the viewport is simpler than using glTranslate and glScale calls
// but we obstruct the future use of rotations. Sill it is kind of the simplest
// way to do this
//
- (void) beginOpenGLWithContext:(CGContext *) context
{
// no worky in GLES
//   CGContextCheckBackendError( context, "before glPushAttrib");
//   glPushAttrib( GL_COLOR_BUFFER_BIT);
//   CGContextCheckBackendError( context, "after glPushAttrib");
#if defined( MULLE_CG_HAVE_DEPRECATED_OPENGL) || defined( MULLE_CG_HAVE_MODERN_OPENGL)
   glViewport( (int) _viewPort.origin.x,
               (int) _viewPort.origin.y,
               (int) _viewPort.size.width,
               (int) _viewPort.size.height);
   CGContextCheckBackendError( context, "after glViewport");

   glEnable( GL_SCISSOR_TEST);
   CGContextCheckBackendError( context, "after glEnable( GL_SCISSOR_TEST)");

   glScissor( (int) _scissor.origin.x,
              (int) _scissor.origin.y,
              (int) _scissor.size.width,
              (int) _scissor.size.height);
   CGContextCheckBackendError( context, "after glScissor");
#endif

#if defined( MULLE_CG_HAVE_DEPRECATED_OPENGL)
   if( UIGraphicsBackendSupportsDeprecatedOpenGL( [context backend]))
   {
      // GL_INVALID_OPERATION is generated if glMatrixMode is executed between
      // the execution of glBegin and the corresponding execution of glEnd.
      glMatrixMode( GL_MODELVIEW);
      CGContextCheckBackendError( context, "after glMatrixMode GL_MODELVIEW");
      glLoadIdentity();
      CGContextCheckBackendError( context, "after glLoadIdentity GL_MODELVIEW");

      glMatrixMode( GL_PROJECTION);
      CGContextCheckBackendError( context, "after glMatrixMode GL_PROJECTION");
      glLoadIdentity();
      CGContextCheckBackendError( context, "after glLoadIdentity GL_PROJECTION");
   }
#endif
}


- (void) drawNonOpenGLInContext:(CGContext *) context
{
   CGRect   canvas;

   // our "canvas" is kinda weird
   canvas = CGRectMakeWithOriginAndSize( CGPointZero, [self frame].size);
   CGContextFillRectWithColor( context, canvas, CGColorMakeDarkGray());
   CGContextTextColor( context, CGColorMakeWhite());
   CGContextTextBackgroundColor( context, CGColorMakeDarkGray());

   [context useDefaultFont];
   CGContextFontSize( context, 16.0);
   CGContextTextInRect( context, "No compatible GL version available",
                                 (size_t) -1,
                                 canvas,
                                 CGContentModeCenterPoint,
                                 0);
}


- (void) endOpenGLWithContext:(CGContext *) context
{
#if defined( MULLE_CG_HAVE_DEPRECATED_OPENGL) || defined( MULLE_CG_HAVE_MODERN_OPENGL)

   CGContextCheckBackendError( context, "before glFlush");
   glFlush();
   CGContextCheckBackendError( context, "after glFlush");

   // needed otherwise, we get funky clippings in nvg
   glDisable( GL_SCISSOR_TEST);
#endif
//   glPopAttrib();
//   CGContextCheckBackendError( context, "after glPopAttrib");
}


- (BOOL) drawsBackgroundWithAlpha:(CGFloat) alpha
{
   MULLE_C_UNUSED( alpha);
   //
   // we always draw a background even if its clear color
   // otherwise textured elements don't show up. Stencil
   // buffer ?
   //
   return( YES);
}


- (BOOL) drawInContext:(CGContext *) context
{
   CGRect        bounds;
   CGFrameInfo   *info;

   if( ! [super drawInContext:context])
      return( NO);

   // set up transform for OpenGL (again, because nanovg doesn't use OpenGL
   // transforms. OpenGL draws to the whole screen. We use translate and scale
   // to place this into our layer. A problem is, that this doesn't scale
   // things like linewidth so or does it ?
   //
   info      = [context currentFrameInfo];
   bounds    = [self bounds];
   _viewPort = CGRectApplyAffineTransform( bounds, _transform);

   // 1. need position on screen
   // 2. transform already has this, tx and ty are easy to extract
   // 3. how to get width and frame (use bounds.size!)
   // 4. simplest way, apply current transform to bounds

   // flip for OpenGL, remember y is on the bottom!
   // as OpenGL view/scissor is integer based use CGRectIntegral..
   //
   _viewPort.origin.y = info->window.framebufferSize.height - _viewPort.size.height - _viewPort.origin.y;
   _viewPort          = CGRectIntegral( _viewPort);

   _scissor          = [self clipRect]; // already in screen coordinates
   _scissor.origin.y = info->window.framebufferSize.height - _scissor.size.height - _scissor.origin.y;
   _scissor          = CGRectIntegral( _scissor);

   if( ! UIGraphicsBackendSupportsOpenGL( [context backend]))
   {
      [self drawNonOpenGLInContext:context];
      return( YES);
   }

   // flush current draw state, so that it appears beneath the OpenGL
   // drawing
   [context suspendRender];
   {
      CAOpenGLState   state;

      /*
       * suspendRender flushed nanovg, so what we see now is what nvgEndFrame
       * left behind. Save it if the subclass wants a clean boundary, so that
       * resumeRender's nvgBeginFrame finds the same state.
       */
      if( _restoresOpenGLState)
         CAOpenGLStateSave( &state);

      CGContextCheckBackendError( context, "-[CAOpenGLLayer drawInContext:] before beginOpenGLWithContext:");
      [self beginOpenGLWithContext:context];
      CGContextCheckBackendError( context, "There were OpenGL errors in beginOpenGLWithContext. Is the OpenGL version compatible with your code?");

      if( ! CGRectEqualToRect( _viewPort, _previousViewPort))
      {
         [self viewPortDidChange:context];
         _previousViewPort = _viewPort;
      }

      [self drawOpenGLInContext:context];
      CGContextCheckBackendError( context, "There were OpenGL errors in drawOpenGLInContext. Is the OpenGL version compatible with your code?");
      [self endOpenGLWithContext:context];
      CGContextCheckBackendError( context, "There were OpenGL errors in endOpenGLWithContext. Is the OpenGL version compatible with your code?");

      if( _restoresOpenGLState)
      {
         CAOpenGLStateRestore( &state);
         CGContextCheckBackendError( context, "There were OpenGL errors in CAOpenGLStateRestore");
      }
   }
   [context resumeRender];

   return( YES);
}


- (void) viewPortDidChange:(CGContext *) context
{
   if( _viewPortDidChangeCallback)
      (*_viewPortDidChangeCallback)( self, context);
}

@end

#endif /* MULLE_CG_BACKEND_OPENGL */
