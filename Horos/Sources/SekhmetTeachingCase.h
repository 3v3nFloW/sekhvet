/*=========================================================================
 SekhVet Paket FI — Teaching Cases: toolbar button "Teaching Case" in the database window. The selected studies of ONE patient
 become one teaching case: a ZIP (DICOM + report + comments.txt + case.json) in the teaching case folder of this Mac
 (Synology share TeachingCases/<person>), sorted <Modality>/<Region>/. Part of the SekhVet fork of Horos, LGPL-3.0.

 Premises (owner, 19.11.2026, grill-me):
 - Cases stay ORIGINAL (no anonymisation); passing them on to courses is a later, separate step with the PS3.15 profile (Paket ES).
 - Categories (English, editable in the defaults): Radiography (Thorax, Abdomen, Musculoskeletal, Head, Other),
   CT (Neuro, Head, Thorax, Abdomen, Musculoskeletal, Other), MRI (Neuro, Spine, Musculoskeletal, Other),
   Ultrasound (Abdomen, Other).
 - The dialog shows modality, species, breed; modality group from DICOM, region proposed from the series (Paket FD), species
   and breed pre-filled and editable; keywords (searchable) and a short comment.
 - The study is marked in the database: comment3 = "TC: <group> <region> · <species>, <breed> · <keywords>" and the smart
   album "Teaching Cases" (comment3 BEGINSWITH "TC:"). comment3 and not comment: Horos writes "comment" into every DICOM
   file of the study (savedCommentsAndStatusInDICOMFiles, default on); comment4 holds the report-sent note (Paket EV).
 - ZIP lossless (deflate), next to it <name>.json (the same case.json) so the case browser (part 3) can search without
   opening ZIPs. Exporting the same study again asks "update the existing case".
 ============================================================================*/

#import <Foundation/Foundation.h>

// ---- pure logic (Foundation only; SekhVet/test/teaching-case-test.sh compiles this part with SEKHVET_LOGIC_TEST) ----
@interface SekhmetTeachingCase : NSObject

// [ { "group": "Radiography", "regions": [ "Thorax", … ] }, { "group": "CT", … }, { "group": "MRI", … }, { "group": "Ultrasound", … } ]
+ (NSArray*) defaultCategories;

// Categories from the defaults value: a valid array (each entry with a non-empty "group" string and a non-empty "regions"
// array of non-empty strings) is taken as it is, invalid entries are dropped; nil / nothing valid -> defaultCategories.
+ (NSArray*) categoriesFrom:(id) stored;

// DICOM modalities (one, or several joined with "\" or ",") -> group name: CT -> "CT"; MR -> "MRI"; US -> "Ultrasound";
// CR, DX, DR, RG, RF, MG, IO, PX -> "Radiography". Several: CT before MRI before Ultrasound before Radiography (a CT
// study with a DX scout is CT). Case-insensitive, spaces ignored. Nothing known -> "".
+ (NSString*) groupForModalities:(NSString*) modalities;

// Region as SekhmetBefundFelder +regionAusSerien: returns it (German: "Kopf", "Kopf und HWS", "BWS-LWS", "Kopf-Hals-Thorax",
// "Thorax", "Abdomen", "Becken", "Hals", "Ganzkörper", "Wirbelsäule", "Schultergelenke", "Ellbogengelenke", "Karpalgelenke",
// "Kniegelenke", "Tarsalgelenke", "Vorderextremitäten", "Hinterextremitäten") -> the region category of the group.
// The FIRST recognised part counts ("Kopf und HWS" -> Kopf). Only names that exist in regions are returned, else "".
// Mapping (German word -> wish per group, in this order of preference):
//   Kopf:            Radiography Head;   CT Head;   MRI Neuro;   Ultrasound Other
//   HWS/BWS/LWS/Wirbelsäule: Radiography Musculoskeletal; CT Neuro; MRI Spine; Ultrasound Other
//   Thorax:          Thorax (all groups that have it), else Other
//   Abdomen:         Abdomen, else Other
//   Becken, Schultergelenke, Ellbogengelenke, Karpalgelenke, Kniegelenke, Tarsalgelenke, Vorderextremitäten,
//   Hinterextremitäten: Musculoskeletal, else Other
//   Hals, Ganzkörper: Other
//   anything else / empty: ""
+ (NSString*) regionCategoryForRegion:(NSString*) region group:(NSString*) group regions:(NSArray*) regions;

// German or English species word -> English: Hund/dog/canine/cane -> "Dog", Katze/cat/feline/gatto -> "Cat",
// Pferd/horse/equine -> "Horse"; case-insensitive, trimmed; anything else returned trimmed as it is; nil -> "".
+ (NSString*) speciesEnglish:(NSString*) species;

// Keywords from typed text: split at "," ";" and new lines, trimmed, inner white space collapsed to one space, empty ones
// dropped, duplicates (case- and diacritic-insensitive) dropped keeping the first spelling; order kept.
+ (NSArray*) keywordsFromText:(NSString*) text;

// History for the keyword suggestions: the new keywords first (their order kept), then the old ones not among them
// (case-insensitive), at most max entries.
+ (NSArray*) keywordHistory:(NSArray*) old adding:(NSArray*) added max:(NSUInteger) max;

