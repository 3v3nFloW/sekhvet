/*=========================================================================
 SekhVet Paket FV — Screenshot des Betrachters mit Messwerten (siehe SekhmetScreenshot.h).
 Teil des SekhVet-Forks von Horos, LGPL-3.0. Manuelle Speicherverwaltung (kein ARC).
 ============================================================================*/

#import "SekhmetScreenshot.h"
#import "SekhmetTesthaken.h"
#import "ViewerController.h"
#import "DCMView.h"
#import "SeriesView.h"
#import "DCMPix.h"
#import "ROI.h"
#import "MyPoint.h"
#import "SekhmetSymbolFarben.h" // SekhVet Paket FV-3: Farbtupfer
#import "MPRController.h"
#import "MPRDCMView.h"

NSString* const SekhmetScreenshotToolbarItemIdentifier = @"SekhmetScreenshot";
NSString* const SekhmetScreenshotFolderKey = @"SekhmetScreenshotFolder";
NSString* const SekhmetCmdShiftHidesLabelsKey = @"SekhmetCmdShiftHidesLabels";
NSString* const SekhmetScreenshotModeKey = @"SekhmetScreenshotMode";

// --- SekhVet Paket FV: Symbole (32 x 32, Vorlage wie Norberg/Swap/Overlay) ---
static void ssMessstrecke( CGFloat x0, CGFloat x1, CGFloat y)
{
    NSBezierPath *m = [NSBezierPath bezierPath];
    [m setLineWidth: 2];
    [m setLineCapStyle: NSLineCapStyleRound];
    [m moveToPoint: NSMakePoint( x0, y)]; [m lineToPoint: NSMakePoint( x1, y)];
    [m moveToPoint: NSMakePoint( x0, y - 3.5)]; [m lineToPoint: NSMakePoint( x0, y + 3.5)];
    [m moveToPoint: NSMakePoint( x1, y - 3.5)]; [m lineToPoint: NSMakePoint( x1, y + 3.5)];
    [m stroke];
}

// Grau wie die Vorlage-Symbole der Nachbarn, die Messstrecke gelb (Farbtupfer = "mit Messwerten").
// Gezeichnet erst beim Anzeigen, also passend zum hellen oder dunklen Erscheinungsbild.
static void ssZeichneSymbol( BOOL bereich)
{
    NSColor *grau = SekhmetSymbolGrau(), *gelb = SekhmetSymbolGelb();
    [grau set];
    if( bereich)
    {
        // gestrichelter Rahmen, unten rechts das Fadenkreuz zum Aufziehen
        NSBezierPath *r = [NSBezierPath bezierPathWithRect: NSMakeRect( 2.5, 9.5, 23, 18)];
        CGFloat strich[2] = { 3.5, 2.5 };
        [r setLineDash: strich count: 2 phase: 0];
        [r setLineWidth: 2];
        [r stroke];
        NSBezierPath *k = [NSBezierPath bezierPath];
        [k setLineWidth: 2];
        [k moveToPoint: NSMakePoint( 25.5, 2)]; [k lineToPoint: NSMakePoint( 25.5, 17)];
        [k moveToPoint: NSMakePoint( 18, 9.5)]; [k lineToPoint: NSMakePoint( 31, 9.5)];
        [k stroke];
        [gelb set];
        ssMessstrecke( 8, 20, 19.5);
    }
    else
    {
        // Sucher-Ecken um das ganze Bild
        NSBezierPath *e = [NSBezierPath bezierPath];
        [e setLineWidth: 2.2];
        [e setLineCapStyle: NSLineCapStyleRound];
        [e setLineJoinStyle: NSLineJoinStyleRound];
        CGFloat x0 = 3, x1 = 29, y0 = 6, y1 = 26, l = 7;
        [e moveToPoint: NSMakePoint( x0, y0 + l)]; [e lineToPoint: NSMakePoint( x0, y0)]; [e lineToPoint: NSMakePoint( x0 + l, y0)];
        [e moveToPoint: NSMakePoint( x1 - l, y0)]; [e lineToPoint: NSMakePoint( x1, y0)]; [e lineToPoint: NSMakePoint( x1, y0 + l)];
        [e moveToPoint: NSMakePoint( x1, y1 - l)]; [e lineToPoint: NSMakePoint( x1, y1)]; [e lineToPoint: NSMakePoint( x1 - l, y1)];
        [e moveToPoint: NSMakePoint( x0 + l, y1)]; [e lineToPoint: NSMakePoint( x0, y1)]; [e lineToPoint: NSMakePoint( x0, y1 - l)];
        [e stroke];
        [gelb set];
        ssMessstrecke( 9, 23, 16);
    }
}

static NSImage *ssSymbol( BOOL bereich)
{
    return [NSImage imageWithSize: NSMakeSize( 32, 32) flipped: NO drawingHandler: ^BOOL( NSRect r) { ssZeichneSymbol( bereich); return YES; }];
}

static NSImage *ssPfeil( void)
{
    NSImage *im = [[[NSImage alloc] initWithSize: NSMakeSize( 10, 32)] autorelease];
    [im lockFocus];
    [[NSColor blackColor] set];
    NSBezierPath *p = [NSBezierPath bezierPath];
    [p setLineWidth: 1.6];
    [p setLineCapStyle: NSLineCapStyleRound];
    [p setLineJoinStyle: NSLineJoinStyleRound];
    [p moveToPoint: NSMakePoint( 1.5, 18)]; [p lineToPoint: NSMakePoint( 5, 14.5)]; [p lineToPoint: NSMakePoint( 8.5, 18)];
    [p stroke];
    [im unlockFocus];
    [im setTemplate: YES];
    return im;
}
// --- Ende Symbole ---

#pragma mark - Rahmen zum Aufziehen (Bereich)

@interface SekhmetScreenshotFenster : NSWindow
@end

@implementation SekhmetScreenshotFenster
- (BOOL) canBecomeKeyWindow { return YES; }   // randlos, soll aber Esc bekommen
@end

@interface SekhmetScreenshotRahmen : NSView
{
    NSPoint start, ende;
    BOOL ziehe, fertig;
    id viewer;   // ViewerController oder MPRController; nicht gehalten: das Fenster lebt nur so lange wie der Betrachter offen ist
}
- (id) initWithFrame:(NSRect) r viewer:(id) vc;
- (void) uebernimm:(NSRect) anteil;   // auch fuer den Test
- (void) abbrechen;
@end

static SekhmetScreenshotFenster *sekhmetSSFenster = nil;

@implementation SekhmetScreenshotRahmen

- (id) initWithFrame:(NSRect) r viewer:(id) vc
{
    if( (self = [super initWithFrame: r])) viewer = vc;
    return self;
}

- (BOOL) acceptsFirstResponder { return YES; }
- (BOOL) acceptsFirstMouse:(NSEvent*) e { return YES; }
- (void) resetCursorRects { [self addCursorRect: [self bounds] cursor: [NSCursor crosshairCursor]]; }

- (NSRect) auswahl
{
    return NSMakeRect( MIN( start.x, ende.x), MIN( start.y, ende.y), fabs( ende.x - start.x), fabs( ende.y - start.y));
}

- (void) drawRect:(NSRect) dirty
{
    NSRect a = [self auswahl];
    NSBezierPath *dunkel = [NSBezierPath bezierPathWithRect: [self bounds]];
    if( ziehe && a.size.width > 0 && a.size.height > 0)
    {
        [dunkel appendBezierPathWithRect: a];
        [dunkel setWindingRule: NSWindingRuleEvenOdd];
    }
    [[NSColor colorWithCalibratedWhite: 0 alpha: 0.35] set];
    [dunkel fill];
    if( ziehe)
    {
        NSBezierPath *rand = [NSBezierPath bezierPathWithRect: NSInsetRect( a, 0.5, 0.5)];
        CGFloat strich[2] = { 6, 4 };
        [rand setLineDash: strich count: 2 phase: 0];
        [rand setLineWidth: 1.5];
        [[NSColor whiteColor] set];
        [rand stroke];
        NSString *mass = [NSString stringWithFormat: @"%.0f × %.0f", a.size.width * [[self window] backingScaleFactor], a.size.height * [[self window] backingScaleFactor]];
        NSDictionary *at = @{ NSFontAttributeName: [NSFont systemFontOfSize: 11], NSForegroundColorAttributeName: [NSColor whiteColor] };
        [mass drawAtPoint: NSMakePoint( NSMinX( a) + 4, NSMinY( a) - 16) withAttributes: at];
    }
    else
    {
        NSString *hinweis = NSLocalizedString( @"Drag to select the area of the screenshot  —  Esc cancels", nil);
        NSDictionary *at = @{ NSFontAttributeName: [NSFont boldSystemFontOfSize: 13], NSForegroundColorAttributeName: [NSColor whiteColor] };
        NSSize s = [hinweis sizeWithAttributes: at];
        NSRect hr = NSMakeRect( NSMidX( [self bounds]) - s.width / 2 - 10, NSMaxY( [self bounds]) - s.height - 24, s.width + 20, s.height + 10);
        [[NSColor colorWithCalibratedWhite: 0 alpha: 0.6] set];
        [[NSBezierPath bezierPathWithRoundedRect: hr xRadius: 6 yRadius: 6] fill];
        [hinweis drawAtPoint: NSMakePoint( hr.origin.x + 10, hr.origin.y + 5) withAttributes: at];
    }
}

- (void) mouseDown:(NSEvent*) e
{
    start = ende = [self convertPoint: [e locationInWindow] fromView: nil];
    ziehe = YES;
    [self setNeedsDisplay: YES];
}

- (void) mouseDragged:(NSEvent*) e
{
    NSPoint p = [self convertPoint: [e locationInWindow] fromView: nil];
    ende = NSMakePoint( MIN( MAX( p.x, 0), NSWidth( [self bounds])), MIN( MAX( p.y, 0), NSHeight( [self bounds])));
    [self setNeedsDisplay: YES];
}

