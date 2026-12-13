/*=========================================================================
 SekhVet Paket BC — Patient umbenennen. Siehe Header.
 ============================================================================*/

#import "SekhmetRename.h"
#import "SekhmetTesthaken.h"
#import "BrowserController.h"
#import "DicomDatabase.h"
#import "DicomStudy.h"
#import "DicomFile.h"
#import "DCM.h"
#import "XMLController.h"
#import "XMLControllerDCMTKCategory.h"
#import "MutableArrayCategory.h"
#import "WaitRendering.h"
#import "ViewerController.h"
#import "DicomImage.h"                 // SekhVet Paket CS: inDatabaseFolder (linked files)
#import "DicomFileDCMTKCategory.h"     // SekhVet Paket CS: character set of a file
#import "DICOMToNSString.h"            // SekhVet Paket CS: encodingForDICOMCharacterSet:
#include <stdio.h>
#include <unistd.h>
#include <limits.h>

static SekhmetRename *sekhmetRename = nil;
#if SEKHVET_TESTHAKEN
static BOOL sekhmetAutoConfirm = NO;   // SekhVet Paket FG (19.11.): window test "window:apply:" skips the modal confirmation
#endif

// DicomStudy -name ersetzt '^' durch ' ' (Anzeigeform). Was in DICOM geschrieben oder
// im Fenster vorbelegt wird, braucht den Rohwert mit Caret, sonst verliert die Datei
// die Trennung Besitzer^Tier und ein PACS sieht einen anderen Patienten.
static NSString* sekhmetRawName( DicomStudy *st)
{
    if( st == nil) return @"";
    [st willAccessValueForKey: @"name"];
    NSString *raw = [st primitiveValueForKey: @"name"];
    [st didAccessValueForKey: @"name"];
    return raw ? raw : @"";
}

@interface SekhmetRename ()
{
    NSArray *studies;                 // retained
    NSArray *patients;                // retained; Dictionaries name / patientID / dateOfBirth / patientSex
    NSTextField *infoLabel, *nameField, *idField, *dobField;
    NSPopUpButton *patientPopup, *sexPopup;
    NSTextField *footerLabel;         // SekhVet Paket FG
    NSButton *okButton;               // SekhVet Paket FG
    BOOL unifyMode;                   // SekhVet Paket FG
}
- (NSTextField*) label:(NSString*) text frame:(NSRect) r bold:(BOOL) bold small:(BOOL) small;
- (NSTextField*) field:(NSRect) r placeholder:(NSString*) ph;
- (NSMenuItem*) reloadPatientsPreferring:(DicomStudy*) preferred;                        // SekhVet Paket FG
- (void) forgetStudies;                                                                  // SekhVet Paket CS
+ (DicomDatabase*) databaseForStudies:(NSArray*) studies error:(NSString**) error;       // SekhVet Paket CS
+ (NSString*) characterSetOfFiles:(NSArray*) files notHolding:(NSArray*) values;         // SekhVet Paket CS
- (void) fillFromName:(NSString*) name patientID:(NSString*) pid dob:(NSDate*) dob sex:(NSString*) sex;
- (IBAction) patientChosen:(id) sender;
- (IBAction) rename:(id) sender;
- (IBAction) cancel:(id) sender;
@end

@implementation SekhmetRename

+ (NSDateFormatter*) dicomDateFormatter
{
    static NSDateFormatter *f = nil;
    if( f == nil)
    {
        f = [[NSDateFormatter alloc] init];
        [f setDateFormat: @"yyyyMMdd"];
        [f setLocale: [[[NSLocale alloc] initWithLocaleIdentifier: @"en_US_POSIX"] autorelease]];
        [f setTimeZone: [NSTimeZone localTimeZone]];   // wie Horos' DicomFile beim Import
    }
    return f;
}

+ (SekhmetRename*) shared
{
    if( sekhmetRename == nil) sekhmetRename = [[SekhmetRename alloc] init];
    return sekhmetRename;
}

+ (NSArray*) selectedStudies
{
    NSMutableArray *result = [NSMutableArray array];
    for( id item in [[BrowserController currentBrowser] databaseSelection])
    {
        id study = item;
        if( [[item valueForKey: @"type"] isEqualToString: @"Study"] == NO) study = [item valueForKey: @"study"];
        if( study && [study isKindOfClass: [DicomStudy class]] && [result containsObject: study] == NO) [result addObject: study];
    }
    return result;
}

#pragma mark - Motor

+ (NSString*) rawNameOfStudy:(DicomStudy*) study
{
    return sekhmetRawName( study);
}

// SekhVet Paket CS: the window is not modal, so the studies may have been deleted or the database
// switched while it was open. Returns the local database all studies belong to, or nil plus a message.
+ (DicomDatabase*) databaseForStudies:(NSArray*) studies error:(NSString**) error
{
    NSString *gone = NSLocalizedString( @"The selected studies are no longer available (deleted, or the database was switched). Select them again in the database window.", nil);
    DicomDatabase *db = [[BrowserController currentBrowser] database];
    if( db == nil || [db isLocal] == NO)
    {
        if( error) *error = NSLocalizedString( @"Rename Patient works only in a local database.", nil);
        return nil;
    }
    @try
    {
        for( DicomStudy *st in studies)
        {
            NSManagedObjectContext *c = [st isKindOfClass: [DicomStudy class]] ? [st managedObjectContext] : nil;
            if( c == nil || [st isDeleted] || [DicomDatabase databaseForContext: c] != db)
            {
                if( error) *error = gone;
                return nil;
            }
            [st willAccessValueForKey: nil];   // fires the fault; raises if the row is gone
        }
    }
    @catch (NSException *e)
    {
        if( error) *error = gone;
        return nil;
    }
    return db;
}

// SekhVet Paket CS: nil = every value can be written into every file; otherwise the DICOM character
// set that cannot hold them. Same choice of character set and same conversion as modifyDicom:dicomFiles:.
+ (NSString*) characterSetOfFiles:(NSArray*) files notHolding:(NSArray*) values
{
    NSMutableDictionary *known = [NSMutableDictionary dictionary];
    for( NSString *f in files)
    {
        NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
        NSString *cs = nil;
        @try { cs = [[DicomFile getEncodingArrayForFile: f] objectAtIndex: 0]; }
        @catch (NSException *e) { cs = nil; }
        if( cs == nil) cs = @"";
        NSNumber *fits = [known objectForKey: cs];
        if( fits == nil)
        {
            NSStringEncoding enc = [NSString encodingForDICOMCharacterSet: cs];
            BOOL all = YES;
            for( NSString *v in values)
                if( [v cStringUsingEncoding: enc] == NULL) { all = NO; break; }
            fits = [NSNumber numberWithBool: all];
            [known setObject: fits forKey: cs];
        }
        BOOL ok = [fits boolValue];
        [cs retain];
        [pool release];
        [cs autorelease];
        if( ok == NO) return cs.length ? cs : @"ISO_IR 100";
    }
    return nil;
}

static unsigned long long sekhmetFreeBytes( NSString *path)
{
    NSNumber *n = [[[NSFileManager defaultManager] attributesOfFileSystemForPath: path error: NULL] objectForKey: NSFileSystemFreeSize];
    return n ? [n unsignedLongLongValue] : ULLONG_MAX;   // unknown: do not block
}

// SekhVet Paket CS: put one backed-up file back in place of the original, atomically where possible.
static BOOL sekhmetRestoreFile( NSString *backup, NSString *original)
{
    NSFileManager *fm = [NSFileManager defaultManager];
    if( [fm fileExistsAtPath: backup] == NO) return NO;
    NSString *tmp = [original stringByAppendingString: @".sekhvet-restore"];
    [fm removeItemAtPath: tmp error: NULL];
    if( [fm copyItemAtPath: backup toPath: tmp error: NULL] && rename( [tmp fileSystemRepresentation], [original fileSystemRepresentation]) == 0) return YES;
    [fm removeItemAtPath: tmp error: NULL];
    return NO;
}

