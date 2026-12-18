/*=========================================================================
 DCMView (SekhVet) — Umsetzung.
 Teil des SekhVet-Forks von Horos, LGPL-3.0.

 Beschreibung im Header.
 ============================================================================*/

#import "SekhmetDCMViewKategorie.h"
#import "ViewerController.h"
#import "DCMPix.h"
#import "BrowserController.h"   // SekhVet Paket EZ: Testhaken laedt Serie B nach
#import "SekhmetTesthaken.h"
#import <objc/runtime.h>   // SekhVet Paket EZ: Merkstand als Associated Object
#import "ROI.h"              // SekhVet Paket FR
#import "MyPoint.h"
#import "Notifications.h"
#import "MPRDCMView.h"         // SekhVet Paket GA: text straight onto the MPR image
#import "MPRController.h"
#import "SekhmetTextStil.h"      // SekhVet Paket GT: font, style, size and colour of a text

@implementation DCMView (SekhVet)

// SekhVet Paket AM: Die Punkt-Marker leben nur bis zur naechsten Schichtbewegung oder bis das Point-Werkzeug abgewaehlt wird
// (13.09.2026). Loescht in ALLEN 2D-Viewern beides: den eigenen Klickpunkt (orange) und das empfangene Kreuz.
+ (void) sekhmetClearPointMarkers
{
    for( ViewerController *vc in [ViewerController getDisplayed2DViewers])
        for( DCMView *v in [vc imageViews])
            [v sekhmetClearPointMarker];
}

- (void) sekhmetClearPointMarker
{
    BOOL had = (sekhmetOwnPointSet || slicePoint3D[ 0] != HUGE_VALF);
    sekhmetOwnPointSet = NO;
    sekhmetOwnPointImage = -1;
    slicePoint3D[ 0] = HUGE_VALF;
    if( had) [self setNeedsDisplay: YES];
}

// SekhVet Build 67: Point-Werkzeug — Punkt in Pixelkoordinaten setzen, im eigenen Bild markieren (orange), an alle anderen 2D-Viewer senden
- (void) sekhmetSync3DPointAtPixX:(float) x pixY:(float) y
{
    if( self.curDCM == nil || curImage < 0) return;
    mouseXPos = x; mouseYPos = y; // sync3DPosition liest mouseX/YPos (sonst Stand des letzten mouseMoved)
    float loc[ 3];
    [self.curDCM convertPixX: x pixY: y toDICOMCoords: loc pixelCenter: YES];
    [self.curDCM convertDICOMCoords: loc toSliceCoords: sekhmetOwnPoint pixelCenter: YES];
    sekhmetOwnPointImage = curImage; sekhmetOwnPointSet = YES;
#if SEKHVET_TESTHAKEN
    if( sekhvetTesthaken( "SEKHVET_POINT_TEST"))
        NSLog( @"SekhVet Point-Test Quelle %@: pix (%.1f, %.1f) img %d -> DICOM (%.2f %.2f %.2f) eigener Punkt (%.2f %.2f)", [[self seriesObj] valueForKey: @"name"], x, y, curImage, loc[ 0], loc[ 1], loc[ 2], sekhmetOwnPoint[ 0], sekhmetOwnPoint[ 1]);
#endif // SEKHVET_TESTHAKEN
    [self sync3DPosition];
    [self setNeedsDisplay: YES];
}

#if SEKHVET_TESTHAKEN
- (void) sekhmetDebugLogPoint // SekhVet Build 67: Testhaken — Lage des empfangenen 3D-Punkts dieses Viewers
{
    NSString *name = [[self seriesObj] valueForKey: @"name"];
    if( slicePoint3D[ 0] == HUGE_VALF || self.curDCM == nil) { NSLog( @"SekhVet Point-Test Lage %@: img %d von %d, kein Kreuz, eigener Punkt %@", name, curImage, (int) [dcmPixList count], sekhmetOwnPointSet ? @"JA" : @"nein"); return; }
    // SekhVet Paket CS: uncalibrated images have pixel spacing 0 — no division by zero in the log line
    float sx = self.curDCM.pixelSpacingX > 0 ? self.curDCM.pixelSpacingX : 1, sy = self.curDCM.pixelSpacingY > 0 ? self.curDCM.pixelSpacingY : 1;
    float d[ 3], px = slicePoint3D[ 0] / sx, py = slicePoint3D[ 1] / sy;
    [self.curDCM convertPixX: px pixY: py toDICOMCoords: d pixelCenter: YES];
    NSLog( @"SekhVet Point-Test Lage %@: img %d von %d, slicePt (%.2f %.2f) = pix (%.1f %.1f) -> DICOM (%.2f %.2f %.2f), eigener Punkt %@", name, curImage, (int) [dcmPixList count], slicePoint3D[ 0], slicePoint3D[ 1], px, py, d[ 0], d[ 1], d[ 2], sekhmetOwnPointSet ? @"JA" : @"nein");
}
#endif // SEKHVET_TESTHAKEN

#pragma mark - SekhVet Paket EZ: 2D-Sync mit Versatz

// Der Merkstand haengt als Associated Object am DCMView (Kategorien tragen keine Instanzvariablen).
// Er gilt nur, solange der Versatz an ist, seine Generation die aktuelle ist und das Fenster noch
// dieselbe Serie zeigt. Gemerkt wird die Bildmitte der aktuellen Schicht in Weltkoordinaten (mm) —
// derselbe Punkt, den -[DCMView sync:] beim Empfang aus dem Absenderbild rechnet. Der Versatz wird
// einmal beim Option-Klick genommen und nie nachgerechnet, damit sich Rundungen nicht aufsummieren.

static BOOL sekhmetVersatzAn = NO;
static int sekhmetVersatzGen = 0;
static char sekhmetVersatzKey;

static BOOL sekhmetVersatzMitte( DCMView *v, float *p, float *ort)
{
    DCMPix *pix = v.curDCM;
    if( pix == nil) return NO;
    [pix convertPixX: pix.pwidth/2 pixY: pix.pheight/2 toDICOMCoords: p];
    if( ort) *ort = [pix sliceLocation];
    return YES;
}

static NSString *sekhmetVersatzSerie( DCMView *v)
{
    NSString *uid = nil;
    @try { uid = [[v seriesObj] valueForKey: @"seriesInstanceUID"]; } @catch( NSException *e) { uid = nil; }
    return uid ? uid : @"";
}

+ (BOOL) sekhmetSyncVersatz { return sekhmetVersatzAn; }

