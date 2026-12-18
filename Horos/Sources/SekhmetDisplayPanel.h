/*=========================================================================
 Sekhmet — Anzeige-Einstellungen (programmatisch, ohne Nib):
 Viewer-Flaeche je Bildschirm (Brueche oder Pixel-Rechteck), Hintergrund
 der Beschriftungen, MPR-Gleichlauf und -Kachelung.
 Menue "Sekhmet > Anzeige…".
 Teil des SekhVet-Forks von Horos, LGPL-3.0.
 ============================================================================*/

#import <Cocoa/Cocoa.h>

extern NSString* const SekhmetScreenAreasKey;        // Dict: "id<NSScreenNumber>" und "<Bildschirmindex>" -> NSNumber Modus (SekhVet Paket CS: Displaynummer zuerst, Index als Rueckfall)
extern NSString* const SekhmetScreenAreaRectsKey;    // Dict: gleiche Schluessel -> "x y w h" (relativ zur sichtbaren Flaeche)
extern NSString* const SekhmetAnnotationBackgroundKey; // 0 Horos, 1 Kontur, 2 Kasten, 3 beide
extern NSString* const SekhmetMPRSyncKey;
extern NSString* const SekhmetMPRSyncWLWWKey; // SekhVet Paket EC: WL/WW follows between MPR windows of the same modality
extern NSString* const SekhmetMPRSyncLayoutKey; // SekhVet Paket EH: the view sizes (split dividers) follow between MPR windows
extern NSString* const SekhmetMPRSyncSettingDidChangeNotification; // SekhVet Paket CS: MPR-Sync umgeschaltet (Toolbar-Knopf oder Panel) -> alle Anzeigen des Schalters folgen
extern NSString* const SekhmetTile3DWindowsKey;
extern NSString* const SekhmetSnapZones3DKey;       // SekhVet Paket FX: 0 off, 1 automatic (pause while Magnet & Co. run), 2 always; an old YES reads as 1
extern NSString* const SekhmetAppearanceKey;        // SekhVet Paket N: 0 System, 1 Hell, 2 Dunkel
extern NSString* const SekhmetIconSetKey;          // SekhVet Paket EO: Bilder der Werkzeugleisten, 0 Kleintier, 1 Pferd
extern NSString* const SekhmetModalityColorsKey;    // SekhVet Paket N: BOOL
extern NSString* const SekhmetROITextColorModeKey;  // SekhVet Paket N: 0 ROI-Farbe, 1 Weiss, 2 Gelb, 3 eigene
extern NSString* const SekhmetROITextColorKey;      // "r g b"
extern NSString* const SekhmetAnnotationBoxColorKey; // "r g b a"

#import "SekhmetArbeitsplatz.h" // SekhVet Paket EE: SekhmetArea* modes, monitor and workplace keys

extern NSString* const SekhmetWorkplacesKey;         // SekhVet Paket EE: Dict Arbeitsplatz-Kennung -> {name, areas, rects, nonViewer, db, hinted, used}; ersetzt die beiden Schluessel oben (bleiben nur fuer die Uebernahme)