// SekhVet Paket CS: rewritten to be all-or-nothing per study.
//  1. Everything is validated BEFORE any file is touched: studies still exist, local database, no linked
//     files outside the database folder, all files present, new values encodable in every file's
//     character set, enough free disk space.
//  2. Per study every file is copied to <database folder>/SekhVet-Rename-Backup.noindex/<UUID>/ first
//     (not TEMP.noindex: that folder is emptied at every start). If a single file of the study fails,
//     ALL files of that study are restored and its database entry stays as it was.
//  3. The backup is deleted only after all files are written and the database is saved.
// The log carries counts and StudyInstanceUIDs only, never names or patient IDs.
+ (BOOL) applyName:(NSString*) name patientID:(NSString*) pid birthDate:(NSDate*) dob sex:(NSString*) sex toStudies:(NSArray*) studies error:(NSString**) error
{
    return [self applyName: name patientID: pid birthDate: dob sex: sex unify: NO toStudies: studies error: error];
}

// SekhVet Paket FG
static NSString* sekhmetDICOMDate( NSDate *d)
{
    return d ? [[SekhmetRename dicomDateFormatter] stringFromDate: d] : @"";
}

+ (BOOL) study:(DicomStudy*) study hasName:(NSString*) name patientID:(NSString*) pid birthDate:(NSDate*) dob sex:(NSString*) sex unify:(BOOL) unify
{
    if( [sekhmetRawName( study) isEqualToString: name] == NO) return NO;
    if( [(study.patientID ? study.patientID : @"") isEqualToString: pid] == NO) return NO;
    if( ( dob || unify) && [sekhmetDICOMDate( study.dateOfBirth) isEqualToString: sekhmetDICOMDate( dob)] == NO) return NO;
    if( sex.length && [sex isEqualToString: study.patientSex] == NO) return NO;
    // the files must say the same: a study whose database entry was changed alone (Horos' old "Database only")
    // is NOT "already this identity" and gets rewritten
    NSString *first = [[[study paths] allObjects] count] ? [[[study paths] allObjects] objectAtIndex: 0] : nil;
    DCMObject *fo = first ? [DCMObject objectWithContentsOfFile: first decodingPixelData: NO] : nil;
    id fName = [fo attributeValueWithName: @"PatientsName"], fID = [fo attributeValueWithName: @"PatientID"];
    return [fName isKindOfClass: [NSString class]] && [fName isEqualToString: name] && [fID isKindOfClass: [NSString class]] && [fID isEqualToString: pid];
}

