//
//  UIWindow+CG.m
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
//  UIWindow+CG.m
//  MulleUIOS
//
//  CG-related helpers for UIWindow integration
//

#import "MulleUIOS.h"
#import "import-private.h"

#ifdef HAVE_IMPORT__MULLE_CG_CAIRO
# import "CGCairoGraphicsContext.h"
#endif

#ifdef HAVE_IMPORT__MULLE_CG

#pragma clang diagnostic ignored "-Wprotocol"
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"

// UIWindow graphics context class selection lives here
@implementation UIWindow( OSGraphicsContextClass)

static struct
{
   Class   contextClass;
} ClassStatic;

+ (void) setOSGraphicsContextClass:(Class) cls
{
   ClassStatic.contextClass = cls;
}

+ (Class) osGraphicsContextClass
{
#ifdef HAVE_IMPORT__MULLE_CG_CAIRO
   return( ClassStatic.contextClass ? ClassStatic.contextClass : [CGCairoGraphicsContext class]);
#else
   return( ClassStatic.contextClass ? ClassStatic.contextClass : [CGContext class]);
#endif
}


//
// No-draw context for fast-forwarding: the whole draw sequence runs, nothing
// is rasterized.
//
- (Class) osNullGraphicsContextClass
{
   return( [CGNullContext class]);
}

@end

#endif
