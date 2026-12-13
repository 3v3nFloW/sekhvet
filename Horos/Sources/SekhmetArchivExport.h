// Teil des SekhVet-Forks von Horos, LGPL-3.0.
// SekhVet Paket ER (06.11.2026): Archiv-Export - jede Studie als eigene ZIP-Datei, nach Jahr geordnet, mit Protokoll.
// Vorbild und Format: horos_export.py (gleiche Dateinamen, gleiches export_protokoll.csv, gleiche Wiederaufnahme), damit
// SekhVet und das Skript dasselbe Archiv weiterfuehren koennen.
// Prämissen (06.11.2026): Quelle = offene SekhVet-Datenbank, dazu ein fremder Datenordner (Horos Data / OsiriX Data)
// nur lesend; Zeitraum "aelter als 1/2/5 Jahre" oder von-bis nach Untersuchungsdatum, dazu "nur markierte Studien";
// "danach lokal loeschen" ab Werk aus, nur gepruefte Studien (Status ok, ZIP nachgelesen, Bildzahl gleich), mit Rueckfrage;
// in einer fremden Datenbank wird nie geloescht.

#import <Cocoa/Cocoa.h>

@interface SekhmetArchivExport : NSWindowController
{
    NSPopUpButton *sourcePopup;
    NSTextField *sourceLabel;
    NSButton *allButton, *olderButton, *rangeButton, *selectedButton;
    NSPopUpButton *olderPopup;
    NSDatePicker *fromPicker, *toPicker;
    NSTextField *targetLabel, *targetInfo;
    NSButton *yearButton, *compressButton, *deleteButton;
    NSButton *countButton, *exportButton, *stopButton;
    NSProgressIndicator *progress;
    NSTextField *statusField;
    NSTextView *logView;
    NSString *otherSource, *target;
    BOOL running;
}

+ (SekhmetArchivExport*) shared;
- (IBAction) show:(id) sender;

// Kern, ohne Oberflaeche (auch fuer den Testhaken). Alle Pfade absolut.
+ (NSString*) ownDatabaseFolder;                                                    // Datenordner der offenen Datenbank
+ (NSArray*) loadStudiesFrom:(NSString*) dataFolder error:(NSString**) error;       // Studien mit Serien und Dateipfaden (wie lade_studien)
+ (void) assignNames:(NSArray*) studies yearFolders:(BOOL) years;                   // zip_rel (wie vergebe_namen), vor dem Filtern
+ (NSArray*) filter:(NSArray*) studies from:(NSDate*) from to:(NSDate*) to uids:(NSSet*) uids;
+ (NSString*) clean:(NSString*) text max:(NSUInteger) maxlen;                      // bereinigen()
+ (NSString*) zipStem:(NSDictionary*) study;                                       // zip_stamm()
+ (NSArray*) seriesFolderNames:(NSArray*) series;                                   // seriennamen()
+ (NSString*) dataFilePath:(NSString*) folder number:(id) pathNumber string:(id) pathString inDatabase:(id) inDB;   // datei_pfad()
+ (NSDictionary*) readProtocol:(NSString*) targetFolder;                            // study_uid -> zip_relpfad (ok / unvollstaendig)
+ (NSArray*) protocolRows:(NSString*) targetFolder;
+ (BOOL) verifyZip:(NSString*) zip entries:(NSUInteger) expected found:(NSUInteger*) found cancel:(BOOL*) cancel;   // zipinfo-Zahl + unzip -t (auch Paket FI)                                 // alle Zeilen als Dictionaries
/** Exportiert die Studien. options: compress (BOOL), verifyExisting (BOOL: bereits exportierte fuer das Loeschen nachpruefen).
    progress(Zeile, i, n) laeuft auf dem Arbeitsfaden. Liefert counts (ok, unvollstaendig, fehler, uebersprungen), deletable
    (Studien, deren ZIP vollstaendig und nachgelesen ist: uid, zip, files, bytes), stopped, message. */
+ (NSDictionary*) exportStudies:(NSArray*) studies to:(NSString*) targetFolder options:(NSDictionary*) options
                       progress:(void (^)( NSString *line, NSUInteger i, NSUInteger n)) progressBlock cancel:(BOOL*) cancelFlag;
/** Loescht die Studien (uid aus deletable) aus der offenen Datenbank ueber BrowserController delObjects:, wenn ihre Bildzahl noch
    der Zahl im ZIP entspricht. Liefert deleted, skipped (Liste mit Grund). Nur im Hauptfaden. */
+ (NSDictionary*) deleteExported:(NSArray*) deletable targetFolder:(NSString*) targetFolder;

#if SEKHVET_TESTHAKEN
+ (void) debugFromEnvironment;   // SEKHVET_ARCHIVE_TEST=<Pfad einer Testbeschreibung (plist)>
+ (void) debugZip64FromEnvironment;   // SEKHVET_ZIP64_TEST=<Ordner>
#endif
@end