+ (BOOL) applyName:(NSString*) name patientID:(NSString*) pid birthDate:(NSDate*) dob sex:(NSString*) sex unify:(BOOL) unify toStudies:(NSArray*) studies error:(NSString**) error
{
    NSCharacterSet *ws = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    name = [name stringByTrimmingCharactersInSet: ws];
    pid = [pid stringByTrimmingCharactersInSet: ws];
    if( name.length == 0 || pid.length == 0)
    {
        if( error) *error = NSLocalizedString( @"Patient name and patient ID must not be empty.", nil);
        return NO;
    }
    if( studies.count == 0)
    {
        if( error) *error = NSLocalizedString( @"No study selected.", nil);
        return NO;
    }

    NSString *problem = nil;
    DicomDatabase *db = [self databaseForStudies: studies error: &problem];
    if( db == nil)
    {
        if( error) *error = problem;
        return NO;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dobDICOM = dob ? [[self dicomDateFormatter] stringFromDate: dob] : nil;
    if( unify && dob == nil) dobDICOM = @"";   // SekhVet Paket FG: unify removes a birth date the identity does not have
    NSMutableArray *plans = [NSMutableArray array];
    NSMutableArray *unchanged = [NSMutableArray array];   // SekhVet Paket FG: already carry the identity, files not touched
    unsigned long long largestStudy = 0, largestFile = 0;

    // ---- 1. validate everything; nothing is modified in this block
    @try
    {
        for( DicomStudy *study in studies)
        {
            NSString *oldName = sekhmetRawName( study);
            NSString *oldID = study.patientID ? study.patientID : @"";
            NSString *label = [NSString stringWithFormat: @"%@ (%@)", oldName, oldID];   // for the dialog only, never logged

            // SekhVet Paket FG: a study that already carries the identity in the database AND in its first file
            // is left alone -- no rewrite, no own name in its history, no refusal because it is linked
            if( [self study: study hasName: name patientID: pid birthDate: dob sex: sex unify: unify])
            {
                [unchanged addObject: study];
                continue;
            }

            NSUInteger linked = 0;
            for( id im in [study images])
                if( [[im valueForKey: @"inDatabaseFolder"] boolValue] == NO) linked++;
            if( linked)
            {
                if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"%@: %lu image(s) of this study are only linked — their files live outside the SekhVet database folder (for example on a network drive, a CD copy or in another program's database). Rename Patient does not rewrite files it does not own. Copy the study into the database first (right-click it › “Copy Linked Files to Database Folder”), then rename. Nothing was changed.", nil), label, (unsigned long) linked];
                return NO;
            }

            NSMutableArray *files = [NSMutableArray arrayWithArray: [[study paths] allObjects]];
            [files removeDuplicatedStrings];

            unsigned long long bytes = 0;
            NSUInteger missing = 0;
            for( NSString *f in files)
            {
                NSDictionary *a = [fm attributesOfItemAtPath: f error: NULL];
                if( a == nil || [fm isWritableFileAtPath: f] == NO) { missing++; continue; }
                unsigned long long s = [a fileSize];
                bytes += s;
                if( s > largestFile) largestFile = s;
            }
            if( missing)
            {
                if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"%@: %lu of %lu file(s) of this study are missing or not writable. Nothing was changed.", nil), label, (unsigned long) missing, (unsigned long) files.count];
                return NO;
            }
            if( bytes > largestStudy) largestStudy = bytes;

            // Historie wie Horos' Unify: bisherige Werte an OtherPatientIDs / OtherPatientNames anhaengen.
            // (Horos liest die beiden Tags dort vertauscht; hier richtig herum.)
            NSString *otherIDs = @"", *otherNames = @"";
            if( files.count)
            {
                DCMObject *o = [DCMObject objectWithContentsOfFile: [files objectAtIndex: 0] decodingPixelData: NO];
                if( [[o attributeValueWithName: @"OtherPatientIDs"] isKindOfClass: [NSString class]]) otherIDs = [o attributeValueWithName: @"OtherPatientIDs"];
                if( [[o attributeValueWithName: @"OtherPatientNames"] isKindOfClass: [NSString class]]) otherNames = [o attributeValueWithName: @"OtherPatientNames"];
            }
            if( otherIDs.length) otherIDs = [otherIDs stringByAppendingString: @" - "];
            if( otherNames.length) otherNames = [otherNames stringByAppendingString: @" - "];
            otherIDs = [otherIDs stringByAppendingString: oldID];
            otherNames = [otherNames stringByAppendingString: oldName];

            NSMutableArray *tagAndValues = [NSMutableArray array];
            [tagAndValues addObject: [NSArray arrayWithObjects: [DCMAttributeTag tagWithTagString: @"(0010,0010)"], name, nil]];
            [tagAndValues addObject: [NSArray arrayWithObjects: [DCMAttributeTag tagWithTagString: @"(0010,0020)"], pid, nil]];
            if( dobDICOM) [tagAndValues addObject: [NSArray arrayWithObjects: [DCMAttributeTag tagWithTagString: @"(0010,0030)"], dobDICOM, nil]];
            if( sex.length) [tagAndValues addObject: [NSArray arrayWithObjects: [DCMAttributeTag tagWithTagString: @"(0010,0040)"], sex, nil]];
            [tagAndValues addObject: [NSArray arrayWithObjects: [DCMAttributeTag tagWithTagString: @"(0010,1000)"], otherIDs, nil]];
            [tagAndValues addObject: [NSArray arrayWithObjects: [DCMAttributeTag tagWithTagString: @"(0010,1001)"], otherNames, nil]];

            // One pass over the files for all values; the message then says whether the NEW values or the history do not fit
            NSMutableArray *allValues = [NSMutableArray array];
            for( NSArray *tv in tagAndValues) [allValues addObject: [tv lastObject]];
            NSString *cs = [self characterSetOfFiles: files notHolding: allValues];
            if( cs)
            {
                NSStringEncoding enc = [NSString encodingForDICOMCharacterSet: cs];
                if( [name cStringUsingEncoding: enc] == NULL || [pid cStringUsingEncoding: enc] == NULL)
                {
                    if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"%@: the new name or patient ID contains characters that cannot be stored in the character set of these DICOM files (%@). Use only characters of that character set — for ISO_IR 100 that is Western European (Latin-1), without letters such as ł, š, ő, without € and without typographic quotes or dashes. Nothing was changed.", nil), label, cs];
                }
                else if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"%@: the previous name or ID cannot be stored in the character set of all DICOM files of this study (%@), so the history in Other Patient Names / IDs cannot be written. Nothing was changed.", nil), label, cs];
                return NO;
            }

            [plans addObject: [NSDictionary dictionaryWithObjectsAndKeys: study, @"study", files, @"files", tagAndValues, @"values", label, @"label", nil]];
        }
    }
    @catch (NSException *e)
    {
        NSLog( @"SekhVet Rename: validation raised %@", e.name);
        if( error) *error = NSLocalizedString( @"The selected studies could not be read (deleted in the meantime?). Nothing was changed.", nil);
        return NO;
    }

    NSString *backupRoot = [[db dataBaseDirPath] stringByAppendingPathComponent: @"SekhVet-Rename-Backup.noindex"];
    const unsigned long long reserve = 64ULL * 1024 * 1024;
    unsigned long long need = largestStudy + largestFile + reserve;
    if( sekhmetFreeBytes( [db dataBaseDirPath]) < need || sekhmetFreeBytes( [db dataDirPath]) < largestFile + reserve)
    {
        if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"Not enough free disk space for the safety copy: %@ are needed on the volume of the database. Nothing was changed.", nil),
                             [NSByteCountFormatter stringFromByteCount: (long long) need countStyle: NSByteCountFormatterCountStyleFile]];
        return NO;
    }

    [ViewerController closeAllWindows];   // wie Horos' Unify: kein Viewer auf Dateien, die gleich umgeschrieben werden

    // ---- 2. per study: backup, rewrite, database, remove backup
    NSMutableArray *failed = [NSMutableArray array];

    for( NSDictionary *plan in plans)
    {
        NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
        DicomStudy *study = [plan objectForKey: @"study"];
        NSArray *files = [plan objectForKey: @"files"];
        NSString *label = [plan objectForKey: @"label"];
        NSString *reason = nil;
        NSString *backupDir = [backupRoot stringByAppendingPathComponent: [[NSUUID UUID] UUIDString]];
        NSMutableArray *backups = [NSMutableArray array];   // same order as files
        BOOL keepBackup = NO;

        @try
        {
            NSString *studyUID = [study valueForKey: @"studyInstanceUID"];

            // a) safety copy of every file
            BOOL copied = [fm createDirectoryAtPath: backupDir withIntermediateDirectories: YES attributes: nil error: NULL];
            for( NSUInteger i = 0; copied && i < files.count; i++)
            {
                NSString *b = [backupDir stringByAppendingPathComponent: [NSString stringWithFormat: @"%lu.dcm", (unsigned long) i]];
                copied = [fm copyItemAtPath: [files objectAtIndex: i] toPath: b error: NULL];
                if( copied) [backups addObject: b];
            }
            BOOL touched = copied;   // from here on the files of the study may have been rewritten
            if( copied == NO) reason = NSLocalizedString( @"the safety copy could not be created — nothing was changed", nil);

            // b) rewrite the files
            if( reason == nil)
            {
                BOOL ok = YES;
                @try { if( files.count) ok = [XMLController modifyDicom: [plan objectForKey: @"values"] dicomFiles: files]; }
                @catch (NSException *e) { NSLog( @"SekhVet Rename: modifyDicom raised %@", e.name); ok = NO; }
                if( ok == NO) reason = NSLocalizedString( @"at least one DICOM file could not be rewritten", nil);
            }

            // c) database, only after all files; patientUID wie beim Import, damit die Studien
            //    unter EINEM Patienten zusammenlaufen. Ohne neues Geburtsdatum zaehlt das alte.
            if( reason == nil)
            {
                NSString *oldRaw = [[sekhmetRawName( study) copy] autorelease], *oldPID = [[study.patientID copy] autorelease], *oldUID = [[study.patientUID copy] autorelease];
                NSDate *oldDOB = [[study.dateOfBirth retain] autorelease];
                NSString *oldSex = [[study.patientSex copy] autorelease];

                NSMutableDictionary *src = [NSMutableDictionary dictionary];
                [src setObject: name forKey: @"patientName"];
                [src setObject: pid forKey: @"patientID"];
                NSDate *uidDOB = ( dob || unify) ? dob : study.dateOfBirth;   // SekhVet Paket FG
                if( uidDOB) [src setObject: uidDOB forKey: @"patientBirthDate"];
                study.name = name;
                study.patientID = pid;
                study.patientUID = [DicomFile patientUID: src];
                if( dob || unify) study.dateOfBirth = dob;   // SekhVet Paket FG: unify without date clears it
                if( sex.length) study.patientSex = sex;

                if( [db save: NULL] == NO)
                {
                    study.name = oldRaw;
                    study.patientID = oldPID;
                    study.patientUID = oldUID;
                    if( dob || unify) study.dateOfBirth = oldDOB;
                    if( sex.length) study.patientSex = oldSex;
                    reason = NSLocalizedString( @"the database could not be saved", nil);
                }
            }

            // d) failure after the files were touched: put ALL files of this study back
            if( reason && touched)
            {
                NSUInteger notRestored = 0;
                for( NSUInteger i = 0; i < files.count; i++)
                    if( sekhmetRestoreFile( [backups objectAtIndex: i], [files objectAtIndex: i]) == NO) notRestored++;
                if( notRestored)
                {
                    keepBackup = YES;
                    reason = [reason stringByAppendingFormat: NSLocalizedString( @"; %lu file(s) could NOT be restored — the untouched originals are kept in %@ (files 0.dcm, 1.dcm, …)", nil), (unsigned long) notRestored, backupDir];
                }
                else reason = [reason stringByAppendingString: NSLocalizedString( @" — all files of the study were restored, database entry unchanged", nil)];
                NSLog( @"SekhVet Rename: study %@ NOT renamed, %lu files, %lu not restored", studyUID, (unsigned long) files.count, (unsigned long) notRestored);
            }
            else if( reason) NSLog( @"SekhVet Rename: study %@ NOT renamed, no file touched", studyUID);
            else NSLog( @"SekhVet Rename: study %@ renamed, %lu files", studyUID, (unsigned long) files.count);
        }
        @catch (NSException *e)
        {
            // Unexpected (e.g. the study vanished in between): keep the backup, it may be the only intact copy
            NSLog( @"SekhVet Rename: exception %@ while renaming a study", e.name);
            keepBackup = YES;
            reason = [NSString stringWithFormat: NSLocalizedString( @"unexpected error — the safety copy of the files is kept in %@", nil), backupDir];
        }

        if( keepBackup == NO) [fm removeItemAtPath: backupDir error: NULL];
        if( reason) [failed addObject: [NSString stringWithFormat: @"%@: %@", label, reason]];
        [pool release];
    }

    rmdir( [backupRoot fileSystemRepresentation]);   // only succeeds when empty, i.e. no backup was kept

    // SekhVet Paket FG: studies that kept their identity get the patientUID computed exactly like the rewritten
    // ones (same source values), so that all of them end up as ONE patient in the database list
    if( unify && unchanged.count)
    {
        @try
        {
            NSMutableDictionary *src = [NSMutableDictionary dictionary];
            [src setObject: name forKey: @"patientName"];
            [src setObject: pid forKey: @"patientID"];
            if( dob) [src setObject: dob forKey: @"patientBirthDate"];
            NSString *uid = [DicomFile patientUID: src];
            BOOL dirty = NO;
            for( DicomStudy *study in unchanged)
                if( [uid isEqualToString: study.patientUID] == NO) { study.patientUID = uid; dirty = YES; }
            if( dirty) [db save: NULL];
            NSLog( @"SekhVet Rename: %lu study(ies) already carried the identity, files not touched", (unsigned long) unchanged.count);
        }
        @catch (NSException *e) { NSLog( @"SekhVet Rename: patientUID of unchanged studies: %@", e.name); }
    }

    if( failed.count)
    {
        if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"These studies were NOT renamed:\n%@", nil), [failed componentsJoinedByString: @"\n"]];
        return NO;
    }
    return YES;
}

#pragma mark - Linked files (SekhVet Paket FG, 19.11.2026)