+ (void) sekhmetSyncVersatzEin
{
    sekhmetVersatzGen++;
    for( ViewerController *vc in [ViewerController getDisplayed2DViewers])
    {
        DCMView *v = [vc imageView];
        float p[ 3], ort = 0;
        NSDictionary *m = nil;
        if( sekhmetVersatzMitte( v, p, &ort))
            m = @{ @"gen": @(sekhmetVersatzGen), @"x": @(p[ 0]), @"y": @(p[ 1]), @"z": @(p[ 2]), @"ort": @(ort), @"uid": sekhmetVersatzSerie( v) };
        objc_setAssociatedObject( v, &sekhmetVersatzKey, m, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    sekhmetVersatzAn = YES;
}

+ (void) sekhmetSyncVersatzAus { sekhmetVersatzAn = NO; }

- (NSDictionary*) sekhmetSyncVersatzMerk
{
    if( sekhmetVersatzAn == NO) return nil;
    NSDictionary *m = objc_getAssociatedObject( self, &sekhmetVersatzKey);
    if( m == nil || [[m objectForKey: @"gen"] intValue] != sekhmetVersatzGen) return nil;
    if( [sekhmetVersatzSerie( self) isEqualToString: [m objectForKey: @"uid"]] == NO) return nil;   // Serie im Fenster ersetzt
    return m;
}

- (BOOL) sekhmetSyncVersatzGekoppeltMit:(DCMView*) quelle
{
#if SEKHVET_TESTHAKEN
    if( sekhvetTesthaken( "SEKHVET_EZ_KNOCKOUT")) return NO;   // Gegenprobe: ohne Versatz muss der Test rot werden
#endif // SEKHVET_TESTHAKEN
    return quelle != nil && quelle != self && [self sekhmetSyncVersatzMerk] != nil && [quelle sekhmetSyncVersatzMerk] != nil;
}

- (BOOL) sekhmetSyncVersatzPunkt:(float*) punkt von:(DCMView*) quelle
{
    if( [self sekhmetSyncVersatzGekoppeltMit: quelle] == NO) return NO;
    NSDictionary *a = [self sekhmetSyncVersatzMerk], *b = [quelle sekhmetSyncVersatzMerk];
    punkt[ 0] += [[a objectForKey: @"x"] floatValue] - [[b objectForKey: @"x"] floatValue];
    punkt[ 1] += [[a objectForKey: @"y"] floatValue] - [[b objectForKey: @"y"] floatValue];
    punkt[ 2] += [[a objectForKey: @"z"] floatValue] - [[b objectForKey: @"z"] floatValue];
    return YES;
}

- (BOOL) sekhmetSyncVersatzOrt:(float*) ort von:(DCMView*) quelle
{
    if( [self sekhmetSyncVersatzGekoppeltMit: quelle] == NO) return NO;
    *ort += [[[self sekhmetSyncVersatzMerk] objectForKey: @"ort"] floatValue] - [[[quelle sekhmetSyncVersatzMerk] objectForKey: @"ort"] floatValue];
    return YES;
}

@end

#pragma mark - SekhVet Paket EZ: Sync-Knopf im 2D-Viewer

extern BOOL SyncButtonBehaviorIsBetweenStudies;   // ViewerController.m: YES, sobald Fenster verschiedener Studien offen sind

@implementation ViewerController (SekhVetSyncVersatz)

// Normaler Klick: aus -> absolut (nach Ort), an -> aus (wie Horos).
// Option-Klick: immer mit Versatz koppeln, auch wenn Sync schon laeuft — jedes Fenster behaelt seine Lage.
// (Horos schaltete mit Option nur aus dem Aus-Zustand auf "relativ" nach Bildnummer; bei laufendem Sync schaltete es aus.)
- (void) sekhmetSyncKlickMitVersatz:(BOOL) versatz
{
    DCMView *iv = [self imageView];
    if( versatz)
    {
        [iv setSyncro: syncroLOC];          // setSyncro beendet einen alten Versatz ...
        [DCMView sekhmetSyncVersatzEin];    // ... und hier wird die Lage jedes Fensters neu gemerkt
    }
    else if( [iv syncro] == syncroOFF) [iv setSyncro: syncroLOC];
    else [iv setSyncro: syncroOFF];

    [ViewerController sekhmetSyncKnoepfeBeschriften];
    [iv becomeMainWindow];
}

- (void) sekhmetSyncKnopfBeschriften
{
    BOOL v = SyncButtonBehaviorIsBetweenStudies == NO && [DCMView sekhmetSyncVersatz] && [DCMView syncro] != syncroOFF;
    NSString *label = v ? NSLocalizedString( @"Offset Sync", nil) : NSLocalizedString( @"Sync", nil);
    NSString *tip = v ? NSLocalizedString( @"Synchronized with offset (each window keeps its position). Click to switch off.", nil) : NSLocalizedString( @"Syncronize slice position", nil);
    for( NSToolbarItem *item in [[self toolbar] items])   // Horos haengt die Leiste in ein eigenes Panel, nicht ans Viewer-Fenster
    {
        if( [[item itemIdentifier] isEqualToString: @"Sync.pdf"] == NO) continue;   // SyncSeriesToolbarItemIdentifier
        if( [[item label] isEqualToString: label] == NO) [item setLabel: label];
        if( [[item toolTip] isEqualToString: tip] == NO) [item setToolTip: tip];
    }
}

+ (void) sekhmetSyncKnoepfeBeschriften
{
    for( ViewerController *vc in [ViewerController getDisplayed2DViewers]) [vc sekhmetSyncKnopfBeschriften];
}

#if SEKHVET_TESTHAKEN
// SEKHVET_2D_OFFSET_TEST="<Teil des Namens von Serie A>:<Teil des Namens von Serie B>", AppController ruft 40 s nach dem Start.
// Zwoelf Schritte, gemessen wird die Lage der Schichten in mm (sliceLocation), nicht die Bildnummer.
static ViewerController *ezA = nil, *ezB = nil;
static int ezSchritt = 0, ezOk = 0, ezN = 0, ezVersuche = 0, ezA4 = 0, ezB4 = 0, ezA9 = 0, ezB9 = 0;
static float ezSpA = 0, ezSpB = 0, ezOff0 = 0;

static float ezOrt( ViewerController *v) { return [[[v imageView] curDCM] sliceLocation]; }
static int ezIdx( ViewerController *v) { return [[v imageView] curImage]; }
static NSString *ezLabel( ViewerController *v)
{
    for( NSToolbarItem *item in [[v toolbar] items]) if( [[item itemIdentifier] isEqualToString: @"Sync.pdf"]) return [item label];
    return @"(kein Knopf)";
}
static float ezAbstand( ViewerController *v)
{
    NSArray *l = [[v imageView] dcmPixList];
    return [l count] > 1 ? fabsf( [(DCMPix*)[l objectAtIndex: 1] sliceLocation] - [(DCMPix*)[l objectAtIndex: 0] sliceLocation]) : 1;
}
static int ezRichtung( ViewerController *v) { return ezIdx( v) < (int) [[[v imageView] dcmPixList] count] / 2 ? 1 : -1; }   // zur Serienmitte hin, damit jeder Schritt Platz hat
static void ezVorn( ViewerController *v)   // wie ein Klick ins Fenster
{
    [NSApp activateIgnoringOtherApps: YES]; [[v window] makeKeyAndOrderFront: nil]; [[v window] makeMainWindow];
    if( [ViewerController frontMostDisplayed2DViewer] != v)
    {
        // Horos merkt sich das vorderste Fenster und leert den Merker in windowDidBecomeMain:. Headless (ssh-Start) wird
        // das Fenster nicht Hauptfenster; hier geschieht von Hand, was der echte Klick ausloest.
        NSLog( @"SekhVet 2D-Offset-Sync: Fenster nicht Hauptfenster (headless) - Merker des vordersten Fensters geleert wie in windowDidBecomeMain:");
        [ViewerController performSelector: NSSelectorFromString( @"clearFrontMost2DViewerCache")];   // nicht im Header deklariert
    }
}
static void ezBewege( ViewerController *v, int k)   // wie Pfeiltaste/Mausrad: Schicht wechseln, Sync senden, Fenster vorn
{
    ezVorn( v);
    DCMView *iv = [v imageView];
    int prev = [iv curImage], n = (int) [[iv dcmPixList] count], neu = MAX( 0, MIN( n - 1, prev + k));
    [iv setIndex: neu]; [v adjustSlider];
    [iv sendSyncMessage: neu - prev];
}
static void ezPruefe( BOOL ok, NSString *text)
{
    ezN++; if( ok) ezOk++;
    NSLog( @"SekhVet 2D-Offset-Sync Schritt %d: %@ | A img %d %.2f mm, B img %d %.2f mm, B-A %.2f mm, syncro %d, Versatz %d, Knopf '%@' -> %@",
          ezN, text, ezIdx( ezA), ezOrt( ezA), ezIdx( ezB), ezOrt( ezB), ezOrt( ezB) - ezOrt( ezA), [DCMView syncro], [DCMView sekhmetSyncVersatz], ezLabel( ezA), ok ? @"OK" : @"FEHLER");
}

+ (void) sekhmetDebug2DOffsetSync
{
    float tolA = ezSpA / 2 + 0.05, tolB = ezSpB / 2 + 0.05;
    switch( ezSchritt)
    {
        case 0:
        {
            NSArray *teile = [[NSString stringWithUTF8String: sekhvetTesthaken( "SEKHVET_2D_OFFSET_TEST")] componentsSeparatedByString: @":"];
            ezA = ezB = nil;
            for( ViewerController *v in [ViewerController getDisplayed2DViewers])
            {
                NSString *name = [[[v imageView] seriesObj] valueForKey: @"name"];
                NSLog( @"SekhVet 2D-Offset-Sync: Fenster '%@' (%d Bilder, geladen %d)", name, (int) [[[v imageView] dcmPixList] count], [v isEverythingLoaded]);
                if( ezA == nil && [name rangeOfString: [teile firstObject] options: NSCaseInsensitiveSearch].location != NSNotFound) ezA = v;
                else if( ezB == nil && [teile count] > 1 && [name rangeOfString: [teile objectAtIndex: 1] options: NSCaseInsensitiveSearch].location != NSNotFound) ezB = v;
            }
            if( ezA != nil && ezB == nil && [teile count] > 1 && ezVersuche == 3)   // B nicht angezeigt (Oeffnungsprotokoll): in ein anderes Fenster laden
            {
                ViewerController *frei = nil;
                for( ViewerController *v in [ViewerController getDisplayed2DViewers]) if( v != ezA) frei = v;
                for( id serie in [[[ezA imageView] seriesObj] valueForKeyPath: @"study.series"])
                    if( frei && [[serie valueForKey: @"name"] rangeOfString: [teile objectAtIndex: 1] options: NSCaseInsensitiveSearch].location != NSNotFound)
                    {
                        NSLog( @"SekhVet 2D-Offset-Sync: Serie B '%@' nicht angezeigt - in Fenster '%@' geladen", [serie valueForKey: @"name"], [[[frei imageView] seriesObj] valueForKey: @"name"]);
                        [[BrowserController currentBrowser] loadSeries: serie : frei : NO keyImagesOnly: NO];
                        break;
                    }
            }
            if( ezA == nil || ezB == nil || [ezA isEverythingLoaded] == NO || [ezB isEverythingLoaded] == NO)
            {
                if( ++ezVersuche > 30) { NSLog( @"SekhVet 2D-Offset-Sync: Serien nicht gefunden oder nicht geladen - abgebrochen"); return; }
                [self performSelector: @selector(sekhmetDebug2DOffsetSync) withObject: nil afterDelay: 2 inModes: [NSArray arrayWithObject: NSRunLoopCommonModes]];
                return;
            }
            ezSpA = ezAbstand( ezA); ezSpB = ezAbstand( ezB);
            NSLog( @"SekhVet 2D-Offset-Sync: A = '%@' %d Bilder je %.3f mm, B = '%@' %d Bilder je %.3f mm",
                  [[[ezA imageView] seriesObj] valueForKey: @"name"], (int) [[[ezA imageView] dcmPixList] count], ezSpA,
                  [[[ezB imageView] seriesObj] valueForKey: @"name"], (int) [[[ezB imageView] dcmPixList] count], ezSpB);
            {   // Start im gemeinsamen Bereich: B in seiner Mitte, A auf der Schicht, die dem am naechsten liegt (Serien koennen verschieden weit reichen)
                NSArray *bl = [[ezB imageView] dcmPixList], *al = [[ezA imageView] dcmPixList];
                int bm = (int) [bl count] / 2, best = 0; float ziel = [(DCMPix*)[bl objectAtIndex: bm] sliceLocation], bd = 1e9;
                for( int i = 0; i < (int) [al count]; i++) { float d = fabsf( [(DCMPix*)[al objectAtIndex: i] sliceLocation] - ziel); if( d < bd) { bd = d; best = i; } }
                [[ezB imageView] setIndex: (short) bm]; [ezB adjustSlider];
                [[ezA imageView] setIndex: (short) best]; [ezA adjustSlider];
            }
            [DCMView setSyncro: syncroLOC];   // wie das Hanging Protocol beim Oeffnen
            ezVorn( ezA); [[ezA imageView] sendSyncMessage: 0];
            break;
        }
        case 1: ezBewege( ezA, 10 * ezRichtung( ezA)); ezPruefe( fabsf( ezOrt( ezB) - ezOrt( ezA)) <= tolB, @"absolut: A +10 Bilder, B auf gleicher Hoehe"); break;
        case 2: [ezA sekhmetSyncKlickMitVersatz: NO]; ezPruefe( [DCMView syncro] == syncroOFF && [ezLabel( ezA) isEqualToString: @"Sync"], @"normaler Klick: aus"); break;
        case 3:
        {
            int a = ezIdx( ezA);
            ezBewege( ezB, (int) lroundf( 20 / ezSpB));
            ezPruefe( ezIdx( ezA) == a && fabsf( ezOrt( ezB) - ezOrt( ezA)) > 15, @"aus: B allein ~20 mm verschoben, A bleibt");
            break;
        }
        case 4:
        {
            int a = ezIdx( ezA), b = ezIdx( ezB);
            ezOff0 = ezOrt( ezB) - ezOrt( ezA);
            [ezA sekhmetSyncKlickMitVersatz: YES];
            ezA4 = ezIdx( ezA); ezB4 = ezIdx( ezB);
            ezPruefe( ezA4 == a && ezB4 == b && [DCMView syncro] == syncroLOC && [DCMView sekhmetSyncVersatz] && [ezLabel( ezA) isEqualToString: @"Offset Sync"] && [ezLabel( ezB) isEqualToString: @"Offset Sync"],
                     [NSString stringWithFormat: @"Option-Klick: nichts springt, Versatz %.2f mm, Knopf 'Offset Sync'", ezOff0]);
            break;
        }
        case 5:
        {
            int a = ezIdx( ezA), b = ezIdx( ezB); float oa = ezOrt( ezA), ob = ezOrt( ezB);
            ezBewege( ezA, ezRichtung( ezA) * (int) lroundf( 15 / ezSpA));
            ezPruefe( fabsf( ezOrt( ezA) - oa) >= 10 && fabsf( ezOrt( ezB) - ob) >= 10 && fabsf( (ezOrt( ezB) - ezOrt( ezA)) - ezOff0) <= tolB,
                     [NSString stringWithFormat: @"A ~15 mm weiter (%+d Bilder, %+.2f mm), B folgt (%+d Bilder, %+.2f mm), Versatz bleibt", ezIdx( ezA) - a, ezOrt( ezA) - oa, ezIdx( ezB) - b, ezOrt( ezB) - ob]);
            break;
        }
        case 6:
        {
            int a = ezIdx( ezA);
            ezVorn( ezA);
            CGEventRef ce = CGEventCreateScrollWheelEvent( NULL, kCGScrollEventUnitLine, 1, -3);
            NSEvent *ev = ce ? [NSEvent eventWithCGEvent: ce] : nil;
            if( ev) [[ezA imageView] scrollWheel: ev];
            if( ce) CFRelease( ce);
            ezPruefe( ev != nil && ezIdx( ezA) != a && fabsf( (ezOrt( ezB) - ezOrt( ezA)) - ezOff0) <= tolB, [NSString stringWithFormat: @"Mausrad an A (%+d Bilder), B folgt mit Versatz", ezIdx( ezA) - a]);
            break;
        }
        case 7:
        {
            int a = ezIdx( ezA);
            float oa = ezOrt( ezA);
            ezBewege( ezB, ezRichtung( ezA) * (int) lroundf( 25 / ezSpB));   // weiter in A's Mitte, damit A Platz hat
            ezPruefe( fabsf( ezOrt( ezA) - oa) >= 20 && ezIdx( ezA) != a && fabsf( (ezOrt( ezB) - ezOrt( ezA)) - ezOff0) <= tolA, [NSString stringWithFormat: @"B ~25 mm verschoben, A folgt (%+.2f mm) mit Versatz", ezOrt( ezA) - oa]);
            break;
        }
        case 8:
            ezBewege( ezA, ezA4 - ezIdx( ezA));
            ezPruefe( ezIdx( ezA) == ezA4 && abs( ezIdx( ezB) - ezB4) <= 1, [NSString stringWithFormat: @"Rueckweg: A zurueck auf Bild %d, B auf %d (vorher %d)", ezA4, ezIdx( ezB), ezB4]);
            break;
        case 9:
            ezA9 = ezIdx( ezA); ezB9 = ezIdx( ezB);
            [ezB sekhmetSyncKlickMitVersatz: YES];
            ezPruefe( ezIdx( ezA) == ezA9 && ezIdx( ezB) == ezB9 && [DCMView sekhmetSyncVersatz] && [ezLabel( ezB) isEqualToString: @"Offset Sync"], @"Option-Klick bei laufendem Versatz: neu gemerkt, nichts springt");
            break;
        case 10: [ezA sekhmetSyncKlickMitVersatz: NO]; ezPruefe( [DCMView syncro] == syncroOFF && [DCMView sekhmetSyncVersatz] == NO && [ezLabel( ezA) isEqualToString: @"Sync"], @"normaler Klick: aus, Versatz weg"); break;
        case 11:
            [ezA sekhmetSyncKlickMitVersatz: NO];
            ezBewege( ezA, 5 * ezRichtung( ezA));
            ezPruefe( [DCMView syncro] == syncroLOC && fabsf( ezOrt( ezB) - ezOrt( ezA)) <= tolB && [ezLabel( ezA) isEqualToString: @"Sync"], @"naechster Klick: wieder absolut");
            break;
        case 12:
            [ezA sekhmetSyncKlickMitVersatz: YES];
            [DCMView setSyncro: syncroLOC];   // Weg des Hanging Protocols
            [ViewerController sekhmetSyncKnoepfeBeschriften];
            ezPruefe( [DCMView sekhmetSyncVersatz] == NO && [ezLabel( ezA) isEqualToString: @"Sync"], @"setSyncro (Hanging Protocol) beendet den Versatz");
            NSLog( @"SekhVet 2D-Offset-Sync ERGEBNIS %d/%d", ezOk, ezN);
            return;
    }
    ezSchritt++;
    [self performSelector: @selector(sekhmetDebug2DOffsetSync) withObject: nil afterDelay: 1.5 inModes: [NSArray arrayWithObject: NSRunLoopCommonModes]];
}
#endif // SEKHVET_TESTHAKEN

@end

#pragma mark - SekhVet Paket FR: write a text annotation directly

/*=========================================================================
 SekhVet Paket FR (29.11.2026, owner: "wenn ich einen Text schreiben will, muss ich zuerst Doppelklicken. Das ist bei
 OsiriX nicht mehr so und man kann command T druecken und dann gleich schreiben.")

 Before: Text tool, click -> ROI "Double-Click to edit", double-click -> ROI window, type the name there.
 Now:    a click with the Text tool, Cmd-T (at the mouse position, else the centre of the front 2D viewer) and a
         double-click on an existing text all open an entry field right on the image. Return keeps the text, Esc
         cancels, a click elsewhere or the mouse wheel keeps it too. A new text that stays empty is removed again,
         so no "Double-Click to edit" labels end up in the database. Other ROI types keep the ROI window on
         double-click; ROI > Get Info still opens it for a text as well.

 The field sits in a small borderless child panel above the viewer window (not a subview of the OpenGL view). The
 panel may become key but never main: the viewer stays the main window, its windowDidResignMain (stopROIEditing,
 sync message, toolbar panel) does not run while one types.
 ============================================================================*/

@interface SekhmetTextPanel : NSPanel
@end

@implementation SekhmetTextPanel
- (BOOL) canBecomeKeyWindow { return YES; }
- (BOOL) canBecomeMainWindow { return NO; }
@end

// SekhVet Paket GT: the "Text Style" window next to the entry field. It never becomes key, so typing stays in the field.
@interface SekhmetTextStilPanel : NSPanel
@end

@implementation SekhmetTextStilPanel
- (BOOL) canBecomeKeyWindow { return NO; }
- (BOOL) canBecomeMainWindow { return NO; }
@end

@interface SekhmetTextEditor : NSObject <NSTextFieldDelegate>
{
@public
    SekhmetTextPanel *panel;
    NSTextField *field;
    ROI *roi;
    DCMView *view;
    BOOL isNew, done;
    // SekhVet Paket GT
    NSView *box;
    SekhmetTextStilPanel *stilPanel;
    NSPopUpButton *familiePopup;
    NSSegmentedControl *stilKnoepfe;
    NSTextField *groesseText;
    NSStepper *groesseStepper;
    NSMutableArray *farbKnoepfe;
    BOOL stilGeaendert, farbPanelOffen;
    int altStil;
    float altDicke;
    RGBColor altFarbe;
}
- (void) finish:(BOOL) keep giveFocusBack:(BOOL) focus;
@end

static SekhmetTextEditor *sekhmetTextEditor = nil;   // at most one entry field at a time
static ROI *sekhmetTextPending = nil;                // new text ROI from a click with the Text tool, opened after mouseUp
#if SEKHVET_TESTHAKEN
static BOOL sekhmetTextKnockout = NO;                // SEKHVET_TEXT_KNOCKOUT=1: the old behaviour, for the knockout run
static BOOL sekhmetTextUseTestMouse = NO;
static NSPoint sekhmetTextTestMouse;                 // screen point when the cursor cannot be warped
#endif

// SekhVet Paket GA: the 2D viewer (Paket FR) and the three MPR views write texts straight onto the image
static BOOL sekhmetTextHier( DCMView *v)
{
    return [v is2DViewer] || [v isKindOfClass: [MPRDCMView class]];
}

static NSPoint sekhmetTextScreenPoint( DCMView *v, NSPoint gl)
{
    NSPoint p = [v ConvertFromGL2NSView: gl];
    p = [v convertPoint: p toView: nil];
    return [[v window] convertPointToScreen: p];
}

@implementation SekhmetTextEditor

- (NSFont*) font
{
    return SekhmetTextFont( roi.sekhmetTextStil, 12.0 + roi.thickness * 2);   // the font ROI.m uses for tText (SekhVet Paket GT: with its style)
}

- (NSRect) frameForText:(NSString*) s
{
    NSString *measure = [s length] ? s : [field placeholderString];
    CGFloat w = MAX( 140, ceil( [measure sizeWithAttributes: @{ NSFontAttributeName: [self font]}].width) + 28 + 52);   // SekhVet Paket GT: + the "Aa" button on the right and as much on the left, so the field stays centred on the text
    CGFloat h = ceil( [[self font] ascender] - [[self font] descender] + [[self font] leading]) + 10;
    NSRect visible = [[[view window] screen] visibleFrame];
    if( NSWidth( visible) > 0) w = MIN( w, NSWidth( visible) - 20);
    NSPoint c = sekhmetTextScreenPoint( view, roi.rect.origin);   // the text is drawn centred on rect.origin
    return NSMakeRect( round( c.x - w / 2), round( c.y - h / 2), w, h);
}

- (id) initWithROI:(ROI*) r view:(DCMView*) v isNew:(BOOL) n
{
    if( (self = [super init]))
    {
        roi = [r retain];
        view = [v retain];
        isNew = n;
        altStil = roi.sekhmetTextStil;   // SekhVet Paket GT: Esc on an existing text takes back a style change
        altDicke = roi.thickness;
        altFarbe = roi.rgbcolor;

        RGBColor c = roi.rgbcolor;
        NSColor *textColor = [NSColor colorWithDeviceRed: c.red / 65535. green: c.green / 65535. blue: c.blue / 65535. alpha: 1];

        field = [[NSTextField alloc] initWithFrame: NSZeroRect];
        [field setBezeled: NO];
        [field setBordered: NO];
        [field setDrawsBackground: YES];
        [field setBackgroundColor: [NSColor colorWithDeviceWhite: 0 alpha: 0.8]];
        [field setTextColor: textColor];
        [field setFont: [self font]];
        [field setFocusRingType: NSFocusRingTypeNone];
        [field setAlignment: NSTextAlignmentCenter];
        [[field cell] setWraps: NO];
        [[field cell] setScrollable: YES];
        [field setPlaceholderAttributedString: [[[NSAttributedString alloc] initWithString: NSLocalizedString( @"Type text, Return", @"SekhVet: placeholder of the text annotation field")
                                                                                 attributes: @{ NSFontAttributeName: [self font], NSForegroundColorAttributeName: [NSColor colorWithDeviceWhite: 0.6 alpha: 1]}] autorelease]];
        [field setStringValue: isNew ? @"" : ([roi name] ? [roi name] : @"")];
        [field setDelegate: self];

        NSRect f = [self frameForText: [field stringValue]];
        panel = [[SekhmetTextPanel alloc] initWithContentRect: f styleMask: NSWindowStyleMaskBorderless backing: NSBackingStoreBuffered defer: NO];
        [panel setReleasedWhenClosed: NO];
        [panel setOpaque: NO];
        [panel setBackgroundColor: [NSColor clearColor]];
        [panel setHasShadow: YES];
        [panel setHidesOnDeactivate: YES];

        box = [[NSView alloc] initWithFrame: NSMakeRect( 0, 0, NSWidth( f), NSHeight( f))];
        [box setWantsLayer: YES];
        box.layer.backgroundColor = [[NSColor colorWithDeviceWhite: 0 alpha: 0.8] CGColor];
        box.layer.cornerRadius = 4;
        box.layer.borderWidth = 1;
        box.layer.borderColor = [textColor CGColor];
        NSRect ff = NSInsetRect( [box bounds], 6 + 26, 4);   // SekhVet Paket GT: room for the "Aa" button, symmetric: the typed text sits where the text lands
        [field setFrame: ff];
        [field setAutoresizingMask: NSViewWidthSizable | NSViewHeightSizable];
        [box addSubview: field];

        // SekhVet Paket GT: "Aa" opens the window for font, style, size and colour
        NSButton *aa = [[[NSButton alloc] initWithFrame: NSMakeRect( NSWidth( f) - 30, round( (NSHeight( f) - 20) / 2), 26, 20)] autorelease];
        [aa setBordered: NO];
        [aa setButtonType: NSButtonTypeMomentaryChange];
        [aa setAttributedTitle: [[[NSAttributedString alloc] initWithString: @"Aa" attributes: @{ NSFontAttributeName: [NSFont boldSystemFontOfSize: 12], NSForegroundColorAttributeName: [NSColor colorWithDeviceWhite: 0.85 alpha: 1]}] autorelease]];
        [aa setRefusesFirstResponder: YES];
        [aa setTarget: self];
        [aa setAction: @selector(stilFensterUmschalten:)];
        [aa setToolTip: NSLocalizedString( @"Font, style, size and colour of the text", @"SekhVet: tooltip of the Aa button in the text annotation field")];
        [aa setAutoresizingMask: NSViewMinXMargin | NSViewMinYMargin | NSViewMaxYMargin];
        [box addSubview: aa];
        [panel setContentView: box];

        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver: self selector: @selector(panelResignedKey:) name: NSWindowDidResignKeyNotification object: panel];
        [nc addObserver: self selector: @selector(viewerGoes:) name: NSWindowWillCloseNotification object: [view window]];
        [nc addObserver: self selector: @selector(viewerGoes:) name: OsirixCloseViewerNotification object: nil];
    }
    return self;
}

- (void) dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver: self];
    [field setDelegate: nil];
    [stilPanel release];      // SekhVet Paket GT
    [farbKnoepfe release];
    [box release];
    [field release];
    [panel release];
    [roi release];
    [view release];
    [super dealloc];
}

