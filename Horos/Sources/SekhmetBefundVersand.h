/*=========================================================================
 SekhVet Paket EV — Send Report: the report of the selected study goes as PDF to the referring practice by mail and/or
 is filed in the practice's folder. Part of the SekhVet fork of Horos, LGPL-3.0.

 Premises (owner, 12.11.2026):
 - Meant for SekhVet users who write their reports with the Pages/Word templates.
 - Button "Send Report" in the database toolbar and context menu, active when the selected study has a report.
 - Every step can be switched off: create PDF, file PDF, file a COPY of the report document (never move it: the study
   keeps its report), add the PDF to the study as a DICOM series, open a mail.
 - Practice list: name, match words, addresses (To/CC), own folder, several named texts with one default.
 - The practice is pre-selected only on a learned assignment or when exactly one practice matches; otherwise the user
   chooses (a report to the wrong practice is the real harm).
 - Existing file: numbered (_2, _3 ...), never overwritten.
 - Mail: Apple Mail and Microsoft Outlook get recipients, subject, text and the PDF attached; every other mail program
   gets a mailto: link (no attachment possible) and the PDF is shown in the Finder and put on the clipboard.
 - Nothing is ever sent automatically. Sending is noted per study (log file, optionally a study comment field).
 - Practice list, learned assignments and folders are machine settings: never in the settings export / practice folder.
 ============================================================================*/

#import <Foundation/Foundation.h>

extern NSString* const SekhmetReportSendPracticesKey;   // NSArray of practice dictionaries (see below)
extern NSString* const SekhmetReportSendSettingsKey;    // NSDictionary of general settings (see below)
extern NSString* const SekhmetReportSendLearnedKey;     // NSDictionary: learn key -> practice "id"
extern NSString* const SekhmetReportSendLastCodesKey;   // SekhVet Paket EY: NSDictionary "practice id|modality" -> codes last used
extern NSString* const SekhmetReportSendAddressChoiceKey; // SekhVet Paket GJ: NSDictionary "practice id|institution" -> addresses ticked last

/* Practice dictionary:
     id           NSString (UUID)           name      NSString
     match        NSString  match words, separated by ; , or new lines (compared with referring physician and institution)
     to, cc       NSString  addresses, separated by , ; space or new lines
     folder       NSString  own folder (empty = general folder + "/" + practice name)
     texts        NSArray of { title, subject, body } (empty = the general texts)
     defaultText  NSNumber  index into texts
     template     NSString  SekhVet Paket FA: report template file name for the toolbar button "Report" (e.g.
                            "Practice Report.pages"); empty or missing = the default template, as before

   General settings dictionary (missing keys = defaults from +vorgabeEinstellungen):
     baseFolder        NSString  ""                       folder that holds one folder per practice
     subfolderPattern  NSString  "«year»"                 below the practice folder, may contain "/"
     filePattern       NSString  "«name» «studyDate» Report"
     createPDF, filePDF, filePages, dicomPDF, openMail     NSNumber BOOL   YES, YES, NO, NO, YES
     commentField      NSNumber  0 = off, 1..4 = Comment, Comment 2, 3, 4    default 4
     templateByPractice NSNumber BOOL  YES   SekhVet Paket FA: a new report uses the template of the study's practice
     texts, defaultText                                    as in a practice

   Placeholders in folder and file patterns: «name» «patientID» «studyDate» (yyyy-MM-dd) «year» «month» «practice»
   «today» (yyyy-MM-dd) «modality» «accession». Mail texts use the report template placeholders of Horos plus «practice».
*/

@interface SekhmetBefundVersand : NSObject

// ---- pure logic (Foundation only; SekhVet/test/befund-versand-test.sh compiles this part with SEKHVET_LOGIC_TEST) ----

/** Lower case, diacritics removed (ä -> a, é -> e), every run of characters that are not letters or digits becomes one
    space, trimmed. nil -> "". */
+ (NSString*) normalisiert:(NSString*) s;

/** Key under which a manual practice choice is remembered: normalised referring physician + "|" + normalised
    institution. nil when both are empty after normalising. */
+ (NSString*) lernSchluesselFuerZuweiser:(NSString*) zuweiser institution:(NSString*) institution;

/** Match words of a practice: split at ; , and new lines, normalised, without empty ones and without ones shorter than 3
    characters. */
