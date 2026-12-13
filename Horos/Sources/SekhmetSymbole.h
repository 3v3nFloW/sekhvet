/*=========================================================================
 SekhVet — colour toolbar symbols for the SekhVet items of the database toolbar. Part of the SekhVet fork of Horos, LGPL-3.0.

 Request 23.11.2026: "die eigenen Symbole schöner und färbig bzw. plastisch". Horos draws its toolbar in the glossy style of the
 2010s (white sheet with page curl, blue/green arrows with gradient and highlight). The SekhVet items used flat grey SF Symbols and
 looked foreign next to them. These symbols are drawn in code (vector, sharp at every size and on Retina): gradients, a highlight on
 the upper half, a soft drop shadow -- the same language as the Horos PDFs.
 ============================================================================*/

#import <Cocoa/Cocoa.h>

@interface SekhmetSymbole : NSObject
// "teachingcase", "teachingcasebrowser", "dicomexport", "sendreport", "dicomweb", "dicomwebsend", "billing"; nil when unknown.
// 32 x 32 points, drawn on demand (cached).
+ (NSImage*) symbol:(NSString*) name;
+ (NSArray*) namen;
@end