// Studies imported with "Copy links" (files left in e.g. ~/Downloads) cannot be rewritten: the engine above
// refuses them on purpose. The window offers to copy them into the database folder first, exactly like
// "Copy Linked Files to Database Folder" (BrowserController copyToDBFolder:). The originals are only read,
// never written. All or nothing: every source is checked first; if one copy or the database save fails,
// all copies are removed and the database entries keep pointing to the originals.

// number of linked FILES (a multi-frame file has several images) of these studies
+ (NSUInteger) linkedFileCountOfStudies:(NSArray*) studies
{
    NSMutableSet *set = [NSMutableSet set];
    @try
    {
        for( DicomStudy *st in studies)
            for( DicomImage *im in [st images])
                if( [[im valueForKey: @"inDatabaseFolder"] boolValue] == NO)
                {
                    NSString *p = [im valueForKey: @"completePath"];
                    if( p.length) [set addObject: p];
                }
    }
    @catch (NSException *e) { NSLog( @"SekhVet Rename: linked files: %@", e.name); }
    return set.count;
}

+ (BOOL) copyLinkedFilesOfStudies:(NSArray*) studies copied:(NSUInteger*) copiedCount error:(NSString**) error
{
    if( copiedCount) *copiedCount = 0;
    NSString *problem = nil;
    DicomDatabase *db = [self databaseForStudies: studies error: &problem];
    if( db == nil)
    {
        if( error) *error = problem;
        return NO;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dataDir = [[db dataDirPath] stringByStandardizingPath];

    // ---- 1. collect and check; nothing is copied or changed in this block
    NSMutableArray *sources = [NSMutableArray array];                     // one entry per source file
    NSMutableDictionary *imagesBySource = [NSMutableDictionary dictionary];
    NSMutableDictionary *extensionBySource = [NSMutableDictionary dictionary];
    unsigned long long bytes = 0, largest = 0;
    NSUInteger missing = 0;
    @try
    {
        for( DicomStudy *st in studies)
            for( DicomImage *im in [st images])
            {
                if( [[im valueForKey: @"inDatabaseFolder"] boolValue]) continue;
                NSString *src = [im valueForKey: @"completePath"];
                if( src.length == 0) { missing++; continue; }
                NSMutableArray *ims = [imagesBySource objectForKey: src];
                if( ims == nil)
                {
                    ims = [NSMutableArray array];
                    [imagesBySource setObject: ims forKey: src];
                    [sources addObject: src];
                    // same extension rule as copyToDBFolder:
                    NSString *ext = [src pathExtension];
                    if( [[im valueForKey: @"fileType"] hasPrefix: @"DICOM"] || ext.length == 0) ext = @"dcm";
                    [extensionBySource setObject: ext forKey: src];
                    NSDictionary *a = [fm attributesOfItemAtPath: src error: NULL];
                    if( a == nil || [fm isReadableFileAtPath: src] == NO) missing++;
                    else
                    {
                        bytes += [a fileSize];
                        if( [a fileSize] > largest) largest = [a fileSize];
                    }
                }
                [ims addObject: im];
            }
    }
    @catch (NSException *e)
    {
        NSLog( @"SekhVet Rename: linked files check raised %@", e.name);
        if( error) *error = NSLocalizedString( @"The selected studies could not be read (deleted in the meantime?). Nothing was copied or changed.", nil);
        return NO;
    }
    if( sources.count == 0) return YES;
    if( missing)
    {
        if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"%lu linked file(s) can no longer be found or read at their original place (moved, deleted, or the drive is not connected). Nothing was copied or changed.", nil), (unsigned long) missing];
        return NO;
    }
    // the copies, plus room for the rename safety copy of the largest study and a reserve
    const unsigned long long reserve = 64ULL * 1024 * 1024;
    if( sekhmetFreeBytes( dataDir) < 2 * bytes + largest + reserve)
    {
        if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"Not enough free disk space to copy the linked files into the database: %@ are needed. Nothing was copied or changed.", nil),
                             [NSByteCountFormatter stringFromByteCount: (long long) ( 2 * bytes + largest + reserve) countStyle: NSByteCountFormatterCountStyleFile]];
        return NO;
    }

    // ---- 2. copy every file; on the first failure remove all copies made so far
    NSMutableDictionary *destBySource = [NSMutableDictionary dictionary];
    BOOL copyFailed = NO;
    for( NSString *src in sources)
    {
        NSString *dst = [db uniquePathForNewDataFileWithExtension: [extensionBySource objectForKey: src]];
        // the copy keeps the permissions of the original; a read-only original (CD copy, read-only share) would give a
        // read-only copy that the rename engine then refuses -- the copy belongs to the database, so make it owner-writable
        BOOL done = dst.length && [fm copyItemAtPath: src toPath: dst error: NULL];
        if( done)
        {
            NSUInteger perm = [[[fm attributesOfItemAtPath: dst error: NULL] objectForKey: NSFilePosixPermissions] unsignedIntegerValue];
            if( ( perm & 0600) != 0600)
                done = [fm setAttributes: [NSDictionary dictionaryWithObject: [NSNumber numberWithUnsignedInteger: perm | 0600] forKey: NSFilePosixPermissions] ofItemAtPath: dst error: NULL] && [fm isWritableFileAtPath: dst];
        }
        if( done) [destBySource setObject: dst forKey: src];
        else
        {
            if( dst.length) [fm removeItemAtPath: dst error: NULL];
            copyFailed = YES;
            break;
        }
    }
    if( copyFailed)
    {
        for( NSString *dst in [destBySource allValues]) [fm removeItemAtPath: dst error: NULL];
        NSLog( @"SekhVet Rename: copying %lu linked file(s) failed, all copies removed", (unsigned long) sources.count);
        if( error) *error = NSLocalizedString( @"A linked file could not be copied into the database folder. The copies made so far were removed. Nothing was changed.", nil);
        return NO;
    }

    // ---- 3. point the database entries to the copies (as copyToDBFolder:), save, verify
    NSString *reason = nil;
    @try
    {
        for( NSString *src in sources)
        {
            NSString *dst = [destBySource objectForKey: src];
            for( DicomImage *im in [imagesBySource objectForKey: src])
            {
                [[im valueForKey: @"series"] setValue: [NSNumber numberWithBool: NO] forKey: @"mountedVolume"];
                [im setValue: [NSNumber numberWithBool: YES] forKey: @"inDatabaseFolder"];
                [im setValue: [dst lastPathComponent] forKey: @"path"];
                [im setValue: [NSNumber numberWithBool: NO] forKey: @"mountedVolume"];
            }
        }
        if( [db save: NULL] == NO) reason = @"save";
        else
        {
            // the rename engine must never see an original again: every path of these studies lies in the database folder
            for( DicomStudy *st in studies)
                for( NSString *p in [st paths])
                    if( [[p stringByStandardizingPath] hasPrefix: [dataDir stringByAppendingString: @"/"]] == NO || [fm fileExistsAtPath: p] == NO)
                        reason = @"verify";
        }
    }
    @catch (NSException *e)
    {
        NSLog( @"SekhVet Rename: repointing linked files raised %@", e.name);
        reason = @"exception";
    }

    if( reason)
    {
        @try
        {
            for( NSString *src in sources)
                for( DicomImage *im in [imagesBySource objectForKey: src])
                {
                    [im setValue: [NSNumber numberWithBool: NO] forKey: @"inDatabaseFolder"];
                    [im setValue: src forKey: @"path"];
                }
            [db save: NULL];
        }
        @catch (NSException *e) { NSLog( @"SekhVet Rename: restoring linked entries raised %@", e.name); }
        for( NSString *dst in [destBySource allValues]) [fm removeItemAtPath: dst error: NULL];
        NSLog( @"SekhVet Rename: linked files NOT taken over (%@), %lu copies removed", reason, (unsigned long) destBySource.count);
        if( error) *error = NSLocalizedString( @"The linked files could not be taken over into the database (the database could not be saved or a copy was not found afterwards). The copies were removed, the studies still use the original files. Nothing was renamed.", nil);
        return NO;
    }

    if( copiedCount) *copiedCount = sources.count;
    NSLog( @"SekhVet Rename: %lu linked file(s) of %lu study(ies) copied into the database folder", (unsigned long) sources.count, (unsigned long) studies.count);
    return YES;
}

#pragma mark - Fenster