- (void) show
{
    [[view window] addChildWindow: panel ordered: NSWindowAbove];
    [panel makeKeyAndOrderFront: nil];
    [panel makeFirstResponder: field];
    if( !isNew) [[field currentEditor] selectAll: nil];
}

- (void) controlTextDidChange:(NSNotification*) note
{
    [panel setFrame: [self frameForText: [field stringValue]] display: YES];
    [self stilPanelPlatzieren];   // SekhVet Paket GT
}

#pragma mark SekhVet Paket GT: the "Text Style" window

static NSArray *sekhmetTextFarben( void)   // the swatches: white, yellow, orange, red, green, cyan, blue, black
{
    return @[ [NSColor colorWithDeviceRed: 1 green: 1 blue: 1 alpha: 1], [NSColor colorWithDeviceRed: 1 green: 1 blue: 0 alpha: 1],
              [NSColor colorWithDeviceRed: 1 green: 0.6 blue: 0 alpha: 1], [NSColor colorWithDeviceRed: 1 green: 0.15 blue: 0.15 alpha: 1],
              [NSColor colorWithDeviceRed: 0.2 green: 0.85 blue: 0.2 alpha: 1], [NSColor colorWithDeviceRed: 0.2 green: 0.9 blue: 1 alpha: 1],
              [NSColor colorWithDeviceRed: 0.2 green: 0.45 blue: 1 alpha: 1], [NSColor colorWithDeviceRed: 0 green: 0 blue: 0 alpha: 1]];
}

static NSTextField *sekhmetTextEtikett( NSString *s, NSRect r)
{
    NSTextField *t = [NSTextField labelWithString: s];
    [t setFrame: r];
    [t setAlignment: NSTextAlignmentRight];
    return t;
}

- (NSColor*) roiFarbe
{
    RGBColor c = roi.rgbcolor;
    return [NSColor colorWithDeviceRed: c.red / 65535. green: c.green / 65535. blue: c.blue / 65535. alpha: 1];
}

- (void) baueStilPanel
{
    CGFloat W = 292, H = 138, x = 74, y;
    stilPanel = [[SekhmetTextStilPanel alloc] initWithContentRect: NSMakeRect( 0, 0, W, H)
                                                        styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskUtilityWindow | NSWindowStyleMaskNonactivatingPanel
                                                          backing: NSBackingStoreBuffered defer: NO];
    [stilPanel setTitle: NSLocalizedString( @"Text Style", @"SekhVet: window for font, style, size and colour of a text annotation")];
    [stilPanel setReleasedWhenClosed: NO];
    [stilPanel setHidesOnDeactivate: YES];
    [stilPanel setBecomesKeyOnlyIfNeeded: YES];
    NSView *c = [stilPanel contentView];

    y = H - 32;   // colour: eight swatches and "..." for the macOS colour picker
    [c addSubview: sekhmetTextEtikett( NSLocalizedString( @"Color:", nil), NSMakeRect( 8, y + 2, x - 14, 17))];
    farbKnoepfe = [[NSMutableArray alloc] init];
    NSArray *farben = sekhmetTextFarben();
    for( NSUInteger i = 0; i < [farben count]; i++)
    {
        NSButton *f = [[[NSButton alloc] initWithFrame: NSMakeRect( x + i * 23, y, 19, 19)] autorelease];
        [f setBordered: NO];
        [f setTitle: @""];
        [f setWantsLayer: YES];
        f.layer.backgroundColor = [[farben objectAtIndex: i] CGColor];
        f.layer.cornerRadius = 4;
        f.layer.borderWidth = 1;
        f.layer.borderColor = [[NSColor colorWithDeviceWhite: 0.5 alpha: 1] CGColor];
        [f setTag: i];
        [f setTarget: self];
        [f setAction: @selector(farbeGewaehlt:)];
        [c addSubview: f];
        [farbKnoepfe addObject: f];
    }
    NSButton *mehr = [NSButton buttonWithTitle: @"\u2026" target: self action: @selector(farbPanelOeffnen:)];
    [mehr setFrame: NSMakeRect( x + [farben count] * 23, y - 3, 30, 24)];
    [mehr setToolTip: NSLocalizedString( @"More colours", @"SekhVet: opens the macOS colour picker for a text annotation")];
    [c addSubview: mehr];

    y -= 30;   // font
    [c addSubview: sekhmetTextEtikett( NSLocalizedString( @"Font:", nil), NSMakeRect( 8, y + 4, x - 14, 17))];
    familiePopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( x - 3, y, 150, 25) pullsDown: NO] autorelease];
    [familiePopup addItemsWithTitles: SekhmetTextFamilienAnzeige()];
    [familiePopup setTarget: self];
    [familiePopup setAction: @selector(stilGewaehlt:)];
    [c addSubview: familiePopup];

    y -= 30;   // bold, italic, underline
    [c addSubview: sekhmetTextEtikett( NSLocalizedString( @"Style:", nil), NSMakeRect( 8, y + 4, x - 14, 17))];
    stilKnoepfe = [NSSegmentedControl segmentedControlWithLabels: @[ @"B", @"I", @"U"] trackingMode: NSSegmentSwitchTrackingSelectAny target: self action: @selector(stilGewaehlt:)];
    [stilKnoepfe setFrame: NSMakeRect( x, y + 1, 120, 24)];
    NSArray *symbole = @[ @"bold", @"italic", @"underline"];
    NSArray *tips = @[ NSLocalizedString( @"Bold", nil), NSLocalizedString( @"Italic", nil), NSLocalizedString( @"Underline", nil)];
    for( int i = 0; i < 3; i++)
    {
        if( @available( macOS 11.0, *))
        {
            NSImage *bild = [NSImage imageWithSystemSymbolName: [symbole objectAtIndex: i] accessibilityDescription: [tips objectAtIndex: i]];
            if( bild) { [stilKnoepfe setImage: bild forSegment: i]; [stilKnoepfe setLabel: @"" forSegment: i]; }
        }
        [stilKnoepfe setToolTip: [tips objectAtIndex: i] forSegment: i];
        [stilKnoepfe setWidth: 36 forSegment: i];
    }
    [c addSubview: stilKnoepfe];

    y -= 30;   // size: 14 ... 52 pt in steps of 2 (the ROI thickness 1 ... 20)
    [c addSubview: sekhmetTextEtikett( NSLocalizedString( @"Size:", nil), NSMakeRect( 8, y + 4, x - 14, 17))];
    groesseText = [NSTextField labelWithString: @""];
    [groesseText setFrame: NSMakeRect( x, y + 4, 48, 17)];
    [c addSubview: groesseText];
    groesseStepper = [[[NSStepper alloc] initWithFrame: NSMakeRect( x + 50, y + 1, 19, 27)] autorelease];
    [groesseStepper setMinValue: 14];
    [groesseStepper setMaxValue: 52];
    [groesseStepper setIncrement: 2];
    [groesseStepper setValueWraps: NO];
    [groesseStepper setTarget: self];
    [groesseStepper setAction: @selector(groesseGewaehlt:)];
    [c addSubview: groesseStepper];

    [[NSNotificationCenter defaultCenter] addObserver: self selector: @selector(stilPanelGeht:) name: NSWindowWillCloseNotification object: stilPanel];
}

- (void) aktualisiereStilPanel
{
    if( stilPanel == nil) return;
    int s = roi.sekhmetTextStil;
    NSUInteger fam = s & SekhmetTextStilFamilie;
    [familiePopup selectItemAtIndex: fam < [[familiePopup itemArray] count] ? fam : 0];
    [stilKnoepfe setSelected: (s & SekhmetTextStilFett) != 0 forSegment: 0];
    [stilKnoepfe setSelected: (s & SekhmetTextStilKursiv) != 0 forSegment: 1];
    [stilKnoepfe setSelected: (s & SekhmetTextStilUnterstrichen) != 0 forSegment: 2];
    int pt = (int) lround( 12.0 + roi.thickness * 2);
    [groesseStepper setIntValue: pt];
    [groesseText setStringValue: [NSString stringWithFormat: @"%d pt", pt]];
    RGBColor rc = roi.rgbcolor;
    NSArray *farben = sekhmetTextFarben();
    for( NSButton *f in farbKnoepfe)
    {
        NSColor *fc = [farben objectAtIndex: [f tag]];
        BOOL gleich = fabs( [fc redComponent] * 65535 - rc.red) < 300 && fabs( [fc greenComponent] * 65535 - rc.green) < 300 && fabs( [fc blueComponent] * 65535 - rc.blue) < 300;
        f.layer.borderWidth = gleich ? 2.5 : 1;
        f.layer.borderColor = [(gleich ? [NSColor controlAccentColor] : [NSColor colorWithDeviceWhite: 0.5 alpha: 1]) CGColor];
    }
}

- (void) stilPanelPlatzieren
{
    if( stilPanel == nil || ![stilPanel isVisible]) return;
    NSRect p = [panel frame], s = [stilPanel frame];
    NSRect sichtbar = [[[view window] screen] visibleFrame];
    s.origin.x = NSMaxX( p) + 8;
    if( NSWidth( sichtbar) > 0 && NSMaxX( s) > NSMaxX( sichtbar)) s.origin.x = NSMinX( p) - 8 - NSWidth( s);   // no room on the right: on the left
    s.origin.y = NSMaxY( p) - NSHeight( s);
    if( NSHeight( sichtbar) > 0) s.origin.y = MIN( MAX( s.origin.y, NSMinY( sichtbar)), NSMaxY( sichtbar) - NSHeight( s));
    [stilPanel setFrameOrigin: s.origin];
}

- (void) stilFensterUmschalten:(id) sender
{
    if( done) return;
    if( stilPanel && [stilPanel isVisible])
    {
        [[view window] removeChildWindow: stilPanel];
        [stilPanel orderOut: nil];
    }
    else
    {
        if( stilPanel == nil) [self baueStilPanel];
        [self aktualisiereStilPanel];
        [[view window] addChildWindow: stilPanel ordered: NSWindowAbove];
        [stilPanel orderFront: nil];
        [self stilPanelPlatzieren];
    }
    if( [panel isVisible] && ![panel isKeyWindow]) [panel makeKeyWindow];   // keep typing in the field
}

- (void) stilPanelGeht:(NSNotification*) note   // its close button
{
    [[view window] removeChildWindow: stilPanel];
}

- (void) vorStilAenderung
{
    if( !isNew && !stilGeaendert) [[view windowController] addToUndoQueue: @"roi"];
    stilGeaendert = YES;
}

- (void) nachStilAenderung
{
    [ROI saveDefaultSettings];   // remembered for the next text, also after a restart

    NSColor *tc = [self roiFarbe];
    NSFont *font = [self font];
    [field setFont: font];
    [field setTextColor: tc];
    box.layer.borderColor = [tc CGColor];
    NSTextView *ed = (NSTextView*) [field currentEditor];
    if( [ed isKindOfClass: [NSTextView class]])
    {
        NSMutableDictionary *a = [[[ed typingAttributes] mutableCopy] autorelease];
        [a setObject: font forKey: NSFontAttributeName];
        [a setObject: tc forKey: NSForegroundColorAttributeName];
        if( roi.sekhmetTextStil & SekhmetTextStilUnterstrichen) [a setObject: @(NSUnderlineStyleSingle) forKey: NSUnderlineStyleAttributeName];
        else [a removeObjectForKey: NSUnderlineStyleAttributeName];
        [[ed textStorage] setAttributes: a range: NSMakeRange( 0, [[ed textStorage] length])];
        [ed setTypingAttributes: a];
    }
    [panel setFrame: [self frameForText: [field stringValue]] display: YES];
    [self stilPanelPlatzieren];
    [self aktualisiereStilPanel];
    [view setNeedsDisplay: YES];
}

