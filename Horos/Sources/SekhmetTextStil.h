/*=========================================================================
 SekhVet 1.2.1 Paket GT -- font, style and size of a text annotation (tText).
 Part of the SekhVet fork of Horos, LGPL-3.0.
 17.12.2026: "man sollte die Farbe des Textes waehlen koennen" -- plus font, bold/italic/underline
 and size, set in a small window opened from the "Aa" button of the text entry field, remembered for new texts.

 Storage, compatible with every earlier SekhVet / Horos version (the ROI archive is sequential and unkeyed,
 so no field may be added and ROIVERSION may not change):
 - size  = the ROI thickness, as before: 12 + 2 x thickness pt (14 ... 52 pt). Old versions show the same size.
 - colour = the ROI colour, as before.
 - font family, bold, italic, underline = one small integer ("stil") carried in the ROI's "fill" number, which
   no code path uses: archived as 1000 + stil for a text with a style, else as before (0 or 1). Old versions
   read it into their (unused) fill BOOL and show the text in Helvetica; saved again by them, the style is gone.
 Header-only: no project file change.
 ============================================================================*/
#ifndef SEKHMET_TEXT_STIL_H
#define SEKHMET_TEXT_STIL_H

#import <Cocoa/Cocoa.h>

enum
{
    SekhmetTextStilFamilie       = 7,     // bits 0-2: index into SekhmetTextFamilien()
    SekhmetTextStilFett          = 8,
    SekhmetTextStilKursiv        = 16,
    SekhmetTextStilUnterstrichen = 32,
    SekhmetTextStilAlles         = 63
};

#define SekhmetTextStilArchivBasis 1000.0f

// family names as macOS knows them, and the short names shown in the window
static inline NSArray *SekhmetTextFamilien( void) { return @[ @"Helvetica", @"Arial", @"Avenir Next", @"Menlo", @"Times New Roman"]; }
static inline NSArray *SekhmetTextFamilienAnzeige( void) { return @[ @"Helvetica", @"Arial", @"Avenir", @"Menlo", @"Times"]; }

// stil 0 gives exactly the font Horos always used. NSFontDescriptor rather than NSFontManager: ROIs are also decoded off the main thread.
static inline NSFont *SekhmetTextFont( int stil, CGFloat size)
{
    NSFont *helvetica = [NSFont fontWithName: @"Helvetica" size: size];
    if( (stil & SekhmetTextStilAlles) == 0) return helvetica;

    NSArray *familien = SekhmetTextFamilien();
    NSUInteger i = stil & SekhmetTextStilFamilie;
    if( i >= [familien count]) i = 0;

    NSFontSymbolicTraits traits = 0;
    if( stil & SekhmetTextStilFett) traits |= NSFontBoldTrait;
    if( stil & SekhmetTextStilKursiv) traits |= NSFontItalicTrait;

    NSFontDescriptor *d = [NSFontDescriptor fontDescriptorWithFontAttributes: @{ NSFontFamilyAttribute: [familien objectAtIndex: i]}];
    NSFont *f = nil;
    if( traits)
    {
        NSFontDescriptor *mit = [d fontDescriptorWithSymbolicTraits: traits];
        f = [NSFont fontWithDescriptor: mit size: size];
        if( f && ([[f fontDescriptor] symbolicTraits] & traits) != traits) f = nil;   // the family lacks that face: try it without
    }
    if( f == nil) f = [NSFont fontWithDescriptor: d size: size];
    if( f == nil || ![[f familyName] isEqualToString: [familien objectAtIndex: i]]) f = helvetica;   // font not installed
    return f ?: [NSFont systemFontOfSize: size];
}

// the attributes ROI.m draws a text with (autoreleased); the foreground stays white, the ROI colour tints it in OpenGL
static inline NSMutableDictionary *SekhmetTextAttribute( int stil, CGFloat size)
{
    NSMutableDictionary *a = [NSMutableDictionary dictionary];
    [a setObject: SekhmetTextFont( stil, size) forKey: NSFontAttributeName];
    [a setObject: [NSColor whiteColor] forKey: NSForegroundColorAttributeName];
    if( stil & SekhmetTextStilUnterstrichen) [a setObject: @(NSUnderlineStyleSingle) forKey: NSUnderlineStyleAttributeName];
    return a;
}

static inline float SekhmetTextStilInsArchiv( int stil, BOOL fill)
{
    stil &= SekhmetTextStilAlles;
    return stil ? SekhmetTextStilArchivBasis + stil : (fill ? 1.0f : 0.0f);
}

static inline int SekhmetTextStilAusArchiv( float f)
{
    if( f >= SekhmetTextStilArchivBasis && f <= SekhmetTextStilArchivBasis + SekhmetTextStilAlles) return (int)( f - SekhmetTextStilArchivBasis) & SekhmetTextStilAlles;
    return 0;
}

#endif
