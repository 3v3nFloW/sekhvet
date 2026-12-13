/*=========================================================================
 SekhVet Paket EW — fields for report templates of today's Pages (and the mail texts of Paket EV).
 Part of the SekhVet fork of Horos, LGPL-3.0.

 Premises (owner, 12.11.2026):
 - Horos fills only Pages '09 templates (index.xml), which today's Pages can no longer write, and replaced a modern
   template with its own "Horos Basic Report" on first use. SekhVet fills a copy of the template in Pages itself
   (AppleScript: placeholder characters deleted, first character set to the value, so the placeholder's formatting stays)
   and never touches the template.
 - Patient line in the usual form: "Owner «Animal», Breed, Sex, Age, Weight" — e.g. Huber «Minka», BKH, mk., 6M — what is
   missing drops out with its comma; whatever cannot be found is typed by hand. Owner and animal from the DICOM patient
   name (mostly Owner^Animal), owner also from Responsible Person (0010,2297).
 - Placeholders in German and English («Patient» = «PatientLine», «Besitzer» = «Owner» …); the Horos ones («name»,
   «DICOM_FIELD:0010,2297» …) keep working. An empty value removes the placeholder, an unknown one stays visible.
 ============================================================================*/

#import <Foundation/Foundation.h>

@interface SekhmetBefundFelder : NSObject

// ---- pure logic (Foundation only; SekhVet/test/befund-felder-test.sh compiles this part with SEKHVET_LOGIC_TEST) ----

/** { besitzer, tier, rasse, art } from a DICOM patient name: Owner^Animal[^Breed|Species],
    owner "Last,First" / "Last First"; "Owner, c Animal" (c = dog, g = cat) without ^; a name in quotes is the call name;
    without ^ everything is the owner. Empty strings for what is missing. */
+ (NSDictionary*) besitzerUndTierAus:(NSString*) patientName;

/** Age on the study day like in the reports: under 2 years in months ("18M"), else whole years ("9J"); from the birth date
    (YYYYMMDD) and the study date, else from Patient's Age (0010,1010: "006M", "009Y", "003W", "010D"). "" if unknown. */
+ (NSString*) alterAusGeburt:(NSString*) geburt stichtag:(NSString*) stichtag dicomAlter:(NSString*) dicomAlter;

/** m. / mk. / w. / wk. from Patient's Sex (M/F) and Patient's Sex Neutered (0010,2203: ALTERED / UNALTERED). */
+ (NSString*) geschlechtKurz:(NSString*) geschlecht kastriert:(NSString*) neutered;

/** "4,2 kg" from Patient's Weight (0010,1030, kg, decimal point); 0 or empty -> "". */
+ (NSString*) gewichtText:(NSString*) gewicht;

/** "Huber «Minka», BKH, mk., 6M, 4,2 kg" — empty parts drop out with their comma. */
+ (NSString*) patientZeile:(NSDictionary*) teile;   // keys besitzer, tier, rasse, geschlecht, alter, gewicht

/** "Dr. Anna Muster" from a DICOM person name "Muster^Anna^^Dr." (family^given^middle^prefix^suffix); no ^ -> as it is. */
+ (NSString*) personName:(NSString*) pn;

/** "CT", "MRT", "Röntgen", "Ultraschall" … from modality codes separated by \ or space; SR/PR/KO/OT/SEG/REG left out. */
+ (NSString*) modalitaetText:(NSString*) modalitaeten;

/** "20261112" -> "12.11.2026"; otherwise "". */
+ (NSString*) datumDeutsch:(NSString*) dicomDatum;

/** All placeholders, German and English names, from raw DICOM values keyed "gggg,eeee" (upper case hex) plus "today"
    (YYYYMMDD) and, optionally, "serien" (NSArray, see +sequenzTextAusSerien:englisch:). Keys of the result are the placeholder
    names without « ». */
+ (NSDictionary*) platzhalterAusDicom:(NSDictionary*) tags;

/** SekhVet Paket FC (owner, 13.11.2026): the MRI sequence list for «Sequenzen» / «Sequences», in this form:
    "Nativ- und Kontrastsequenzen: T2W sagittal und transversal, FLAIR dorsal, T1W transversal;
    Kontrastsequenzen: T1W transversal, 3D SST1 dorsal". One dictionary per series with short keys
    (m modality, b SeriesDescription, p ProtocolName, t BodyPartExamined, k ConvolutionKernel, c contrast agent/route, i ImageType,
    h manufacturer, g model, n images); only MR series count, localizers/subtractions/SR do not. "" when nothing is recognisable.
    englisch: "Native and contrast-enhanced sequences: T2W sagittal and transverse, …; contrast-enhanced sequences: …". */
+ (NSString*) sequenzTextAusSerien:(NSArray*) serien englisch:(BOOL) englisch;

/** SekhVet Paket FD (owner, 13.11.2026): the region of a study from its series names, protocols and body parts, exactly as
    proposed from the series: "Kopf", "Kopf und HWS", "BWS-LWS", "Kopf-Hals-Thorax"; "" when none is
    recognisable. Used for «Region» / «Untersuchung» when the study has no description (Horos then shows "Unnamed"). */
+ (NSString*) regionAusSerien:(NSArray*) serien;

/** The tags +platzhalterAusDicom: reads. */
+ (NSArray*) benoetigteTags;

/** Placeholder names in a text, in order, without duplicates («…», no « inside, at most 80 characters). */
+ (NSArray*) platzhalterIn:(NSString*) text;

/** Value for one placeholder name: exact key, then case-insensitive; nil = unknown (stays in the document). */
+ (NSString*) wertFuer:(NSString*) name in:(NSDictionary*) werte;

@end

#ifndef SEKHVET_LOGIC_TEST
@class DicomStudy;
@interface SekhmetBefundFelder (App)
/** Placeholder values for a study: the DICOM fields above from its first image, the study attributes of the Horos
    templates («name», «patientID», «date» …) and «DICOM_FIELD:…» for the names in `gesucht`. */
+ (NSDictionary*) werteFuerStudie:(DicomStudy*) study gesucht:(NSArray*) gesucht;
/** YES for a .pages file of today's Pages (Index/Document.iwa), NO for a Pages '09 file (index.xml). */
+ (BOOL) istModernePagesDatei:(NSString*) pfad;
/** Opens the copy at pfad in Pages, fills its placeholders for the study, saves it and leaves it open in front.
    Returns NO (with a log line) when Pages cannot be controlled. */
+ (BOOL) fuellePagesBericht:(NSString*) pfad studie:(DicomStudy*) study;
/** SekhVet Paket FH: after +fuellePagesBericht: failed — tells the user WHY (SekhVet may not control Pages: with the way to
    the setting; else Pages did not report the document) and brings the report to the front in Pages, so it never stays
    hidden. */
+ (void) meldeFuellFehler:(NSString*) pfad;
/** SekhVet Paket FH: automation permission of SekhVet for the Pages that opens reports, asked without a prompt (noErr = allowed,
    errAEEventNotPermitted = denied, errAEEventWouldRequireUserConsent = not asked yet, procNotFound = not running). */
+ (OSStatus) pagesErlaubnis;
@end
#endif