- (void) stilGewaehlt:(id) sender   // font popup or bold/italic/underline
{
    if( done) return;
    int s = (int) [familiePopup indexOfSelectedItem] & SekhmetTextStilFamilie;
    if( [stilKnoepfe isSelectedForSegment: 0]) s |= SekhmetTextStilFett;
    if( [stilKnoepfe isSelectedForSegment: 1]) s |= SekhmetTextStilKursiv;
    if( [stilKnoepfe isSelectedForSegment: 2]) s |= SekhmetTextStilUnterstrichen;
    [self vorStilAenderung];
    [roi setSekhmetTextStil: s globally: YES];
    [self nachStilAenderung];
}

- (void) groesseGewaehlt:(NSStepper*) sender
{
    if( done) return;
    [self vorStilAenderung];
    [roi setThickness: ([sender intValue] - 12) / 2.0 globally: YES];   // recomputes the font and the texture
    [self nachStilAenderung];
}

- (void) setzeFarbe:(NSColor*) c
{
    if( done || c == nil) return;
    c = [c colorUsingColorSpace: [NSColorSpace deviceRGBColorSpace]];
    if( c == nil) return;
    RGBColor rgb = { (unsigned short) lround( [c redComponent] * 65535), (unsigned short) lround( [c greenComponent] * 65535), (unsigned short) lround( [c blueComponent] * 65535)};
    [self vorStilAenderung];
    [roi setColor: rgb globally: YES];   // tText: also the colour of the next text
    [self nachStilAenderung];
}

- (void) farbeGewaehlt:(NSButton*) sender
{
    [self setzeFarbe: [sekhmetTextFarben() objectAtIndex: [sender tag]]];
}

- (void) farbPanelOeffnen:(id) sender
{
    if( done) return;
    NSColorPanel *cp = [NSColorPanel sharedColorPanel];
    [cp setShowsAlpha: NO];
    [cp setColor: [self roiFarbe]];
    [cp setTarget: self];
    [cp setAction: @selector(farbeAusFarbPanel:)];
    [cp setContinuous: YES];
    if( !farbPanelOffen)
    {
        farbPanelOffen = YES;
        [[NSNotificationCenter defaultCenter] addObserver: self selector: @selector(farbPanelGeht:) name: NSWindowWillCloseNotification object: cp];
        [[NSNotificationCenter defaultCenter] addObserver: self selector: @selector(farbPanelVerliertKey:) name: NSWindowDidResignKeyNotification object: cp];
    }
    [cp orderFront: nil];
}

- (void) farbeAusFarbPanel:(NSColorPanel*) cp
{
    [self setzeFarbe: [cp color]];
}

// The colour picker may become key: then the entry field stays open. A click anywhere else still closes it and keeps the text.
- (void) fokusPruefen
{
    if( done) return;
    NSWindow *k = [NSApp keyWindow];
    if( k == panel || (farbPanelOffen && k == [NSColorPanel sharedColorPanel])) return;
    [self finish: YES giveFocusBack: NO];
}

- (void) farbPanelVerliertKey:(NSNotification*) note
{
    if( !done) [self performSelector: @selector(fokusPruefen) withObject: nil afterDelay: 0];
}

- (void) farbPanelGeht:(NSNotification*) note   // the picker is closed: back to typing
{
    NSColorPanel *cp = [NSColorPanel sharedColorPanel];
    farbPanelOffen = NO;
    [[NSNotificationCenter defaultCenter] removeObserver: self name: NSWindowWillCloseNotification object: cp];
    [[NSNotificationCenter defaultCenter] removeObserver: self name: NSWindowDidResignKeyNotification object: cp];
    if( [cp target] == self) { [cp setTarget: nil]; [cp setAction: NULL]; }
    if( !done && [panel isVisible]) [panel makeKeyWindow];
}

- (BOOL) control:(NSControl*) control textView:(NSTextView*) textView doCommandBySelector:(SEL) sel
{
    if( sel == @selector(insertNewline:) || sel == @selector(insertTab:) || sel == @selector(insertBacktab:)) { [self finish: YES giveFocusBack: YES]; return YES; }
    if( sel == @selector(cancelOperation:)) { [self finish: NO giveFocusBack: YES]; return YES; }
    return NO;
}

- (void) panelResignedKey:(NSNotification*) note   // a click into the viewer or another window keeps what was typed
{
    if( done) return;
    if( farbPanelOffen) { [self performSelector: @selector(fokusPruefen) withObject: nil afterDelay: 0]; return; }   // SekhVet Paket GT: the colour picker took the focus
    [self finish: YES giveFocusBack: NO];
}

- (void) viewerGoes:(NSNotification*) note
{
    if( done) return;
    if( [[note name] isEqualToString: OsirixCloseViewerNotification] && [note object] != [view windowController]) return;
    [self finish: YES giveFocusBack: NO];
}

- (void) removeROI
{
    if( [view is2DViewer]) [[view windowController] deleteROI: roi];
    else
    {
        [[NSNotificationCenter defaultCenter] postNotificationName: OsirixRemoveROINotification object: roi userInfo: nil];
        [[view curRoiList] removeObject: roi];
    }
}

