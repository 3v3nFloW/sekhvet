/*=========================================================================
 DCMView (SekhVet) — Punkt-Werkzeug: Klickpunkt setzen, markieren,
 an die anderen 2D-Viewer senden, Marker wieder abraeumen.
 Teil des SekhVet-Forks von Horos, LGPL-3.0.

 Stufe 6c des Reviews vom 12.09.2026: Diese Methoden standen bis zum
 14.09.2026 mitten in DCMView.m. Als Kategorie stehen sie jetzt fuer sich; in
 DCMView.m bleiben nur die Haken, die sie rufen, das Zeichnen der Marker und
 die Instanzvariablen (die kann eine Kategorie nicht tragen).
 (SekhVet Paket CS: the line count the old header gave, "about 450", did not
 fit this file — it has about 65 lines.)
 ============================================================================*/

#import <Cocoa/Cocoa.h>
#include "SekhmetTesthaken.h"
#import "DCMView.h"
#import "ViewerController.h"   // SekhVet Paket EZ: Kategorie am ViewerController (Sync-Knopf)

@interface DCMView (SekhVet)
+ (void) sekhmetClearPointMarkers;
- (void) sekhmetClearPointMarker;
- (void) sekhmetSync3DPointAtPixX:(float) x pixY:(float) y;
#if SEKHVET_TESTHAKEN
- (void) sekhmetDebugLogPoint;  // SekhVet Build 67: Testhaken — Lage des empfangenen 3D-Punkts dieses Viewers
#endif // SEKHVET_TESTHAKEN

// SekhVet Paket EZ: 2D-Sync mit Versatz (Option-Klick auf Sync, Fenster derselben Studie).
// Beim Option-Klick merkt sich jedes 2D-Fenster die Lage seiner aktuellen Schicht (Bildmitte in
// Weltkoordinaten, mm). Danach folgt jedes Fenster der Bewegung des anderen um dieselben Millimeter,
// unabhaengig von Schichtdicke und Bildzahl. Ein normaler Klick, jedes setSyncro (Hanging Protocol)
// und der Wechsel in den Studien-Modus schalten den Versatz ab. Spaeter geoeffnete oder neu
// belegte Fenster haben keinen Merkstand und laufen absolut mit.
+ (BOOL) sekhmetSyncVersatz;
+ (void) sekhmetSyncVersatzEin;
+ (void) sekhmetSyncVersatzAus;
- (BOOL) sekhmetSyncVersatzGekoppeltMit:(DCMView*) quelle;
- (BOOL) sekhmetSyncVersatzPunkt:(float*) punkt von:(DCMView*) quelle;   // Weltpunkt der Quelle -> eigener Zielpunkt
- (BOOL) sekhmetSyncVersatzOrt:(float*) ort von:(DCMView*) quelle;       // sliceLocation der Quelle -> eigener Zielort
@end

@interface ViewerController (SekhVetSyncVersatz)
- (void) sekhmetSyncKlickMitVersatz:(BOOL) versatz;   // Sync-Knopf in derselben Studie: normal = aus/absolut, Option = mit Versatz koppeln
- (void) sekhmetSyncKnopfBeschriften;                 // "Sync" bzw. "Offset Sync"
+ (void) sekhmetSyncKnoepfeBeschriften;
#if SEKHVET_TESTHAKEN
+ (void) sekhmetDebug2DOffsetSync;                    // SEKHVET_2D_OFFSET_TEST="<Serie A>:<Serie B>"
#endif // SEKHVET_TESTHAKEN
@end

// SekhVet Paket FR (29.11.2026): write a text annotation directly -- a click with the Text tool, Cmd-T (at the mouse,
// else the centre of the front 2D viewer) and a double-click on a text open an entry field on the image. Return keeps,
// Esc cancels, a new text that stays empty is removed. "Tile 2D Viewer Windows" moves to Ctrl-Cmd-T.
@interface DCMView (SekhVetText)
+ (BOOL) sekhmetTextIsEditing;
+ (ROI*) sekhmetTextEditingROI;                           // SekhVet Paket GA: the ROI of the open field, or nil
+ (void) sekhmetTextEndEditing;                          // keeps what was typed (mouse wheel, image change)
+ (BOOL) sekhmetAddTextAtMouse;                          // Cmd-T
+ (void) sekhmetTextInstallShortcutInMenu:(NSMenu*) sek target:(id) target;   // Vet Tools item + Tile to Ctrl-Cmd-T
- (BOOL) sekhmetTextEdit:(ROI*) r isNew:(BOOL) n;
- (void) sekhmetTextNewROIFromClick:(ROI*) r;           // DCMView mouseDown, new ROI
- (void) sekhmetTextMouseUp;                             // DCMView mouseUp
- (BOOL) sekhmetTextDoubleClickOnROI:(ROI*) r;          // DCMView mouseDown, double-click on a ROI: YES = handled
#if SEKHVET_TESTHAKEN
+ (void) sekhmetDebugTextMPR;                             // SekhVet Paket GA: SEKHVET_TEXT_MPR_TEST=1 with SEKHVET_MPR_TEST=all
+ (void) sekhmetDebugTextDirekt;                         // SEKHVET_TEXT_TEST=<delay s>, SEKHVET_TEXT_KNOCKOUT=1
#endif // SEKHVET_TESTHAKEN
@end