@interface SekhmetDisplayPanel : NSWindowController
{
    NSMutableArray *areaPopups;     // je Bildschirm
    NSMutableArray *rectFields;
    NSPopUpButton *annotationPopup;
    NSButton *syncButton, *tileButton, *staticCursorButton, *zoomSyncButton, *magneticButton, *wlwwSyncButton, *layoutSyncButton; NSPopUpButton *snapZonesPopup; NSTextField *snapStatusField; // snapZonesPopup/snapStatusField: SekhVet Paket FX; // layoutSyncButton: SekhVet Paket EH; // wlwwSyncButton: SekhVet Paket EC; // magneticButton: SekhVet Paket AH // zoomSyncButton: SekhVet Paket P
    NSTextField *centerZoneField, *lineZoneField;
    NSPopUpButton *appearancePopup, *fontPopup, *textColorPopup; // SekhVet Paket N
    NSPopUpButton *iconSetPopup; // SekhVet Paket EO
    NSButton *modalityColorsButton;
    NSTextField *fontSizeField;
    NSColorWell *textColorWell, *boxColorWell;
    NSPopUpButton *lineThicknessPopup, *regionThicknessPopup, *arrowThicknessPopup; // SekhVet Paket CD
    NSButton *measureLoupeButton;                                                    // SekhVet Paket CD
    NSButton *navigatorButton;                                                       // SekhVet Paket DO: Messungen-Navigator
    NSButton *cmdShiftButton;                                                        // SekhVet Paket FV: Cmd+Shift blendet Messwerte aus
    NSButton *twoClickButton;                                                        // SekhVet Paket GR: Laenge mit zwei Klicks
    NSPopUpButton *loupeSizePopup;                                                   // SekhVet Paket CF
    NSTextField *overlayNextField, *overlayPrevField;                                // SekhVet Paket CJ
}

+ (NSImage*) swapMPRIcon; // SekhVet Paket BW-2: zwei Fenster mit Doppelpfeil (Template) fuer "Swap MPR"
+ (NSImage*) crosshairIcon; // SekhVet Paket AH: Fadenkreuz (Template) fuer das Point-Werkzeug
+ (SekhmetDisplayPanel*) shared;
+ (NSRect) areaForScreen:(NSScreen*) screen frame:(NSRect) visibleFrame;   // die Sekhmet-Flaeche
+ (NSArray*) areaModeNames;
+ (NSInteger) modeForIndex:(NSInteger) i;
+ (NSInteger) indexForMode:(NSInteger) m;
+ (void) setMode:(NSInteger) mode forScreen:(NSScreen*) screen;
+ (NSInteger) modeForScreen:(NSScreen*) screen;
+ (BOOL) takeAreaFromWindow:(NSWindow*) w;                       // SekhVet Paket EE: Lage eines Fensters wird die Viewer-Flaeche seines Bildschirms (eingerastet auf 1/2, 2/3 ... oder Pixel-Rechteck)
+ (void) identifyScreens;                                         // SekhVet Paket EE: Name, Lage und Viewer-Flaeche je Bildschirm fuer 3 s einblenden
+ (void) startWorkplaces;                                         // SekhVet Paket EE: beim Start -- Arbeitsplatz erkennen, Bildschirmwechsel verfolgen
+ (void) rememberViewerScreens;                                   // SekhVet Paket EE: Horos-Auswahl "Screens used for viewers" in den Arbeitsplatz uebernehmen
+ (BOOL) screenIsLeftOut:(NSScreen*) screen;                      // SekhVet Paket EK: "Don't use this screen"; ist jeder Bildschirm in der Liste, gilt keiner als ausgelassen (wie viewerScreens)
+ (NSArray*) usableScreens;                                       // SekhVet Paket EK: [NSScreen screens] ohne die ausgelassenen, gleiche Reihenfolge
+ (BOOL) setScreen:(NSScreen*) screen leftOut:(BOOL) weglassen;   // SekhVet Paket EK: NO, wenn es der letzte benutzte waere; raeumt Fenster weg und kachelt neu
+ (void) moveWindowsOffLeftOutScreens:(BOOL) auchDatenbank;       // SekhVet Paket EK: alles ausser Viewern (die nimmt das Kacheln mit)
+ (NSString*) workplaceName;                                      // SekhVet Paket EE: "DELL U2723QE + DELL U2723QE" (links nach rechts)
+ (void) placeWindow:(NSWindow*) w nearWindow:(NSWindow*) ref centered:(BOOL) centered;   // in die Viewer-Flaeche des Bildschirms von ref (oben links oder mittig), nur wenn w noch nicht sichtbar
+ (void) applyAppearance;                                        // SekhVet Paket N: NSApp.appearance aus SekhmetAppearance
+ (void) applyIconSet;                                          // SekhVet Paket EO: Kleintier- oder Pferdebilder in die benannten Bilder legen
#if SEKHVET_TESTHAKEN
+ (void) debugIconSet;                                          // SekhVet Paket EO: SEKHVET_ICONSET_TEST
#endif
+ (NSColor*) modalityColorForModality:(NSString*) modality;     // SekhVet Paket N: Zeilentoenung (alpha 0.22) oder nil

