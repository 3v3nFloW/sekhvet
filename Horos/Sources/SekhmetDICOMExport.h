/*=========================================================================
 SekhVet Paket FF — DICOM Export: own toolbar button in the database window that exports the selected
 series as DICOM files into one folder, with a file name per series. Part of the SekhVet fork of Horos, LGPL-3.0.

 Premises (owner, 16.11.2026):
 - Separate button "DICOM Export"; the Horos "Export" button and right-click "Export to DICOM File(s)" stay as they
   are (folder tree Patient/Study/Series, DICOMDIR, encrypted zip).
 - The dialog lists the series of the selection (study, series or images in the thumbnail matrix) with a tick each,
   all ticked at the start.
 - One name field per series, filled in as patient_date_region (region as the report templates find it, Paket FD; left out
   when none is recognised; two series with the same default get _<series number>).
   A series with one image: the name IS the file name ("Muster Bello_2026-09-04_Thorax.dcm").
   A series with several images: name-0001.dcm, name-0002.dcm ... in instance number order.
 - Flat: all files directly into the chosen folder, no subfolders.
 - Never overwrite and never delete: an existing file (or a name used twice in one export) gets _2, _3 ...
 - Compression: as stored (byte copy) / uncompressed, last choice remembered. Uncompressed: JPEG, JPEG-LS and RLE through the
   Horos Decompress helper; JPEG 2000 in this process with the viewer's decoder (owner 16.11.2026), because the helper leaves
   JPEG 2000 unchanged (DCMTK has no JPEG 2000 codec, the DCM Framework path in Decompress.mm is commented out - also why
   Horos "compress", default JPEG 2000, does nothing). No "compress" choice. Whatever still is compressed is named at the end.
 ============================================================================*/

#import <Foundation/Foundation.h>

// ---- pure logic (Foundation only; SekhVet/test/dicom-export-test.sh compiles this part with SEKHVET_LOGIC_TEST) ----
@interface SekhmetDICOMExport : NSObject

// File-name safe on macOS and Windows: / \ : * ? " < > | and control characters become "-", the DICOM name
// separator ^ becomes a space, runs of white space become one space, leading dots and spaces/dashes at both ends go,
// at most 200 bytes UTF-8 (cut on a character boundary). nil -> @"".
+ (NSString*) cleanFileName:(NSString*) name;

// Name as typed, cleaned, a typed ".dcm" removed (it is added again); empty -> @"export".
+ (NSString*) baseName:(NSString*) typed;

// "<patient>_<yyyy-MM-dd>_<region>", empty parts left out, cleaned (owner 16.11.2026: name, date and the region when known).
+ (NSString*) defaultNameForPatient:(NSString*) patient date:(NSDate*) date region:(NSString*) region;

// count 1 -> "<base>.<ext>"; count n -> "<base>-0001.<ext>" ... (at least 4 digits). ext nil/empty -> "dcm".
+ (NSArray*) fileNamesForName:(NSString*) typed count:(NSUInteger) count extension:(NSString*) ext;

// What the dialog shows in the column "Becomes": "Name.dcm" or "Name-0001.dcm … Name-0245.dcm".
+ (NSString*) previewForName:(NSString*) typed count:(NSUInteger) count;

// path itself when no file is there and it is not in taken (compared case-insensitively, like APFS);
// otherwise "<stem>_2.<ext>", "_3" ... The result is added to taken.
+ (NSString*) uniquePath:(NSString*) path taken:(NSMutableSet*) taken;

// Series Horos keeps for itself (ROI/report/annotation/window-state SR): not offered for export.
+ (BOOL) isInternalSeriesName:(NSString*) name number:(NSInteger) number;

@end

#ifndef SEKHVET_LOGIC_TEST
#import <Cocoa/Cocoa.h>

@interface SekhmetDICOMExport (App)
// images: DicomImage objects of the database selection (outline or thumbnail matrix). Opens the dialog as a sheet.
+ (void) showForImages:(NSArray*) images window:(NSWindow*) parent;
+ (BOOL) isShowing;
+ (void) debugTestFromEnvironment;   // SEKHVET_DICOM_EXPORT_TEST=<work folder>, only in a build with test hooks
@end
#endif
