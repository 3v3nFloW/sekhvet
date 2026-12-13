/*=========================================================================
 SekhVet Paket FL — Teaching Cases part 3: the teaching case browser. Part of the SekhVet fork of Horos, LGPL-3.0.

 Premises (owner, 19.11.2026, grill-me Paket FI):
 - The browser reads the teaching case folder of BOTH people ("Teaching Cases/<Person A>", ".../<Person B>"): the root is the parent of this
   Mac's own folder (the one the export uses). Truth is the "<zip>.json" next to every ZIP; no shared index that two Macs write over SMB
   (it would race) -- the scan is quick enough (a few hundred small files).
 - Search over category, species, breed, keywords, comment, patient; filter by person and modality.
 - Double click: a case that is already in this database is selected there (the owner's own cases always are); else the ZIP is unpacked
   into a fresh temporary folder, only the DICOM files under it are imported, then the studies get the "TC:" mark (album "Teaching Cases")
   and the report PDF of the ZIP when they have no report. Removing an imported case is done by hand, like any study.
 ============================================================================*/

#import <Foundation/Foundation.h>
#import "SekhmetSchlagwortKatalog.h"

// ---- pure logic (Foundation only; SekhVet/test/lehrfall-browser-test.sh compiles this part with SEKHVET_LOGIC_TEST) ----
@interface SekhmetLehrfallBrowser : NSObject
// One row of the list from a parsed case.json (SekhmetTeachingCase caseFromJSON:) and its ZIP path under root:
// { person, group, region, category ("CT › Thorax"), species, breed, animal ("Dog, Labrador"), keywords (string), comment, patient,
//   date (first study date "yyyy-MM-dd"), exported, zip, uids (array), images (sum), report (YES when the ZIP has report/report.pdf),
//   search (lower case, without accents: everything searchable) }. nil when the case has no study UID.
+ (NSDictionary*) zeileAus:(NSDictionary*) fall zip:(NSString*) zip root:(NSString*) root;
// The person = the first folder under root (e.g. "<Person A>"); "" when the ZIP is not under root.
+ (NSString*) personVon:(NSString*) zip root:(NSString*) root;
// Rows that match: every word of suche (case and accents ignored) in the row's search text; person / group "" = all.
+ (NSArray*) zeilen:(NSArray*) alle suche:(NSString*) suche person:(NSString*) person gruppe:(NSString*) gruppe;
// Only paths that stay inside dir (no "..", no absolute, no symlink tricks after standardizing); the relative names under "DICOM/".
+ (BOOL) bleibtIn:(NSString*) dir pfad:(NSString*) pfad;
// A folder chosen as "own folder" that is really the root of all people (it has subfolders that contain modality folders)?
// kinder: { subfolder name: [its subfolder names] }.
+ (BOOL) istWurzelAllerPersonen:(NSDictionary*) kinder;

// ---- Paket FO: keyword catalogue + Bildpool (premises S1-S13, B1-B9 in SekhmetSchlagwortKatalog.h) ----
// A teaching case row with the catalogue's search keys (terms found in keywords/comment/category, species, modality).
+ (NSDictionary*) mitSuchfeldern:(NSDictionary*) zeile katalog:(SekhmetSchlagwortKatalog*) katalog;
// The rows of "bildpool-index.json": person "Bildpool", folder = poolRoot/<pfad> (cases whose path would leave poolRoot are dropped).
+ (NSArray*) zeilenAusBildpool:(NSDictionary*) index poolRoot:(NSString*) poolRoot katalog:(SekhmetSchlagwortKatalog*) katalog;
// Search with the catalogue (nil = the plain search above): rows that match, each with "stufe" (0 hit, 1 only in the report,
// 2 only negated) and "hint"; sorted by stufe (stable). erklaerung: "Trauma → trauma + fracture, luxation …".
+ (NSArray*) zeilen:(NSArray*) alle suche:(NSString*) suche person:(NSString*) person gruppe:(NSString*) gruppe
             katalog:(SekhmetSchlagwortKatalog*) katalog erklaerung:(NSString**) erklaerung;
// Species filter (request 23.11.2026: "Hund/Katze/Pferd/Exoten/…"): Dog, Cat, Horse, Farm animals (cattle, goat, sheep, pig, llama),
// Exotics (everything else), Unknown (no species).
+ (NSString*) tiergruppe:(NSString*) species;
+ (NSArray*) tiergruppenReihenfolge;
// Does the row pass the three filters? "" or nil = all. gruppe also matches any modality of a Bildpool row ("groups").
+ (BOOL) zeile:(NSDictionary*) z person:(NSString*) person gruppe:(NSString*) gruppe tiergruppe:(NSString*) tiergruppe;
// The modalities of a row (Bildpool rows can have several).
+ (NSArray*) gruppenVon:(NSDictionary*) z;
@end

#ifndef SEKHVET_LOGIC_TEST
#import <Cocoa/Cocoa.h>

@interface SekhmetLehrfallBrowser (App)
+ (void) zeige:(id) sender;                     // Vet Tools › Teaching Case Browser…, database context menu
+ (NSArray*) scanne:(NSString*) root;           // any thread: the rows of all cases under root (sorted newest first)
+ (void) debugTestFromEnvironment;              // SEKHVET_TC_BROWSER_TEST=<work folder>, only with test hooks
@end
#endif