+ (NSArray*) stichworteAus:(NSString*) match;

/** The practice for a study, or nil. Order: (1) learned key -> practice with that id ("learned"); (2) practices with at
    least one match word that occurs as whole words in the normalised referring physician or institution: exactly one ->
    that one ("match"), more than one -> nil ("ambiguous"); (3) nil ("none"). grund may be NULL. */
+ (NSDictionary*) praxisFuerZuweiser:(NSString*) zuweiser institution:(NSString*) institution praxen:(NSArray*) praxen
                             gelernt:(NSDictionary*) gelernt grund:(NSString**) grund;

/** One file or folder name from free text: "^" becomes a space, / : \ and control characters are removed, leading dots
    removed, runs of spaces become one, trimmed, at most 100 characters. Empty result -> "Report". */
+ (NSString*) dateinameTeil:(NSString*) s;

/** Pattern with «key» placeholders filled from werte (NSString values; each value through +dateinameTeil: without the
    "Report" fallback, i.e. an empty value stays empty); unknown placeholders vanish. "/" in the pattern separates
    folders: every part is cleaned with +dateinameTeil:, empty parts and "." / ".." are dropped. Result has no leading or
    trailing "/". */
+ (NSString*) fuelle:(NSString*) muster werte:(NSDictionary*) werte;

/** Target folder: practice "folder" if not empty, else general "baseFolder" + "/" + cleaned practice name; then
    + "/" + filled subfolderPattern (if not empty). nil when neither folder nor baseFolder is set. Paths starting with
    "~" are expanded. */
+ (NSString*) ordnerFuerPraxis:(NSDictionary*) praxis einstellungen:(NSDictionary*) einstellungen werte:(NSDictionary*) werte;

/** pfad itself if existiert(pfad) is NO, else "<name>_2.<ext>", "_3" ... (first free one). */
+ (NSString*) freierPfad:(NSString*) pfad existiert:(BOOL (^)(NSString *p)) existiert;

/** Addresses from free text: split at , ; spaces, tabs and new lines; "Name <a@b.c>" -> "a@b.c"; keeps only entries with
    exactly one "@" and a "." after it; duplicates (case-insensitive) removed, order kept. */
+ (NSArray*) adressenAus:(NSString*) s;

/** SekhVet Paket GJ: a practice with several addresses (one practice for two sites, say). Which of them Send Report ticks:
    1 "learned": the addresses ticked last time for this practice and institution (gemerkt), as far as the practice still
      has them;
    2 "guess": else the one address that shares the most words with institution + referrer. Only words of at least four
      letters or digits that appear in exactly one of the practice's addresses count ("info", the country domain and a
      shared group domain never decide); a tie is no guess;
    3 "all": else all addresses (as before GJ).
    Order of the result = order of adressen. grund may be NULL. */
+ (NSArray*) adressVorwahl:(NSArray*) adressen institution:(NSString*) institution zuweiser:(NSString*) zuweiser
                   gemerkt:(NSArray*) gemerkt grund:(NSString**) grund;

/** Key for the addresses remembered per practice: "practice id|normalised institution", without an institution
    "practice id||normalised referrer"; nil without a practice id or with neither. */
+ (NSString*) adressSchluesselFuerPraxis:(NSString*) praxisID institution:(NSString*) institution zuweiser:(NSString*) zuweiser;

/** mailto: URL after RFC 6068: recipients comma-separated, cc=, subject=, body= percent-encoded as UTF-8 (only
    unreserved characters stay; new lines become %0D%0A). Empty parts are left out. */
+ (NSURL*) mailtoAn:(NSArray*) an cc:(NSArray*) cc betreff:(NSString*) betreff text:(NSString*) text;

/** Built-in general settings (see above), with two English texts "Report" and "Addendum". */
+ (NSDictionary*) vorgabeEinstellungen;

/** gespeichert over vorgabeEinstellungen (keys of gespeichert win; wrong types are ignored). */
+ (NSDictionary*) einstellungenMitVorgaben:(NSDictionary*) gespeichert;

/** Texts of the practice if it has any, else the general ones; never empty (falls back to the built-in ones). */
+ (NSArray*) texteFuerPraxis:(NSDictionary*) praxis einstellungen:(NSDictionary*) einstellungen;

/** Index of the default text for the practice (its defaultText if it has own texts, else the general one), clamped to
    the texts of +texteFuerPraxis:einstellungen:. */