- (id) init
{
    NSWindow *w = [[[NSWindow alloc] initWithContentRect: NSMakeRect( 0, 0, 540, 392)
                                              styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                                backing: NSBackingStoreBuffered defer: NO] autorelease];
    [w setTitle: NSLocalizedString( @"SekhVet — Rename Patient (DICOM)", nil)];
    [w setReleasedWhenClosed: NO];
    self = [super initWithWindow: w];
    if( self == nil) return nil;

    NSView *c = [w contentView];
    float y = 392 - 36;
    infoLabel = [self label: @"" frame: NSMakeRect( 20, y, 500, 18) bold: YES small: NO];
    [c addSubview: infoLabel];

    y -= 34;
    [c addSubview: [self label: NSLocalizedString( @"Take identity from:", nil) frame: NSMakeRect( 20, y, 150, 18) bold: NO small: NO]];
    patientPopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 176, y - 5, 344, 26) pullsDown: NO] autorelease];
    [patientPopup setTarget: self];
    [patientPopup setAction: @selector( patientChosen:)];
    [c addSubview: patientPopup];

    y -= 38;
    [c addSubview: [self label: NSLocalizedString( @"Patient name:", nil) frame: NSMakeRect( 20, y, 150, 18) bold: NO small: NO]];
    nameField = [self field: NSMakeRect( 176, y - 3, 344, 24) placeholder: NSLocalizedString( @"Owner^Animal   (DICOM: Last^First)", nil)];
    [c addSubview: nameField];

    y -= 34;
    [c addSubview: [self label: NSLocalizedString( @"Patient ID:", nil) frame: NSMakeRect( 20, y, 150, 18) bold: NO small: NO]];
    idField = [self field: NSMakeRect( 176, y - 3, 344, 24) placeholder: NSLocalizedString( @"e.g. clinic number", nil)];
    [c addSubview: idField];

    y -= 34;
    [c addSubview: [self label: NSLocalizedString( @"Birth date:", nil) frame: NSMakeRect( 20, y, 150, 18) bold: NO small: NO]];
    dobField = [self field: NSMakeRect( 176, y - 3, 344, 24) placeholder: NSLocalizedString( @"YYYYMMDD, empty = unchanged", nil)];
    [c addSubview: dobField];

    y -= 34;
    [c addSubview: [self label: NSLocalizedString( @"Sex:", nil) frame: NSMakeRect( 20, y, 150, 18) bold: NO small: NO]];
    sexPopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 176, y - 5, 200, 26) pullsDown: NO] autorelease];
    [sexPopup addItemsWithTitles: [NSArray arrayWithObjects: NSLocalizedString( @"(unchanged)", nil), @"M", @"F", @"O", nil]];
    [c addSubview: sexPopup];

    footerLabel = [self label: @"" frame: NSMakeRect( 20, 58, 500, y - 72) bold: NO small: YES];   // SekhVet Paket FG: text per mode
    [c addSubview: footerLabel];

    NSButton *cancel = [[[NSButton alloc] initWithFrame: NSMakeRect( 314, 14, 100, 32)] autorelease];
    [cancel setBezelStyle: NSBezelStyleRounded];
    [cancel setTitle: NSLocalizedString( @"Cancel", nil)];
    [cancel setKeyEquivalent: @"\e"];
    [cancel setTarget: self];
    [cancel setAction: @selector( cancel:)];
    [c addSubview: cancel];

    NSButton *ok = okButton = [[[NSButton alloc] initWithFrame: NSMakeRect( 420, 14, 100, 32)] autorelease];
    [ok setBezelStyle: NSBezelStyleRounded];
    [ok setTitle: NSLocalizedString( @"Rename…", nil)];
    [ok setKeyEquivalent: @"\r"];
    [ok setTarget: self];
    [ok setAction: @selector( rename:)];
    [c addSubview: ok];

    return self;
}

- (void) dealloc
{
    [studies release];
    [patients release];
    [super dealloc];
}

- (NSTextField*) label:(NSString*) text frame:(NSRect) r bold:(BOOL) bold small:(BOOL) small
{
    NSTextField *t = [[[NSTextField alloc] initWithFrame: r] autorelease];
    [t setStringValue: text];
    [t setBezeled: NO];
    [t setDrawsBackground: NO];
    [t setEditable: NO];
    [t setSelectable: NO];
    float size = small ? [NSFont smallSystemFontSize] : [NSFont systemFontSize];
    [t setFont: bold ? [NSFont boldSystemFontOfSize: size] : [NSFont systemFontOfSize: size]];
    if( small) [t setTextColor: [NSColor secondaryLabelColor]];
    [[t cell] setWraps: YES];
    [[t cell] setLineBreakMode: NSLineBreakByWordWrapping];
    return t;
}

- (NSTextField*) field:(NSRect) r placeholder:(NSString*) ph
{
    NSTextField *t = [[[NSTextField alloc] initWithFrame: r] autorelease];
    [[t cell] setPlaceholderString: ph];
    [t setFont: [NSFont systemFontOfSize: [NSFont systemFontSize]]];
    return t;
}

// SekhVet Paket FG: popup = "— free entry —", the identities of the selected studies, then every
// patient of the database. Each choosable item carries its identity as representedObject.
// Returns the item of the preferred study's identity (nil if none).
- (NSMenuItem*) reloadPatientsPreferring:(DicomStudy*) preferred
{
    DicomDatabase *db = [[BrowserController currentBrowser] database];
    NSMutableDictionary *byKey = [NSMutableDictionary dictionary];
    @try
    {
        for( DicomStudy *st in [db objectsForEntity: db.studyEntity])
        {
            NSString *rawName = sekhmetRawName( st);
            if( rawName.length == 0) continue;
            NSString *key = [NSString stringWithFormat: @"%@|%@", rawName, st.patientID ? st.patientID : @""];
            if( [byKey objectForKey: key]) continue;
            NSMutableDictionary *d = [NSMutableDictionary dictionary];
            [d setObject: rawName forKey: @"name"];
            [d setObject: st.patientID ? st.patientID : @"" forKey: @"patientID"];
            if( st.dateOfBirth) [d setObject: st.dateOfBirth forKey: @"dateOfBirth"];
            if( st.patientSex.length) [d setObject: st.patientSex forKey: @"patientSex"];
            [byKey setObject: d forKey: key];
        }
    }
    @catch (NSException *e) { NSLog( @"SekhVet Rename: patient list: %@", e.name); }

    NSArray *sorted = [[byKey allValues] sortedArrayUsingComparator: ^NSComparisonResult( id a, id b) {
        return [[a objectForKey: @"name"] localizedCaseInsensitiveCompare: [b objectForKey: @"name"]];
    }];
    [patients release];
    patients = [sorted retain];

    // identities of the selected studies, in selection order, one entry per name|ID|birth date
    NSMutableArray *own = [NSMutableArray array];
    NSMutableDictionary *ownByKey = [NSMutableDictionary dictionary];
    NSMutableDictionary *preferredIdentity = nil;
    @try
    {
        for( DicomStudy *st in studies)
        {
            NSString *rawName = sekhmetRawName( st), *pid = st.patientID ? st.patientID : @"";
            NSString *key = [NSString stringWithFormat: @"%@|%@|%@", rawName, pid, sekhmetDICOMDate( st.dateOfBirth)];
            NSMutableDictionary *d = [ownByKey objectForKey: key];
            if( d == nil)
            {
                d = [NSMutableDictionary dictionary];
                [d setObject: rawName forKey: @"name"];
                [d setObject: pid forKey: @"patientID"];
                if( st.dateOfBirth) [d setObject: st.dateOfBirth forKey: @"dateOfBirth"];
                if( st.patientSex.length) [d setObject: st.patientSex forKey: @"patientSex"];
                [d setObject: st.studyName.length ? st.studyName : @"" forKey: @"study"];
                [d setObject: [NSNumber numberWithInt: 0] forKey: @"count"];
                [ownByKey setObject: d forKey: key];
                [own addObject: d];
            }
            [d setObject: [NSNumber numberWithInt: [[d objectForKey: @"count"] intValue] + 1] forKey: @"count"];
            if( st == preferred) preferredIdentity = d;
        }
    }
    @catch (NSException *e) { NSLog( @"SekhVet Rename: selected identities: %@", e.name); }

    NSMenu *m = [patientPopup menu];
    [m setAutoenablesItems: NO];
    [patientPopup removeAllItems];
    [patientPopup addItemWithTitle: NSLocalizedString( @"— free entry —", nil)];
    NSMenuItem *preferredItem = nil;

    NSMenuItem *h = [[[NSMenuItem alloc] initWithTitle: NSLocalizedString( @"Selected studies", nil) action: nil keyEquivalent: @""] autorelease];
    [h setEnabled: NO];
    [m addItem: [NSMenuItem separatorItem]];
    [m addItem: h];
    for( NSDictionary *d in own)
    {
        NSMutableString *title = [NSMutableString stringWithFormat: @"%@   ·   %@", [d objectForKey: @"name"], [d objectForKey: @"patientID"]];
        if( [d objectForKey: @"dateOfBirth"]) [title appendFormat: NSLocalizedString( @"   ·   born %@", nil), sekhmetDICOMDate( [d objectForKey: @"dateOfBirth"])];
        int n = [[d objectForKey: @"count"] intValue];
        if( [[d objectForKey: @"study"] length]) [title appendFormat: @"   (%@%@)", [d objectForKey: @"study"], n > 1 ? [NSString stringWithFormat: NSLocalizedString( @" + %d more", nil), n - 1] : @""];
        else if( n > 1) [title appendFormat: NSLocalizedString( @"   (%d studies)", nil), n];
        NSMenuItem *it = [[[NSMenuItem alloc] initWithTitle: title action: nil keyEquivalent: @""] autorelease];   // ohne Doppelten-Filter von addItemWithTitle
        [it setRepresentedObject: d];
        [it setIndentationLevel: 1];
        [m addItem: it];
        if( d == preferredIdentity) preferredItem = it;
    }

    h = [[[NSMenuItem alloc] initWithTitle: NSLocalizedString( @"All patients in the database", nil) action: nil keyEquivalent: @""] autorelease];
    [h setEnabled: NO];
    [m addItem: [NSMenuItem separatorItem]];
    [m addItem: h];
    for( NSDictionary *d in patients)
    {
        NSString *title = [NSString stringWithFormat: @"%@   ·   %@", [d objectForKey: @"name"], [d objectForKey: @"patientID"]];
        NSMenuItem *it = [[[NSMenuItem alloc] initWithTitle: title action: nil keyEquivalent: @""] autorelease];
        [it setRepresentedObject: d];
        [it setIndentationLevel: 1];
        [m addItem: it];
    }
    return preferredItem;
}