- (void) mouseUp:(NSEvent*) e
{
    NSRect a = [self auswahl];
    NSRect b = [self bounds];
    if( a.size.width < 4 || a.size.height < 4) { [self abbrechen]; return; }   // nur geklickt: wie macOS abbrechen
    [self uebernimm: NSMakeRect( a.origin.x / b.size.width, a.origin.y / b.size.height, a.size.width / b.size.width, a.size.height / b.size.height)];
}

- (void) keyDown:(NSEvent*) e
{
    if( [e keyCode] == 53) [self abbrechen];   // Esc
    else [super keyDown: e];
}

- (void) cancelOperation:(id) sender { [self abbrechen]; }

+ (void) schliesse
{
    if( sekhmetSSFenster == nil) return;
    SekhmetScreenshotFenster *w = sekhmetSSFenster;
    sekhmetSSFenster = nil;
    [[w parentWindow] removeChildWindow: w];
    [w orderOut: nil];
    [w autorelease];
}

- (void) abbrechen
{
    if( fertig) return;
    fertig = YES;
    id vc = [[viewer retain] autorelease];
    [SekhmetScreenshotRahmen schliesse];
    [[vc window] makeKeyAndOrderFront: nil];
}

- (void) uebernimm:(NSRect) anteil
{
    if( fertig) return;
    fertig = YES;
    id vc = [[viewer retain] autorelease];
    [SekhmetScreenshotRahmen schliesse];
    [[vc window] makeKeyAndOrderFront: nil];
    // nach dem Schliessen: das Bild kommt aus der Ansicht, nicht vom Bildschirm -- der Rahmen kann nicht mit ins Bild
    NSImage *ganz = [SekhmetScreenshot bildVon: vc];
    NSImage *teil = ganz ? [SekhmetScreenshot bild: ganz ausschnitt: anteil] : nil;
    [SekhmetScreenshot performSelector: @selector(ablegen:) withObject: @[ teil ?: [NSNull null], vc ?: [NSNull null]]];
}

@end

#pragma mark - SekhmetScreenshot

@implementation SekhmetScreenshot

+ (BOOL) cmdShiftBlendetAus
{
#if SEKHVET_TESTHAKEN
    if( sekhvetTesthaken( "SEKHVET_SCREENSHOT_KNOCKOUT")) return YES;   // altes Verhalten fuer die Gegenprobe
#endif
    return [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetCmdShiftHidesLabelsKey];
}

+ (NSString*) macOSOrdner
{
    NSString *p = nil;
    CFPropertyListRef v = CFPreferencesCopyAppValue( CFSTR( "location"), CFSTR( "com.apple.screencapture"));
    if( v && CFGetTypeID( v) == CFStringGetTypeID()) p = [(NSString*) v stringByExpandingTildeInPath];
    BOOL ordner = NO;
    NSString *ergebnis = ( [p length] && [[NSFileManager defaultManager] fileExistsAtPath: p isDirectory: &ordner] && ordner) ? [[p copy] autorelease] : nil;
    if( v) CFRelease( v);
    return ergebnis ?: [NSSearchPathForDirectoriesInDomains( NSDesktopDirectory, NSUserDomainMask, YES) firstObject];
}

+ (NSString*) zielOrdner
{
    NSString *p = [[NSUserDefaults standardUserDefaults] stringForKey: SekhmetScreenshotFolderKey];
    return [p length] ? [p stringByExpandingTildeInPath] : [self macOSOrdner];
}

+ (NSImage*) bildAus:(unsigned char*) daten breite:(long) w hoehe:(long) h spp:(long) spp bpp:(long) bpp
{
    if( daten == NULL || w <= 0 || h <= 0) { free( daten); return nil; }
    NSBitmapImageRep *rep = [[[NSBitmapImageRep alloc] initWithBitmapDataPlanes: nil pixelsWide: w pixelsHigh: h bitsPerSample: bpp samplesPerPixel: spp
                                                                       hasAlpha: NO isPlanar: NO
                                                                 colorSpaceName: spp == 3 ? NSCalibratedRGBColorSpace : NSCalibratedWhiteColorSpace
                                                                    bytesPerRow: w * bpp * spp / 8 bitsPerPixel: bpp * spp] autorelease];
    memcpy( [rep bitmapData], daten, h * w * bpp * spp / 8);
    free( daten);
    NSImage *im = [[[NSImage alloc] initWithSize: NSMakeSize( w, h)] autorelease];
    [im addRepresentation: rep];
    return im;
}

// MPR: die sichtbaren Ansichten (eine per Doppelklick vergroesserte steht allein; zugeklappte fehlen)
+ (NSArray*) mprAnsichten:(MPRController*) mpr
{
    NSMutableArray *a = [NSMutableArray array];
    MPRDCMView *alle[3] = { [mpr mprView1], [mpr mprView2], [mpr mprView3] };
    for( int i = 0; i < 3; i++)
    {
        MPRDCMView *v = alle[i];
        if( v == nil || [v isHiddenOrHasHiddenAncestor] || NSIsEmptyRect( [v visibleRect]) || NSWidth( [v frame]) < 20 || NSHeight( [v frame]) < 20) continue;
        [a addObject: v];
    }
    return a;
}

// Flaeche der Ansichten in Fensterkoordinaten -- dieselbe, die das Bild zeigt (Rahmen fuer "Bereich")
+ (NSRect) flaecheVon:(NSArray*) ansichten
{
    NSRect r = NSZeroRect;
    for( NSView *v in ansichten) r = NSIsEmptyRect( r) ? [v convertRect: [v bounds] toView: nil] : NSUnionRect( r, [v convertRect: [v bounds] toView: nil]);
    return r;
}

// MPR: alle sichtbaren Ansichten wie angeordnet (wie der DICOM-Export "alle Ansichten"), mit Messungen, ohne roten Rahmen
+ (NSImage*) bildVonMPR:(MPRController*) mpr
{
    NSArray *ans = [self mprAnsichten: mpr];
    if( [ans count] == 0) return nil;
    NSWindow *w = [mpr window];
    NSResponder *fr = [w firstResponder];
    [w makeFirstResponder: nil];   // der rote Rahmen gehoert zur Ansicht mit dem Fokus
    CGFloat f = [w backingScaleFactor];
    NSMutableArray *rects = [NSMutableArray array];
    for( MPRDCMView *v in ans)
    {
        NSRect b = [w convertRectToScreen: [v convertRect: [v bounds] toView: nil]];
        [rects addObject: [NSValue valueWithRect: NSMakeRect( b.origin.x * f, b.origin.y * f, b.size.width * f, b.size.height * f)]];
        [v display];
    }
    long W = 0, H = 0, spp = 0, bpp = 0;
    unsigned char *daten = [[ans objectAtIndex: 0] getRawPixelsWidth: &W height: &H spp: &spp bpp: &bpp screenCapture: YES force8bits: YES removeGraphical: NO
                                                         squarePixels: YES allTiles: NO allowSmartCropping: NO origin: nil spacing: nil offset: nil isSigned: nil
                                                                views: ans viewsRect: rects];
    if( fr) [w makeFirstResponder: fr];
    for( MPRDCMView *v in ans) [v setNeedsDisplay: YES];
    return [self bildAus: daten breite: W hoehe: H spp: spp bpp: bpp];
}

// Bildschirmpixel der Ansicht (alle Kacheln, wenn mehrere), mit Messungen und Beschriftungen, ohne den roten Rahmen
+ (NSImage*) bildVon:(id) quelle zuruecksetzen:(BOOL) zuruecksetzen
{
    if( [quelle isKindOfClass: [MPRController class]]) return [self bildVonMPR: quelle];
    if( [quelle isKindOfClass: [ViewerController class]] == NO) return nil;
    ViewerController *vc = quelle;
    DCMView *iv = [vc imageView];
    if( iv == nil || [iv curDCM] == nil) return nil;
    if( zuruecksetzen) [iv flagsChanged];   // noch gehaltenes Cmd+Shift (altes Verhalten eingeschaltet) blendet nichts aus
    SeriesView *sv = [vc seriesView];
    BOOL kacheln = [sv imageRows] * [sv imageColumns] > 1;
    NSArray *ansichten = kacheln ? [vc imageViews] : [NSArray arrayWithObject: iv];
    NSMutableArray *vorher = [NSMutableArray array];
    for( DCMView *v in ansichten)
    {
        [vorher addObject: [v stringID] ?: (id)[NSNull null]];
        if( [v stringID] == nil) [v setStringID: @"copy"];   // wie "Copy": ohne den roten Rahmen der aktiven Kachel
        [v display];
    }
    long w = 0, h = 0, spp = 0, bpp = 0;
    unsigned char *daten = [iv getRawPixelsWidth: &w height: &h spp: &spp bpp: &bpp screenCapture: YES force8bits: YES removeGraphical: NO
                                     squarePixels: YES allTiles: kacheln allowSmartCropping: NO origin: nil spacing: nil];
    for( NSUInteger i = 0; i < [ansichten count]; i++)
    {
        DCMView *v = [ansichten objectAtIndex: i];
        id alt = [vorher objectAtIndex: i];
        [v setStringID: alt == [NSNull null] ? nil : alt];
        [v setNeedsDisplay: YES];
    }
    return [self bildAus: daten breite: w hoehe: h spp: spp bpp: bpp];
}

+ (NSImage*) bildVon:(id) vc { return [self bildVon: vc zuruecksetzen: YES]; }

+ (NSBitmapImageRep*) bitmap:(NSImage*) bild
{
    for( NSImageRep *r in [bild representations]) if( [r isKindOfClass: [NSBitmapImageRep class]]) return (NSBitmapImageRep*) r;
    return [NSBitmapImageRep imageRepWithData: [bild TIFFRepresentation]];
}