+ (NSUInteger) vorgabeTextFuerPraxis:(NSDictionary*) praxis einstellungen:(NSDictionary*) einstellungen;

/** "Report sent 2026-11-12 Practice Name" (date as yyyy-MM-dd, local time zone); "Report filed …" when gesendet is NO. */
+ (NSString*) vermerkAm:(NSDate*) datum praxis:(NSString*) praxis gesendet:(BOOL) gesendet;

/** YES when a study comment may be replaced by the note: empty/nil or it starts with "Report sent " or "Report filed ". */
+ (BOOL) darfKommentarErsetzen:(NSString*) alt;

// ---- SekhVet Paket FA: report template per practice (owner, 12.11.2026: optional — without a template in a practice
//      nothing changes). A template chosen by hand in the menu of the "Report" button always wins (decided by the
//      caller); the practice is found exactly as in Send Report (learned assignment or exactly one match). ----

/** The entry of vorlagen (file names as listed by Reports, e.g. "Kappa1 Report.pages") meant by name: the same file
    name, else the same name without ".pages" / ".docx" / ".doc" (case-insensitive). nil when name is empty or no entry
    fits. Names may contain dots ("Dr. Muster Report.pages"). */
+ (NSString*) vorlage:(NSString*) name aus:(NSArray*) vorlagen;

/** Template for a NEW report of a study whose practice is praxis (nil = no practice found or ambiguous): the file name
    from vorlagen, or nil = the default template. grund (may be NULL): "off" (einstellungen templateByPractice NO),
    "no practice", "none" (the practice has no template), "not found" (its template is no longer in vorlagen),
    "practice". */
+ (NSString*) berichtsVorlageFuerPraxis:(NSDictionary*) praxis einstellungen:(NSDictionary*) einstellungen
                               vorlagen:(NSArray*) vorlagen grund:(NSString**) grund;

// ---- SekhVet Paket FH: setting up a practice from a study (owner, 18.11.2026: the set-up of the practices has to be
//      intuitive — start from the study, propose the match word, preview what it matches, check the template) ----

/** Match word proposed for an institution: its most distinctive word — the longest word (≥ 3 characters, digits-only
    words left out) after removing general words (clinic, practice, centre, veterinary, legal forms, articles, in German,
    English, Italian and French). Original spelling of the word as it appears in institution. Empty institution -> "";
    nothing left -> the institution trimmed. */
+ (NSString*) stichwortVorschlagFuerInstitution:(NSString*) institution;

/** What the match words of one practice would find. paare: [{ institution, referrer, count NSNumber }] (studies of the
    database grouped by institution and referring physician). praxis: the practice being edited, with its edited "match";
    praxen: all practices (the edited one is replaced by praxis via "id"). Uses +praxisFuerZuweiser: exactly like Send
    Report and the Report button (without learned assignments). Result: { studies NSNumber (studies that go to praxis),
    shared NSNumber (studies where its words match but another practice matches too: nobody gets them),
    institutions NSArray of { name, count } (institutions of the studies that go to praxis, most studies first) }. */
+ (NSDictionary*) vorschauFuerPraxis:(NSDictionary*) praxis praxen:(NSArray*) praxen paare:(NSArray*) paare;

/** A practice that probably is the same clinic as institution although none of its match words fits: a word of the
    institution (general words removed, ≥ 3 characters) equals a word of the practice's name or match words. nil when
    there is none or more than one. */
+ (NSDictionary*) aehnlichePraxisFuerInstitution:(NSString*) institution praxen:(NSArray*) praxen;

/** Key under which "do not ask again" is kept for a study: the normalised institution, else "|" + the normalised
    referring physician; nil when both are empty. */
+ (NSString*) nachfrageSchluesselFuerInstitution:(NSString*) institution zuweiser:(NSString*) zuweiser;

/** YES when a new report / Send Report should ask "No practice recognised — set one up?": there is at least one
    practice, the practice search gave "none" (not "ambiguous", not a match), the study has an institution or a referrer
    and its key is not in nichtFragen. */
+ (BOOL) sollPraxisNachfragen:(NSUInteger) anzahlPraxen grund:(NSString*) grund institution:(NSString*) institution
                     zuweiser:(NSString*) zuweiser nichtFragen:(NSArray*) nichtFragen;

