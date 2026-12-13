/*=========================================================================
 SekhVet Paket FV — Screenshot des Betrachters mit Messwerten.
 Teil des SekhVet-Forks von Horos, LGPL-3.0.

 Das Bild kommt aus der Ansicht selbst (DCMView, wie "Copy"), nicht vom Bildschirm: keine Freigabe
 "Bildschirmaufnahme" noetig, Messwerte und Beschriftungen sind immer dabei. Ganzes Bild oder ein
 mit der Maus aufgezogener Bereich; Ablage als PNG im Screenshot-Ordner (Vorgabe: der von macOS).
 Dazu: Cmd+Shift blendet die Messwerte nicht mehr aus (Horos-Verhalten nur noch per Einstellung),
 sonst verlieren die macOS-Kuerzel Shift-Cmd-3/4/5 die Zahlen.
 ============================================================================*/

#import <Cocoa/Cocoa.h>

@class ViewerController, DCMView;

extern NSString* const SekhmetScreenshotToolbarItemIdentifier;
extern NSString* const SekhmetScreenshotFolderKey;          // Pfad; fehlt er, gilt der macOS-Screenshot-Ordner
extern NSString* const SekhmetCmdShiftHidesLabelsKey;       // YES = altes Horos-Verhalten (Cmd+Shift blendet Messwerte aus)
extern NSString* const SekhmetScreenshotModeKey;            // was der Knopf tut: "area" (Vorgabe) oder "whole"

@interface SekhmetScreenshot : NSObject

+ (BOOL) cmdShiftBlendetAus;                                 // Einstellung, Vorgabe NO
+ (NSString*) macOSOrdner;                                   // com.apple.screencapture location, sonst Schreibtisch
+ (NSString*) zielOrdner;                                    // Einstellung, sonst macOSOrdner

// Quelle = ViewerController (2D) oder MPRController (alle sichtbaren MPR-Ansichten, wie angeordnet)
+ (id) quelleVorne;                                          // MPR, wenn ein MPR-Fenster vorne ist, sonst der vorderste 2D-Betrachter
+ (BOOL) knopfNimmtBereich;                                  // Einstellung SekhmetScreenshotModeKey, Vorgabe YES (Bereich)
+ (void) setzeKnopfBereich:(BOOL) bereich;                   // merkt die Wahl und zeigt sie an allen Knoepfen
+ (NSImage*) bildVon:(id) vc;                                // ganze Ansicht mit Messwerten (Bildschirmpixel)
+ (NSImage*) bild:(NSImage*) bild ausschnitt:(NSRect) anteil; // anteil in 0..1, Ursprung unten links (wie NSView)
+ (NSString*) speichere:(NSImage*) bild fehler:(NSString**) fehler;   // PNG in zielOrdner, nie ueberschreiben

+ (void) ganzesBild:(id) vc;                  // Knopf / Ctrl-Cmd-3
+ (void) bereich:(id) vc;                     // Knopf / Ctrl-Cmd-4: Rahmen aufziehen, Esc bricht ab
+ (void) ordnerWaehlen:(id) sender;

+ (void) konfiguriereToolbarItem:(NSToolbarItem*) item viewer:(id) vc;   // 2D und MPR
+ (void) installiereMenue:(NSMenu*) sek target:(id) target;  // Vet Tools: Eintraege mit Ctrl-Cmd-3/-4, macht Doppelbelegungen frei

#if SEKHVET_TESTHAKEN
+ (void) debugFromEnvironment;                               // SEKHVET_SCREENSHOT_TEST=<s>, SEKHVET_SCREENSHOT_KNOCKOUT=1
#endif

@end
