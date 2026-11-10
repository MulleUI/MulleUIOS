//
//  CGCairoGraphicsContext.h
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
#ifndef cgcairographicscontext_h__
#define cgcairographicscontext_h__

#import "import.h"

#ifdef HAVE_IMPORT__MULLE_CG_CAIRO

#import <MulleCGCairo/CGCairoContext.h>

typedef struct _cairo   cairo_t;


//
// A CPU only CGContext backed by a Cairo image surface. It draws through the
// regular MulleCG API and owns no OS window, GPU resource or presentation
// machinery. The window backend (CairoOSWindow) only selects it.
//
@interface CGCairoGraphicsContext : CGCairoContext
{
   struct CGCairoTarget   _target;
   CGPixelSize            _targetSize;
}

- (instancetype) initWithOSGraphicsContext:(id <UIOSGraphicsContext>) osContext
                            nameUTF8String:(char *) nameUTF8String
                                   shareID:(NSUInteger) shareID
                                   options:(UIGraphicsOptions) options;

- (CGPixelSize) pixelSize;

- (cairo_t *) cairoContext;
- (struct CGBitmap) bitmap;

// The current image surface as PNG. This is the headless screendump facility.
- (BOOL) writePNGUTF8String:(char *) path;
- (BOOL) writeScreenshotToPNGUTF8String:(char *) path;

@end

#endif

#endif