@end

// SekhVet Paket FX: snap zones for MPR/3D windows dragged to a screen edge (geometry in SekhmetEinrasten.h).
// Vet Tools > Display, key SekhmetSnapZones3D: Off / Automatic (default; paused while Magnet, Rectangle, BetterSnapTool or Moom runs) / Always.
@interface SekhmetEinrasten : NSObject
+ (void) start;                  // once at launch, from startWorkplaces
+ (NSString*) otherSnapApp;      // name of a running app that snaps windows itself, nil if none
+ (NSString*) statusText;        // "paused: Magnet is running" (Automatic) or a hint (Always), else empty
@end

// SekhVet Paket BB: Skalenstriche eines Reglers nach Bildzahl setzen; ab SEKHMET_SLIDER_MAX_TICKS
// Bildern gibt es keine. Grund: AppKit (macOS 26) legt je Strich ein Rechteck an und baut den
// Regler dabei zweimal neu - bei 1700 Bildern rund eine halbe Sekunde auf dem Hauptthread,
// sichtbar als Wartecursor beim Oeffnen jeder Serie. Ab ein paar Dutzend Strichen ist die
// Skala ohnehin nur noch ein Balken, und alle Aufrufer lesen intValue, brauchen also kein
// Einrasten auf Striche.
#define SEKHMET_SLIDER_MAX_TICKS 100
void SekhmetSliderSetTickMarks(NSSlider* slider, NSInteger count);

// SekhVet Paket F: About-Fenster mit Lizenzhinweis (LGPL 3.0, Horos/OsiriX) und Links (Spenden, VoiceInk, Quelltext)
@interface SekhmetAbout : NSWindowController
+ (SekhmetAbout*) shared;
+ (void) openURLKey:(NSString*) key;   // oeffnet die URL aus den Defaults; leer -> Hinweis, wie man sie setzt
+ (void) showDisclaimerIfNeeded;      // SekhVet Paket AA: Hinweis beim ersten Start, kein zertifiziertes Medizinprodukt
- (IBAction) donate:(id) sender;
- (IBAction) voiceInk:(id) sender;
- (IBAction) feedback:(id) sender;     // SekhVet Paket AZ: vorbefuellte Mail an SekhmetFeedbackAddress
+ (NSString*) feedbackBody;           // SekhVet Paket AZ: Vorlage samt Version/macOS/Mac-Modell (auch fuer den Testhaken)
- (IBAction) source:(id) sender;
- (IBAction) license:(id) sender;
- (NSTextField*) aboutLabel:(NSString*) text frame:(NSRect) r size:(float) size bold:(BOOL) bold;  // SekhVet Paket AR: von SekhmetContribute mitbenutzt
- (NSButton*) aboutButton:(NSString*) title frame:(NSRect) r action:(SEL) sel;                     // SekhVet Paket AR
@end

// SekhVet Paket AR: Beitrags-Fenster mit Zahlungs-QR (CHF Swiss QR, EUR GiroCode).
// Kein Zahlungsdienstleister dazwischen: die Zahlung geht als Ueberweisung direkt auf das GmbH-Konto.
@interface SekhmetContribute : NSWindowController
+ (SekhmetContribute*) shared;
+ (void) showReminderIfNeeded;   // hoechstens zweimal je Installation, nie beim ersten Start, abschaltbar
- (IBAction) copyCHF:(id) sender;
- (IBAction) copyEUR:(id) sender;
@end