/** YES when clicking "Report" on a study whose report exists should ask "open it or make a new one from the practice
    template": herkunft = the stored origin of the report { template NSString ("" = default template), keepOpen BOOL }
    (nil for reports made before Paket FH -> never asks); praxisVorlage = the template the practice would give now (nil ->
    never asks). Asks only when the two differ (compared without .pages/.docx/.doc, case-insensitive) and the user did not
    choose "Open" for this report before. */
+ (BOOL) sollNachVorlageFragen:(NSDictionary*) herkunft praxisVorlage:(NSString*) praxisVorlage;

/** Placeholders «…» in the decompressed text of a template: sorted, without duplicates. */
+ (NSArray*) platzhalterImText:(NSString*) text;

/** Placeholders «…» in binary data that hold UTF-8 text (decompressed Pages): each «…» run of at most 180 bytes without
    control characters that decodes as UTF-8; sorted, without duplicates. */
+ (NSArray*) platzhalterInDaten:(NSData*) d;

/** The data of the .iwa parts (folder Index) of a Pages file (one or several IWA chunk streams one after another) decompressed
    (snappy), or nil when it is no valid stream. */
+ (NSData*) iwaEntpackt:(NSData*) iwa;

// ---- SekhVet Paket EY: billing codes and the monthly list (owner, 12.11.2026: report date decides the month, only
//      quantities, no prices) ----
//
// Billing record, one per study (file billing.plist next to log.plist, StudyInstanceUID -> record), never in the Horos
// database and never in the settings export:
//   date        NSDate    report date = the first time the study was filed or sent WITH a billing choice; never moves
//   changed     NSDate    last time the codes were changed afterwards (missing = never)
//   codes       NSArray of { code NSString, qty NSNumber }        notBilled  NSNumber BOOL
//   practice, practiceID, patient, patientID, studyDate (yyyy-MM-dd), modality, study      snapshot (NSString)
// General settings gain: billing (BOOL, YES), billingRequired (BOOL, NO), billingCodes (NSString, one code per line).

/** Codes of the settings text: one per line, trimmed, empty lines and duplicates (case-insensitive) dropped. */
+ (NSArray*) leistungsCodesAus:(NSString*) s;

/** Billing choice cleaned: entries { code, qty } with a non-empty trimmed code; qty whole number 1…999 (missing or < 1
    -> 1); the same code (case-insensitive) twice -> one entry, quantities added; order kept. */
+ (NSArray*) bereinigteLeistungen:(NSArray*) l;

/** "MRI 1, CT ×2" (qty 1 without ×); "not billed" when notBilled; "" when nothing. */
+ (NSString*) leistungsText:(NSArray*) codes nichtVerrechnet:(BOOL) notBilled;

/** The record to store. neu = { codes, notBilled, practice, practiceID, patient, … } from the dialog; alt = the stored one
    or nil. alt nil: nil when neu has no code and is not "not billed" (nothing to store), else neu + date = jetzt.
    alt set: date of alt KEPT (a study is billed once, in its month); codes, notBilled and snapshot from neu (a missing
    snapshot value keeps the old one); changed = jetzt only when codes or notBilled really differ, else alt's changed. */
+ (NSDictionary*) leistungsSatzNeu:(NSDictionary*) neu alt:(NSDictionary*) alt jetzt:(NSDate*) jetzt;

/** "yyyy-MM" of a date in the time zone (nil = local). */
+ (NSString*) monatVon:(NSDate*) d zeitzone:(NSTimeZone*) tz;

/** Rows of one month. saetze: uid -> billing record; protokoll: uid -> array of log entries (date, practice, practiceID,
    patient, … as written since Paket EY). A study with a record counts in the month of its record date: one row per
    code (status "billed"), or one row "not billed", or one row "no code" (record whose codes were all removed). A study
    in the log without a record counts in the month of its FIRST log entry as "no code" (so nothing sent goes missing).
    Row: { date NSDate, practice, practiceID, patient, patientID, studyDate, modality, study, code, qty NSNumber, status,
    changed NSDate or missing, uid }. Sorted by practice, date, patient, code. */
+ (NSArray*) abrechnungsZeilenFuerMonat:(NSString*) monat saetze:(NSDictionary*) saetze protokoll:(NSDictionary*) protokoll zeitzone:(NSTimeZone*) tz;