+ (NSImage*) bild:(NSImage*) bild ausschnitt:(NSRect) a
{
    CGImageRef cg = [[self bitmap: bild] CGImage];
    if( cg == NULL) return nil;
    CGFloat W = CGImageGetWidth( cg), H = CGImageGetHeight( cg);
    // Anteil mit Ursprung unten links -> CGImage mit Ursprung oben links
    CGRect r = CGRectMake( lround( a.origin.x * W), lround( ( 1 - a.origin.y - a.size.height) * H), lround( a.size.width * W), lround( a.size.height * H));   // gerundet, nicht nach aussen
    r = CGRectIntersection( r, CGRectMake( 0, 0, W, H));
    if( CGRectIsEmpty( r)) return nil;
    CGImageRef teil = CGImageCreateWithImageInRect( cg, r);
    if( teil == NULL) return nil;
    NSBitmapImageRep *rep = [[[NSBitmapImageRep alloc] initWithCGImage: teil] autorelease];
    CGImageRelease( teil);
    NSImage *im = [[[NSImage alloc] initWithSize: NSMakeSize( [rep pixelsWide], [rep pixelsHigh])] autorelease];
    [im addRepresentation: rep];
    return im;
}

+ (NSString*) speichere:(NSImage*) bild fehler:(NSString**) fehler
{
    NSString *ordner = [self zielOrdner];
    NSError *err = nil;
    if( ![[NSFileManager defaultManager] createDirectoryAtPath: ordner withIntermediateDirectories: YES attributes: nil error: &err])
    {
        if( fehler) *fehler = [NSString stringWithFormat: NSLocalizedString( @"The folder %@ cannot be used (%@).", nil), ordner, [err localizedDescription]];
        return nil;
    }
    NSData *png = [[self bitmap: bild] representationUsingType: NSBitmapImageFileTypePNG properties: @{}];
    if( png == nil) { if( fehler) *fehler = NSLocalizedString( @"The picture could not be converted to PNG.", nil); return nil; }
    NSDateFormatter *df = [[[NSDateFormatter alloc] init] autorelease];
    [df setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]];
    [df setDateFormat: @"yyyy-MM-dd 'at' HH.mm.ss"];
    NSString *basis = [NSString stringWithFormat: @"SekhVet Screenshot %@", [df stringFromDate: [NSDate date]]];
    NSString *pfad = [ordner stringByAppendingPathComponent: [basis stringByAppendingPathExtension: @"png"]];
    for( int n = 2; [[NSFileManager defaultManager] fileExistsAtPath: pfad]; n++)   // nie ueberschreiben
        pfad = [ordner stringByAppendingPathComponent: [[NSString stringWithFormat: @"%@ (%d)", basis, n] stringByAppendingPathExtension: @"png"]];
    if( ![png writeToFile: pfad options: NSDataWritingWithoutOverwriting error: &err])
    {
        if( fehler) *fehler = [NSString stringWithFormat: NSLocalizedString( @"The screenshot could not be saved in %@ (%@).", nil), ordner, [err localizedDescription]];
        return nil;
    }
    NSLog( @"SekhVet Screenshot: %@ (%ld x %ld)", pfad, (long) [[self bitmap: bild] pixelsWide], (long) [[self bitmap: bild] pixelsHigh]);
    return pfad;
}

#pragma mark - Meldung

static NSWindow *sekhmetSSMeldung = nil;

+ (void) meldungWeg:(NSWindow*) w
{
    if( w != sekhmetSSMeldung) return;
    [[w parentWindow] removeChildWindow: w];
    [w orderOut: nil];
    [sekhmetSSMeldung release];
    sekhmetSSMeldung = nil;
}

+ (void) meldung:(NSString*) text in:(NSWindow*) fenster
{
    if( fenster == nil) return;
    if( sekhmetSSMeldung) [self meldungWeg: sekhmetSSMeldung];
    NSTextField *t = [NSTextField labelWithString: text];
    [t setFont: [NSFont systemFontOfSize: 13 weight: NSFontWeightMedium]];
    [t setTextColor: [NSColor whiteColor]];
    [t sizeToFit];
    NSSize s = [t frame].size;
    NSRect f = [fenster frame];
    NSRect r = NSMakeRect( NSMidX( f) - s.width / 2 - 16, NSMinY( f) + 40, s.width + 32, s.height + 16);
    NSWindow *w = [[NSWindow alloc] initWithContentRect: r styleMask: NSWindowStyleMaskBorderless backing: NSBackingStoreBuffered defer: NO];
    [w setReleasedWhenClosed: NO];
    [w setOpaque: NO];
    [w setBackgroundColor: [NSColor clearColor]];
    [w setIgnoresMouseEvents: YES];
    NSView *cv = [[[NSView alloc] initWithFrame: NSMakeRect( 0, 0, r.size.width, r.size.height)] autorelease];
    [cv setWantsLayer: YES];
    [[cv layer] setBackgroundColor: [[NSColor colorWithCalibratedWhite: 0 alpha: 0.75] CGColor]];
    [[cv layer] setCornerRadius: 8];
    [t setFrameOrigin: NSMakePoint( 16, 8)];
    [cv addSubview: t];
    [w setContentView: cv];
    [fenster addChildWindow: w ordered: NSWindowAbove];
    sekhmetSSMeldung = w;   // gehalten bis meldungWeg:
    [self performSelector: @selector(meldungWeg:) withObject: w afterDelay: 2.5];
}

#pragma mark - Aktionen

+ (void) ablegen:(NSArray*) a   // @[ bild | NSNull, viewer | NSNull ]
{
    NSImage *bild = [a objectAtIndex: 0] == [NSNull null] ? nil : [a objectAtIndex: 0];
    id vc = [a objectAtIndex: 1] == [NSNull null] ? nil : [a objectAtIndex: 1];
    NSString *fehler = nil;
    NSString *pfad = bild ? [self speichere: bild fehler: &fehler] : nil;
    if( pfad)
    {
        [self meldung: [NSString stringWithFormat: NSLocalizedString( @"Screenshot saved: %@", nil), [pfad lastPathComponent]] in: [vc window]];
        return;
    }
    NSAlert *al = [[[NSAlert alloc] init] autorelease];
    [al setMessageText: NSLocalizedString( @"Screenshot", nil)];
    [al setInformativeText: fehler ?: NSLocalizedString( @"The picture of the viewer could not be made.", nil)];
    if( [vc window]) [al beginSheetModalForWindow: [vc window] completionHandler: nil];
    else [al runModal];
}

+ (void) ganzesBild:(id) vc
{
    if( vc == nil) { NSBeep(); return; }
    [self ablegen: @[ [self bildVon: vc] ?: [NSNull null], vc]];
}

+ (void) bereich:(id) vc
{
    NSRect r = NSZeroRect;
    if( [vc isKindOfClass: [MPRController class]]) r = [self flaecheVon: [self mprAnsichten: vc]];
    else if( [vc isKindOfClass: [ViewerController class]] && [vc imageView])
    {
        SeriesView *sv = [vc seriesView];
        NSView *quelle = ( [sv imageRows] * [sv imageColumns] > 1) ? (NSView*) sv : (NSView*) [vc imageView];
        r = [quelle convertRect: [quelle bounds] toView: nil];
    }
    if( NSIsEmptyRect( r)) { NSBeep(); return; }
    [SekhmetScreenshotRahmen schliesse];
    r = [[vc window] convertRectToScreen: r];
    SekhmetScreenshotFenster *w = [[SekhmetScreenshotFenster alloc] initWithContentRect: r styleMask: NSWindowStyleMaskBorderless backing: NSBackingStoreBuffered defer: NO];
    [w setReleasedWhenClosed: NO];
    [w setOpaque: NO];
    [w setBackgroundColor: [NSColor clearColor]];
    [w setHasShadow: NO];
    SekhmetScreenshotRahmen *rahmen = [[[SekhmetScreenshotRahmen alloc] initWithFrame: NSMakeRect( 0, 0, r.size.width, r.size.height) viewer: vc] autorelease];
    [w setContentView: rahmen];
    [[vc window] addChildWindow: w ordered: NSWindowAbove];
    [w makeKeyAndOrderFront: nil];
    [w makeFirstResponder: rahmen];
    [w invalidateCursorRectsForView: rahmen];
    sekhmetSSFenster = w;   // gehalten bis schliesse
}

