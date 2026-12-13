/*=========================================================================
 SekhVet: Farben der Werkzeugleisten-Symbole mit Farbtupfer (Paket FV-3).
 Teil des SekhVet-Forks von Horos, LGPL-3.0.

 Grundform grau wie die Vorlage-Symbole (Template) der Nachbarn, ein Teil farbig:
   Gelb = Messwert (Screenshot, Norberg, DI, Measurements)
   Blau = Fenster/Serie (Swap, Overlay)
   Rot  = Punkt/Loeschen (Point, Delete All)
 Nur in drawingHandler-Bildern verwenden (imageWithSize:flipped:drawingHandler:): die werden beim Anzeigen
 gezeichnet und treffen so das helle oder dunkle Erscheinungsbild. Keine Template-Bilder mehr (die waeren einfarbig).
 ============================================================================*/

#import <Cocoa/Cocoa.h>

static inline BOOL SekhmetSymbolDunkel( void)
{
    if( @available( macOS 11.0, *))
        return [[[NSAppearance currentDrawingAppearance] bestMatchFromAppearancesWithNames: @[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqualToString: NSAppearanceNameDarkAqua];
    return [[[NSAppearance currentAppearance] bestMatchFromAppearancesWithNames: @[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqualToString: NSAppearanceNameDarkAqua];
}
static inline NSColor *SekhmetSymbolGrau( void) { return SekhmetSymbolDunkel() ? [NSColor colorWithCalibratedWhite: 0.80 alpha: 1] : [NSColor colorWithCalibratedWhite: 0.30 alpha: 1]; }
static inline NSColor *SekhmetSymbolGelb( void) { return SekhmetSymbolDunkel() ? [NSColor colorWithCalibratedRed: 1.00 green: 0.84 blue: 0.04 alpha: 1] : [NSColor colorWithCalibratedRed: 0.86 green: 0.60 blue: 0.00 alpha: 1]; }
static inline NSColor *SekhmetSymbolBlau( void) { return SekhmetSymbolDunkel() ? [NSColor colorWithCalibratedRed: 0.25 green: 0.62 blue: 1.00 alpha: 1] : [NSColor colorWithCalibratedRed: 0.00 green: 0.45 blue: 0.90 alpha: 1]; }
static inline NSColor *SekhmetSymbolRot( void)  { return SekhmetSymbolDunkel() ? [NSColor colorWithCalibratedRed: 1.00 green: 0.27 blue: 0.23 alpha: 1] : [NSColor colorWithCalibratedRed: 0.86 green: 0.15 blue: 0.12 alpha: 1]; }