- (void) fillFromName:(NSString*) name patientID:(NSString*) pid dob:(NSDate*) dob sex:(NSString*) sex
{
    [nameField setStringValue: name ? name : @""];
    [idField setStringValue: pid ? pid : @""];
    [dobField setStringValue: dob ? [[SekhmetRename dicomDateFormatter] stringFromDate: dob] : @""];
    NSInteger idx = 0;
    if( [sex isEqualToString: @"M"]) idx = 1;
    else if( [sex isEqualToString: @"F"]) idx = 2;
    else if( [sex isEqualToString: @"O"]) idx = 3;
    [sexPopup selectItemAtIndex: idx];
}

- (void) runForStudies:(NSArray*) s
{
    [self runForStudies: s unify: NO preferred: nil];
}

- (void) runForStudies:(NSArray*) s unify:(BOOL) unify preferred:(DicomStudy*) preferred
{
    NSString *title = unify ? NSLocalizedString( @"Unify Patient Identity", nil) : NSLocalizedString( @"Rename Patient", nil);
    if( s.count == 0)
    {
        NSRunAlertPanel( title, NSLocalizedString( @"Select one or more studies in the database first.", nil), nil, nil, nil);
        return;
    }
    // SekhVet Paket CS: refuse early (remote database, stale objects) instead of failing on "Rename…"
    NSString *problem = nil;
    if( [SekhmetRename databaseForStudies: s error: &problem] == nil)
    {
        NSRunAlertPanel( title, @"%@", nil, nil, nil, problem);
        return;
    }
    [studies release];
    studies = [s retain];
    unifyMode = unify;
    [self window];   // Fenster laden
    if( [s containsObject: preferred] == NO) preferred = [s objectAtIndex: 0];
    NSMenuItem *preferredItem = [self reloadPatientsPreferring: preferred];

    [[self window] setTitle: unify ? NSLocalizedString( @"SekhVet — Unify Patient Identity", nil) : NSLocalizedString( @"SekhVet — Rename Patient (DICOM)", nil)];
    [okButton setTitle: unify ? NSLocalizedString( @"Unify…", nil) : NSLocalizedString( @"Rename…", nil)];
    [[dobField cell] setPlaceholderString: unify ? NSLocalizedString( @"YYYYMMDD, empty = no birth date", nil) : NSLocalizedString( @"YYYYMMDD, empty = unchanged", nil)];
    if( unify)
        [footerLabel setStringValue: NSLocalizedString( @"Choose which identity to keep — one of the selected studies, a patient of the database, or your own entry in the fields. All selected studies get exactly this name, ID and birth date (an empty birth date removes it) in every DICOM file and in the database and then appear as one patient. Studies that already carry this identity are not rewritten. The previous name and ID are kept in Other Patient Names / IDs. Open viewers are closed first. A PACS that already holds these studies keeps the old name.", nil)];
    else
        [footerLabel setStringValue: NSLocalizedString( @"Writes the new identity into every DICOM file of the selected studies and into the database. The previous name and ID are kept in Other Patient Names / IDs. Open viewers are closed first. A PACS that already holds these studies keeps the old name.", nil)];

    NSUInteger identities = 0;
    for( NSMenuItem *it in [patientPopup itemArray]) if( [it representedObject] && [it indentationLevel] == 1) identities++;
    identities -= patients.count;   // only the "Selected studies" section
    NSString *info;
    if( unify) info = [NSString stringWithFormat: NSLocalizedString( @"%lu studies with %lu different identities", nil), (unsigned long) s.count, (unsigned long) identities];
    else if( s.count == 1) info = [NSString stringWithFormat: NSLocalizedString( @"1 study: %@ (%@)", nil), sekhmetRawName( preferred), preferred.patientID];
    else info = [NSString stringWithFormat: NSLocalizedString( @"%lu studies, first: %@ (%@)", nil), (unsigned long) s.count, sekhmetRawName( preferred), preferred.patientID];
    [infoLabel setStringValue: info];

    [self fillFromName: sekhmetRawName( preferred) patientID: preferred.patientID dob: preferred.dateOfBirth sex: preferred.patientSex];
    if( unify && preferredItem) [patientPopup selectItem: preferredItem];
    else [patientPopup selectItemAtIndex: 0];
    [[self window] center];
    [self showWindow: self];
    [[self window] makeKeyAndOrderFront: self];
    [[self window] makeFirstResponder: unify ? (NSResponder*) patientPopup : (NSResponder*) nameField];
}

- (IBAction) patientChosen:(id) sender
{
    NSDictionary *d = [[patientPopup selectedItem] representedObject];
    if( [d isKindOfClass: [NSDictionary class]] == NO) return;   // "— free entry —": fields stay as they are
    [self fillFromName: [d objectForKey: @"name"] patientID: [d objectForKey: @"patientID"] dob: [d objectForKey: @"dateOfBirth"] sex: [d objectForKey: @"patientSex"]];
}

// SekhVet Paket CS: the window does not keep managed objects longer than it needs them
- (void) forgetStudies
{
    [studies release];
    studies = nil;
}

- (IBAction) cancel:(id) sender
{
    [[self window] orderOut: self];
    [self forgetStudies];
}