- (void) finish:(BOOL) keep giveFocusBack:(BOOL) focus
{
    if( done) return;
    done = YES;
    [self retain];

    NSString *text = [[field stringValue] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    BOOL stillThere = [[view curRoiList] containsObject: roi];
    if( stillThere)
    {
        if( keep && [text length])
        {
            if( ![text isEqualToString: [roi name]]) [[view windowController] addToUndoQueue: @"roi"];
            [roi setName: text];   // recomputes the texture and the size, posts OsirixROIChangeNotification
        }
        else if( isNew || (keep && [text length] == 0))   // new + Esc/empty, or an existing text emptied and kept: no empty label
            [self removeROI];
        if( !keep && !isNew && stilGeaendert && [[view curRoiList] containsObject: roi])   // SekhVet Paket GT: Esc takes back the style of this text (the default for new texts stays)
        {
            [roi setColor: altFarbe globally: NO];
            [roi setThickness: altDicke globally: NO];
            [roi setSekhmetTextStil: altStil globally: NO];
        }
    }

    [[NSNotificationCenter defaultCenter] removeObserver: self];
    [field setDelegate: nil];
    NSWindow *parent = [view window];
    if( stilPanel) { [parent removeChildWindow: stilPanel]; [stilPanel orderOut: nil]; }   // SekhVet Paket GT
    if( farbPanelOffen)
    {
        NSColorPanel *cp = [NSColorPanel sharedColorPanel];
        if( [cp target] == self) { [cp setTarget: nil]; [cp setAction: NULL]; }
        [cp orderOut: nil];
        farbPanelOffen = NO;
    }
    [parent removeChildWindow: panel];
    [panel orderOut: nil];
    if( focus && [parent isVisible])
    {
        [parent makeKeyAndOrderFront: nil];
        [parent makeFirstResponder: view];
    }
    [view setNeedsDisplay: YES];

    if( sekhmetTextEditor == self) { [sekhmetTextEditor release]; sekhmetTextEditor = nil; }
    [self release];
}

@end

@implementation DCMView (SekhVetText)

+ (BOOL) sekhmetTextIsEditing
{
    return sekhmetTextEditor != nil;
}

+ (ROI*) sekhmetTextEditingROI   // SekhVet Paket GA
{
    return sekhmetTextEditor ? [sekhmetTextEditor valueForKey: @"roi"] : nil;
}

+ (void) sekhmetTextEndEditing
{
    if( sekhmetTextEditor) [sekhmetTextEditor finish: YES giveFocusBack: NO];
}

- (BOOL) sekhmetTextEdit:(ROI*) r isNew:(BOOL) n
{
#if SEKHVET_TESTHAKEN
    if( sekhmetTextKnockout) return NO;
#endif
    if( r == nil || [r type] != tText || sekhmetTextHier( self) == NO || [self window] == nil) return NO;
    if( sekhmetTextEditor) [sekhmetTextEditor finish: YES giveFocusBack: NO];
    [self stopROIEditingForce: YES];
    for( ROI *o in [self curRoiList]) if( o != r) [o setROIMode: ROI_sleep];
    [r setROIMode: ROI_selected];
    sekhmetTextEditor = [[SekhmetTextEditor alloc] initWithROI: r view: self isNew: n];
    [sekhmetTextEditor show];
    return YES;
}

// DCMView mouseDown, new ROI: remember a new text, the field opens after mouseUp (the ROI is still being placed during mouseDown)
- (void) sekhmetTextNewROIFromClick:(ROI*) r
{
    if( [r type] != tText || sekhmetTextHier( self) == NO) return;
    [sekhmetTextPending release];
    sekhmetTextPending = [r retain];
}

- (void) sekhmetTextMouseUp
{
    if( sekhmetTextPending == nil) return;
    [self performSelector: @selector(sekhmetTextOpenPending) withObject: nil afterDelay: 0];
}

- (void) sekhmetTextOpenPending
{
    ROI *r = [sekhmetTextPending autorelease];
    sekhmetTextPending = nil;
    if( r && [[self curRoiList] containsObject: r]) [self sekhmetTextEdit: r isNew: YES];
}

// DCMView mouseDown, double-click on a ROI: YES = handled (a text), the ROI window stays closed
- (BOOL) sekhmetTextDoubleClickOnROI:(ROI*) r
{
    if( r == nil || [r type] != tText || sekhmetTextHier( self) == NO) return NO;
#if SEKHVET_TESTHAKEN
    if( sekhmetTextKnockout) return NO;
#endif
    [self performSelector: @selector(sekhmetTextOpenExisting:) withObject: r afterDelay: 0];
    return YES;
}

- (void) sekhmetTextOpenExisting:(ROI*) r
{
    if( [[self curRoiList] containsObject: r]) [self sekhmetTextEdit: r isNew: NO];
}

+ (NSPoint) sekhmetTextMouseLocation
{
#if SEKHVET_TESTHAKEN
    if( sekhmetTextUseTestMouse) return sekhmetTextTestMouse;
#endif
    return [NSEvent mouseLocation];
}

// Cmd-T: the 2D image under the mouse (front-most window first), else the centre of the front 2D viewer
// SekhVet Paket GA: a view that can take a text (shown, an image, not collapsed by the MPR double-click zoom to 2 pt)
static BOOL sekhmetTextViewOffen( DCMView *v)
{
    return v && [v curDCM] && [v isHiddenOrHasHiddenAncestor] == NO && NSWidth( [v bounds]) >= 8 && NSHeight( [v bounds]) >= 8;
}

// SekhVet Paket GA: the MPR view for Cmd-T when the pointer is on the MPR window but not on a view: the selected one, else the first open one
static MPRDCMView *sekhmetTextMPRView( MPRController *mc)
{
    NSArray *alle = [NSArray arrayWithObjects: mc.mprView1, mc.mprView2, mc.mprView3, nil];
    id fr = [[mc window] firstResponder];
    for( MPRDCMView *v in alle) if( v == fr && sekhmetTextViewOffen( v)) return v;
    for( MPRDCMView *v in alle) if( sekhmetTextViewOffen( v)) return v;
    return nil;
}

+ (BOOL) sekhmetAddTextAtMouse
{
    NSPoint m = [self sekhmetTextMouseLocation];
    DCMView *target = nil;
    NSPoint local = NSZeroPoint;
    for( NSWindow *w in [NSApp orderedWindows])
    {
        if( ![w isVisible] || !NSPointInRect( m, [w frame])) continue;
        NSArray *views = nil;
        if( [[w windowController] isKindOfClass: [ViewerController class]]) views = [(ViewerController*) [w windowController] imageViews];
        else if( [[w windowController] isKindOfClass: [MPRController class]])   // SekhVet Paket GA
        {
            MPRController *mc = (MPRController*) [w windowController];
            views = [NSArray arrayWithObjects: mc.mprView1, mc.mprView2, mc.mprView3, nil];
        }
        if( views == nil) continue;
        for( DCMView *v in views)
        {
            if( [v window] != w || sekhmetTextViewOffen( v) == NO) continue;
            NSPoint p = [v convertPoint: [w convertPointFromScreen: m] fromView: nil];
            if( NSPointInRect( p, [v bounds])) { target = v; local = p; break; }
        }
        if( target == nil)   // SekhVet Paket GA: pointer on this viewer but beside its images (toolbar, title): this viewer, not one behind it
        {
            if( [[w windowController] isKindOfClass: [MPRController class]]) target = sekhmetTextMPRView( (MPRController*) [w windowController]);
            else if( sekhmetTextViewOffen( [(ViewerController*) [w windowController] imageView])) target = [(ViewerController*) [w windowController] imageView];
            if( target) local = NSMakePoint( NSMidX( [target bounds]), NSMidY( [target bounds]));
        }
        break;   // the front-most viewer window under the pointer decides
    }
    if( target == nil && [[[NSApp mainWindow] windowController] isKindOfClass: [MPRController class]])   // SekhVet Paket GA: pointer elsewhere, MPR in front
    {
        target = sekhmetTextMPRView( (MPRController*) [[NSApp mainWindow] windowController]);
        if( target) local = NSMakePoint( NSMidX( [target bounds]), NSMidY( [target bounds]));
    }
    if( target == nil)
    {
        ViewerController *vc = [ViewerController frontMostDisplayed2DViewer];
        target = [vc imageView];
        if( target == nil || [target curDCM] == nil) { NSBeep(); return NO; }
        local = NSMakePoint( NSMidX( [target bounds]), NSMidY( [target bounds]));
    }

    DCMPix *pix = target.curDCM;
    NSPoint gl = [target ConvertFromNSView2GL: local];
    gl.x = MIN( MAX( gl.x, 0), pix.pwidth);     // mouse over the black border: the text stays on the image (export cuts to it)
    gl.y = MIN( MAX( gl.y, 0), pix.pheight);

    [[target windowController] addToUndoQueue: @"roi"];
    ROI *r = [[[ROI alloc] initWithType: tText :pix.pixelSpacingX :pix.pixelSpacingY :[DCMPix originCorrectedAccordingToOrientation: pix]] autorelease];
    [r setROIRect: NSMakeRect( gl.x, gl.y, 0, 0)];
    [r setName: [r name]];   // tText: size from the texture again
    [r setCurView: target];
    for( ROI *o in [target curRoiList]) [o setROIMode: ROI_sleep];
    [[target curRoiList] addObject: r];
    if( [target is2DViewer] && [[NSUserDefaults standardUserDefaults] boolForKey: @"markROIImageAsKeyImage"] && [[target windowController] isKeyImage: target.curImage] == NO && [[target windowController] isPostprocessed] == NO)
        [[target windowController] setKeyImage: target];
    [[target windowController] bringToFrontROI: r];
    NSDictionary *userInfo = [NSDictionary dictionaryWithObjectsAndKeys: r, @"ROI", [NSNumber numberWithInt: target.curImage], @"sliceNumber", nil];
    [[NSNotificationCenter defaultCenter] postNotificationName: OsirixAddROINotification object: target userInfo: userInfo];
    [[target window] makeKeyAndOrderFront: nil];
    [[target window] makeFirstResponder: target];
    [target setNeedsDisplay: YES];

    if( ![target sekhmetTextEdit: r isNew: YES])
    {
        [r setROIMode: ROI_selected];   // knockout / old way: the ROI stays with "Double-Click to edit"
        return NO;
    }
    return YES;
}

// Vet Tools: Cmd-T writes a text, "Tile 2D Viewer Windows" moves to Ctrl-Cmd-T (same way Cmd-H went to the window swap)
+ (void) sekhmetTextInstallShortcutInMenu:(NSMenu*) sek target:(id) target
{
    NSMenuItem *mi = [sek addItemWithTitle: NSLocalizedString( @"Add Text Annotation", nil) action: @selector(sekhmetAddTextAnnotation:) keyEquivalent: @"t"];
    [mi setKeyEquivalentModifierMask: NSEventModifierFlagCommand];
    [mi setTarget: target];
    NSMutableArray *menus = [NSMutableArray arrayWithObject: [NSApp mainMenu]];
    while( [menus count])
    {
        NSMenu *m = [menus lastObject]; [menus removeLastObject];
        for( NSMenuItem *it in [m itemArray])
        {
            if( [it submenu]) [menus addObject: [it submenu]];
            if( it != mi && [[it keyEquivalent] isEqualToString: @"t"] && ([it keyEquivalentModifierMask] & (NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl | NSEventModifierFlagShift)) == NSEventModifierFlagCommand)
            {
                if( [it action] == @selector(tileWindows:)) [it setKeyEquivalentModifierMask: NSEventModifierFlagCommand | NSEventModifierFlagControl];
                else { NSLog( @"SekhVet Paket FR: Cmd-T was also on \"%@\" -- shortcut removed there", [it title]); [it setKeyEquivalent: @""]; }
            }
        }
    }
}

#if SEKHVET_TESTHAKEN
#pragma mark - SekhVet Paket FR: test hook (SEKHVET_TEXT_TEST=<delay s>, optional SEKHVET_TEXT_KNOCKOUT=1)

static ViewerController *sekhmetTTVC = nil;
static int sekhmetTTBase = 0, sekhmetTTFail = 0, sekhmetTTSkip = 0;
static BOOL sekhmetTTKeyEnv = NO;   // can a window of this app be key here? NO on a locked screen: focus checks are then SKIP, not OK
static NSMutableArray *sekhmetTTMade = nil;
static NSMutableSet *sekhmetTTBefore = nil;   // every ROI of the series before the test (all images): newest = not in here, cleanup = all others

static NSArray *sekhmetTTAllROIs( ViewerController *vc)
{
    NSMutableArray *all = [NSMutableArray array];
    for( NSArray *perImage in [vc roiList]) [all addObjectsFromArray: perImage];
    return all;
}

static void sekhmetTTFocus( int step, BOOL ok, NSString *what)
{
    if( !sekhmetTTKeyEnv) { sekhmetTTSkip++; NSLog( @"SekhVet Text-Test %d SKIP (kein Schluesselfenster moeglich, Bildschirm gesperrt?): %@", step, what); return; }
    if( !ok) sekhmetTTFail++;
    NSLog( @"SekhVet Text-Test %d %@: %@", step, ok ? @"OK" : @"FAIL", what);
}

static void sekhmetTTCheck( int step, BOOL ok, NSString *what)
{
    if( !ok) sekhmetTTFail++;
    NSLog( @"SekhVet Text-Test %d %@: %@", step, ok ? @"OK" : @"FAIL", what);
}

// [NSApp keyWindow] is nil while the app is not active (locked Studio screen, started over ssh) -- the window that holds the key state
static NSWindow *sekhmetTTKeyWin( void)
{
    if( [NSApp keyWindow]) return [NSApp keyWindow];
    for( NSWindow *w in [NSApp windows]) if( [w isKeyWindow]) return w;
    return nil;
}

static void sekhmetTTKey( NSString *chars, unsigned short code, NSEventModifierFlags mods)
{
    NSWindow *w = sekhmetTTKeyWin();
    for( int up = 0; up < 2; up++)
    {
        NSEvent *e = [NSEvent keyEventWithType: up ? NSEventTypeKeyUp : NSEventTypeKeyDown location: NSZeroPoint modifierFlags: mods timestamp: [[NSProcessInfo processInfo] systemUptime]
                                  windowNumber: [w windowNumber] context: nil characters: chars charactersIgnoringModifiers: chars isARepeat: NO keyCode: code];
        [NSApp postEvent: e atStart: NO];
    }
}

static void sekhmetTTType( NSString *s)
{
    for( NSUInteger i = 0; i < [s length]; i++) sekhmetTTKey( [s substringWithRange: NSMakeRange( i, 1)], 0, 0);
}

static void sekhmetTTClick( DCMView *v, NSPoint local, int clicks)
{
    NSWindow *w = [v window];
    NSPoint p = [v convertPoint: local toView: nil];
    for( int c = 1; c <= clicks; c++)
        for( int up = 0; up < 2; up++)
        {
            NSEvent *e = [NSEvent mouseEventWithType: up ? NSEventTypeLeftMouseUp : NSEventTypeLeftMouseDown location: p modifierFlags: 0 timestamp: [[NSProcessInfo processInfo] systemUptime]
                                        windowNumber: [w windowNumber] context: nil eventNumber: 0 clickCount: c pressure: up ? 0 : 1];
            if( sekhmetTTKeyEnv) [NSApp postEvent: e atStart: NO];   // the real path: NSApp -> window -> hit test
            else if( up) [v mouseUp: e];                              // inactive app: NSApp swallows clicks, sendEvent blocks in the tracking loop
            else [v mouseDown: e];
        }
}

// cursor to a point of the view: real warp if the system lets us, else the test mouse (logged)
static NSPoint sekhmetTTMouseLocal;   // where the cursor really is, in view coordinates
static void sekhmetTTMouseTo( DCMView *v, NSPoint local)
{
    NSPoint s = [[v window] convertPointToScreen: [v convertPoint: local toView: nil]];
    CGFloat top = NSMaxY( [[[NSScreen screens] firstObject] frame]);
    CGWarpMouseCursorPosition( CGPointMake( s.x, top - s.y));
    CGAssociateMouseAndMouseCursorPosition( true);
    NSPoint now = [NSEvent mouseLocation];
    sekhmetTextUseTestMouse = fabs( now.x - s.x) > 1 || fabs( now.y - s.y) > 1;
    sekhmetTextTestMouse = s;
    NSLog( @"SekhVet Text-Test Maus: Ziel %@, Zeiger %@ -> %@", NSStringFromPoint( s), NSStringFromPoint( now), sekhmetTextUseTestMouse ? @"Testmaus (Warp ging nicht)" : @"echter Zeiger");
    sekhmetTTMouseLocal = sekhmetTextUseTestMouse ? local : [v convertPoint: [[v window] convertPointFromScreen: now] fromView: nil];   // the warp lands on whole points
}

static ROI *sekhmetTTNewest( DCMView *v)   // bringToFrontROI puts a new ROI at index 0 -- so by the snapshot, not by position
{
    for( ROI *r in [v curRoiList]) if( [r type] == tText && ![sekhmetTTMade containsObject: r] && ![sekhmetTTBefore containsObject: r]) return r;
    return nil;
}

static BOOL sekhmetTTFieldReady( void)   // field open, its editor is the panel's first responder, the panel can never be main
{
    if( sekhmetTextEditor == nil) return NO;
    NSResponder *fr = [sekhmetTextEditor->panel firstResponder];
    BOOL fieldHasFocus = [fr isKindOfClass: [NSTextView class]] && [(NSTextView*) fr delegate] == (id) sekhmetTextEditor->field;
    return fieldHasFocus && ![sekhmetTextEditor->panel canBecomeMainWindow];
}

static BOOL sekhmetTTPanelOK( void)
{
    return sekhmetTTFieldReady() && [sekhmetTextEditor->panel isKeyWindow] && [[sekhmetTTVC window] isMainWindow];
}

static void sekhmetTTAfter( double s, dispatch_block_t b)
{
    dispatch_after( dispatch_time( DISPATCH_TIME_NOW, (int64_t) (s * NSEC_PER_SEC)), dispatch_get_main_queue(), b);
}

static NSString *sekhmetTTDump( DCMView *v)
{
    NSMutableArray *a = [NSMutableArray array];
    for( ROI *r in [v curRoiList]) if( [r type] == tText) [a addObject: [NSString stringWithFormat: @"\"%@\"", [r name]]];
    return [a componentsJoinedByString: @", "];
}

// ---- SekhVet Paket GA: test hook SEKHVET_TEXT_MPR_TEST=1 together with SEKHVET_MPR_TEST=all (optional SEKHVET_TEXT_KNOCKOUT=1) ----
// Clicks go straight to the MPR view (as in the FW test), keys straight to the field's delegate: runs on a locked screen too.
static MPRController *sekhmetTMC = nil;
static MPRDCMView *sekhmetTMV = nil;
static int sekhmetTMFail = 0, sekhmetTMWarten = 0;
static NSPoint sekhmetTMRel;
static ROI *sekhmetTMText = nil;
static float sekhmetTMWL[ 3], sekhmetTMWW[ 3];
static double sekhmetTMCam[ 3][ 3];

static void sekhmetTMCheck( int step, BOOL ok, NSString *what)
{
    if( !ok) sekhmetTMFail++;
    NSLog( @"SekhVet Text-MPR-Test %d %@: %@", step, ok ? @"OK" : @"FAIL", what);
}

static MPRDCMView *sekhmetTMView( int i) { return i == 0 ? sekhmetTMC.mprView1 : (i == 1 ? sekhmetTMC.mprView2 : sekhmetTMC.mprView3); }

static NSEvent *sekhmetTMEvent( NSEventType t, NSPoint inView, NSInteger clicks)
{
    NSPoint p = [sekhmetTMV convertPoint: inView toView: nil];
    BOOL up = (t == NSEventTypeLeftMouseUp);
    return [NSEvent mouseEventWithType: t location: p modifierFlags: 0 timestamp: [[NSProcessInfo processInfo] systemUptime]
                          windowNumber: [[sekhmetTMV window] windowNumber] context: nil eventNumber: 0 clickCount: clicks pressure: up ? 0 : 1];
}

static NSPoint sekhmetTMPunkt( NSPoint rel)
{
    NSRect b = [sekhmetTMV bounds];
    return NSMakePoint( NSMinX( b) + b.size.width * rel.x, NSMinY( b) + b.size.height * rel.y);
}

static void sekhmetTMKlick( NSPoint inView, NSInteger clicks)
{
    [sekhmetTMV mouseDown: sekhmetTMEvent( NSEventTypeLeftMouseDown, inView, clicks)];
    [sekhmetTMV mouseUp: sekhmetTMEvent( NSEventTypeLeftMouseUp, inView, clicks)];
}

static NSArray *sekhmetTMTexte( void)
{
    NSMutableArray *a = [NSMutableArray array];
    for( ROI *r in [sekhmetTMV curRoiList]) if( [r type] == tText) [a addObject: r];
    return a;
}

static BOOL sekhmetTMRoiFenster( void)
{
    for( NSWindow *w in [NSApp windows])
        if( [w isVisible] && [[[w windowController] windowNibName] isEqualToString: @"ROI"]) return YES;
    return NO;
}

static void sekhmetTMRoiFensterZu( void)
{
    for( NSWindow *w in [NSApp windows])
        if( [w isVisible] && [[[w windowController] windowNibName] isEqualToString: @"ROI"]) [w close];
}

static void sekhmetTMTippe( NSString *text, SEL taste)
{
    SekhmetTextEditor *ed = sekhmetTextEditor;
    NSTextField *f = [ed valueForKey: @"field"];
    [f setStringValue: text];
    [ed controlTextDidChange: nil];
    [ed control: f textView: nil doCommandBySelector: taste];
}

static void sekhmetTMWeiter( SEL s, NSTimeInterval t)
{
    [DCMView performSelector: s withObject: nil afterDelay: t inModes: [NSArray arrayWithObject: NSRunLoopCommonModes]];
}

+ (void) sekhmetDebugTextMPR
{
    sekhmetTextKnockout = sekhvetTesthaken( "SEKHVET_TEXT_KNOCKOUT") != NULL;
    for( NSWindow *w in [NSApp windows])
        if( [w isVisible] && [[w windowController] isKindOfClass: [MPRController class]]) { sekhmetTMC = (MPRController*) [w windowController]; break; }
    if( sekhmetTMC == nil)
    {
        if( ++sekhmetTMWarten < 60) { sekhmetTMWeiter( @selector(sekhmetDebugTextMPR), 2); return; }
        NSLog( @"SekhVet Text-MPR-Test: kein MPR-Fenster"); return;
    }
    sekhmetTMV = sekhmetTMC.mprView1;
    for( int i = 0; i < 3; i++)
    {
        MPRDCMView *v = sekhmetTMView( i);
        sekhmetTMWL[ i] = [v curWL]; sekhmetTMWW[ i] = [v curWW];
        sekhmetTMCam[ i][ 0] = v.camera.position.x; sekhmetTMCam[ i][ 1] = v.camera.position.y; sekhmetTMCam[ i][ 2] = v.camera.position.z;
    }
    // a point off the cross lines, inside the image
    NSPoint kandidaten[] = { { 0.25, 0.75}, { 0.75, 0.25}, { 0.22, 0.22}, { 0.78, 0.78}};
    sekhmetTMRel = kandidaten[ 0];
    for( int i = 0; i < 4; i++) if( [sekhmetTMV mouseOnLines: sekhmetTMPunkt( kandidaten[ i])] == 0) { sekhmetTMRel = kandidaten[ i]; break; }
    NSLog( @"SekhVet Text-MPR-Test start%@: Ansicht 1, Punkt %.2f/%.2f, %d Texte vorher", sekhmetTextKnockout ? @" (KNOCKOUT)" : @"",
          sekhmetTMRel.x, sekhmetTMRel.y, (int) [sekhmetTMTexte() count]);
    [sekhmetTMV setCurrentTool: tText];
    sekhmetTMKlick( sekhmetTMPunkt( sekhmetTMRel), 1);
    sekhmetTMWeiter( @selector(sekhmetDebugTextMPR2), 0.6);
}

+ (void) sekhmetDebugTextMPR2
{
    ROI *r = [sekhmetTextEditor valueForKey: @"roi"];
    sekhmetTMCheck( 1, [DCMView sekhmetTextIsEditing] && r && [[sekhmetTMV curRoiList] containsObject: r] && [r type] == tText,
                   @"Klick mit dem Text-Werkzeug ins MPR oeffnet das Eingabefeld an einem neuen Text");
    if( [DCMView sekhmetTextIsEditing] == NO)   // knockout: the old way left a "Double-Click to edit" text
    {
        sekhmetTMText = [[sekhmetTMTexte() lastObject] retain];
        sekhmetTMCheck( 2, NO, @"Text tippen + Return (kein Feld offen)");
    }
    else
    {
        sekhmetTMText = [r retain];
        sekhmetTMTippe( @"MPR-Test eins", @selector(insertNewline:));
        sekhmetTMCheck( 2, [DCMView sekhmetTextIsEditing] == NO && [[sekhmetTMText name] isEqualToString: @"MPR-Test eins"] && [[sekhmetTMV curRoiList] containsObject: sekhmetTMText],
                       [NSString stringWithFormat: @"getippt + Return: Feld zu, Text heisst \"%@\"", [sekhmetTMText name]]);
    }
    if( sekhmetTMText == nil) { NSLog( @"SekhVet Text-MPR-Test: kein Text entstanden, Abbruch"); sekhmetTMWeiter( @selector(sekhmetDebugTextMPREnde), 0.2); return; }
    NSUInteger vorher = [sekhmetTMTexte() count];
    NSPoint p = [sekhmetTMV ConvertFromGL2NSView: sekhmetTMText.rect.origin];
    sekhmetTMKlick( p, 1);
    sekhmetTMKlick( p, 2);
    NSLog( @"SekhVet Text-MPR-Test Doppelklick bei %.0f/%.0f, Texte vorher %d", p.x, p.y, (int) vorher);
    [[NSUserDefaults standardUserDefaults] setInteger: (NSInteger) vorher forKey: @"SekhVetTextMPRTestAnzahl"];
    sekhmetTMWeiter( @selector(sekhmetDebugTextMPR3), 0.6);
}

+ (void) sekhmetDebugTextMPR3
{
    NSUInteger vorher = (NSUInteger) [[NSUserDefaults standardUserDefaults] integerForKey: @"SekhVetTextMPRTestAnzahl"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey: @"SekhVetTextMPRTestAnzahl"];
    ROI *r = [sekhmetTextEditor valueForKey: @"roi"];
    BOOL fenster = sekhmetTMRoiFenster();
    sekhmetTMCheck( 3, [DCMView sekhmetTextIsEditing] && r == sekhmetTMText && fenster == NO,
                   [NSString stringWithFormat: @"Doppelklick auf den Text: Feld offen am selben Text, kein ROI-Info-Fenster (Fenster %@)", fenster ? @"OFFEN" : @"zu"]);
    sekhmetTMCheck( 4, [sekhmetTMTexte() count] == vorher, @"Doppelklick legt keinen zweiten Text an");
    if( [DCMView sekhmetTextIsEditing])
    {
        NSString *alt = [[sekhmetTextEditor valueForKey: @"field"] stringValue];
        sekhmetTMTippe( @"MPR-Test zwei", @selector(insertNewline:));
        sekhmetTMCheck( 5, [alt isEqualToString: @"MPR-Test eins"] && [[sekhmetTMText name] isEqualToString: @"MPR-Test zwei"],
                       [NSString stringWithFormat: @"Feld zeigte \"%@\", nach Return heisst der Text \"%@\"", alt, [sekhmetTMText name]]);
    }
    else sekhmetTMCheck( 5, NO, @"Text aendern (kein Feld offen)");
    sekhmetTMRoiFensterZu();
    // a new text, Esc: no empty label stays
    NSUInteger n = [sekhmetTMTexte() count];
    NSPoint rel2 = NSMakePoint( sekhmetTMRel.x, sekhmetTMRel.y > 0.5 ? sekhmetTMRel.y - 0.12 : sekhmetTMRel.y + 0.12);
    sekhmetTMKlick( sekhmetTMPunkt( rel2), 1);
    sekhmetTMWeiter( @selector(sekhmetDebugTextMPR4), 0.6);
    [[NSUserDefaults standardUserDefaults] setInteger: (NSInteger) n forKey: @"SekhVetTextMPRTestAnzahl"];
}

+ (void) sekhmetDebugTextMPR4
{
    NSUInteger n = (NSUInteger) [[NSUserDefaults standardUserDefaults] integerForKey: @"SekhVetTextMPRTestAnzahl"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey: @"SekhVetTextMPRTestAnzahl"];
    BOOL offen = [DCMView sekhmetTextIsEditing];
    if( offen) sekhmetTMTippe( @"", @selector(cancelOperation:));
    sekhmetTMCheck( 6, offen && [DCMView sekhmetTextIsEditing] == NO && [sekhmetTMTexte() count] == n,
                   [NSString stringWithFormat: @"neuer Text + Esc: Feld war offen %d, danach %d Texte (vorher %d)", (int) offen, (int) [sekhmetTMTexte() count], (int) n]);
    // Cmd-T over the MPR view: the text at the mouse
    NSPoint rel3 = NSMakePoint( sekhmetTMRel.x > 0.5 ? sekhmetTMRel.x - 0.12 : sekhmetTMRel.x + 0.12, sekhmetTMRel.y);
    NSPoint w = [sekhmetTMV convertPoint: sekhmetTMPunkt( rel3) toView: nil];
    sekhmetTextUseTestMouse = YES;
    sekhmetTextTestMouse = [[sekhmetTMV window] convertPointToScreen: w];
    BOOL ok = [DCMView sekhmetAddTextAtMouse];
    sekhmetTextUseTestMouse = NO;
    ROI *r = [sekhmetTextEditor valueForKey: @"roi"];
    BOOL inMPR = r && [[sekhmetTMV curRoiList] containsObject: r];
    NSPoint gl = [sekhmetTMV ConvertFromNSView2GL: sekhmetTMPunkt( rel3)];
    float abstand = r ? hypotf( r.rect.origin.x - gl.x, r.rect.origin.y - gl.y) : -1;
    sekhmetTMCheck( 7, ok && inMPR && abstand >= 0 && abstand < 0.5,
                   [NSString stringWithFormat: @"Cmd-T ueber dem MPR: Feld offen %d, Text in Ansicht 1 %d, Abstand zur Maus %.2f px", (int) ok, (int) inMPR, abstand]);
    if( [DCMView sekhmetTextIsEditing])
    {
        [[sekhmetTextEditor valueForKey: @"field"] setStringValue: @"MPR-Test drei"];
        CGEventRef ce = CGEventCreateScrollWheelEvent( NULL, kCGScrollEventUnitLine, 1, 1);
        NSEvent *rad = [NSEvent eventWithCGEvent: ce];
        CFRelease( ce);
        [sekhmetTMV scrollWheel: rad];
    }
    sekhmetTMWeiter( @selector(sekhmetDebugTextMPR5), 0.8);
}

+ (void) sekhmetDebugTextMPR5
{
    BOOL panelDa = NO;
    for( NSWindow *w in [NSApp windows]) if( [w isKindOfClass: [SekhmetTextPanel class]] && [w isVisible]) panelDa = YES;
    sekhmetTMCheck( 8, [DCMView sekhmetTextIsEditing] == NO && panelDa == NO, @"Mausrad waehrend der Eingabe: Feld zu, kein Feld bleibt schwebend stehen");
    // measurement control (Leitsatz 1): window level and the cameras of the other views untouched by the texts
    BOOL gleich = YES;
    NSMutableString *t = [NSMutableString string];
    for( int i = 0; i < 3; i++)
    {
        MPRDCMView *v = sekhmetTMView( i);
        if( [v curWL] != sekhmetTMWL[ i] || [v curWW] != sekhmetTMWW[ i]) gleich = NO;
        [t appendFormat: @" A%d %.0f/%.0f->%.0f/%.0f", i + 1, sekhmetTMWL[ i], sekhmetTMWW[ i], [v curWL], [v curWW]];
    }
    sekhmetTMCheck( 9, gleich, [NSString stringWithFormat: @"Fensterung aller drei Ansichten unveraendert:%@", t]);
    BOOL kamera = YES;
    for( int i = 1; i < 3; i++)   // view 1 got the wheel (moves its plane); views 2 and 3 only follow the cross lines of view 1
    {
        MPRDCMView *v = sekhmetTMView( i);
        if( v.camera.position.x != sekhmetTMCam[ i][ 0] || v.camera.position.y != sekhmetTMCam[ i][ 1] || v.camera.position.z != sekhmetTMCam[ i][ 2]) kamera = NO;
    }
    NSLog( @"SekhVet Text-MPR-Test Kameras 2/3 nach dem Rad %@ (das Rad in Ansicht 1 verschiebt deren Ebene, das darf 2/3 bewegen)", kamera ? @"gleich" : @"bewegt");
    // the plane moves without the MPR wheel (as from the cross lines of another view or a sync): updateViewMPR removes the text
    NSPoint w = [sekhmetTMV convertPoint: sekhmetTMPunkt( sekhmetTMRel) toView: nil];
    sekhmetTextUseTestMouse = YES;
    sekhmetTextTestMouse = [[sekhmetTMV window] convertPointToScreen: w];
    [DCMView sekhmetAddTextAtMouse];
    sekhmetTextUseTestMouse = NO;
    ROI *r = [[[sekhmetTextEditor valueForKey: @"roi"] retain] autorelease];
    BOOL offen = [DCMView sekhmetTextIsEditing];
    if( offen) [[sekhmetTextEditor valueForKey: @"field"] setStringValue: @"MPR-Test vier"];
    CGEventRef ce = CGEventCreateScrollWheelEvent( NULL, kCGScrollEventUnitLine, 1, -1);
    NSEvent *rad = [NSEvent eventWithCGEvent: ce];
    CFRelease( ce);
    [sekhmetTMV restoreCamera];
    [sekhmetTMV.vrView scrollWheel: rad];
    [sekhmetTMV updateViewMPR: NO];
    BOOL panelDa10 = NO;
    for( NSWindow *pw in [NSApp windows]) if( [pw isKindOfClass: [SekhmetTextPanel class]] && [pw isVisible]) panelDa10 = YES;
    // Cmd-T with the pointer on the MPR window but on no view (title bar): the text goes into the MPR, not into a window behind it
    NSRect wf = [[sekhmetTMV window] frame];
    sekhmetTextUseTestMouse = YES;
    sekhmetTextTestMouse = NSMakePoint( NSMidX( wf), NSMaxY( wf) - 6);
    BOOL ok11 = [DCMView sekhmetAddTextAtMouse];
    sekhmetTextUseTestMouse = NO;
    DCMView *v11 = [sekhmetTextEditor valueForKey: @"view"];
    BOOL imMPR = v11 == (DCMView*) sekhmetTMC.mprView1 || v11 == (DCMView*) sekhmetTMC.mprView2 || v11 == (DCMView*) sekhmetTMC.mprView3;
    if( [DCMView sekhmetTextIsEditing]) sekhmetTMTippe( @"", @selector(cancelOperation:));
    sekhmetTMCheck( 11, ok11 && imMPR && [DCMView sekhmetTextIsEditing] == NO, [NSString stringWithFormat: @"Cmd-T mit dem Zeiger auf der Titelleiste des MPR: Text im MPR %d (Ansicht %@), nach Esc wieder weg", (int) imMPR, [v11 className]]);
    sekhmetTMCheck( 10, offen && r && [DCMView sekhmetTextIsEditing] == NO && panelDa10 == NO && [[sekhmetTMV curRoiList] containsObject: r] == NO,
                   [NSString stringWithFormat: @"Ebene wechselt ohne MPR-Rad bei offenem Feld: Feld war offen %d, jetzt zu %d, Text entfernt %d", (int) offen,
                    (int) ([DCMView sekhmetTextIsEditing] == NO), (int) (r && [[sekhmetTMV curRoiList] containsObject: r] == NO)]);
    sekhmetTMWeiter( @selector(sekhmetDebugTextMPREnde), 0.2);
}

+ (void) sekhmetDebugTextMPREnde
{
    if( [DCMView sekhmetTextIsEditing]) [DCMView sekhmetTextEndEditing];
    sekhmetTMRoiFensterZu();
    for( int i = 0; i < 3; i++)
    {
        MPRDCMView *v = sekhmetTMView( i);
        for( ROI *r in [[[v curRoiList] copy] autorelease])
            if( [r type] == tText && ([[r name] hasPrefix: @"MPR-Test"] || r == sekhmetTMText || [[r name] isEqualToString: @"Double-Click to edit"]))
                [[v curRoiList] removeObject: r];
        [v setNeedsDisplay: YES];
    }
    [sekhmetTMText release]; sekhmetTMText = nil;
    NSLog( @"SekhVet Text-MPR-Test fertig: %d FAIL", sekhmetTMFail);
}

+ (void) sekhmetDebugTextDirekt
{
    sekhmetTextKnockout = sekhvetTesthaken( "SEKHVET_TEXT_KNOCKOUT") != NULL;
    sekhmetTTVC = [[ViewerController frontMostDisplayed2DViewer] retain];
    DCMView *v = [sekhmetTTVC imageView];
    if( v == nil) { NSLog( @"SekhVet Text-Test FAIL: kein 2D-Viewer offen"); return; }
    sekhmetTTMade = [[NSMutableArray alloc] init];
    if( sekhvetTesthaken( "SEKHVET_TEXT_TEST_PURGE"))   // once: texts left by earlier runs of this test (names of this test only)
    {
        NSArray *names = @[ @"Hallo Welt", @"Klick", @"Neu", @"Dreh", @"Rad", @"Weg", NSLocalizedString( @"Double-Click to edit", nil)];
        int purged = 0;
        for( ROI *o in sekhmetTTAllROIs( sekhmetTTVC)) if( [o type] == tText && [names containsObject: [o name]]) { NSLog( @"SekhVet Text-Test Altlast entfernt: \"%@\"", [o name]); [sekhmetTTVC deleteROI: o]; purged++; }
        NSLog( @"SekhVet Text-Test Altlasten: %d entfernt", purged);
    }
    sekhmetTTBefore = [[NSMutableSet alloc] initWithArray: sekhmetTTAllROIs( sekhmetTTVC)];
    [NSApp activateIgnoringOtherApps: YES];   // started over ssh: the test instance is not the active app otherwise, no window is key
    [[v window] makeKeyAndOrderFront: nil];
    [[v window] makeFirstResponder: v];
    sekhmetTTKeyEnv = [[v window] isKeyWindow] && [NSApp isActive];
    sekhmetTTBase = (int) [[v curRoiList] count];
    short startImage = [v curImage];
    NSString *placeholder = NSLocalizedString( @"Double-Click to edit", nil);
    NSSize b = [v bounds].size;
    NSPoint p1 = NSMakePoint( b.width / 2 + 60, b.height / 2 + 40), p2 = NSMakePoint( b.width / 2 - 80, b.height / 2 - 30);
    NSPoint p3 = NSMakePoint( b.width / 2 - 40, b.height / 2 + 90), p4 = NSMakePoint( b.width / 2 + 70, b.height / 2 - 70);
    double spacing0 = v.curDCM.pixelSpacingX;
    NSLog( @"SekhVet Text-Test Start: %@, Ansicht %.0f x %.0f pt, Backing %.1f, %d ROIs vorher, Knockout %@", [[sekhmetTTVC window] title], b.width, b.height,
          [[v window] backingScaleFactor], sekhmetTTBase, sekhmetTextKnockout ? @"JA" : @"nein");
    NSLog( @"SekhVet Text-Test Umgebung: App aktiv %@, Viewer key %@ -> Klicks %@, Fokus-Pruefungen %@", [NSApp isActive] ? @"ja" : @"nein", [[v window] isKeyWindow] ? @"ja" : @"nein",
          sekhmetTTKeyEnv ? @"echt ueber NSApp" : @"direkt in die Ansicht", sekhmetTTKeyEnv ? @"aktiv" : @"SKIP");

    // 1: Cmd-T at the mouse -> entry field with focus, ROI under the mouse
    sekhmetTTMouseTo( v, p1);
    sekhmetTTKey( @"t", 17, NSEventModifierFlagCommand);
    sekhmetTTAfter( 0.8, ^{
        ROI *r = sekhmetTTNewest( v);
        NSPoint want = [v ConvertFromNSView2GL: sekhmetTTMouseLocal];
        NSPoint scr = [[v window] convertPointToScreen: [v convertPoint: sekhmetTTMouseLocal toView: nil]];
        NSRect pf = sekhmetTextEditor ? [sekhmetTextEditor->panel frame] : NSZeroRect;
        sekhmetTTCheck( 1, sekhmetTTFieldReady(), [NSString stringWithFormat: @"Cmd-T: Eingabefeld %@, Feld ist erster Responder seines Panels", sekhmetTextEditor ? @"offen" : @"ZU"]);
        sekhmetTTFocus( 1, sekhmetTTPanelOK(), [NSString stringWithFormat: @"Cmd-T: Panel key, Viewer bleibt Hauptfenster (key %@, App aktiv %@)", sekhmetTextEditor ? @"offen" : @"ZU", [sekhmetTTKeyWin() className], [NSApp isActive] ? @"ja" : @"nein"]);
        sekhmetTTCheck( 1, r && [[v curRoiList] count] == sekhmetTTBase + 1 && fabs( r.rect.origin.x - want.x) < 0.05 && fabs( r.rect.origin.y - want.y) < 0.05,
                       [NSString stringWithFormat: @"neue Text-ROI an der Maus: %@ (soll %@), %d ROIs", r ? NSStringFromPoint( r.rect.origin) : @"keine", NSStringFromPoint( want), (int) [[v curRoiList] count]]);
        sekhmetTTCheck( 1, sekhmetTextEditor && fabs( NSMidX( pf) - scr.x) <= 1 && fabs( NSMidY( pf) - scr.y) <= 1,
                       [NSString stringWithFormat: @"Feld mittig auf der Maus: Mitte %@ / Maus %@", NSStringFromPoint( NSMakePoint( NSMidX( pf), NSMidY( pf))), NSStringFromPoint( scr)]);
        [@"1" writeToFile: [NSTemporaryDirectory() stringByAppendingPathComponent: @"sekhvet-text-test-feld-offen"] atomically: YES encoding: NSUTF8StringEncoding error: nil];
        // 2: type, Return
        sekhmetTTAfter( 2.5, ^{
            sekhmetTTType( @"Hallo Welt");
            sekhmetTTKey( @"\r", 36, 0);
            sekhmetTTAfter( 0.8, ^{
                ROI *r2 = sekhmetTTNewest( v);
                sekhmetTTCheck( 2, sekhmetTextEditor == nil && [[r2 name] isEqualToString: @"Hallo Welt"] && [[v window] firstResponder] == v,
                               [NSString stringWithFormat: @"getippt + Return: Name \"%@\", Feld %@, Bildansicht wieder erster Responder %@", [r2 name], sekhmetTextEditor ? @"NOCH OFFEN" : @"zu", [[v window] firstResponder] == v ? @"ja" : @"NEIN"]);
                sekhmetTTFocus( 2, [[v window] isKeyWindow], [NSString stringWithFormat: @"Viewer nach Return wieder key: %@", [[v window] isKeyWindow] ? @"ja" : @"NEIN"]);
                if( r2) [sekhmetTTMade addObject: r2];
                // 3: Cmd-T, Esc -> nothing stays
                sekhmetTTMouseTo( v, p2);
                sekhmetTTKey( @"t", 17, NSEventModifierFlagCommand);
                sekhmetTTAfter( 0.6, ^{
                    BOOL opened = sekhmetTextEditor != nil;
                    sekhmetTTKey( @"\x1b", 53, 0);
                    sekhmetTTAfter( 0.6, ^{
                        BOOL noPlaceholder = YES;
                        for( ROI *o in [v curRoiList]) if( [[o name] isEqualToString: placeholder]) noPlaceholder = NO;
                        sekhmetTTCheck( 3, opened && sekhmetTextEditor == nil && [[v curRoiList] count] == sekhmetTTBase + 1 && noPlaceholder,
                                       [NSString stringWithFormat: @"Cmd-T + Esc: Feld war %@, %d ROIs (soll %d), Platzhalter-Text %@", opened ? @"offen" : @"NIE OFFEN", (int) [[v curRoiList] count], sekhmetTTBase + 1, noPlaceholder ? @"keiner" : @"DA"]);
                        // 4: Cmd-T, Return without text -> removed as well
                        sekhmetTTKey( @"t", 17, NSEventModifierFlagCommand);
                        sekhmetTTAfter( 0.6, ^{
                            BOOL opened4 = sekhmetTextEditor != nil;
                            sekhmetTTKey( @"\r", 36, 0);
                            sekhmetTTAfter( 0.6, ^{
                                sekhmetTTCheck( 4, opened4 && sekhmetTextEditor == nil && [[v curRoiList] count] == sekhmetTTBase + 1,
                                               [NSString stringWithFormat: @"Cmd-T + Return leer: %d ROIs (soll %d)", (int) [[v curRoiList] count], sekhmetTTBase + 1]);
                                // 5: one click with the Text tool -> type at once
                                [sekhmetTTVC setROIToolTag: tText];
                                sekhmetTTClick( v, p3, 1);
                                sekhmetTTAfter( 0.8, ^{
                                    BOOL ok5 = sekhmetTTFieldReady();
                                    sekhmetTTFocus( 5, sekhmetTTPanelOK(), @"Klick: Panel key, Viewer Hauptfenster");
                                    sekhmetTTCheck( 5, ok5 && [[v curRoiList] count] == sekhmetTTBase + 2,
                                                   [NSString stringWithFormat: @"Klick mit Text-Werkzeug: Feld %@ mit Fokus %@, %d ROIs (soll %d)", sekhmetTextEditor ? @"offen" : @"ZU", ok5 ? @"ja" : @"NEIN", (int) [[v curRoiList] count], sekhmetTTBase + 2]);
                                    sekhmetTTType( @"Klick");
                                    sekhmetTTKey( @"\r", 36, 0);
                                    sekhmetTTAfter( 0.8, ^{
                                        ROI *r5 = sekhmetTTNewest( v);
                                        sekhmetTTCheck( 5, [[r5 name] isEqualToString: @"Klick"] && sekhmetTextEditor == nil, [NSString stringWithFormat: @"Name nach Return: \"%@\"", [r5 name]]);
                                        // 6: double-click on the existing text -> field with its text, typing replaces it
                                        NSPoint at = [v ConvertFromGL2NSView: r5.rect.origin];
                                        sekhmetTTClick( v, at, 2);
                                        sekhmetTTAfter( 0.8, ^{
                                            BOOL ok6 = sekhmetTTFieldReady() && [[sekhmetTextEditor->field stringValue] isEqualToString: @"Klick"];
                                            sekhmetTTCheck( 6, ok6 && [[v curRoiList] count] == sekhmetTTBase + 2,
                                                           [NSString stringWithFormat: @"Doppelklick auf Text: Feld %@, Inhalt \"%@\", %d ROIs", sekhmetTextEditor ? @"offen" : @"ZU", sekhmetTextEditor ? [sekhmetTextEditor->field stringValue] : @"-", (int) [[v curRoiList] count]]);
                                            sekhmetTTType( @"Neu");
                                            sekhmetTTKey( @"\r", 36, 0);
                                            sekhmetTTAfter( 0.8, ^{
                                                sekhmetTTCheck( 6, [[r5 name] isEqualToString: @"Neu"] && [[v curRoiList] containsObject: r5], [NSString stringWithFormat: @"nach Ueberschreiben: \"%@\"", [r5 name]]);
                                                if( r5) [sekhmetTTMade addObject: r5];
                                                // 7: zoom, rotation, flip -> still under the mouse
                                                float sc = v.scaleValue, rot = v.rotation; BOOL xf = v.xFlipped;
                                                [v setScaleValue: sc * 2]; [v setRotation: 90]; [v setXFlipped: YES];
                                                [sekhmetTTVC setROIToolTag: tWL];
                                                sekhmetTTMouseTo( v, p4);
                                                sekhmetTTKey( @"t", 17, NSEventModifierFlagCommand);
                                                sekhmetTTAfter( 0.8, ^{
                                                    ROI *r7 = sekhmetTTNewest( v);
                                                    NSPoint m7 = sekhmetTTMouseLocal;
                                                    NSPoint want7 = [v ConvertFromNSView2GL: m7];
                                                    NSPoint back = r7 ? [v ConvertFromGL2NSView: r7.rect.origin] : NSZeroPoint;
                                                    NSPoint scr7 = [[v window] convertPointToScreen: [v convertPoint: m7 toView: nil]];
                                                    NSRect pf7 = sekhmetTextEditor ? [sekhmetTextEditor->panel frame] : NSZeroRect;
                                                    sekhmetTTCheck( 7, r7 && fabs( r7.rect.origin.x - want7.x) < 0.05 && fabs( r7.rect.origin.y - want7.y) < 0.05 && fabs( back.x - m7.x) < 0.5 && fabs( back.y - m7.y) < 0.5
                                                                   && fabs( NSMidX( pf7) - scr7.x) <= 1 && fabs( NSMidY( pf7) - scr7.y) <= 1,
                                                                   [NSString stringWithFormat: @"Zoom x2, 90 Grad, gespiegelt: ROI %@ (soll %@), zurueck %@ (Maus %@), Feldmitte %@ (Maus %@)", r7 ? NSStringFromPoint( r7.rect.origin) : @"keine",
                                                                    NSStringFromPoint( want7), NSStringFromPoint( back), NSStringFromPoint( m7), NSStringFromPoint( NSMakePoint( NSMidX( pf7), NSMidY( pf7))), NSStringFromPoint( scr7)]);
                                                    sekhmetTTType( @"Dreh");
                                                    sekhmetTTKey( @"\r", 36, 0);
                                                    sekhmetTTAfter( 0.8, ^{
                                                        sekhmetTTCheck( 7, [[r7 name] isEqualToString: @"Dreh"], [NSString stringWithFormat: @"Name \"%@\"", [r7 name]]);
                                                        if( r7) [sekhmetTTMade addObject: r7];
                                                        [v setScaleValue: sc]; [v setRotation: rot]; [v setXFlipped: xf];
                                                        // 8: mouse wheel while typing keeps the text, closes the field
                                                        sekhmetTTMouseTo( v, p2);
                                                        sekhmetTTKey( @"t", 17, NSEventModifierFlagCommand);
                                                        sekhmetTTAfter( 0.6, ^{
                                                            sekhmetTTType( @"Rad");
                                                            sekhmetTTAfter( 0.5, ^{
                                                                ROI *r8 = sekhmetTTNewest( v);
                                                                CGEventRef cg = CGEventCreateScrollWheelEvent( NULL, kCGScrollEventUnitLine, 1, 0);
                                                                NSEvent *wheel = [NSEvent eventWithCGEvent: cg]; CFRelease( cg);
                                                                [v scrollWheel: wheel];
                                                                sekhmetTTAfter( 0.6, ^{
                                                                    sekhmetTTCheck( 8, sekhmetTextEditor == nil && [[r8 name] isEqualToString: @"Rad"] && [[v curRoiList] containsObject: r8],
                                                                                   [NSString stringWithFormat: @"Mausrad beim Tippen: Feld %@, Name \"%@\"", sekhmetTextEditor ? @"NOCH OFFEN" : @"zu", [r8 name]]);
                                                                    if( r8) [sekhmetTTMade addObject: r8];
                                                                    if( [v curImage] != startImage) [v setIndex: startImage];   // back to the image of steps 1-7
                                                                    // 9: a click into the viewer keeps what was typed
                                                                    sekhmetTTMouseTo( v, p1);
                                                                    sekhmetTTKey( @"t", 17, NSEventModifierFlagCommand);
                                                                    sekhmetTTAfter( 0.6, ^{
                                                                        sekhmetTTType( @"Weg");
                                                                        sekhmetTTAfter( 0.5, ^{
                                                                            ROI *r9 = sekhmetTTNewest( v);
                                                                            sekhmetTTClick( v, NSMakePoint( 20, 20), 1);
                                                                            sekhmetTTAfter( 0.8, ^{
                                                                                if( !sekhmetTTKeyEnv && sekhmetTextEditor) [sekhmetTextEditor finish: YES giveFocusBack: NO];   // what panelResignedKey does; no key change possible here
                                                                                sekhmetTTFocus( 9, sekhmetTextEditor == nil && [[r9 name] isEqualToString: @"Weg"] && [[v window] isKeyWindow],
                                                                                               [NSString stringWithFormat: @"Klick daneben: Feld %@, Name \"%@\", Viewer key %@", sekhmetTextEditor ? @"NOCH OFFEN" : @"zu", [r9 name], [[v window] isKeyWindow] ? @"ja" : @"NEIN"]);
                                                                                if( r9) [sekhmetTTMade addObject: r9];
                                                                                // 10: shortcuts in the menu
                                                                                int cmdT = 0, ctrlCmdT = 0; NSString *cmdTAction = @"-", *tileMask = @"-";
                                                                                NSMutableArray *menus = [NSMutableArray arrayWithObject: [NSApp mainMenu]];
                                                                                while( [menus count])
                                                                                {
                                                                                    NSMenu *m = [menus lastObject]; [menus removeLastObject];
                                                                                    for( NSMenuItem *it in [m itemArray])
                                                                                    {
                                                                                        if( [it submenu]) [menus addObject: [it submenu]];
                                                                                        if( ![[it keyEquivalent] isEqualToString: @"t"]) continue;
                                                                                        NSUInteger mk = [it keyEquivalentModifierMask] & (NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl | NSEventModifierFlagShift);
                                                                                        if( mk == NSEventModifierFlagCommand) { cmdT++; cmdTAction = NSStringFromSelector( [it action]); }
                                                                                        if( mk == (NSEventModifierFlagCommand | NSEventModifierFlagControl)) { ctrlCmdT++; tileMask = NSStringFromSelector( [it action]); }
                                                                                    }
                                                                                }
                                                                                sekhmetTTCheck( 10, cmdT == 1 && [cmdTAction isEqualToString: @"sekhmetAddTextAnnotation:"] && ctrlCmdT == 1 && [tileMask isEqualToString: @"tileWindows:"],
                                                                                               [NSString stringWithFormat: @"Menue: Cmd-T %d x (%@), Ctrl-Cmd-T %d x (%@)", cmdT, cmdTAction, ctrlCmdT, tileMask]);
                                                                                // 11: measurement check (Leitsatz 1): pixel spacing unchanged, a 100-pixel length = 100 x spacing
                                                                                DCMPix *pix = v.curDCM;
                                                                                ROI *len = [[[ROI alloc] initWithType: tMesure :pix.pixelSpacingX :pix.pixelSpacingY :[DCMPix originCorrectedAccordingToOrientation: pix]] autorelease];
                                                                                [len setCurView: v];
                                                                                [[len points] addObject: [MyPoint point: NSMakePoint( 50, 60)]];
                                                                                [[len points] addObject: [MyPoint point: NSMakePoint( 150, 60)]];
                                                                                float cm = [len MesureLength: NULL];
                                                                                sekhmetTTCheck( 11, fabs( pix.pixelSpacingX - spacing0) < 1e-6 && fabs( cm * 10 - 100 * pix.pixelSpacingX) < 0.01,
                                                                                               [NSString stringWithFormat: @"Messkontrolle: Pixelabstand %.4f (vorher %.4f), Strecke 100 px = %.3f mm (soll %.3f)", pix.pixelSpacingX, spacing0, cm * 10, 100 * pix.pixelSpacingX]);
                                                                                NSLog( @"SekhVet Text-Test Texte: %@", sekhmetTTDump( v));
                                                                                int left = 0;
                                                                                for( ROI *o in sekhmetTTAllROIs( sekhmetTTVC)) if( ![sekhmetTTBefore containsObject: o]) [sekhmetTTVC deleteROI: o];
                                                                                for( ROI *o in sekhmetTTAllROIs( sekhmetTTVC)) if( ![sekhmetTTBefore containsObject: o]) left++;
                                                                                sekhmetTTCheck( 12, left == 0 && [sekhmetTTAllROIs( sekhmetTTVC) count] == [sekhmetTTBefore count],
                                                                                               [NSString stringWithFormat: @"Aufraeumen ueber alle Bilder: %d neue ROIs uebrig, %d ROIs in der Serie (vorher %d)", left, (int) [sekhmetTTAllROIs( sekhmetTTVC) count], (int) [sekhmetTTBefore count]]);
                                                                                [v setNeedsDisplay: YES];
                                                                                NSLog( @"SekhVet Text-Test fertig: %d FAIL, %d SKIP, %d ROIs nach dem Aufraeumen (vorher %d)", sekhmetTTFail, sekhmetTTSkip, (int) [[v curRoiList] count], sekhmetTTBase);
                                                                            });
                                                                        });
                                                                    });
                                                                });
                                                            });
                                                        });
                                                    });
                                                });
                                            });
                                        });
                                    });
                                });
                            });
                        });
                    });
                });
            });
        });
    });
}
#pragma mark - SekhVet Paket GT: test hook SEKHVET_TEXT_STIL_TEST=1 (optional SEKHVET_TEXT_STIL_KNOCKOUT=1: the archive drops the style)
// Headless, no study needed: new texts take the remembered style, colour and size; a text archived together with a length
// comes back with its style and the length intact (same archive layout); copy keeps the style; a text without style stays
// Helvetica and archives as before; new arrows keep the arrow colour (no rotation). Restores the remembered defaults afterwards.
static int sekhmetGTFail = 0;
static void sekhmetGTPruefe( int n, BOOL ok, NSString *was)
{
    if( !ok) sekhmetGTFail++;
    NSLog( @"Text-Stil-Test %d %@ - %@", n, ok ? @"OK" : @"FAIL", was);
}

+ (void) sekhmetDebugTextStil
{
    // what is remembered now, restored at the end
    ROI *alt = [[[ROI alloc] initWithType: tText :0.2 :0.2 :NSZeroPoint] autorelease];
    ROI *altPfeil = [[[ROI alloc] initWithType: tArrow :0.2 :0.2 :NSZeroPoint] autorelease];
    id altPfeilR = [[NSUserDefaults standardUserDefaults] objectForKey: @"SekhmetArrowColorR"];

    int stil = 2 | SekhmetTextStilFett | SekhmetTextStilUnterstrichen;   // Avenir, bold, underlined
    RGBColor rot = { 65535, 0, 0};
    ROI *a = [[[ROI alloc] initWithType: tText :0.2 :0.2 :NSZeroPoint] autorelease];
    [a setSekhmetTextStil: stil globally: YES];
    [a setThickness: 6 globally: YES];   // 24 pt
    [a setColor: rot globally: YES];
    [a setName: @"GT-Test"];

    NSDictionary *attr = [a valueForKey: @"stanStringAttrib"];
    NSFont *f = [attr objectForKey: NSFontAttributeName];
    sekhmetGTPruefe( 1, [[f familyName] isEqualToString: @"Avenir Next"] && ([[f fontDescriptor] symbolicTraits] & NSFontBoldTrait) && fabs( [f pointSize] - 24) < 0.01 && [attr objectForKey: NSUnderlineStyleAttributeName] != nil,
                     [NSString stringWithFormat: @"Schrift des Texts: %@ %.0f pt, fett %d, unterstrichen %d", [f fontName], [f pointSize], (int) (([[f fontDescriptor] symbolicTraits] & NSFontBoldTrait) != 0), [attr objectForKey: NSUnderlineStyleAttributeName] != nil]);

    ROI *b = [[[ROI alloc] initWithType: tText :0.2 :0.2 :NSZeroPoint] autorelease];
    sekhmetGTPruefe( 2, b.sekhmetTextStil == stil && b.thickness == 6 && b.rgbcolor.red == 65535 && b.rgbcolor.green == 0 && b.rgbcolor.blue == 0,
                     [NSString stringWithFormat: @"neuer Text uebernimmt Stil %d (soll %d), Dicke %.0f (6), Farbe %d/%d/%d (65535/0/0)", b.sekhmetTextStil, stil, b.thickness, b.rgbcolor.red, b.rgbcolor.green, b.rgbcolor.blue]);

    ROI *m = [[[ROI alloc] initWithType: tMesure :0.2 :0.2 :NSZeroPoint] autorelease];
    [[m points] addObject: [MyPoint point: NSMakePoint( 10, 20)]];
    [[m points] addObject: [MyPoint point: NSMakePoint( 110, 70)]];
    [m setName: @"GT-Kontrolle"];
    ROI *ohne = [[[ROI alloc] initWithType: tText :0.2 :0.2 :NSZeroPoint] autorelease];
    [ohne setSekhmetTextStil: 0 globally: NO];
    [ohne setName: @"GT-ohne"];

    NSArray *z = nil;
    @try { z = [NSUnarchiver unarchiveObjectWithData: [NSArchiver archivedDataWithRootObject: @[ a, m, ohne]]]; }
    @catch( NSException *e) { NSLog( @"Text-Stil-Test: Archiv-Ausnahme %@", e); }
    ROI *a2 = [z count] == 3 ? [z objectAtIndex: 0] : nil, *m2 = [z count] == 3 ? [z objectAtIndex: 1] : nil, *ohne2 = [z count] == 3 ? [z objectAtIndex: 2] : nil;
    NSFont *f2 = [[a2 valueForKey: @"stanStringAttrib"] objectForKey: NSFontAttributeName];
    sekhmetGTPruefe( 3, a2.sekhmetTextStil == stil && a2.thickness == 6 && a2.rgbcolor.red == 65535 && [a2.name isEqualToString: @"GT-Test"] && [[f2 familyName] isEqualToString: @"Avenir Next"],
                     [NSString stringWithFormat: @"Text nach Speichern+Laden: Stil %d (soll %d), Dicke %.0f, Name %@, Schrift %@", a2.sekhmetTextStil, stil, a2.thickness, a2.name, [f2 fontName]]);
    float l1 = [m MesureLength: NULL], l2 = [m2 MesureLength: NULL];
    NSPoint p0 = [[[m2 points] firstObject] point], p1 = [[[m2 points] lastObject] point];
    sekhmetGTPruefe( 4, m2.type == tMesure && [[m2 points] count] == 2 && NSEqualPoints( p0, NSMakePoint( 10, 20)) && NSEqualPoints( p1, NSMakePoint( 110, 70)) && [m2.name isEqualToString: @"GT-Kontrolle"] && fabsf( l1 - l2) < 1e-4,
                     [NSString stringWithFormat: @"Laenge im selben Archiv dahinter unversehrt: %.4f / %.4f, Punkte %@ %@, Name %@", l1, l2, NSStringFromPoint( p0), NSStringFromPoint( p1), m2.name]);
    NSFont *f3 = [[ohne2 valueForKey: @"stanStringAttrib"] objectForKey: NSFontAttributeName];
    BOOL fillOhne = [[ohne valueForKey: @"fill"] boolValue];
    sekhmetGTPruefe( 5, ohne2.sekhmetTextStil == 0 && [[f3 fontName] isEqualToString: @"Helvetica"] && SekhmetTextStilInsArchiv( 0, fillOhne) == (fillOhne ? 1.0f : 0.0f) && SekhmetTextStilAusArchiv( 1.0f) == 0,
                     [NSString stringWithFormat: @"Text ohne Stil: Helvetica wie bisher (%@), Archivzahl wie bisher", [f3 fontName]]);

    ROI *k = [[a copy] autorelease];
    sekhmetGTPruefe( 6, k.sekhmetTextStil == stil && [[[[k valueForKey: @"stanStringAttrib"] objectForKey: NSFontAttributeName] familyName] isEqualToString: @"Avenir Next"],
                     [NSString stringWithFormat: @"Kopie behaelt den Stil: %d", k.sekhmetTextStil]);

    RGBColor gruen = { 0, 50000, 0};
    ROI *p1r = [[[ROI alloc] initWithType: tArrow :0.2 :0.2 :NSZeroPoint] autorelease];
    [p1r setColor: gruen globally: YES];
    ROI *p2r = [[[ROI alloc] initWithType: tArrow :0.2 :0.2 :NSZeroPoint] autorelease];
    ROI *p3r = [[[ROI alloc] initWithType: tArrow :0.2 :0.2 :NSZeroPoint] autorelease];
    BOOL rotation = [[NSUserDefaults standardUserDefaults] boolForKey: @"ROIColorRotation"];
    sekhmetGTPruefe( 7, p2r.rgbcolor.green == 50000 && p3r.rgbcolor.green == 50000 && p2r.rgbcolor.red == 0 && p3r.rgbcolor.red == 0,
                     [NSString stringWithFormat: @"neue Pfeile behalten die Pfeilfarbe (Farbrotation %@): %d/%d/%d und %d/%d/%d", rotation ? @"an" : @"aus", p2r.rgbcolor.red, p2r.rgbcolor.green, p2r.rgbcolor.blue, p3r.rgbcolor.red, p3r.rgbcolor.green, p3r.rgbcolor.blue]);

    [DCMView sekhmetDebugTextStilFenster: @{ @"alt": alt, @"altPfeil": altPfeil, @"versuch": @0, @"altPfeilR": altPfeilR ?: [NSNull null]}];
}

// Steps 8-11 need a 2D viewer (the script opens a study over XML-RPC): the "Text Style" window, driven by calling its actions.
// Not covered: whether clicks in that window keep the focus in the field (only on a real, unlocked screen).
+ (void) sekhmetDebugTextStilFenster:(NSDictionary*) z
{
    ROI *alt = [z objectForKey: @"alt"], *altPfeil = [z objectForKey: @"altPfeil"];
    id altPfeilR = [z objectForKey: @"altPfeilR"]; if( altPfeilR == [NSNull null]) altPfeilR = nil;
    ViewerController *vc = [ViewerController frontMostDisplayed2DViewer];
    int versuch = [[z objectForKey: @"versuch"] intValue];
    if( vc == nil && versuch < 60)
    {
        NSMutableDictionary *n = [[z mutableCopy] autorelease];
        [n setObject: @(versuch + 1) forKey: @"versuch"];
        [DCMView performSelector: @selector(sekhmetDebugTextStilFenster:) withObject: n afterDelay: 2];
        return;
    }
    if( vc == nil) sekhmetGTPruefe( 8, NO, @"kein 2D-Viewer offen - Fensterschritte nicht gelaufen");
    else
    {
        DCMView *v = [vc imageView];
        DCMPix *pix = [v curDCM];
        [[v window] makeKeyAndOrderFront: nil];
        ROI *r = [[[ROI alloc] initWithType: tText :pix.pixelSpacingX :pix.pixelSpacingY :[DCMPix originCorrectedAccordingToOrientation: pix]] autorelease];
        [r setSekhmetTextStil: 0 globally: NO];
        [r setThickness: 2 globally: NO];
        RGBColor weiss = { 65535, 65535, 65535};
        [r setColor: weiss globally: NO];
        [r setName: @"GT-Fenster"];
        [r setROIRect: NSMakeRect( pix.pwidth / 2, pix.pheight / 2, 0, 0)];
        [r setCurView: v];
        [[v curRoiList] addObject: r];
        BOOL offen = [v sekhmetTextEdit: r isNew: NO];
        SekhmetTextEditor *ed = sekhmetTextEditor;
        [ed stilFensterUmschalten: nil];
        sekhmetGTPruefe( 8, offen && ed && ed->stilPanel && [ed->stilPanel isVisible] && [ed->stilPanel parentWindow] == [v window],
                         [NSString stringWithFormat: @"Feld offen %d, Text-Style-Fenster sichtbar %d, Kind des Viewers %d", offen, (int) [ed->stilPanel isVisible], [ed->stilPanel parentWindow] == [v window]]);
        if( ed)
        {
            [ed->familiePopup selectItemAtIndex: 2];
            [ed->stilKnoepfe setSelected: YES forSegment: 0];
            [ed stilGewaehlt: ed->familiePopup];
            [ed->groesseStepper setIntValue: 30];
            [ed groesseGewaehlt: ed->groesseStepper];
            [ed farbeGewaehlt: [ed->farbKnoepfe objectAtIndex: 3]];
            NSFont *ff = [ed->field font];
            sekhmetGTPruefe( 9, r.sekhmetTextStil == (2 | SekhmetTextStilFett) && r.thickness == 9 && r.rgbcolor.red == 65535 && r.rgbcolor.green < 15000 && [[ff familyName] isEqualToString: @"Avenir Next"] && fabs( [ff pointSize] - 30) < 0.01 && [[ed->groesseText stringValue] isEqualToString: @"30 pt"],
                             [NSString stringWithFormat: @"nach Avenir/fett/30 pt/rot: Stil %d, Dicke %.0f, Farbe %d/%d/%d, Feldschrift %@ %.0f, Anzeige %@", r.sekhmetTextStil, r.thickness, r.rgbcolor.red, r.rgbcolor.green, r.rgbcolor.blue, [ff fontName], [ff pointSize], [ed->groesseText stringValue]]);
            NSRect fr = [ed->field frame], bb = [ed->box bounds];
            NSPoint mitte = sekhmetTextScreenPoint( v, r.rect.origin);
            sekhmetGTPruefe( 10, fabs( NSMidX( fr) - NSMidX( bb)) < 0.5 && fabs( NSMidX( [ed->panel frame]) - mitte.x) < 1.5,
                             [NSString stringWithFormat: @"Feld mittig: Feldmitte %.1f / Kastenmitte %.1f, Panelmitte %.1f / Textort %.1f", NSMidX( fr), NSMidX( bb), NSMidX( [ed->panel frame]), mitte.x]);
            [ed control: ed->field textView: nil doCommandBySelector: @selector(cancelOperation:)];   // Esc
            sekhmetGTPruefe( 11, sekhmetTextEditor == nil && r.sekhmetTextStil == 0 && r.thickness == 2 && r.rgbcolor.green == 65535 && [[v curRoiList] containsObject: r] && ![ed->stilPanel isVisible],
                             [NSString stringWithFormat: @"Esc nimmt den Stil zurueck: Editor zu %d, Stil %d, Dicke %.0f, Farbe %d/%d/%d", sekhmetTextEditor == nil, r.sekhmetTextStil, r.thickness, r.rgbcolor.red, r.rgbcolor.green, r.rgbcolor.blue]);
        }
        [[v curRoiList] removeObject: r];
        [v setNeedsDisplay: YES];
    }

    // restore what was remembered before
    [alt setSekhmetTextStil: alt.sekhmetTextStil globally: YES];
    [alt setThickness: alt.thickness globally: YES];
    [alt setColor: alt.rgbcolor globally: YES];
    [altPfeil setColor: altPfeil.rgbcolor globally: YES];
    [ROI saveDefaultSettings];
    if( altPfeilR == nil) for( NSString *s in @[ @"SekhmetArrowColorR", @"SekhmetArrowColorG", @"SekhmetArrowColorB"]) [[NSUserDefaults standardUserDefaults] removeObjectForKey: s];
    NSLog( @"Text-Stil-Test fertig: %d FAIL", sekhmetGTFail);
}

#endif // SEKHVET_TESTHAKEN

@end