/** Log entries written before Paket EY (Send Report test builds 213–219) carry only the practice NAME: this fills their
    practiceID from today's practices (name compared case-insensitively; a name used by two practices is left alone), so
    one practice is not listed twice. Returns a new log dictionary; entries with a practiceID stay as they are. */
+ (NSDictionary*) protokoll:(NSDictionary*) protokoll mitPraxisIDsAus:(NSArray*) praxen;

/** Months (yyyy-MM, newest first) in which +abrechnungsZeilenFuerMonat: would find something. */
+ (NSArray*) monateMitLeistungen:(NSDictionary*) saetze protokoll:(NSDictionary*) protokoll zeitzone:(NSTimeZone*) tz;

/** Summary of rows, per practice (in row order): one line per billed code (codes in natural order: "MRI 2" before
    "MRI 10") with the summed quantity and the patients "Huber «Minka» (2026-11-03); …", then "Not billed" and "No code
    recorded" (quantity = studies), then "Studies" (distinct studies). Line: { practice, code, qty, patients, kind }
    kind = "code" | "notBilled" | "noCode" | "studies". */
+ (NSArray*) zusammenfassung:(NSArray*) zeilen zeitzone:(NSTimeZone*) tz;

/** Text for an XML text node: & < > " escaped, characters XML 1.0 forbids (controls except tab, LF, CR; U+FFFE/FFFF;
    lone surrogates) removed. */
+ (NSString*) xmlText:(NSString*) s;

/** Excel serial day of a local calendar day (1900 date system: 2026-11-12 -> 46338). */
+ (long) excelTag:(NSDate*) d zeitzone:(NSTimeZone*) tz;

/** The parts of an .xlsx workbook (relative path -> NSData UTF-8 XML) with the sheets "Summary" and "Details" for the
    rows of one month; zip them (without a parent folder) to get the file. */
+ (NSDictionary*) xlsxTeileFuerMonat:(NSString*) monat zeilen:(NSArray*) zeilen zeitzone:(NSTimeZone*) tz;

@end

#ifndef SEKHVET_LOGIC_TEST
@class DicomStudy;
@interface SekhmetBefundVersand (App)
/** Action of the toolbar button / menu item: sends the report of the selected study (one study). */
+ (void) sendReportOfStudy:(DicomStudy*) study;
/** YES when the study has a report file. */
+ (BOOL) studyHasReport:(DicomStudy*) study;
/** Vet Tools > Report Sending Settings… */
+ (void) showSettings:(id) sender;
/** Vet Tools > Monthly Billing… (SekhVet Paket EY): choose a month, save the .xlsx, open it. */
+ (void) showBillingExport:(id) sender;
/** SekhVet Paket FA: template file name for a new report of the study with the "Report" button (reportsMode 2 =
    Pages, 0 = Word; other modes have no templates), or nil = the default template. Logs the reason, no patient data. */
+ (NSString*) reportTemplateForStudy:(DicomStudy*) study reportsMode:(int) reportsMode;

// SekhVet Paket FH
/** Context menu "Set Up Practice for This Study…": the set-up window for the study's institution / referrer. */
+ (void) setUpPracticeForStudy:(DicomStudy*) study;
/** Before a NEW report (no template chosen in the menu): when no practice is recognised for the study, there are
    practices, templates per practice are on and the institution is not on the "don't ask" list -> asks Set Up / Later /
    Don't Ask Again. Never asks in other report modes or without practices: then "Report" works as before. */
+ (void) practiceQuestionForNewReportOfStudy:(DicomStudy*) study reportsMode:(int) reportsMode;
/** After a new report was made: which template it came from (file name; empty = the default). */
+ (void) rememberTemplate:(NSString*) vorlage forReportOfStudy:(DicomStudy*) study reportsMode:(int) reportsMode;
/** "Report" on a study whose report exists: nil = open it as before; else the template for a new report (the user chose
    "New from Template"). Asks only for reports whose origin was remembered and whose practice now has another template. */
+ (NSString*) templateQuestionForExistingReportOfStudy:(DicomStudy*) study reportsMode:(int) reportsMode;
/** Copies the report file to "REPORTS REPLACED" next to REPORTS and checks the copy; YES = the caller may delete it. */
+ (BOOL) setAsideReportOfStudy:(DicomStudy*) study;
@end
#endif
