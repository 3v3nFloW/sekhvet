/*=========================================================================
 SekhVet Paket BC — Patient umbenennen (DICOM-Header und Datenbank).
 Teil des SekhVet-Forks von Horos, LGPL-3.0.

 Horos kennt "Unify patient identity" nur fuer ZWEI oder mehr markierte Studien
 und nimmt die Identitaet aus einer davon. Der Praxisfall ist aber die einzelne
 Roentgenstudie, die am Geraet als "Notfall" registriert wurde und ihren
 richtigen Namen bekommen soll, oder CT und MR desselben Tiers mit leicht
 abweichender Schreibweise. Dieses Fenster nimmt eine oder mehrere Studien,
 laesst Name, Patienten-ID, Geburtsdatum und Geschlecht frei eingeben oder von
 einem vorhandenen Patienten der Datenbank uebernehmen, und schreibt sie wie
 Horos' Unify in die DICOM-Dateien (gdcm ueber XMLController modifyDicom) und
 in die Datenbank. Die alten Werte wandern nach OtherPatientIDs (0010,1000)
 und OtherPatientNames (0010,1001), so wie Horos es tut. Die Datenbank wird
 je Studie erst geaendert, wenn deren Dateien geschrieben sind.

 SekhVet Paket CS: all-or-nothing per study. Before any file is touched the
 engine checks: studies still exist in the current local database, no linked
 files outside the database folder (refused), all files present and writable,
 new values encodable in every file's character set, enough free disk space.
 Each study is copied to <database folder>/SekhVet-Rename-Backup.noindex/<UUID>/
 first; if one file fails, all files of the study are restored and its database
 entry is left alone. The backup is removed once files and database are done.
 The log carries counts and StudyInstanceUIDs only.

 SekhVet Paket FG: Horos' "Unify patient identity" opens this window in unify
 mode instead of Horos' alert chain, which always took the identity of the
 last clicked study. The popup lists the identities of the selected studies
 first (the last clicked one preselected), then every patient of the
 database; the fields stay editable for an own entry. In unify mode the
 fields ARE the new identity: an empty birth date removes it, so that all
 studies end with the same patientUID (Horos builds it from name, ID and
 birth date) and show as one patient. Horos' "Database only" is gone
 (decision 17.11.2026). Both modes skip studies that already carry the
 identity in database and files: no rewrite, no self-entry in the history.
 ============================================================================*/

#import <Cocoa/Cocoa.h>
#include "SekhmetTesthaken.h"

@class DicomStudy;

@interface SekhmetRename : NSWindowController

+ (SekhmetRename*) shared;
+ (NSArray*) selectedStudies;                       // markierte Studien der Datenbank (Serien -> ihre Studie), ohne Doppelte
- (void) runForStudies:(NSArray*) studies;          // Fenster, vorbelegt mit der ersten Studie
// SekhVet Paket FG: unify = window "Unify Patient Identity"; preferred = study whose identity is preselected (nil = first)
- (void) runForStudies:(NSArray*) studies unify:(BOOL) unify preferred:(DicomStudy*) preferred;

// SekhVet Paket CS: raw DICOM PatientName of a study ("Owner^Animal"); DicomStudy -name returns the
// display form without '^'. Anything written into DICOM files must use this one.
+ (NSString*) rawNameOfStudy:(DicomStudy*) study;

// Motor ohne Dialog. dob/sex nil = unveraendert. Liefert NO, wenn eine Studie nicht geschrieben werden konnte
// (dann sind deren Dateien zurueckgestellt und error nennt Studie und Grund) oder die Vorpruefung ablehnt (nichts angefasst).
+ (BOOL) applyName:(NSString*) name patientID:(NSString*) pid birthDate:(NSDate*) dob sex:(NSString*) sex toStudies:(NSArray*) studies error:(NSString**) error;
// SekhVet Paket FG: unify = YES -> dob nil REMOVES the birth date (files and database), so every study gets the same patientUID
+ (BOOL) applyName:(NSString*) name patientID:(NSString*) pid birthDate:(NSDate*) dob sex:(NSString*) sex unify:(BOOL) unify toStudies:(NSArray*) studies error:(NSString**) error;
// SekhVet Paket FG: YES if the study already carries this identity in the database AND its first file (dob nil = any unless unify)
+ (BOOL) study:(DicomStudy*) study hasName:(NSString*) name patientID:(NSString*) pid birthDate:(NSDate*) dob sex:(NSString*) sex unify:(BOOL) unify;
// SekhVet Paket FG (19.11.2026): linked files (imported with "Copy links") of these studies -- count, and copy them into the
// database folder like "Copy Linked Files to Database Folder" (all or nothing, originals only read). The window offers this
// in its confirmation instead of the engine's refusal; the engine keeps refusing linked files as a safety net.
+ (NSUInteger) linkedFileCountOfStudies:(NSArray*) studies;
+ (BOOL) copyLinkedFilesOfStudies:(NSArray*) studies copied:(NSUInteger*) copiedCount error:(NSString**) error;

#if SEKHVET_TESTHAKEN
+ (void) debugRenameFromEnvironment;                // Testhaken SEKHVET_RENAME_TEST="<PatientID>|<Name>|<ID>[|<YYYYMMDD>]"
                                                    // SekhVet Paket FG: SEKHVET_RENAME_TEST="unify:<PatientID>,<PatientID>…|<Name>|<ID>[|<YYYYMMDD>]"
#endif // SEKHVET_TESTHAKEN

@end