- (IBAction) rename:(id) sender
{
    NSCharacterSet *ws = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    NSString *name = [[nameField stringValue] stringByTrimmingCharactersInSet: ws];
    NSString *pid = [[idField stringValue] stringByTrimmingCharactersInSet: ws];
    NSString *dobText = [[dobField stringValue] stringByTrimmingCharactersInSet: ws];
    NSString *title = unifyMode ? NSLocalizedString( @"Unify Patient Identity", nil) : NSLocalizedString( @"Rename Patient", nil);   // SekhVet Paket FG
    if( name.length == 0 || pid.length == 0)
    {
        NSRunAlertPanel( title, NSLocalizedString( @"Patient name and patient ID must not be empty.", nil), nil, nil, nil);
        return;
    }
    NSDate *dob = nil;
    if( dobText.length)
    {
        dob = [[SekhmetRename dicomDateFormatter] dateFromString: dobText];
        if( dob == nil || dobText.length != 8)
        {
            NSRunAlertPanel( title, NSLocalizedString( @"The birth date must be YYYYMMDD or empty.", nil), nil, nil, nil);
            return;
        }
    }
    NSString *sex = nil;
    if( [sexPopup indexOfSelectedItem] > 0) sex = [sexPopup titleOfSelectedItem];

    // SekhVet Paket CS: the studies may have been deleted, or the database switched, while this
    // window was open -- say so and close instead of raising a Core Data fault exception
    NSString *problem = nil;
    NSUInteger fileCount = 0, changing = 0, linkedFiles = 0;
    NSMutableArray *lines = [NSMutableArray array];   // SekhVet Paket FG: old -> new per study (dialog only)
    NSMutableArray *changingStudies = [NSMutableArray array];   // SekhVet Paket FG: the ones whose files get rewritten
    if( studies.count == 0) problem = NSLocalizedString( @"No study selected.", nil);
    else if( [SekhmetRename databaseForStudies: studies error: &problem])
    {
        @try
        {
            for( DicomStudy *st in studies)
            {
                if( [SekhmetRename study: st hasName: name patientID: pid birthDate: dob sex: sex unify: unifyMode])
                {
                    [lines addObject: [NSString stringWithFormat: NSLocalizedString( @"= %@ (%@) — %@: already this identity", nil), sekhmetRawName( st), st.patientID, st.studyName ? st.studyName : @""]];
                    continue;
                }
                changing++;
                [changingStudies addObject: st];
                fileCount += [[st paths] count];
                [lines addObject: [NSString stringWithFormat: @"• %@ (%@) — %@", sekhmetRawName( st), st.patientID, st.studyName ? st.studyName : @""]];
            }
            linkedFiles = [SekhmetRename linkedFileCountOfStudies: changingStudies];
        }
        @catch (NSException *e) { problem = NSLocalizedString( @"The selected studies are no longer available (deleted, or the database was switched). Select them again in the database window.", nil); }
    }
    if( problem)
    {
        [[self window] orderOut: self];
        [self forgetStudies];
        NSRunAlertPanel( title, @"%@", nil, nil, nil, problem);
        return;
    }

    if( changing == 0)   // SekhVet Paket FG
    {
        NSRunAlertPanel( title, NSLocalizedString( @"All selected studies already carry this identity. Nothing to change.", nil), nil, nil, nil);
        return;
    }

    NSAlert *a = [[[NSAlert alloc] init] autorelease];
    NSString *info = [NSString stringWithFormat: NSLocalizedString( @"This DEFINITIVELY rewrites %lu DICOM files of %lu study(ies) and updates the database. Open viewers will be closed. A safety copy of each study is kept until all its files are written; if one file fails, the whole study is put back as it was.", nil), (unsigned long) fileCount, (unsigned long) changing];
    if( unifyMode)
    {
        NSString *born = dob ? [NSString stringWithFormat: NSLocalizedString( @", born %@", nil), sekhmetDICOMDate( dob)] : NSLocalizedString( @", no birth date", nil);
        [a setMessageText: [NSString stringWithFormat: NSLocalizedString( @"Unify to %@ (%@%@)?", nil), name, pid, born]];
        info = [NSString stringWithFormat: @"%@\n\n%@", [lines componentsJoinedByString: @"\n"], info];
    }
    else [a setMessageText: [NSString stringWithFormat: NSLocalizedString( @"Rename to %@ (%@)?", nil), name, pid]];
    // SekhVet Paket FG (19.11.2026): linked files are copied into the database folder first instead of being refused
    if( linkedFiles)
        info = [info stringByAppendingFormat: @"\n\n%@", [NSString stringWithFormat: NSLocalizedString( @"%lu of these files are only linked: they live outside the SekhVet database folder (for example in Downloads, imported with “Copy links”). They are first copied into the database folder, as with “Copy Linked Files to Database Folder”; only the copies are rewritten, the original files stay untouched.", nil), (unsigned long) linkedFiles]];
    [a setInformativeText: info];
    if( linkedFiles) [a addButtonWithTitle: unifyMode ? NSLocalizedString( @"Copy and Unify", nil) : NSLocalizedString( @"Copy and Rename", nil)];
    else [a addButtonWithTitle: unifyMode ? NSLocalizedString( @"Unify", nil) : NSLocalizedString( @"Rename", nil)];
    [a addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
#if SEKHVET_TESTHAKEN
    if( sekhmetAutoConfirm)   // SekhVet Paket FG (19.11.): window test answers the confirmation with the first button
        NSLog( @"SekhVet Rename-Fenster rueckfrage: titel=%@ knopf=%@ verlinkt=%lu text=%@", [a messageText], [[[a buttons] objectAtIndex: 0] title], (unsigned long) linkedFiles, [[a informativeText] stringByReplacingOccurrencesOfString: @"\n" withString: @" / "]);
    else
#endif
    if( [a runModal] != NSAlertFirstButtonReturn) return;

    [[self window] orderOut: self];
    NSString *error = nil;
    NSArray *targets = [[studies retain] autorelease];
    [self forgetStudies];   // SekhVet Paket CS
    BrowserController *b = [BrowserController currentBrowser];

    NSUInteger copied = 0;
    if( linkedFiles)
    {
        WaitRendering *copying = [[[WaitRendering alloc] init: NSLocalizedString( @"Copying linked files into Database...", nil)] autorelease];
        [copying showWindow: self];
        BOOL copyOK = [SekhmetRename copyLinkedFilesOfStudies: changingStudies copied: &copied error: &error];
        [copying close];
        if( copyOK == NO)
        {
            [b outlineViewRefresh];
            [b refreshMatrix: self];
            NSRunCriticalAlertPanel( title, @"%@", nil, nil, nil, error ? error : NSLocalizedString( @"The linked files could not be copied into the database. Nothing was changed.", nil));
            return;
        }
    }

    WaitRendering *wait = [[[WaitRendering alloc] init: NSLocalizedString( @"Updating files...", nil)] autorelease];
    [wait showWindow: self];
    BOOL ok = [SekhmetRename applyName: name patientID: pid birthDate: dob sex: sex unify: unifyMode toStudies: targets error: &error];
    [wait close];

    [b outlineViewRefresh];
    [b refreshMatrix: self];

    if( ok == NO)
    {
        NSString *msg = error ? error : NSLocalizedString( @"Failed to change the DICOM files.", nil);
        if( copied)   // "Nothing was changed" is no longer the whole truth: the copies stay in the database
            msg = [msg stringByAppendingFormat: @"\n\n%@", [NSString stringWithFormat: NSLocalizedString( @"Before that, %lu linked file(s) were copied into the database folder; the studies now use these copies. The original files are untouched.", nil), (unsigned long) copied]];
        NSRunCriticalAlertPanel( title, @"%@", nil, nil, nil, msg);
    }
}

#pragma mark - Testhaken

#if SEKHVET_TESTHAKEN
// SekhVet Paket FG: state of the window, for the window test below
- (void) debugLogWindow:(NSString*) when
{
    NSLog( @"SekhVet Rename-Fenster %@: titel=%@ knopf=%@ info=%@ sichtbar=%d", when, [[self window] title], [okButton title], [infoLabel stringValue], [[self window] isVisible]);
    NSArray *items = [patientPopup itemArray];
    for( NSUInteger i = 0; i < items.count && i < 12; i++)
    {
        NSMenuItem *it = [items objectAtIndex: i];
        NSLog( @"SekhVet Rename-Fenster %@: eintrag %lu %@%@%@ «%@»", when, (unsigned long) i, [it isSeparatorItem] ? @"trenner " : @"", [it isEnabled] ? @"" : @"aus ", [it representedObject] ? @"wahl" : @"-", [it title]);
    }
    NSLog( @"SekhVet Rename-Fenster %@: eintraege=%lu gewaehlt=%ld «%@» popupbreite=%.0f titelbreite=%.0f", when, (unsigned long) items.count, (long) [patientPopup indexOfSelectedItem], [patientPopup titleOfSelectedItem], NSWidth( [patientPopup frame]), [[patientPopup cell] cellSize].width);
    NSLog( @"SekhVet Rename-Fenster %@: felder name=%@ id=%@ dob=%@ (platzhalter %@) sex=%@", when, [nameField stringValue], [idField stringValue], [dobField stringValue], [[dobField cell] placeholderString], [sexPopup titleOfSelectedItem]);
}

// SekhVet Paket FG: "window:[rename:]<PatientID>,<PatientID>…[|<item index to choose>]" opens the real window
// (unify mode unless "rename:"; preferred = a study of the LAST listed ID, like Horos' last clicked row),
// logs it, chooses the item like a click on the popup would, logs again and closes with Cancel.
+ (void) debugWindowTest:(NSString*) arg
{
    BOOL unify = YES, apply = NO;
    // SekhVet Paket FG (19.11.): "window:apply:…" chooses the item and presses Unify… (confirmation answered with its first button)
    if( [arg hasPrefix: @"apply:"]) { apply = YES; arg = [arg substringFromIndex: 6]; }
    if( [arg hasPrefix: @"rename:"]) { unify = NO; arg = [arg substringFromIndex: 7]; }
    NSArray *p = [arg componentsSeparatedByString: @"|"];
    DicomDatabase *db = [DicomDatabase activeLocalDatabase];
    NSMutableArray *studies = [NSMutableArray array];
    for( NSString *pid in [[p objectAtIndex: 0] componentsSeparatedByString: @","])
        [studies addObjectsFromArray: [db objectsForEntity: db.studyEntity predicate: [NSPredicate predicateWithFormat: @"patientID == %@", pid]]];
    SekhmetRename *w = [self shared];
    [w runForStudies: studies unify: unify preferred: [studies lastObject]];
    [w debugLogWindow: @"offen"];
    if( p.count > 1)
    {
        [w->patientPopup selectItemAtIndex: [[p objectAtIndex: 1] integerValue]];
        [w->patientPopup sendAction: [w->patientPopup action] to: [w->patientPopup target]];
        [w debugLogWindow: @"gewaehlt"];
    }
    if( apply)
    {
        sekhmetAutoConfirm = YES;
        [w rename: nil];
        sekhmetAutoConfirm = NO;
        NSString *dataDir = [[db dataDirPath] stringByAppendingString: @"/"];
        for( DicomStudy *st in studies)
        {
            NSUInteger intern = 0, extern_ = 0;
            for( NSString *f in [st paths]) { if( [f hasPrefix: dataDir]) intern++; else extern_++; }
            NSString *file = [[[st paths] allObjects] count] ? [[[st paths] allObjects] objectAtIndex: 0] : nil;
            DCMObject *o = file ? [DCMObject objectWithContentsOfFile: file decodingPixelData: NO] : nil;
            NSLog( @"SekhVet Rename-Fenster nachher: studie=%@ db=%@|%@|%@ datei=%@ dateien_intern=%lu extern=%lu", st.studyInstanceUID, sekhmetRawName( st), st.patientID, st.patientUID, [o attributeValueWithName: @"PatientsName"], (unsigned long) intern, (unsigned long) extern_);
        }
    }
    [w cancel: nil];
    NSLog( @"SekhVet Rename-Test: ok modus=fenster studien=%lu sichtbar_nach_cancel=%d", (unsigned long) studies.count, [[w window] isVisible]);
}

+ (void) debugRenameFromEnvironment
{
    const char *env = sekhvetTesthaken( "SEKHVET_RENAME_TEST");
    if( env == NULL || strlen( env) == 0) return;
    if( strncmp( env, "window:", 7) == 0) { [self debugWindowTest: [[NSString stringWithUTF8String: env] substringFromIndex: 7]]; return; }   // SekhVet Paket FG
    NSString *arg = [NSString stringWithUTF8String: env];
    DicomDatabase *db = [DicomDatabase activeLocalDatabase];
    // SekhVet Paket FG (19.11.): "link:<file>,<file>…" adds files WITHOUT copying them (like "Copy links"), as a linked fixture
    if( [arg hasPrefix: @"link:"])
    {
        NSArray *files = [[arg substringFromIndex: 5] componentsSeparatedByString: @","];
        [db addFilesAtPaths: files postNotifications: NO dicomOnly: YES rereadExistingItems: NO generatedByOsiriX: NO];
        [db save: NULL];
        [[BrowserController currentBrowser] outlineViewRefresh];
        NSLog( @"SekhVet Rename-Test: ok modus=link dateien=%lu", (unsigned long) files.count);
        return;
    }
    // SekhVet Paket FG: "unify:<PatientID>,<PatientID>…|<Name>|<ID>[|<YYYYMMDD>]" = unify mode over several patients
    // SekhVet Paket FG (19.11.): "copyunify:…" = same, but first copies linked files of the studies that change, like the window
    BOOL copyFirst = [arg hasPrefix: @"copyunify:"];
    if( copyFirst) arg = [arg substringFromIndex: 4];
    BOOL unify = [arg hasPrefix: @"unify:"];
    if( unify) arg = [arg substringFromIndex: 6];
    NSArray *p = [arg componentsSeparatedByString: @"|"];
    if( p.count < 3) { NSLog( @"SekhVet Rename-Test: FEHLER Format [copy][unify:]<PatientID>[,<PatientID>…]|<Name>|<ID>[|<YYYYMMDD>]"); return; }
    NSArray *ids = [[p objectAtIndex: 0] componentsSeparatedByString: @","];
    NSArray *studies = [db objectsForEntity: db.studyEntity predicate: [NSPredicate predicateWithFormat: @"patientID IN %@", ids]];
    NSDate *dob = (p.count > 3 && [[p objectAtIndex: 3] length]) ? [[self dicomDateFormatter] dateFromString: [p objectAtIndex: 3]] : nil;
    NSString *error = nil;
    BOOL ok = YES;
    if( copyFirst)
    {
        NSMutableArray *changing = [NSMutableArray array];
        for( DicomStudy *st in studies)
            if( [self study: st hasName: [p objectAtIndex: 1] patientID: [p objectAtIndex: 2] birthDate: dob sex: nil unify: unify] == NO) [changing addObject: st];
        NSUInteger linked = [self linkedFileCountOfStudies: changing], copied = 0;
        ok = [self copyLinkedFilesOfStudies: changing copied: &copied error: &error];
        NSLog( @"SekhVet Rename-Test: kopieren %@ aendernde=%lu verlinkt=%lu kopiert=%lu fehler=%@", ok ? @"ok" : @"FEHLER", (unsigned long) changing.count, (unsigned long) linked, (unsigned long) copied, error);
    }
    if( ok) ok = [self applyName: [p objectAtIndex: 1] patientID: [p objectAtIndex: 2] birthDate: dob sex: nil unify: unify toStudies: studies error: &error];
    [[BrowserController currentBrowser] outlineViewRefresh];
    NSLog( @"SekhVet Rename-Test: %@ modus=%@ studien=%lu fehler=%@", ok ? @"ok" : @"FEHLER", unify ? @"unify" : @"rename", (unsigned long) studies.count, error);
    NSString *dataDir = [[db dataDirPath] stringByAppendingString: @"/"];
    for( DicomStudy *st in studies)
    {
        NSString *file = [[[st paths] allObjects] count] ? [[[st paths] allObjects] objectAtIndex: 0] : nil;
        DCMObject *o = file ? [DCMObject objectWithContentsOfFile: file decodingPixelData: NO] : nil;
        NSUInteger intern = 0, extern_ = 0;
        for( NSString *f in [st paths]) { if( [f hasPrefix: dataDir]) intern++; else extern_++; }
        NSLog( @"SekhVet Rename-Test: studie=%@ db=%@|%@|%@|dob=%@ datei=%@|%@|dob=%@ other=%@|%@ dateien_intern=%lu extern=%lu verlinkt=%lu",
              st.studyInstanceUID, sekhmetRawName( st), st.patientID, st.patientUID, sekhmetDICOMDate( st.dateOfBirth),
              [o attributeValueWithName: @"PatientsName"], [o attributeValueWithName: @"PatientID"], [o attributeValueWithName: @"PatientsBirthDate"],
              [o attributeValueWithName: @"OtherPatientNames"], [o attributeValueWithName: @"OtherPatientIDs"],
              (unsigned long) intern, (unsigned long) extern_, (unsigned long) [self linkedFileCountOfStudies: [NSArray arrayWithObject: st]]);
    }
}
#endif // SEKHVET_TESTHAKEN

@end