+ (void) ordnerWaehlen:(id) sender
{
    NSAlert *al = [[[NSAlert alloc] init] autorelease];
    [al setMessageText: NSLocalizedString( @"Screenshot Folder", nil)];
    BOOL eigen = [[[NSUserDefaults standardUserDefaults] stringForKey: SekhmetScreenshotFolderKey] length] > 0;
    [al setInformativeText: [NSString stringWithFormat: NSLocalizedString( @"SekhVet saves screenshots (PNG, with the measurement values) in:\n%@\n\n%@", nil),
                             [self zielOrdner], eigen ? NSLocalizedString( @"This is a folder chosen for SekhVet.", nil)
                                                      : NSLocalizedString( @"This is the screenshot folder of macOS.", nil)]];
    [al addButtonWithTitle: NSLocalizedString( @"Choose Folder…", nil)];
    [al addButtonWithTitle: NSLocalizedString( @"Use the macOS Screenshot Folder", nil)];
    [al addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
    NSModalResponse r = [al runModal];
    if( r == NSAlertSecondButtonReturn) { [[NSUserDefaults standardUserDefaults] removeObjectForKey: SekhmetScreenshotFolderKey]; return; }
    if( r != NSAlertFirstButtonReturn) return;
    NSOpenPanel *op = [NSOpenPanel openPanel];
    [op setCanChooseDirectories: YES];
    [op setCanChooseFiles: NO];
    [op setCanCreateDirectories: YES];
    [op setAllowsMultipleSelection: NO];
    [op setPrompt: NSLocalizedString( @"Choose", nil)];
    [op setMessage: NSLocalizedString( @"Folder for SekhVet screenshots", nil)];
    [op setDirectoryURL: [NSURL fileURLWithPath: [self zielOrdner]]];
    if( [op runModal] == NSModalResponseOK && [[op URL] path])
        [[NSUserDefaults standardUserDefaults] setObject: [[op URL] path] forKey: SekhmetScreenshotFolderKey];
}

#pragma mark - Werkzeugleiste und Menue

// Vorderstes Betrachterfenster nach der Fensterreihenfolge (2D oder MPR); Toolbar-Panel und andere Fenster zaehlen nicht.
// Nicht nach dem Schluesselfenster: das fehlt, solange SekhVet nicht aktiv ist.
+ (id) quelleVorne
{
    for( NSWindow *w in [NSApp orderedWindows])
    {
        if( [w isVisible] == NO || [w isMiniaturized]) continue;
        id wc = [w windowController];
        if( [wc isKindOfClass: [MPRController class]]) return wc;
        if( [wc isKindOfClass: [ViewerController class]] && [[(ViewerController*) wc imageView] curDCM]) return wc;
    }
    return [ViewerController frontMostDisplayed2DViewer];
}

+ (id) viewerVon:(id) sender
{
    id wc = [[sender respondsToSelector: @selector(window)] ? [sender window] : nil windowController];
    if( [wc isKindOfClass: [ViewerController class]] || [wc isKindOfClass: [MPRController class]]) return wc;
    return [self quelleVorne];   // 2D: die Leiste haengt im Toolbar-Panel
}

+ (BOOL) knopfNimmtBereich
{
    return [[[NSUserDefaults standardUserDefaults] stringForKey: SekhmetScreenshotModeKey] isEqualToString: @"whole"] == NO;
}

static NSHashTable *ssKnoepfe = nil;   // alle Screenshot-Knoepfe (schwach), damit eine neue Wahl ueberall sichtbar wird

+ (void) zeigeWahl:(NSSegmentedControl*) seg
{
    BOOL bereich = [self knopfNimmtBereich];
    [seg setImage: ssSymbol( bereich) forSegment: 0];
    [seg setToolTip: bereich ? NSLocalizedString( @"Screenshot of an area with the measurement values: drag a frame (Ctrl-Cmd-4). ⌄ chooses what the button does.", nil)
                             : NSLocalizedString( @"Screenshot of the whole image with the measurement values (Ctrl-Cmd-3). ⌄ chooses what the button does.", nil) forSegment: 0];
    [seg setMenu: [self kleinesMenue]];   // Rechtsklick
}

+ (void) setzeKnopfBereich:(BOOL) bereich
{
    [[NSUserDefaults standardUserDefaults] setObject: bereich ? @"area" : @"whole" forKey: SekhmetScreenshotModeKey];
    for( NSSegmentedControl *seg in [ssKnoepfe allObjects]) [self zeigeWahl: seg];
}

+ (void) segmentGeklickt:(NSSegmentedControl*) seg
{
    if( [seg selectedSegment] == 1)   // ⌄: Auswahl
    {
        NSRect s = [seg bounds];
        CGFloat x = NSWidth( s) - [seg widthForSegment: 1] - 6;
        [[self kleinesMenue] popUpMenuPositioningItem: nil atLocation: NSMakePoint( x, [seg isFlipped] ? NSHeight( s) + 4 : -4) inView: seg];
        return;
    }
    id vc = [self viewerVon: seg];
    if( [self knopfNimmtBereich]) [self bereich: vc];
    else [self ganzesBild: vc];
}

// Im Menue des Knopfs: die Wahl merken und gleich ausfuehren
+ (void) menueGanz:(id) sender { [self setzeKnopfBereich: NO]; [self ganzesBild: [self quelleVorne]]; }
+ (void) menueBereich:(id) sender { [self setzeKnopfBereich: YES]; [self bereich: [self quelleVorne]]; }

+ (NSMenu*) kleinesMenue
{
    BOOL bereich = [self knopfNimmtBereich];
    NSMenu *m = [[[NSMenu alloc] initWithTitle: NSLocalizedString( @"Screenshot", nil)] autorelease];
    NSMenuItem *b = [m addItemWithTitle: NSLocalizedString( @"Select Area…", nil) action: @selector(menueBereich:) keyEquivalent: @""];
    [b setTarget: self]; [b setState: bereich ? NSControlStateValueOn : NSControlStateValueOff]; [b setImage: ssSymbol( YES)];
    NSMenuItem *g = [m addItemWithTitle: NSLocalizedString( @"Whole Image", nil) action: @selector(menueGanz:) keyEquivalent: @""];
    [g setTarget: self]; [g setState: bereich ? NSControlStateValueOff : NSControlStateValueOn]; [g setImage: ssSymbol( NO)];
    for( NSMenuItem *i in @[ b, g]) { NSImage *k = [[[i image] copy] autorelease]; [k setSize: NSMakeSize( 18, 18)]; [i setImage: k]; }
    NSMenuItem *hinweis = [m addItemWithTitle: NSLocalizedString( @"The button keeps the last choice", nil) action: nil keyEquivalent: @""];
    [hinweis setEnabled: NO];
    [m addItem: [NSMenuItem separatorItem]];
    [[m addItemWithTitle: NSLocalizedString( @"Screenshot Folder…", nil) action: @selector(ordnerWaehlen:) keyEquivalent: @""] setTarget: self];
    return m;
}

+ (void) konfiguriereToolbarItem:(NSToolbarItem*) item viewer:(id) vc
{
    [item setLabel: NSLocalizedString( @"Screenshot", nil)];
    [item setPaletteLabel: NSLocalizedString( @"Screenshot with Measurements (SekhVet)", nil)];
    [item setToolTip: NSLocalizedString( @"Screenshot with the measurement values. ⌄: area or whole image, folder.", nil)];
    NSSegmentedControl *seg = [[[NSSegmentedControl alloc] initWithFrame: NSMakeRect( 0, 0, 60, 25)] autorelease];
    [seg setSegmentStyle: NSSegmentStyleTexturedRounded];
    [seg setSegmentCount: 2];
    [[seg cell] setTrackingMode: NSSegmentSwitchTrackingMomentary];
    [seg setImage: ssPfeil() forSegment: 1];
    [seg setWidth: 40 forSegment: 0];   // wie Norberg / Distraction Index
    [seg setWidth: 14 forSegment: 1];
    [seg setToolTip: NSLocalizedString( @"Choose what the button does: select an area or the whole image; screenshot folder", nil) forSegment: 1];
    [seg setTarget: self];
    [seg setAction: @selector(segmentGeklickt:)];
    [self zeigeWahl: seg];
    if( ssKnoepfe == nil) ssKnoepfe = [[NSHashTable weakObjectsHashTable] retain];
    [ssKnoepfe addObject: seg];
    [item setView: seg];
    NSSize sz = [seg frame].size;
    [item setMinSize: sz];
    [item setMaxSize: sz];
    NSMenuItem *mi = [[[NSMenuItem alloc] initWithTitle: [item label] action: nil keyEquivalent: @""] autorelease];
    [mi setSubmenu: [self kleinesMenue]];
    [item setMenuFormRepresentation: mi];
}

+ (void) installiereMenue:(NSMenu*) sek target:(id) target
{
    NSEventModifierFlags maske = NSEventModifierFlagCommand | NSEventModifierFlagControl;
    NSMenuItem *ganz = [sek addItemWithTitle: NSLocalizedString( @"Screenshot of the Image (with Measurements)", nil) action: @selector(sekhmetScreenshotGanz:) keyEquivalent: @"3"];
    [ganz setKeyEquivalentModifierMask: maske]; [ganz setTarget: target];
    NSMenuItem *teil = [sek addItemWithTitle: NSLocalizedString( @"Screenshot of an Area…", nil) action: @selector(sekhmetScreenshotBereich:) keyEquivalent: @"4"];
    [teil setKeyEquivalentModifierMask: maske]; [teil setTarget: target];
    [[sek addItemWithTitle: NSLocalizedString( @"Screenshot Folder…", nil) action: @selector(sekhmetScreenshotOrdner:) keyEquivalent: @""] setTarget: target];
    // Doppelbelegung freimachen (wie Paket FR mit Cmd-T)
    NSMutableArray *menues = [NSMutableArray arrayWithObject: [NSApp mainMenu]];
    while( [menues count])
    {
        NSMenu *m = [menues lastObject]; [menues removeLastObject];
        for( NSMenuItem *it in [m itemArray])
        {
            if( [it submenu]) [menues addObject: [it submenu]];
            if( it == ganz || it == teil) continue;
            NSEventModifierFlags mm = [it keyEquivalentModifierMask] & ( NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl | NSEventModifierFlagShift);
            if( mm == maske && ( [[it keyEquivalent] isEqualToString: @"3"] || [[it keyEquivalent] isEqualToString: @"4"]))
            {
                NSLog( @"SekhVet Paket FV: Ctrl-Cmd-%@ was also on \"%@\" -- shortcut removed there", [it keyEquivalent], [it title]);
                [it setKeyEquivalent: @""];
            }
        }
    }
}

#if SEKHVET_TESTHAKEN
#pragma mark - Test (SEKHVET_SCREENSHOT_TEST=<s>, SEKHVET_SCREENSHOT_KNOCKOUT=1)

static int ssFail = 0, ssVersuche = 0;

static void ssCheck( int n, BOOL ok, NSString *was)
{
    if( !ok) ssFail++;
    NSLog( @"SekhVet Screenshot-Test %d %@: %@", n, ok ? @"OK" : @"FAIL", was);
}

static NSUInteger ssUnterschied( NSImage *a, NSImage *b)
{
    NSBitmapImageRep *ra = [SekhmetScreenshot bitmap: a], *rb = [SekhmetScreenshot bitmap: b];
    if( [ra pixelsWide] != [rb pixelsWide] || [ra pixelsHigh] != [rb pixelsHigh]) return NSUIntegerMax;
    NSUInteger n = 0;
    for( NSInteger y = 0; y < [ra pixelsHigh]; y++)
        for( NSInteger x = 0; x < [ra pixelsWide]; x++)
        {
            NSUInteger pa[4] = { 0 }, pb[4] = { 0 };
            [ra getPixel: pa atX: x y: y]; [rb getPixel: pb atX: x y: y];
            if( pa[0] != pb[0] || pa[1] != pb[1] || pa[2] != pb[2]) n++;
        }
    return n;
}

static BOOL ssBlockGleich( NSImage *gross, NSInteger gx, NSInteger gy, NSImage *klein, NSInteger kx, NSInteger ky, NSInteger n)
{
    NSBitmapImageRep *g = [SekhmetScreenshot bitmap: gross], *k = [SekhmetScreenshot bitmap: klein];
    for( NSInteger y = 0; y < n; y++)
        for( NSInteger x = 0; x < n; x++)
        {
            NSUInteger pg[4] = { 0 }, pk[4] = { 0 };
            [g getPixel: pg atX: gx + x y: gy + y]; [k getPixel: pk atX: kx + x y: ky + y];
            if( pg[0] != pk[0] || pg[1] != pk[1] || pg[2] != pk[2]) return NO;
        }
    return YES;
}

+ (void) debugFromEnvironment
{
    ViewerController *vc = [ViewerController frontMostDisplayed2DViewer];
    if( vc == nil || [[vc imageView] curDCM] == nil)
    {
        if( ++ssVersuche < 12) { [self performSelector: _cmd withObject: nil afterDelay: 5]; return; }
        ssCheck( 0, NO, @"kein 2D-Betrachter offen"); NSLog( @"SekhVet Screenshot-Test fertig: %d FAIL", ssFail); return;
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    id altOrdner = [[[ud objectForKey: SekhmetScreenshotFolderKey] retain] autorelease];
    id altCmd = [[[ud objectForKey: SekhmetCmdShiftHidesLabelsKey] retain] autorelease];
    NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent: @"sekhvet-screenshot-test"];
    [[NSFileManager defaultManager] removeItemAtPath: dir error: nil];
    DCMView *iv = [vc imageView];
    DCMPix *pix = [iv curDCM];

    // 1 Vorgabe-Ordner = macOS
    [ud removeObjectForKey: SekhmetScreenshotFolderKey];
    [ud removeObjectForKey: SekhmetCmdShiftHidesLabelsKey];
    ssCheck( 1, [[self zielOrdner] isEqualToString: [self macOSOrdner]] && [[NSFileManager defaultManager] fileExistsAtPath: [self zielOrdner]],
             [NSString stringWithFormat: @"Vorgabe-Ordner = macOS-Screenshot-Ordner (%@)", [self zielOrdner]]);

    // Messung: Strecke quer durch die Bildmitte
    ROI *len = [[[ROI alloc] initWithType: tMesure :pix.pixelSpacingX :pix.pixelSpacingY :[DCMPix originCorrectedAccordingToOrientation: pix]] autorelease];
    [len setCurView: iv];
    [[len points] addObject: [MyPoint point: NSMakePoint( pix.pwidth * 0.25, pix.pheight * 0.5)]];
    [[len points] addObject: [MyPoint point: NSMakePoint( pix.pwidth * 0.75, pix.pheight * 0.5)]];
    for( ROI *o in [iv curRoiList]) [o setROIMode: ROI_sleep];
    [[iv curRoiList] addObject: len];
    [len setROIMode: ROI_sleep];
    [iv setNeedsDisplay: YES];
    [iv display];

    // 2 Cmd+Shift wie beim macOS-Kuerzel: Messwerte bleiben (Vorgabe)
    NSEvent *cmdShift = [NSEvent keyEventWithType: NSEventTypeFlagsChanged location: NSZeroPoint modifierFlags: NSEventModifierFlagCommand | NSEventModifierFlagShift
                                        timestamp: 0 windowNumber: [[vc window] windowNumber] context: nil characters: @"" charactersIgnoringModifiers: @"" isARepeat: NO keyCode: 56];
    NSEvent *los = [NSEvent keyEventWithType: NSEventTypeFlagsChanged location: NSZeroPoint modifierFlags: 0
                                   timestamp: 0 windowNumber: [[vc window] windowNumber] context: nil characters: @"" charactersIgnoringModifiers: @"" isARepeat: NO keyCode: 56];
    [iv flagsChanged: cmdShift];
    ssCheck( 2, [iv suppressLabels] == NO, [NSString stringWithFormat: @"Cmd+Shift gehalten: Messwerte bleiben (suppressLabels = %d)", [iv suppressLabels]]);
    NSImage *mitKuerzel = [self bildVon: vc zuruecksetzen: NO];
    [iv flagsChanged: los];

    // 3 Bild der Ansicht: Groesse = Ansicht in Bildschirmpixeln
    NSImage *a = [self bildVon: vc];
    CGFloat f = [[vc window] backingScaleFactor];
    NSSize soll = NSMakeSize( NSWidth( [iv bounds]) * f, NSHeight( [iv bounds]) * f);
    NSBitmapImageRep *ra = [self bitmap: a];
    ssCheck( 3, ra && fabs( [ra pixelsWide] - soll.width) <= 1 && fabs( [ra pixelsHigh] - soll.height) <= 1,
             [NSString stringWithFormat: @"Bild %ld x %ld, Ansicht %.0f x %.0f (Faktor %.0f)", (long) [ra pixelsWide], (long) [ra pixelsHigh], soll.width, soll.height, f]);

    // 4 Gegenprobe: altes Verhalten eingeschaltet -> Cmd+Shift blendet aus, das Bild verliert genau die Messwerte
    [ud setBool: YES forKey: SekhmetCmdShiftHidesLabelsKey];
    [iv flagsChanged: cmdShift];
    BOOL ausgeblendet = [iv suppressLabels];
    NSImage *ohne = [self bildVon: vc zuruecksetzen: NO];
    [iv flagsChanged: los];
    BOOL wiederDa = [iv suppressLabels] == NO;
    [ud removeObjectForKey: SekhmetCmdShiftHidesLabelsKey];
    NSUInteger textPixel = ssUnterschied( a, ohne), kuerzelDiff = ssUnterschied( a, mitKuerzel);
    ssCheck( 4, ausgeblendet && wiederDa && textPixel > 50 && textPixel != NSUIntegerMax,
             [NSString stringWithFormat: @"Einstellung an: Cmd+Shift blendet aus (%d), loslassen zeigt wieder (%d); %lu Pixel nur mit Messwerten", ausgeblendet, wiederDa, (unsigned long) textPixel]);
    ssCheck( 5, kuerzelDiff == 0, [NSString stringWithFormat: @"Bild bei gehaltenem Cmd+Shift = Bild ohne Taste (%lu Pixel verschieden)", (unsigned long) kuerzelDiff]);

    // 6 Ablage im eingestellten Ordner, nie ueberschreiben
    [ud setObject: dir forKey: SekhmetScreenshotFolderKey];
    NSString *fehler = nil;
    NSString *p1 = [self speichere: a fehler: &fehler], *p2 = [self speichere: a fehler: &fehler];
    NSBitmapImageRep *gelesen = p1 ? (NSBitmapImageRep*) [NSBitmapImageRep imageRepWithContentsOfFile: p1] : nil;
    ssCheck( 6, p1 && p2 && ![p1 isEqualToString: p2] && [[p1 stringByDeletingLastPathComponent] isEqualToString: dir] && [gelesen pixelsWide] == [ra pixelsWide],
             [NSString stringWithFormat: @"PNG im Ordner: %@ und %@ (%@)", [p1 lastPathComponent], [p2 lastPathComponent], fehler ?: @"ok"]);

    // 7 Ausschnitt: Groesse und Lage (unsymmetrisch, damit ein Kippen auffaellt)
    NSRect anteil = NSMakeRect( 0.1, 0.2, 0.3, 0.4);
    NSImage *t = [self bild: a ausschnitt: anteil];
    NSBitmapImageRep *rt = [self bitmap: t];
    NSInteger W = [ra pixelsWide], H = [ra pixelsHigh];
    NSInteger x0 = lround( 0.1 * W), yOben = lround( ( 1 - 0.2 - 0.4) * H);
    BOOL ecke = rt && ssBlockGleich( a, x0, yOben, t, 0, 0, 16), gekippt = rt && ssBlockGleich( a, x0, lround( 0.2 * H), t, 0, 0, 16);
    ssCheck( 7, rt && [rt pixelsWide] == lround( 0.3 * W) && [rt pixelsHigh] == lround( 0.4 * H) && ecke,
             [NSString stringWithFormat: @"Ausschnitt %ld x %ld (soll %ld x %ld), Ecke oben links = Bild bei (%ld, %ld): %d (gekippt waere %d)", (long) [rt pixelsWide], (long) [rt pixelsHigh], lround( 0.3 * W), lround( 0.4 * H), (long) x0, (long) yOben, ecke, gekippt]);

    // 8 Rahmen-Fenster: oeffnet ueber der Ansicht, Uebernahme legt eine Datei ab und schliesst
    [self bereich: vc];
    SekhmetScreenshotRahmen *rahmen = (SekhmetScreenshotRahmen*) [sekhmetSSFenster contentView];
    NSRect rv = [[vc window] convertRectToScreen: [iv convertRect: [iv bounds] toView: nil]];
    BOOL offen = sekhmetSSFenster && NSEqualRects( NSIntegralRect( [sekhmetSSFenster frame]), NSIntegralRect( rv)) && [sekhmetSSFenster parentWindow] == [vc window];
    NSUInteger vorher = [[[NSFileManager defaultManager] contentsOfDirectoryAtPath: dir error: nil] count];
    [rahmen uebernimm: anteil];
    NSArray *danach = [[NSFileManager defaultManager] contentsOfDirectoryAtPath: dir error: nil];
    ssCheck( 8, offen && sekhmetSSFenster == nil && [danach count] == vorher + 1,
             [NSString stringWithFormat: @"Rahmen ueber der Ansicht (%d), nach Uebernahme zu, %lu -> %lu Dateien", offen, (unsigned long) vorher, (unsigned long) [danach count]]);
    [self bereich: vc];
    [(SekhmetScreenshotRahmen*)[sekhmetSSFenster contentView] abbrechen];
    ssCheck( 9, sekhmetSSFenster == nil && [[[NSFileManager defaultManager] contentsOfDirectoryAtPath: dir error: nil] count] == [danach count], @"Esc: Rahmen zu, keine Datei");

    // 10 Menue: Ctrl-Cmd-3/-4 genau einmal, an den Screenshot-Eintraegen
    int n3 = 0, n4 = 0; NSString *a3 = @"", *a4 = @"";
    NSMutableArray *menues = [NSMutableArray arrayWithObject: [NSApp mainMenu]];
    while( [menues count])
    {
        NSMenu *m = [menues lastObject]; [menues removeLastObject];
        for( NSMenuItem *it in [m itemArray])
        {
            if( [it submenu]) [menues addObject: [it submenu]];
            NSEventModifierFlags mm = [it keyEquivalentModifierMask] & ( NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl | NSEventModifierFlagShift);
            if( mm != ( NSEventModifierFlagCommand | NSEventModifierFlagControl)) continue;
            if( [[it keyEquivalent] isEqualToString: @"3"]) { n3++; a3 = NSStringFromSelector( [it action]); }
            if( [[it keyEquivalent] isEqualToString: @"4"]) { n4++; a4 = NSStringFromSelector( [it action]); }
        }
    }
    BOOL eigenesKuerzel = getenv( "SEKHVET_SCREENSHOT_USERKEY") != NULL;   // App-Kurzbefehl ersetzt Ctrl-Cmd-4
    ssCheck( 10, n3 == 1 && n4 == ( eigenesKuerzel ? 0 : 1) && [a3 isEqualToString: @"sekhmetScreenshotGanz:"] && ( eigenesKuerzel || [a4 isEqualToString: @"sekhmetScreenshotBereich:"]),
             [NSString stringWithFormat: @"Menue: Ctrl-Cmd-3 %dx (%@), Ctrl-Cmd-4 %dx (%@)%@", n3, a3, n4, a4, eigenesKuerzel ? @" -- eigenes Kuerzel gesetzt, Ctrl-Cmd-4 soll frei sein" : @""]);

    // 10b Tastatur durchs Hauptmenue wie ein echter Tastendruck: Ctrl-Cmd-4 oeffnet den Rahmen; mit SEKHVET_SCREENSHOT_USERKEY
    // (App-Kurzbefehl aus den Systemeinstellungen, z.B. "~@9" = Opt-Cmd-9) muss das eigene Kuerzel den Rahmen oeffnen.
    {
        NSInteger fenster = [[vc window] windowNumber];
        BOOL (^druecke)( NSString*, NSEventModifierFlags, unsigned short) = ^BOOL( NSString *z, NSEventModifierFlags f, unsigned short code) {
            NSEvent *e = [NSEvent keyEventWithType: NSEventTypeKeyDown location: NSZeroPoint modifierFlags: f timestamp: [[NSProcessInfo processInfo] systemUptime]
                                      windowNumber: fenster context: nil characters: z charactersIgnoringModifiers: z isARepeat: NO keyCode: code];
            [[NSApp mainMenu] performKeyEquivalent: e];
            BOOL auf = sekhmetSSFenster != nil;
            if( auf) [(SekhmetScreenshotRahmen*)[sekhmetSSFenster contentView] abbrechen];
            return auf;
        };
        BOOL std4 = druecke( @"4", NSEventModifierFlagControl | NSEventModifierFlagCommand, 21);
        const char *uk = getenv( "SEKHVET_SCREENSHOT_USERKEY");
        NSMenuItem *teil = nil;
        for( NSMenuItem *it in [[[[NSApp mainMenu] itemArray] valueForKey: @"submenu"] valueForKeyPath: @"@unionOfArrays.itemArray"]) if( [it action] == @selector(sekhmetScreenshotBereich:)) teil = it;
        NSString *info = [NSString stringWithFormat: @"Eintrag: keyEquivalent \"%@\" Maske %lx, userKeyEquivalent \"%@\"", [teil keyEquivalent], (unsigned long) [teil keyEquivalentModifierMask], [teil userKeyEquivalent]];
        if( uk && *uk)
        {
            BOOL eigen = druecke( @"9", NSEventModifierFlagOption | NSEventModifierFlagCommand, 25);
            ssCheck( 10, eigen, [NSString stringWithFormat: @"(b) App-Kurzbefehl Opt-Cmd-9 oeffnet den Rahmen: %d; Ctrl-Cmd-4 danach: %d; %@", eigen, std4, info]);
        }
        else ssCheck( 10, std4, [NSString stringWithFormat: @"(b) Tastendruck Ctrl-Cmd-4 durchs Hauptmenue oeffnet den Rahmen: %d; %@", std4, info]);
    }

    // 11 Werkzeugleiste: Knopf da, hinter "Export"
    NSArray *ids = [[[vc toolbar] items] valueForKey: @"itemIdentifier"];   // Horos: die Leiste haengt im Toolbar-Panel, nicht am Fenster
    NSUInteger iS = [ids indexOfObject: SekhmetScreenshotToolbarItemIdentifier], iE = [ids indexOfObject: @"Export.icns"];
    ssCheck( 11, iS != NSNotFound && ( iE == NSNotFound || iS == iE + 1), [NSString stringWithFormat: @"Werkzeugleiste: Screenshot an %ld, Export an %ld", (long) iS, (long) iE]);

    // 12 Einfuegen in eine bestehende Leiste MIT "Export" (wie bei den meisten Anwendern): Knopf weg, Merker weg, Export an Stelle 2,
    //    dann die Einfuege-Routine wie beim Oeffnen eines Viewers -> Screenshot muss direkt hinter Export stehen. Danach Ausgangslage.
    {
        NSToolbar *tb = [vc toolbar];
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        BOOL merker = [ud boolForKey: @"SekhmetScreenshotToolbarInserted"];
        NSUInteger i0 = [[[tb items] valueForKey: @"itemIdentifier"] indexOfObject: SekhmetScreenshotToolbarItemIdentifier];
        if( i0 != NSNotFound) [tb removeItemAtIndex: i0];
        BOOL exportNeu = [[[tb items] valueForKey: @"itemIdentifier"] containsObject: @"Export.icns"] == NO;
        if( exportNeu) [tb insertItemWithItemIdentifier: @"Export.icns" atIndex: 2];
        [ud setBool: NO forKey: @"SekhmetScreenshotToolbarInserted"];
        [vc performSelector: @selector(sekhmetEnsureNorbergToolbarItem)];
        NSArray *n = [[tb items] valueForKey: @"itemIdentifier"];
        NSUInteger e = [n indexOfObject: @"Export.icns"], s = [n indexOfObject: SekhmetScreenshotToolbarItemIdentifier];
        ssCheck( 12, e != NSNotFound && s == e + 1 && [ud boolForKey: @"SekhmetScreenshotToolbarInserted"],
                 [NSString stringWithFormat: @"Einfuegen bei vorhandenem Export: Export an %ld, Screenshot an %ld, Merker %d", (long) e, (long) s, [ud boolForKey: @"SekhmetScreenshotToolbarInserted"]]);
        // Ausgangslage
        if( s != NSNotFound) [tb removeItemAtIndex: s];
        if( exportNeu) { NSUInteger k = [[[tb items] valueForKey: @"itemIdentifier"] indexOfObject: @"Export.icns"]; if( k != NSNotFound) [tb removeItemAtIndex: k]; }
        if( i0 != NSNotFound) [tb insertItemWithItemIdentifier: SekhmetScreenshotToolbarItemIdentifier atIndex: MIN( i0, [[tb items] count])];
        [ud setBool: merker forKey: @"SekhmetScreenshotToolbarInserted"];
    }

    // fuer die Sichtpruefung
    NSString *sicht = [@"~/Projects/sekhvet-screenshot-test" stringByExpandingTildeInPath];
    {   // Display-Fenster mit dem neuen Schalter als Bild (display-fenster.png)
        Class dp = NSClassFromString( @"SekhmetDisplayPanel");
        NSWindowController *wc = [dp performSelector: @selector(shared)];
        [wc showWindow: nil];
        NSView *cv = [[wc window] contentView];
        [[NSFileManager defaultManager] createDirectoryAtPath: sicht withIntermediateDirectories: YES attributes: nil error: nil];
        NSBitmapImageRep *r = [cv bitmapImageRepForCachingDisplayInRect: [cv bounds]];
        [cv cacheDisplayInRect: [cv bounds] toBitmapImageRep: r];
        [[r representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [sicht stringByAppendingPathComponent: @"display-fenster.png"] atomically: YES];
        // 13 Schalter im Display-Fenster: vorhanden, im Fenster, ueberdeckt nichts, Klick schaltet die Einstellung hin und zurueck
        NSButton *knopf = nil; NSMutableArray *alle = [NSMutableArray array], *stapel = [NSMutableArray arrayWithObject: cv];
        while( [stapel count]) { NSView *v = [stapel lastObject]; [stapel removeLastObject]; for( NSView *s in [v subviews]) { [stapel addObject: s]; [alle addObject: s]; if( [s isKindOfClass: [NSButton class]] && [(NSButton*)s action] == @selector(cmdShiftChanged:)) knopf = (NSButton*) s; } }
        NSRect kf = knopf ? [cv convertRect: [knopf bounds] fromView: knopf] : NSZeroRect;
        NSString *ueber = nil;
        for( NSView *s in alle) if( s != knopf && [s isHidden] == NO && [s superview] == [knopf superview] && NSIntersectsRect( NSInsetRect( kf, 2, 2), [cv convertRect: [s bounds] fromView: s]))
            ueber = [NSString stringWithFormat: @"%@ \"%@\"", NSStringFromClass( [s class]), [s respondsToSelector: @selector(stringValue)] ? [(id)s stringValue] : @""];
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        BOOL vorher = [ud boolForKey: SekhmetCmdShiftHidesLabelsKey];
        [knopf performClick: nil]; BOOL eins = [ud boolForKey: SekhmetCmdShiftHidesLabelsKey];
        [knopf performClick: nil]; BOOL zwei = [ud boolForKey: SekhmetCmdShiftHidesLabelsKey];
        ssCheck( 13, knopf && NSContainsRect( [cv bounds], kf) && ueber == nil && eins != vorher && zwei == vorher,
                 [NSString stringWithFormat: @"Display-Fenster: Schalter \"%@\" bei %@ im Fenster %@, ueberdeckt: %@, Klick %d -> %d -> %d", [knopf title], NSStringFromRect( kf), NSStringFromSize( [cv bounds].size), ueber ?: @"nichts", vorher, eins, zwei]);
        [[wc window] orderOut: nil];
    }
    [[NSFileManager defaultManager] createDirectoryAtPath: sicht withIntermediateDirectories: YES attributes: nil error: nil];
    [[[self bitmap: a] representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [sicht stringByAppendingPathComponent: @"mit-messwerten.png"] atomically: YES];
    [[[self bitmap: ohne] representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [sicht stringByAppendingPathComponent: @"gegenprobe-ausgeblendet.png"] atomically: YES];
    [[[self bitmap: t] representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [sicht stringByAppendingPathComponent: @"ausschnitt.png"] atomically: YES];

    // aufraeumen
    [[iv curRoiList] removeObject: len];
    [iv setNeedsDisplay: YES];
    [[NSFileManager defaultManager] removeItemAtPath: dir error: nil];
    if( altOrdner) [ud setObject: altOrdner forKey: SekhmetScreenshotFolderKey]; else [ud removeObjectForKey: SekhmetScreenshotFolderKey];
    if( altCmd) [ud setObject: altCmd forKey: SekhmetCmdShiftHidesLabelsKey]; else [ud removeObjectForKey: SekhmetCmdShiftHidesLabelsKey];
    [self performSelector: @selector(testKnopf:) withObject: vc afterDelay: 1];
}

static NSSegmentedControl *ssKnopfIn( NSToolbar *tb)
{
    for( NSToolbarItem *it in [tb items])
        if( [[it itemIdentifier] isEqualToString: SekhmetScreenshotToolbarItemIdentifier] && [[it view] isKindOfClass: [NSSegmentedControl class]]) return (NSSegmentedControl*) [it view];
    return nil;
}

static NSUInteger ssDateien( NSString *dir) { return [[[NSFileManager defaultManager] contentsOfDirectoryAtPath: dir error: nil] count]; }

// 14-15 Knopf mit Wahl (Vorgabe Bereich); 16-22 MPR
+ (void) testKnopf:(ViewerController*) vc
{
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    id altModus = [[[ud objectForKey: SekhmetScreenshotModeKey] retain] autorelease], altOrdner = [[[ud objectForKey: SekhmetScreenshotFolderKey] retain] autorelease];
    NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent: @"sekhvet-screenshot-test2"];
    [[NSFileManager defaultManager] removeItemAtPath: dir error: nil];
    [ud setObject: dir forKey: SekhmetScreenshotFolderKey];
    [ud removeObjectForKey: SekhmetScreenshotModeKey];
    NSSegmentedControl *seg = ssKnopfIn( [vc toolbar]);
    [seg setSelectedSegment: 0]; [seg sendAction: [seg action] to: [seg target]];
    BOOL rahmen = sekhmetSSFenster != nil && [sekhmetSSFenster parentWindow] == [vc window];
    if( sekhmetSSFenster) [(SekhmetScreenshotRahmen*)[sekhmetSSFenster contentView] abbrechen];
    ssCheck( 14, seg && [self knopfNimmtBereich] && rahmen && [seg segmentCount] == 2 && [[seg imageForSegment: 0] size].width == 32,
             [NSString stringWithFormat: @"2D-Knopf: Vorgabe Bereich (%d), Klick oeffnet den Rahmen (%d), Symbol %@", [self knopfNimmtBereich], rahmen, NSStringFromSize( [[seg imageForSegment: 0] size])]);
    NSImage *vorher = [seg imageForSegment: 0];
    NSMenu *m = [self kleinesMenue];
    NSMenuItem *ganz = nil; for( NSMenuItem *i in [m itemArray]) if( [i action] == @selector(menueGanz:)) ganz = i;
    NSUInteger n0 = ssDateien( dir);
    [m performActionForItemAtIndex: [m indexOfItem: ganz]];   // Menue ⌄: "Whole Image" merkt sich die Wahl und macht gleich ein Bild
    NSUInteger n1 = ssDateien( dir);
    [seg setSelectedSegment: 0]; [seg sendAction: [seg action] to: [seg target]];   // Knopf jetzt: ganzes Bild, ohne Rahmen
    NSUInteger n2 = ssDateien( dir);
    BOOL keinRahmen = sekhmetSSFenster == nil;
    ssCheck( 15, [[ud stringForKey: SekhmetScreenshotModeKey] isEqualToString: @"whole"] && n1 == n0 + 1 && n2 == n1 + 1 && keinRahmen && [seg imageForSegment: 0] != vorher,
             [NSString stringWithFormat: @"Wahl \"Whole Image\": gemerkt (%@), Dateien %lu -> %lu -> %lu, kein Rahmen %d, Symbol gewechselt %d", [ud stringForKey: SekhmetScreenshotModeKey], (unsigned long) n0, (unsigned long) n1, (unsigned long) n2, keinRahmen, [seg imageForSegment: 0] != vorher]);
    [self setzeKnopfBereich: YES];
    if( altModus) [ud setObject: altModus forKey: SekhmetScreenshotModeKey]; else [ud removeObjectForKey: SekhmetScreenshotModeKey];
    if( altOrdner) [ud setObject: altOrdner forKey: SekhmetScreenshotFolderKey]; else [ud removeObjectForKey: SekhmetScreenshotFolderKey];
    [[NSFileManager defaultManager] removeItemAtPath: dir error: nil];
    // MPR oeffnen
    [vc mprViewer: nil];
    [self performSelector: @selector(testMPR:) withObject: @[ vc, @0] afterDelay: 6];
}

+ (void) testMPR:(NSArray*) a
{
    ViewerController *vc = [a objectAtIndex: 0];
    MPRController *mpr = nil;
    for( NSWindow *w in [NSApp windows]) if( [w isVisible] && [[w windowController] isKindOfClass: [MPRController class]]) mpr = [w windowController];
    if( mpr == nil || [[self mprAnsichten: mpr] count] == 0)
    {
        if( [[a objectAtIndex: 1] intValue] < 6) { [self performSelector: _cmd withObject: @[ vc, @([[a objectAtIndex: 1] intValue] + 1)] afterDelay: 5]; return; }
        ssCheck( 16, NO, @"MPR-Fenster nicht offen (Serie fuer MPR geeignet?)");
        NSLog( @"SekhVet Screenshot-Test fertig: %d FAIL", ssFail); return;
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    id altModus = [[[ud objectForKey: SekhmetScreenshotModeKey] retain] autorelease], altOrdner = [[[ud objectForKey: SekhmetScreenshotFolderKey] retain] autorelease];
    NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent: @"sekhvet-screenshot-test3"];
    [[NSFileManager defaultManager] removeItemAtPath: dir error: nil];
    [ud setObject: dir forKey: SekhmetScreenshotFolderKey];
    [ud removeObjectForKey: SekhmetScreenshotModeKey];
    [[mpr window] makeKeyAndOrderFront: nil];
    [[mpr window] display];

    // 16 Leiste: Knopf hinter Export, Merker
    NSArray *ids = [[[[mpr window] toolbar] items] valueForKey: @"itemIdentifier"];
    NSUInteger iS = [ids indexOfObject: SekhmetScreenshotToolbarItemIdentifier], iE = [ids indexOfObject: @"Export.icns"];
    ssCheck( 16, iS != NSNotFound && ( iE == NSNotFound || iS == iE + 1) && [ud boolForKey: @"SekhmetScreenshotToolbarInsertedMPR"],
             [NSString stringWithFormat: @"MPR-Leiste: Screenshot an %ld, Export an %ld, Merker %d", (long) iS, (long) iE, [ud boolForKey: @"SekhmetScreenshotToolbarInsertedMPR"]]);

    // 17 Bild = alle sichtbaren Ansichten, Groesse = deren Flaeche in Bildschirmpixeln (Trennlinien fallen weg)
    NSArray *ans = [self mprAnsichten: mpr];
    NSResponder *fr = [[mpr window] firstResponder];
    NSImage *bild = [self bildVon: mpr];
    NSBitmapImageRep *rb = [self bitmap: bild];
    CGFloat f = [[mpr window] backingScaleFactor];
    NSRect fl = [self flaecheVon: ans];
    BOOL frZurueck = [[mpr window] firstResponder] == fr;
    ssCheck( 17, rb && fabs( [rb pixelsWide] - NSWidth( fl) * f) <= 12 && fabs( [rb pixelsHigh] - NSHeight( fl) * f) <= 12 && frZurueck,
             [NSString stringWithFormat: @"MPR-Bild %ld x %ld aus %lu Ansichten, Flaeche %.0f x %.0f; Fokus zurueck %d", (long) [rb pixelsWide], (long) [rb pixelsHigh], (unsigned long) [ans count], NSWidth( fl) * f, NSHeight( fl) * f, frZurueck]);

    // 18 Messung in einer MPR-Ansicht kommt ins Bild (Gegenprobe ohne Messung)
    MPRDCMView *v1 = [ans objectAtIndex: 0];
    DCMPix *pix = [v1 curDCM];
    ROI *len = [[[ROI alloc] initWithType: tMesure :pix.pixelSpacingX :pix.pixelSpacingY :[DCMPix originCorrectedAccordingToOrientation: pix]] autorelease];
    [len setCurView: v1];
    [[len points] addObject: [MyPoint point: NSMakePoint( pix.pwidth * 0.3, pix.pheight * 0.4)]];
    [[len points] addObject: [MyPoint point: NSMakePoint( pix.pwidth * 0.7, pix.pheight * 0.4)]];
    [[v1 curRoiList] addObject: len];
    [len setROIMode: ROI_sleep];
    NSImage *mit = [self bildVon: mpr];
    [[v1 curRoiList] removeObject: len];
    NSImage *ohne = [self bildVon: mpr];
    NSUInteger diff = ssUnterschied( mit, ohne);
    ssCheck( 18, diff > 50 && diff != NSUIntegerMax, [NSString stringWithFormat: @"Messung im MPR sichtbar: %lu Pixel nur mit Messung", (unsigned long) diff]);

    // 19 Ausschnitt-Ecke
    NSRect anteil = NSMakeRect( 0.1, 0.2, 0.3, 0.4);
    NSImage *teil = [self bild: ohne ausschnitt: anteil];
    NSInteger W = [[self bitmap: ohne] pixelsWide], H = [[self bitmap: ohne] pixelsHigh];
    BOOL ecke = teil && ssBlockGleich( ohne, lround( 0.1 * W), lround( ( 1 - 0.2 - 0.4) * H), teil, 0, 0, 16);
    ssCheck( 19, ecke, [NSString stringWithFormat: @"MPR-Ausschnitt %@, Ecke stimmt %d", NSStringFromSize( [teil size]), ecke]);

    // 20 Knopf im MPR (Vorgabe Bereich): Rahmen genau ueber den Ansichten; Uebernahme legt eine Datei ab
    NSSegmentedControl *seg = ssKnopfIn( [[mpr window] toolbar]);
    [seg setSelectedSegment: 0]; [seg sendAction: [seg action] to: [seg target]];
    NSRect soll = [[mpr window] convertRectToScreen: fl];
    BOOL ueber = sekhmetSSFenster && NSEqualRects( NSIntegralRect( [sekhmetSSFenster frame]), NSIntegralRect( soll)) && [sekhmetSSFenster parentWindow] == [mpr window];
    NSUInteger n0 = ssDateien( dir);
    if( sekhmetSSFenster) [(SekhmetScreenshotRahmen*)[sekhmetSSFenster contentView] uebernimm: anteil];
    ssCheck( 20, seg && ueber && ssDateien( dir) == n0 + 1, [NSString stringWithFormat: @"MPR-Knopf: Rahmen ueber den Ansichten %d (%@ / %@), Datei %lu -> %lu", ueber, NSStringFromRect( [sekhmetSSFenster frame]), NSStringFromRect( soll), (unsigned long) n0, (unsigned long) ssDateien( dir)]);

    // 21 Ctrl-Cmd-4 mit dem MPR-Fenster vorne: Rahmen ueber dem MPR, nicht ueber dem 2D-Betrachter
    [[mpr window] makeKeyAndOrderFront: nil];
    NSEvent *e = [NSEvent keyEventWithType: NSEventTypeKeyDown location: NSZeroPoint modifierFlags: NSEventModifierFlagControl | NSEventModifierFlagCommand timestamp: [[NSProcessInfo processInfo] systemUptime]
                              windowNumber: [[mpr window] windowNumber] context: nil characters: @"4" charactersIgnoringModifiers: @"4" isARepeat: NO keyCode: 21];
    [[NSApp mainMenu] performKeyEquivalent: e];
    BOOL mprRahmen = sekhmetSSFenster && [sekhmetSSFenster parentWindow] == [mpr window];
    NSString *eltern = NSStringFromClass( [[[sekhmetSSFenster parentWindow] windowController] class]);
    if( sekhmetSSFenster) [(SekhmetScreenshotRahmen*)[sekhmetSSFenster contentView] abbrechen];
    ssCheck( 21, mprRahmen, [NSString stringWithFormat: @"Ctrl-Cmd-4 im MPR: Rahmen am %@ (Schluesselfenster %@)", eltern ?: @"nichts", NSStringFromClass( [[[NSApp keyWindow] windowController] class])]);

    // 22 Einfuegen in eine gespeicherte MPR-Leiste: Knopf raus, Merker weg, Export da -> Einfuege-Routine wie beim Oeffnen
    {
        NSToolbar *tb = [[mpr window] toolbar];
        NSUInteger k = [[[tb items] valueForKey: @"itemIdentifier"] indexOfObject: SekhmetScreenshotToolbarItemIdentifier];
        if( k != NSNotFound) [tb removeItemAtIndex: k];
        [ud setBool: NO forKey: @"SekhmetScreenshotToolbarInsertedMPR"];
        [mpr performSelector: @selector(sekhmetScreenshotInMPRLeiste)];
        NSArray *n = [[tb items] valueForKey: @"itemIdentifier"];
        NSUInteger e2 = [n indexOfObject: @"Export.icns"], s2 = [n indexOfObject: SekhmetScreenshotToolbarItemIdentifier];
        ssCheck( 22, s2 != NSNotFound && ( e2 == NSNotFound || s2 == e2 + 1) && [ud boolForKey: @"SekhmetScreenshotToolbarInsertedMPR"],
                 [NSString stringWithFormat: @"MPR-Einfuegen: Export an %ld, Screenshot an %ld", (long) e2, (long) s2]);
    }

    NSString *sicht = [@"~/Projects/sekhvet-screenshot-test" stringByExpandingTildeInPath];
    [[[self bitmap: mit] representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [sicht stringByAppendingPathComponent: @"mpr-mit-messung.png"] atomically: YES];
    {   // Leiste des MPR als Bild (Symbole)
        NSView *kv = [seg superview] ?: seg;
        NSBitmapImageRep *r = [kv bitmapImageRepForCachingDisplayInRect: [kv bounds]];
        [kv cacheDisplayInRect: [kv bounds] toBitmapImageRep: r];
        [[r representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [sicht stringByAppendingPathComponent: @"mpr-knopf.png"] atomically: YES];
    }
    {   // SekhVet Paket FV-3: die farbigen Leisten-Symbole aus dem Bau, hell und dunkel (symbole.png)
        NSArray *quellen = @[ @[ @"SekhmetDisplayPanel", @"crosshairIcon"], @[ @"SekhmetDisplayPanel", @"swapMPRIcon"], @[ @"SekhmetUeberlagerung", @"icon"],
                              @[ @"SekhmetNorberg", @"toolbarIcon"], @[ @"SekhmetNorberg", @"toolbarDIIcon"], @[ @"SekhmetMessNavigator", @"toolbarIcon"],
                              @[ @"SekhmetMessNavigator", @"loeschenIcon"]];
        NSMutableArray *bilder = [NSMutableArray arrayWithObjects: ssSymbol( YES), ssSymbol( NO), nil];
        for( NSArray *q in quellen) { id b = [NSClassFromString( q[0]) performSelector: NSSelectorFromString( q[1])]; if( b) [bilder addObject: b]; }
        NSInteger W = 20 + 56 * [bilder count];
        NSBitmapImageRep *r = [[[NSBitmapImageRep alloc] initWithBitmapDataPlanes: nil pixelsWide: W pixelsHigh: 120 bitsPerSample: 8 samplesPerPixel: 4 hasAlpha: YES isPlanar: NO colorSpaceName: NSCalibratedRGBColorSpace bytesPerRow: 0 bitsPerPixel: 0] autorelease];
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext: [NSGraphicsContext graphicsContextWithBitmapImageRep: r]];
        for( int z = 0; z < 2; z++)
        {
            [( z ? [NSColor colorWithCalibratedWhite: 0.93 alpha: 1] : [NSColor colorWithCalibratedWhite: 0.16 alpha: 1]) set];
            NSRectFill( NSMakeRect( 0, z * 60, W, 60));
            if( @available( macOS 11.0, *))
                [[NSAppearance appearanceNamed: z ? NSAppearanceNameAqua : NSAppearanceNameDarkAqua] performAsCurrentDrawingAppearance: ^{
                    for( NSUInteger i = 0; i < [bilder count]; i++) [[bilder objectAtIndex: i] drawInRect: NSMakeRect( 20 + 56 * i, z * 60 + 8, 44, 44)];
                }];
        }
        [NSGraphicsContext restoreGraphicsState];
        [[r representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [sicht stringByAppendingPathComponent: @"symbole.png"] atomically: YES];
        NSLog( @"SekhVet Screenshot-Test Symbole: %lu Bilder in symbole.png", (unsigned long) [bilder count]);
    }
    [[mpr window] close];
    if( altModus) [ud setObject: altModus forKey: SekhmetScreenshotModeKey]; else [ud removeObjectForKey: SekhmetScreenshotModeKey];
    if( altOrdner) [ud setObject: altOrdner forKey: SekhmetScreenshotFolderKey]; else [ud removeObjectForKey: SekhmetScreenshotFolderKey];
    [[NSFileManager defaultManager] removeItemAtPath: dir error: nil];
    NSLog( @"SekhVet Screenshot-Test fertig: %d FAIL", ssFail);
}
#endif

@end