// "TC: CT Thorax · Dog, Labrador · lung metastases, osteosarcoma". Empty parts and their separators are left out:
// no breed -> "TC: CT Thorax · Dog · …"; no species and no breed -> "TC: CT Thorax · …"; no keywords -> no last part.
// group/region empty -> left out of the first part ("TC: CT" / "TC:" only when both are empty). " · " = space, U+00B7, space.
+ (NSString*) markerForGroup:(NSString*) group region:(NSString*) region species:(NSString*) species breed:(NSString*) breed keywords:(NSArray*) keywords;

// YES when the text (trimmed) starts with "TC:" (exactly these capitals).
+ (BOOL) isMarker:(NSString*) text;

// May the marker go into comment3? YES when comment3 is empty (after trimming) or already a marker; any other text is the
// user's own and is never overwritten.
+ (BOOL) mayWriteMarkerOver:(NSString*) old;

// "2026-11_CT-Thorax_Dog-Labrador_lung metastases.zip": study month (yyyy-MM, en_US_POSIX, current time zone),
// "<group>-<region>", "<species>-<breed>", the FIRST keyword cut to 40 characters (whole characters). Each part goes through
// SekhmetDICOMExport +cleanFileName:, empty parts (and a lone "-") are left out, parts joined with "_".
// Nothing at all -> "teaching-case.zip". date nil -> no month part.
+ (NSString*) zipNameForDate:(NSDate*) date group:(NSString*) group region:(NSString*) region species:(NSString*) species breed:(NSString*) breed keywords:(NSArray*) keywords;

// "CT/Thorax"; each part through +cleanFileName:; empty group -> "Other"; empty region -> "Other".
+ (NSString*) relativeFolderForGroup:(NSString*) group region:(NSString*) region;

// The content of comments.txt (UTF-8, lines end with "\n"):
//   Teaching case
//   Category: CT › Thorax                 (U+203A; empty region -> only the group)
//   Patient: <patient>                    (line left out when empty; same for all lines below)
//   Patient ID: <patientID>
//   Species: <species>
//   Breed: <breed>
//   Study date: <yyyy-MM-dd of each study date, joined with ", ">
//   Studies: <description of each study, joined with "; ">
//   Keywords: <keywords joined with ", ">
//   Attachments: <file names of the attachments (without "attachments/"), joined with ", ">   (Paket FM)
//   Exported: <yyyy-MM-dd HH:mm> by <exportedBy>     (" by …" left out when exportedBy is empty)
//   (empty line)
//   Comment:
//   <comment, as typed>                   (both lines left out when the comment is empty after trimming)
// info keys: group, region, patient, patientID, species, breed, studies (array of { date: NSDate, description, uid, modality,
// images: NSNumber }), keywords (array), comment, exported (NSDate), exportedBy, attachments (array of entry names, Paket FM).
+ (NSString*) commentsTextFor:(NSDictionary*) info;

// case.json: the info above as JSON-safe dictionary: dates as "yyyy-MM-dd" (study) / ISO 8601 "yyyy-MM-dd'T'HH:mm:ssZZZZZ"
// (exported), plus "format": "sekhvet-teaching-case", "version": 1, plus "zip" (file name) and "files" (NSNumber, entries)
// when info has them, plus "attachments" (always, the valid entry names of info, may be empty). Pretty printed, sorted keys, UTF-8, slashes not escaped.
+ (NSData*) caseJSONFor:(NSDictionary*) info;

// Back from case.json data: the dictionary, or nil when it is no JSON object with "format" == "sekhvet-teaching-case".
+ (NSDictionary*) caseFromJSON:(NSData*) data;

// The study UIDs of a parsed case (studies[].uid), empty array when none.
+ (NSArray*) studyUIDsOfCase:(NSDictionary*) c;

// ---- Attachments (Paket FM, owner 20.11.2026: "ein Feld, Drag and Drop, wo ich PDFs dazuhängen könnte — ein Paper, die
// Krankengeschichte als PDF"). Extra PDFs of the case go into the ZIP under "attachments/", case.json lists them under
// "attachments" (entry names), comments.txt in one line. On import (case browser) they stay files: "Open Attachments" shows them,
// they never become a series of the study (owner's choice a). ----

// The ZIP entry name for a dropped file: "attachments/<stem through +cleanFileName:>.pdf" (extension always lower-case "pdf");
// empty stem -> "attachment". A name already in taken (compared lower-case) gets " 2", " 3", … before the extension.
// The lower-case result is added to taken.
+ (NSString*) attachmentEntryNameFor:(NSString*) fileName taken:(NSMutableSet*) taken;

// YES when path is a regular file (not a folder, not a package) whose first bytes are "%PDF".
+ (BOOL) isPDFAtPath:(NSString*) path;

// The attachment entry names of a parsed case: the strings of "attachments" that start with "attachments/", have one more
// path part only, no "..", and end in ".pdf" (any case); empty array when none.
+ (NSArray*) attachmentsOfCase:(NSDictionary*) c;

@end

#ifndef SEKHVET_LOGIC_TEST
#import <Cocoa/Cocoa.h>

@interface SekhmetTeachingCase (App)
// studies: DicomStudy objects of the database selection. Opens the dialog as a sheet on parent.
+ (void) showForStudies:(NSArray*) studies window:(NSWindow*) parent;
+ (BOOL) isShowing;
+ (void) debugTestFromEnvironment;   // SEKHVET_TEACHING_CASE_TEST=<plist>, only in a build with test hooks
@end
#endif
