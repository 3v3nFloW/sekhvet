/*=========================================================================
 SekhVet Paket FI — Teaching Cases: dialog, export, database mark, test hook. See header.
 MRC (no ARC), like the rest of the fork.

 Paket FM (20.11.2026): "Attachments" -- PDFs dropped into a list in the dialog (a paper, the history) go into the ZIP under
 attachments/; updating a case takes the attachments of its old ZIP over (they can be removed in the list).

 Order of an export (an incomplete export leaves nothing behind and marks nothing):
   main thread: collect paths and values from Core Data, make the report PDF, write comments.txt + case.json to a temp folder
   worker:      "<zip>.part" -> verify (entry count + every checksum) -> rename -> "<zip>.json" next to it
   main thread: local record (study UID -> ZIP), comment3 "TC: …", smart album "Teaching Cases", keyword history
 ============================================================================*/

#import "SekhmetTeachingCase.h"
#import "SekhmetZipPfad.h"   // SekhVet 1.2: ZIP names with [ ] * ?
#import "SekhmetDICOMExport.h"
#import "SekhmetArchivExport.h"
#import "SekhmetZipWriter.h"
#import "SekhmetBefundFelder.h"
#import "SekhmetBefundVersand.h"
#import "SekhmetStudienDB.h"
#import "SekhmetTesthaken.h"
#import "BrowserController.h"
#import "DicomDatabase.h"
#import "DicomStudy.h"
#import "DicomStudy+Report.h"
#import "DicomSeries.h"
#import "DicomImage.h"
#import "DicomAlbum.h"
#import "NSAppleScript+N2.h"
#include <sys/socket.h>
#include <netdb.h>
#include <fcntl.h>
#include <unistd.h>
#include <poll.h>

@interface SekhmetBefundFelder (SekhmetTeachingCase)
+ (NSArray*) serienVon:(DicomStudy*) study;   // SekhmetBefundFelder+App.m (Paket FC)
@end
@interface SekhmetBefundVersand (SekhmetTeachingCase)
+ (BOOL) pdfMitAppKitAus:(NSString*) bericht nach:(NSString*) pdf;   // SekhmetBefundVersand+App.m (Paket EV)
@end

NSString * const SekhmetTeachingCaseFolderKey = @"SekhmetTeachingCaseFolder";         // this Mac's own folder, e.g. /Volumes/TeachingCases/<name>
NSString * const SekhmetTeachingCaseCategoriesKey = @"SekhmetTeachingCaseCategories"; // optional, else +defaultCategories
static NSString * const SekhmetTeachingCaseKeywordsKey = @"SekhmetTeachingCaseKeywordHistory";
static NSString * const SekhmetTeachingCaseRemountKey = @"SekhmetTeachingCaseRemountURL";    // smb://user@host/share of the folder's volume
static NSString * const SekhmetTeachingCaseSubpathKey = @"SekhmetTeachingCaseSubpath";       // the folder inside that share
static NSString * const SekhmetTeachingCaseAlbum = @"Teaching Cases";
static NSString * const SekhmetTeachingCaseAlbumPredicate = @"(comment3 BEGINSWITH 'TC:')";

static NSString *tcRecordFolderTest = nil;   // test hook: the local record in the test's own folder

static NSString* tcString( id o) { return [o isKindOfClass: [NSString class]] ? o : @""; }

#pragma mark - Core (no UI)

@interface SekhmetTeachingCase (Core)
+ (NSString*) recordPath;
+ (NSDictionary*) recordForUIDs:(NSArray*) uids;
+ (NSArray*) studiesForUpdate:(NSArray*) studies previous:(NSDictionary*) previous database:(DicomDatabase*) db notInDatabase:(NSUInteger*) nichtDa;
+ (void) rememberZip:(NSString*) zip forUIDs:(NSArray*) uids;
+ (NSDictionary*) collectStudies:(NSArray*) studies error:(NSString**) error;
+ (NSString*) reportPDFFor:(NSDictionary*) report into:(NSString*) folder;
+ (NSDictionary*) writeCase:(NSDictionary*) job progress:(void (^)(NSUInteger done, NSUInteger total)) progressBlock cancel:(BOOL*) cancel;
+ (NSDictionary*) prepareJobFor:(NSDictionary*) collected values:(NSDictionary*) v error:(NSString**) error;
+ (void) markStudies:(NSArray*) studies marker:(NSString*) marker database:(DicomDatabase*) db;
+ (void) rememberVolumeOf:(NSString*) root;
+ (NSString*) resolvedRootMounting:(BOOL) mount;
+ (NSArray*) extractAttachments:(NSArray*) names ofZip:(NSString*) zip into:(NSString*) dir;
@end

@implementation SekhmetTeachingCase (Core)

// Paket FM: the attachments of an exported case, unpacked into dir. Only entries under attachments/, only the names asked for
// (+attachmentsOfCase: filter), only regular PDF files that stay inside dir (no symlink out of a foreign ZIP). Returns their paths
// in the order of names. Any thread.
+ (NSArray*) extractAttachments:(NSArray*) names ofZip:(NSString*) zip into:(NSString*) dir
{
    NSFileManager *fm = [[[NSFileManager alloc] init] autorelease];
    NSMutableArray *r = [NSMutableArray array];
    NSArray *wanted = [self attachmentsOfCase: [NSDictionary dictionaryWithObject: names ? names : [NSArray array] forKey: @"attachments"]];
    if( wanted.count == 0 || tcString( zip).length == 0 || [fm fileExistsAtPath: zip] == NO) return r;
    [fm createDirectoryAtPath: dir withIntermediateDirectories: YES attributes: nil error: NULL];
    NSTask *t = [[[NSTask alloc] init] autorelease];
    [t setLaunchPath: @"/usr/bin/unzip"];   // Info-ZIP: drops "../" and absolute parts of entry names
    NSString *zipAufraeumen = nil;
    [t setArguments: [NSArray arrayWithObjects: @"-qq", @"-o", sekhmetZipOhneMuster( zip, &zipAufraeumen), @"attachments/*", @"-d", dir, nil]];
    [t setStandardOutput: [NSFileHandle fileHandleWithNullDevice]];
    [t setStandardError: [NSFileHandle fileHandleWithNullDevice]];
    @try { [t launch]; [t waitUntilExit]; }
    @catch( NSException *e) { NSLog( @"SekhVet Teaching Case: unzip attachments: %@", e); if( zipAufraeumen) [fm removeItemAtPath: zipAufraeumen error: NULL]; return r; }
    if( zipAufraeumen) [fm removeItemAtPath: zipAufraeumen error: NULL];
    NSString *base = [[dir stringByStandardizingPath] stringByResolvingSymlinksInPath];
    for( NSString *n in wanted)
    {
        NSString *p = [dir stringByAppendingPathComponent: n];
        NSString *real = [[p stringByStandardizingPath] stringByResolvingSymlinksInPath];
        NSDictionary *at = [fm attributesOfItemAtPath: p error: NULL];   // does not follow a symlink
        if( [real hasPrefix: [base stringByAppendingString: @"/"]] == NO || [[at fileType] isEqualToString: NSFileTypeRegular] == NO || [self isPDFAtPath: p] == NO)
        {
            NSLog( @"SekhVet Teaching Case: attachment %@ of %@ not taken", n, SEKHVET_LOG_DATEI( zip));
            continue;
        }
        [r addObject: p];
    }
    return r;
}

+ (NSString*) recordPath
{
    NSString *dir = tcRecordFolderTest;
    if( dir == nil)
        dir = [[[NSSearchPathForDirectoriesInDomains( NSApplicationSupportDirectory, NSUserDomainMask, YES) firstObject]
                stringByAppendingPathComponent: @"SekhVet"] stringByAppendingPathComponent: @"Teaching Cases"];
    [[NSFileManager defaultManager] createDirectoryAtPath: dir withIntermediateDirectories: YES attributes: nil error: NULL];
    return [dir stringByAppendingPathComponent: @"exported.plist"];
}

// { zip, json } of the first UID whose ZIP still exists, or nil
+ (NSDictionary*) recordForUIDs:(NSArray*) uids
{
    NSDictionary *all = [NSDictionary dictionaryWithContentsOfFile: [self recordPath]];
    for( NSString *uid in uids)
    {
        NSString *zip = tcString( [[all objectForKey: uid] objectForKey: @"zip"]);
        if( zip.length && [[NSFileManager defaultManager] fileExistsAtPath: zip])
        {
            NSData *d = [NSData dataWithContentsOfFile: [zip stringByAppendingPathExtension: @"json"]];
            NSDictionary *c = d ? [self caseFromJSON: d] : nil;
            return [NSDictionary dictionaryWithObjectsAndKeys: zip, @"zip", c ? c : [NSDictionary dictionary], @"case", nil];
        }
    }
    return nil;
}

// 1.2 review R2-4: an update writes the ZIP again from the studies given. When the earlier case holds studies that are not
// among them, the selection plus those of them found in this database (in the case's order); *nichtDa = how many are not here.
// Returns nil when nothing of the earlier case is missing.
+ (NSArray*) studiesForUpdate:(NSArray*) studies previous:(NSDictionary*) previous database:(DicomDatabase*) db notInDatabase:(NSUInteger*) nichtDa
{
    NSArray *gewaehlt = [studies valueForKey: @"studyInstanceUID"];
    NSMutableArray *fehlend = [NSMutableArray array];
    id alt = [[previous objectForKey: @"case"] objectForKey: @"studies"];
    for( id st in [alt isKindOfClass: [NSArray class]] ? alt : nil)
    {
        NSString *u = [st isKindOfClass: [NSDictionary class]] ? tcString( [st objectForKey: @"uid"]) : @"";
        if( u.length && [gewaehlt containsObject: u] == NO && [fehlend containsObject: u] == NO) [fehlend addObject: u];
    }
    if( nichtDa) *nichtDa = 0;
    if( fehlend.count == 0) return nil;
    NSArray *da = db ? [db objectsForEntity: db.studyEntity predicate: [NSPredicate predicateWithFormat: @"studyInstanceUID IN %@", fehlend]] : @[];
    if( nichtDa) *nichtDa = fehlend.count - MIN( fehlend.count, da.count);
    NSMutableArray *alle = [NSMutableArray arrayWithArray: studies];
    for( NSString *u in fehlend)
        for( DicomStudy *st in da) if( [[st studyInstanceUID] isEqualToString: u] && [alle containsObject: st] == NO) [alle addObject: st];
    return alle;
}

+ (void) rememberZip:(NSString*) zip forUIDs:(NSArray*) uids
{
    NSMutableDictionary *all = [NSMutableDictionary dictionaryWithContentsOfFile: [self recordPath]] ? : [NSMutableDictionary dictionary];
    for( NSString *uid in uids)
        [all setObject: [NSDictionary dictionaryWithObjectsAndKeys: zip, @"zip", [NSDate date], @"date", nil] forKey: uid];
    [all writeToFile: [self recordPath] atomically: YES];
}

// Main thread (Core Data). Studies of ONE patient, oldest first. Returns { studies (info dicts), objects, entries, group, region,
// species, breed, patient, patientID, report, bytes, summary } or nil with *error.
+ (NSDictionary*) collectStudies:(NSArray*) selection error:(NSString**) error
{
    NSMutableArray *objects = [NSMutableArray array];
    for( id o in selection) if( [o isKindOfClass: [DicomStudy class]] && [objects containsObject: o] == NO) [objects addObject: o];
    if( objects.count == 0) { if( error) *error = NSLocalizedString( @"Select the study (or the studies of one patient) in the database first.", nil); return nil; }
    NSMutableSet *pids = [NSMutableSet set];
    for( DicomStudy *st in objects) [pids addObject: [[tcString( [st patientID]) uppercaseString] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceCharacterSet]]];
    if( pids.count > 1) { if( error) *error = NSLocalizedString( @"Select studies of one patient: one teaching case is one patient.", nil); return nil; }
    [objects sortUsingDescriptors: [NSArray arrayWithObject: [NSSortDescriptor sortDescriptorWithKey: @"date" ascending: YES]]];

    NSDateFormatter *day = [[[NSDateFormatter alloc] init] autorelease];
    [day setLocale: [[[NSLocale alloc] initWithLocaleIdentifier: @"en_US_POSIX"] autorelease]];
    [day setDateFormat: @"yyyy-MM-dd"];

    NSMutableArray *infos = [NSMutableArray array], *entries = [NSMutableArray array], *regionSeries = [NSMutableArray array];
    NSMutableArray *mods = [NSMutableArray array];
    NSMutableSet *paths = [NSMutableSet set];
    NSDictionary *report = nil;
    unsigned long long bytes = 0;
    NSArray *byInstance = [NSArray arrayWithObjects: [NSSortDescriptor sortDescriptorWithKey: @"instance" ascending: YES], [NSSortDescriptor sortDescriptorWithKey: @"path" ascending: YES], nil];
    NSUInteger total = 0;
    for( NSUInteger si = 0; si < objects.count; si++)
    {
        DicomStudy *st = [objects objectAtIndex: si];
        NSString *desc = tcString( [st studyName]);
        if( [[desc lowercaseString] isEqualToString: @"unnamed"]) desc = @"";
        NSString *studyFolder = @"DICOM";
        if( objects.count > 1)
        {
            NSString *part = [SekhmetDICOMExport cleanFileName: [NSString stringWithFormat: @"%@ %@", [st date] ? [day stringFromDate: [st date]] : @"", desc]];
            studyFolder = [NSString stringWithFormat: @"DICOM/%02lu %@", (unsigned long) si + 1, part.length ? part : @"Study"];
        }
        NSUInteger images = 0, seriesIndex = 0;
        NSArray *series = [[[st valueForKey: @"series"] allObjects] sortedArrayUsingDescriptors: [NSArray arrayWithObject: [NSSortDescriptor sortDescriptorWithKey: @"id" ascending: YES]]];
        for( DicomSeries *se in series)
        {
            NSInteger number = [[se valueForKey: @"id"] integerValue];
            if( [SekhmetDICOMExport isInternalSeriesName: [se name] number: number]) continue;
            NSString *m = tcString( [se valueForKey: @"modality"]);
            if( m.length && [mods containsObject: m] == NO) [mods addObject: m];
            NSMutableArray *items = [NSMutableArray array];
            for( DicomImage *im in [[se valueForKey: @"images"] allObjects])
            {
                NSString *p = [im completePath];
                if( p.length == 0 || [paths containsObject: p]) continue;   // multi-frame: one file, several image objects
                [paths addObject: p];
                BOOL dicom = [tcString( [im valueForKey: @"fileType"]) hasPrefix: @"DICOM"];
                NSString *ext = dicom ? @"dcm" : [[p pathExtension] lowercaseString];
                [items addObject: [NSDictionary dictionaryWithObjectsAndKeys: p, @"path", ext.length ? ext : @"dcm", @"ext",
                                   [im instanceNumber] ? [im instanceNumber] : [NSNumber numberWithInt: 0], @"instance", nil]];
            }
            if( items.count == 0) continue;
            seriesIndex++;
            NSString *sname = [SekhmetDICOMExport cleanFileName: [se name]];
            NSString *sfolder = [NSString stringWithFormat: @"%@/S%03lu %@", studyFolder, (unsigned long) seriesIndex, sname.length ? sname : @"Series"];
            NSUInteger k = 0;
            for( NSDictionary *it in [items sortedArrayUsingDescriptors: byInstance])
            {
                k++;
                [entries addObject: [NSDictionary dictionaryWithObjectsAndKeys: [it objectForKey: @"path"], @"src",
                                     [NSString stringWithFormat: @"%@/IM%04lu.%@", sfolder, (unsigned long) k, [it objectForKey: @"ext"]], @"name", nil]];
                bytes += [[[NSFileManager defaultManager] attributesOfItemAtPath: [it objectForKey: @"path"] error: NULL] fileSize];
            }
            images += items.count;
            [regionSeries addObject: [NSDictionary dictionaryWithObjectsAndKeys: m, @"m", tcString( [se name]), @"b", nil]];
        }
        total += images;
        [infos addObject: [NSDictionary dictionaryWithObjectsAndKeys:
                           [st date] ? [st date] : [NSDate distantPast], @"date", desc, @"description",
                           tcString( [st studyInstanceUID]), @"uid", tcString( [st modality]), @"modality",
                           [NSNumber numberWithUnsignedInteger: images], @"images", nil]];
        if( desc.length) [regionSeries insertObject: [NSDictionary dictionaryWithObjectsAndKeys: tcString( [st modality]), @"m", desc, @"b", nil] atIndex: 0];
        if( report == nil && [SekhmetBefundVersand studyHasReport: st])
            report = [NSDictionary dictionaryWithObjectsAndKeys: [st reportURL], @"path", @"study", @"source", nil];
    }
    if( entries.count == 0) { if( error) *error = NSLocalizedString( @"The selected studies have no images in this database.", nil); return nil; }

    DicomStudy *first = [objects objectAtIndex: 0];
    NSString *group = [self groupForModalities: [[mods arrayByAddingObject: tcString( [first modality])] componentsJoinedByString: @"\\"]];
    NSString *region = @"";
    @try
    {
        region = [SekhmetBefundFelder regionAusSerien: regionSeries];
        if( region.length == 0) region = [SekhmetBefundFelder regionAusSerien: [SekhmetBefundFelder serienVon: first]];
    }
    @catch( NSException *e) { region = @""; }
    NSDictionary *werte = nil;
    @try { werte = [SekhmetBefundFelder werteFuerStudie: first gesucht: [NSArray arrayWithObjects: @"Species", @"Breed", nil]]; }
    @catch( NSException *e) { werte = nil; }

    NSMutableDictionary *r = [NSMutableDictionary dictionary];
    [r setObject: infos forKey: @"studies"];
    [r setObject: objects forKey: @"objects"];
    [r setObject: entries forKey: @"entries"];
    [r setObject: group forKey: @"group"];
    [r setObject: region ? region : @"" forKey: @"regionText"];
    [r setObject: [self speciesEnglish: tcString( [werte objectForKey: @"Species"])] forKey: @"species"];
    [r setObject: tcString( [werte objectForKey: @"Breed"]) forKey: @"breed"];
    [r setObject: tcString( [first name]) forKey: @"patient"];
    [r setObject: tcString( [first patientID]) forKey: @"patientID"];
    [r setObject: [NSNumber numberWithUnsignedLongLong: bytes] forKey: @"bytes"];
    if( report) [r setObject: report forKey: @"report"];
    NSMutableArray *parts = [NSMutableArray array];
    if( [[first name] length]) [parts addObject: [first name]];
    if( group.length) [parts addObject: group];
    if( [first date]) [parts addObject: [day stringFromDate: [first date]]];
    [parts addObject: objects.count == 1 ? NSLocalizedString( @"1 study", nil) : [NSString stringWithFormat: NSLocalizedString( @"%lu studies", nil), (unsigned long) objects.count]];
    [parts addObject: [NSString stringWithFormat: NSLocalizedString( @"%lu images", nil), (unsigned long) total]];
    [r setObject: [parts componentsJoinedByString: @" · "] forKey: @"summary"];
    return r;
}

// The report as PDF in folder (main thread: Pages/Word go through AppleScript). nil when none could be made.
+ (NSString*) reportPDFFor:(NSDictionary*) report into:(NSString*) folder
{
    NSString *src = tcString( [report objectForKey: @"path"]);
    if( src.length == 0 || [[NSFileManager defaultManager] fileExistsAtPath: src] == NO) return nil;
    NSString *pdf = [folder stringByAppendingPathComponent: @"report.pdf"];
    NSString *art = [[src pathExtension] lowercaseString];
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm removeItemAtPath: pdf error: NULL];
    if( [art isEqualToString: @"pdf"]) [fm copyItemAtPath: src toPath: pdf error: NULL];
    else if( [art isEqualToString: @"rtf"] || [art isEqualToString: @"rtfd"]) [SekhmetBefundVersand pdfMitAppKitAus: src nach: pdf];
    else
    {
        @try { [DicomStudy transformReportAtPath: src toPdfAtPath: pdf]; }
        @catch( NSException *e) { NSLog( @"SekhVet Teaching Case: report PDF: %@", e); }
        if( [[fm attributesOfItemAtPath: pdf error: nil] fileSize] == 0 && ([art isEqualToString: @"docx"] || [art isEqualToString: @"doc"] || [art isEqualToString: @"odt"]))
            [SekhmetBefundVersand pdfMitAppKitAus: src nach: pdf];
    }
    return [[fm attributesOfItemAtPath: pdf error: nil] fileSize] > 0 ? pdf : nil;
}

// Main thread. values: group, region, species, breed, keywords (array), comment, root, reportPath (nil = none), replacing (zip or nil),
// exportedBy. Returns the job for +writeCase: (only plain values) or nil with *error.
+ (NSDictionary*) prepareJobFor:(NSDictionary*) c values:(NSDictionary*) v error:(NSString**) error
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *root = tcString( [v objectForKey: @"root"]);
    BOOL isDir = NO;
    NSString *missing = [SekhmetStudienDB missingVolumeMessageForPath: root];
    if( missing || root.length == 0 || [fm fileExistsAtPath: root isDirectory: &isDir] == NO || isDir == NO)
    {
        if( error) *error = root.length == 0 ? NSLocalizedString( @"Choose your teaching case folder first (e.g. TeachingCases/<your name> on the Synology).", nil)
                                             : [NSString stringWithFormat: NSLocalizedString( @"The teaching case folder is not available: %@\nSekhVet could not connect to the NAS. Is Tailscale on? (Or connect it in Finder › Go › Connect to Server.)", nil), root];
        return nil;
    }
    if( [fm isWritableFileAtPath: root] == NO) { if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"You may not write into %@.", nil), root]; return nil; }

    NSString *group = tcString( [v objectForKey: @"group"]), *region = tcString( [v objectForKey: @"region"]);
    NSString *species = tcString( [v objectForKey: @"species"]), *breed = tcString( [v objectForKey: @"breed"]);
    NSArray *keywords = [[v objectForKey: @"keywords"] isKindOfClass: [NSArray class]] ? [v objectForKey: @"keywords"] : [NSArray array];
    NSString *folder = [root stringByAppendingPathComponent: [self relativeFolderForGroup: group region: region]];
    NSString *name = [self zipNameForDate: [[[c objectForKey: @"objects"] firstObject] date] group: group region: region species: species breed: breed keywords: keywords];
    NSString *replacing = tcString( [v objectForKey: @"replacing"]);
    NSString *zip = [folder stringByAppendingPathComponent: name];
    if( [replacing isEqualToString: zip] == NO)
        zip = [SekhmetDICOMExport uniquePath: zip taken: [NSMutableSet set]];

    // Paket FM: attached PDFs (a paper, the history as PDF), in the order of the list; anything else stops the export
    NSMutableArray *attachEntries = [NSMutableArray array], *attachNames = [NSMutableArray array];
    NSMutableSet *attachTaken = [NSMutableSet set];
    unsigned long long attachBytes = 0;
    for( id a in [[v objectForKey: @"attachments"] isKindOfClass: [NSArray class]] ? [v objectForKey: @"attachments"] : nil)
    {
        NSString *src = tcString( a);
        if( [self isPDFAtPath: src] == NO)
        {
            if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"The attachment is missing or not a PDF: %@", nil), src.length ? src : @"?"];
            return nil;
        }
        NSString *name = [self attachmentEntryNameFor: [src lastPathComponent] taken: attachTaken];
        [attachEntries addObject: [NSDictionary dictionaryWithObjectsAndKeys: src, @"src", name, @"name", nil]];
        [attachNames addObject: name];
        attachBytes += [[fm attributesOfItemAtPath: src error: NULL] fileSize];
    }

    // free space: the DICOM bytes are an upper bound (deflate only gets smaller)
    unsigned long long need = [[c objectForKey: @"bytes"] unsignedLongLongValue] + attachBytes + (50ULL << 20);
    unsigned long long free = [[[fm attributesOfFileSystemForPath: root error: NULL] objectForKey: NSFileSystemFreeSize] unsignedLongLongValue];
    if( free && free < need) { if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"Not enough space in %@ (%.1f GB free, up to %.1f GB needed).", nil), root, free / 1e9, need / 1e9]; return nil; }

    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent: [@"SekhVet-TeachingCase-" stringByAppendingString: [[NSUUID UUID] UUIDString]]];
    [fm createDirectoryAtPath: tmp withIntermediateDirectories: YES attributes: nil error: NULL];
    NSMutableArray *extras = [NSMutableArray array];
    NSMutableArray *reportNames = [NSMutableArray array];
    NSString *reportPath = tcString( [v objectForKey: @"reportPath"]);
    if( reportPath.length)
    {
        NSString *pdf = [self reportPDFFor: [NSDictionary dictionaryWithObject: reportPath forKey: @"path"] into: tmp];
        if( pdf) { [extras addObject: [NSDictionary dictionaryWithObjectsAndKeys: pdf, @"src", @"report/report.pdf", @"name", nil]]; [reportNames addObject: @"report/report.pdf"]; }
        NSString *ext = [[reportPath pathExtension] lowercaseString];
        BOOL dir = NO;
        if( [ext isEqualToString: @"pdf"] == NO && [fm fileExistsAtPath: reportPath isDirectory: &dir] && dir == NO)   // the original too (a package folder cannot go in as one file)
        {
            NSString *orig = [@"report/report" stringByAppendingPathExtension: ext.length ? ext : @"dat"];
            [extras addObject: [NSDictionary dictionaryWithObjectsAndKeys: reportPath, @"src", orig, @"name", nil]];
            [reportNames addObject: orig];
        }
        if( pdf == nil && reportNames.count == 0) NSLog( @"SekhVet Teaching Case: report %@ not taken (no PDF, package folder)", SEKHVET_LOG_DATEI( reportPath));
    }
    [extras addObjectsFromArray: attachEntries];

    NSArray *entries = [c objectForKey: @"entries"];
    NSUInteger files = entries.count + extras.count + 2;
    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    [info setObject: group forKey: @"group"];
    [info setObject: region forKey: @"region"];
    [info setObject: tcString( [c objectForKey: @"patient"]) forKey: @"patient"];
    [info setObject: tcString( [c objectForKey: @"patientID"]) forKey: @"patientID"];
    [info setObject: species forKey: @"species"];
    [info setObject: breed forKey: @"breed"];
    [info setObject: [c objectForKey: @"studies"] forKey: @"studies"];
    [info setObject: keywords forKey: @"keywords"];
    [info setObject: tcString( [v objectForKey: @"comment"]) forKey: @"comment"];
    [info setObject: [NSDate date] forKey: @"exported"];
    [info setObject: tcString( [v objectForKey: @"exportedBy"]) forKey: @"exportedBy"];
    [info setObject: [zip lastPathComponent] forKey: @"zip"];
    [info setObject: [NSNumber numberWithUnsignedInteger: files] forKey: @"files"];
    [info setObject: reportNames forKey: @"report"];
    [info setObject: attachNames forKey: @"attachments"];
    NSData *json = [self caseJSONFor: info];
    NSString *jsonPath = [tmp stringByAppendingPathComponent: @"case.json"], *txtPath = [tmp stringByAppendingPathComponent: @"comments.txt"];
    if( json == nil || [json writeToFile: jsonPath atomically: YES] == NO || [[self commentsTextFor: info] writeToFile: txtPath atomically: YES encoding: NSUTF8StringEncoding error: NULL] == NO)
    {
        if( error) *error = NSLocalizedString( @"case.json / comments.txt could not be written.", nil);
        return nil;
    }
    [extras addObject: [NSDictionary dictionaryWithObjectsAndKeys: txtPath, @"src", @"comments.txt", @"name", nil]];
    [extras addObject: [NSDictionary dictionaryWithObjectsAndKeys: jsonPath, @"src", @"case.json", @"name", nil]];

    NSMutableDictionary *job = [NSMutableDictionary dictionary];
    [job setObject: [extras arrayByAddingObjectsFromArray: entries] forKey: @"entries"];   // small files first: a look into the ZIP shows them at the top
    [job setObject: zip forKey: @"zip"];
    [job setObject: folder forKey: @"folder"];
    [job setObject: tmp forKey: @"tmp"];
    [job setObject: json forKey: @"json"];
    if( replacing.length) [job setObject: replacing forKey: @"replacing"];
    [job setObject: root forKey: @"root"];
    return job;
}

// Worker thread, files only. Returns { status: ok | incomplete | error | cancelled, zip, files, message, missing }.
+ (NSDictionary*) writeCase:(NSDictionary*) job progress:(void (^)(NSUInteger done, NSUInteger total)) progressBlock cancel:(BOOL*) cancel
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *zip = [job objectForKey: @"zip"], *folder = [job objectForKey: @"folder"], *tmp = [job objectForKey: @"tmp"];
    NSString *part = [zip stringByAppendingPathExtension: @"part"];
    NSArray *entries = [job objectForKey: @"entries"];
    NSMutableDictionary *r = [NSMutableDictionary dictionaryWithObject: zip forKey: @"zip"];
    NSMutableArray *missing = [NSMutableArray array];
    NSError *err = nil;
    if( [fm createDirectoryAtPath: folder withIntermediateDirectories: YES attributes: nil error: &err] == NO)
    {
        [r setObject: @"error" forKey: @"status"];
        [r setObject: [NSString stringWithFormat: NSLocalizedString( @"The folder %@ could not be made: %@", nil), folder, [err localizedDescription]] forKey: @"message"];
        [fm removeItemAtPath: tmp error: NULL];
        return r;
    }
    [fm removeItemAtPath: part error: NULL];
    SekhmetZipWriter *zw = [[[SekhmetZipWriter alloc] initWithPath: part deflate: YES] autorelease];
    NSString *status = zw ? @"ok" : @"error";
    NSUInteger done = 0;
    for( NSDictionary *e in entries) @autoreleasepool   // 1.2 review: addFile autoreleases a 1 MiB buffer per file
    {
        if( zw == nil) break;
        int w = [zw addFile: [e objectForKey: @"src"] name: [e objectForKey: @"name"] cancel: cancel];
        if( w == -2) { status = @"cancelled"; break; }
        if( w == -1) { status = @"error"; break; }
        if( w == 0) { [missing addObject: [e objectForKey: @"name"]]; status = @"incomplete"; break; }   // never a case with holes
        done++;
        if( progressBlock) progressBlock( done, entries.count);
    }
    if( [status isEqualToString: @"ok"] && [zw finish] == NO) status = @"error";
    NSUInteger found = 0;
    if( [status isEqualToString: @"ok"] && [SekhmetArchivExport verifyZip: part entries: entries.count found: &found cancel: cancel] == NO)
    {
        status = (cancel && *cancel) ? @"cancelled" : @"error";
        [r setObject: [NSString stringWithFormat: NSLocalizedString( @"The ZIP did not check out (%lu of %lu entries readable).", nil), (unsigned long) found, (unsigned long) entries.count] forKey: @"message"];
    }
    if( [status isEqualToString: @"ok"])
    {
        if( rename( [part fileSystemRepresentation], [zip fileSystemRepresentation]) != 0) status = @"error";   // replaces an older ZIP of the same name in one step
        else
        {
            [[job objectForKey: @"json"] writeToFile: [zip stringByAppendingPathExtension: @"json"] atomically: YES];
            NSString *old = [job objectForKey: @"replacing"];
            NSString *root = [job objectForKey: @"root"];
            // the case moved (other category or keyword): the old ZIP and its .json go -- only inside this Mac's own folder
            if( old.length && [old isEqualToString: zip] == NO && [[old pathExtension] isEqualToString: @"zip"] && [old hasPrefix: [root stringByAppendingString: @"/"]])
            {
                [fm removeItemAtPath: old error: NULL];
                [fm removeItemAtPath: [old stringByAppendingPathExtension: @"json"] error: NULL];
            }
        }
    }
    if( [status isEqualToString: @"ok"] == NO) [fm removeItemAtPath: part error: NULL];
    [fm removeItemAtPath: tmp error: NULL];
    [r setObject: status forKey: @"status"];
    [r setObject: [NSNumber numberWithUnsignedInteger: done] forKey: @"files"];
    [r setObject: missing forKey: @"missing"];
    if( [status isEqualToString: @"incomplete"] && [r objectForKey: @"message"] == nil)
        [r setObject: [NSString stringWithFormat: NSLocalizedString( @"A file of the study is missing (%@). Nothing was saved.", nil), [missing firstObject]] forKey: @"message"];
    if( [status isEqualToString: @"error"] && [r objectForKey: @"message"] == nil)
        [r setObject: NSLocalizedString( @"The ZIP could not be written. Nothing was saved.", nil) forKey: @"message"];
    return r;
}

// Main thread. comment3 = marker (never over the user's own text), smart album "Teaching Cases".
+ (void) markStudies:(NSArray*) studies marker:(NSString*) marker database:(DicomDatabase*) db
{
    for( DicomStudy *st in studies)
    {
        if( [self mayWriteMarkerOver: [st comment3]]) [st setComment3: marker];
        else NSLog( @"SekhVet Teaching Case: comment 3 of %@ is the user's own text, not replaced", [st studyInstanceUID]);
    }
    if( db)
    {
        BOOL have = NO;
        for( DicomAlbum *a in [db albums]) if( [[a name] isEqualToString: SekhmetTeachingCaseAlbum]) { have = YES; break; }
        if( have == NO)
        {
            DicomAlbum *a = [db newObjectForEntity: [db albumEntity]];
            a.name = SekhmetTeachingCaseAlbum;
            a.predicateString = SekhmetTeachingCaseAlbumPredicate;
            a.smartAlbum = [NSNumber numberWithBool: YES];
        }
        [db save: nil];
        if( have == NO && [[BrowserController currentBrowser] database] == db) [[BrowserController currentBrowser] refreshAlbums];
    }
}

// SekhVet Paket FI (owner 19.11.2026: "via Tailscale von überall"): the folder lives on a network share. Remember how to
// mount it again (smb://user@host/share + the path inside), so SekhVet can connect by itself after a restart or on the road.
static NSString* tcShareKey( NSURL *u)   // "host/share", without the user, lower case
{
    if( u == nil || [u host] == nil) return nil;
    return [[NSString stringWithFormat: @"%@%@", [u host], [u path]] lowercaseString];
}

+ (void) rememberVolumeOf:(NSString*) root
{
    if( root.length == 0) return;
    NSURL *u = [NSURL fileURLWithPath: root];
    NSURL *remount = nil, *vol = nil;
    [u getResourceValue: &remount forKey: NSURLVolumeURLForRemountingKey error: NULL];
    [u getResourceValue: &vol forKey: NSURLVolumeURLKey error: NULL];
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *vp = [[vol path] stringByStandardizingPath], *rp = [root stringByStandardizingPath];
    if( remount == nil || vp.length == 0 || [rp hasPrefix: vp] == NO)   // a local disk: nothing to mount
    {
        [ud removeObjectForKey: SekhmetTeachingCaseRemountKey];
        [ud removeObjectForKey: SekhmetTeachingCaseSubpathKey];
        return;
    }
    NSString *sub = [[rp substringFromIndex: vp.length] stringByTrimmingCharactersInSet: [NSCharacterSet characterSetWithCharactersInString: @"/"]];
    [ud setObject: [remount absoluteString] forKey: SekhmetTeachingCaseRemountKey];
    [ud setObject: sub forKey: SekhmetTeachingCaseSubpathKey];
}

// Does host:port answer within timeout seconds? Without this, "mount volume" blocks the app ~2 minutes when the NAS is
// unreachable (measured 19.11.2026: 113 s, error -5014).
static BOOL tcReachable( NSString *host, int port, int timeoutMs)
{
    if( host.length == 0) return NO;
    struct addrinfo hints, *res = NULL;
    memset( &hints, 0, sizeof( hints));
    hints.ai_family = AF_UNSPEC; hints.ai_socktype = SOCK_STREAM; hints.ai_flags = AI_NUMERICSERV;
    char ps[8]; snprintf( ps, sizeof( ps), "%d", port);
    if( getaddrinfo( [host UTF8String], ps, &hints, &res) != 0 || res == NULL) return NO;
    BOOL ok = NO;
    for( struct addrinfo *a = res; a && ok == NO; a = a->ai_next)
    {
        int fd = socket( a->ai_family, a->ai_socktype, a->ai_protocol);
        if( fd < 0) continue;
        fcntl( fd, F_SETFL, fcntl( fd, F_GETFL) | O_NONBLOCK);
        int r = connect( fd, a->ai_addr, a->ai_addrlen);
        if( r == 0) ok = YES;
        else if( errno == EINPROGRESS)
        {
            struct pollfd pf = { fd, POLLOUT, 0 };
            if( poll( &pf, 1, timeoutMs) == 1)
            {
                int err = 0; socklen_t len = sizeof( err);
                if( getsockopt( fd, SOL_SOCKET, SO_ERROR, &err, &len) == 0 && err == 0) ok = YES;
            }
        }
        close( fd);
    }
    freeaddrinfo( res);
    return ok;
}

// mount point of a mounted volume with that share (any user), or nil
static NSString* tcMountedPath( NSURL *remount)
{
    NSString *want = tcShareKey( remount);
    if( want == nil) return nil;
    for( NSURL *v in [[NSFileManager defaultManager] mountedVolumeURLsIncludingResourceValuesForKeys: @[ NSURLVolumeURLForRemountingKey] options: 0])
    {
        NSURL *r = nil;
        [v getResourceValue: &r forKey: NSURLVolumeURLForRemountingKey error: NULL];
        if( r && [tcShareKey( r) isEqualToString: want]) return [v path];
    }
    return nil;
}

// The folder to use: as saved when it exists; else the same folder on the share mounted elsewhere (/Volumes/homes-1);
// else (mount == YES) the share is mounted first -- macOS takes the password from the keychain or asks once. Main thread.
+ (NSString*) resolvedRootMounting:(BOOL) mount
{
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *root = [ud stringForKey: SekhmetTeachingCaseFolderKey];
    BOOL dir = NO;
    if( root.length && [[NSFileManager defaultManager] fileExistsAtPath: root isDirectory: &dir] && dir) return root;
    NSString *rs = [ud stringForKey: SekhmetTeachingCaseRemountKey], *sub = [ud stringForKey: SekhmetTeachingCaseSubpathKey];
    NSURL *remount = rs.length ? [NSURL URLWithString: rs] : nil;
    if( remount == nil) return root;
    NSString *vol = tcMountedPath( remount);
    if( vol == nil && mount && tcReachable( [remount host], [remount port] ? [[remount port] intValue] : 445, 3000) == NO)
        NSLog( @"SekhVet Teaching Case: %@ not reachable (Tailscale off?), not mounting", [remount host]);
    else if( vol == nil && mount)
    {
        NSString *src = @"on run argv\n  mount volume (item 1 of argv)\nend run\n";
        NSDictionary *err = nil;
        [[[[NSAppleScript alloc] initWithSource: src] autorelease] runWithArguments: @[ rs] error: &err];   // "no result" also when it worked
        if( err) NSLog( @"SekhVet Teaching Case: mount %@: %@", [remount host], [err objectForKey: NSAppleScriptErrorMessage]);
        vol = tcMountedPath( remount);
        NSLog( @"SekhVet Teaching Case: %@ mounted at %@", tcShareKey( remount), vol);
    }
    if( vol == nil) return root;
    NSString *found = sub.length ? [vol stringByAppendingPathComponent: sub] : vol;
    if( [[NSFileManager defaultManager] fileExistsAtPath: found isDirectory: &dir] && dir)
    {
        if( [found isEqualToString: root] == NO) [ud setObject: found forKey: SekhmetTeachingCaseFolderKey];
        return found;
    }
    return root;
}

@end

#pragma mark - Dialog

@interface SekhmetTeachingCaseWindow : NSWindowController <NSWindowDelegate, NSTokenFieldDelegate, NSTableViewDataSource, NSTableViewDelegate>
{
    NSMutableDictionary *collected;
    NSDictionary *previous;          // { zip, case } of an earlier export of these studies, or nil
    DicomDatabase *database;
    NSArray *categories;
    NSPopUpButton *groupPopup, *regionPopup;
    NSComboBox *speciesBox;
    NSTextField *breedField, *reportLabel, *folderLabel, *targetLabel, *statusLabel, *privacyLabel;
    NSTokenField *keywordField;
    NSTextView *commentView;
    NSButton *reportButton, *folderButton, *exportButton, *cancelButton;
    NSProgressIndicator *progress;
    NSString *reportPath, *root;
    NSTableView *attachTable;        // Paket FM: the attached PDFs (drop target)
    NSButton *attachAddButton, *attachRemoveButton;
    NSMutableArray *attachments;     // paths of the PDFs, in order
    NSString *attachTmp;             // the old ZIP's attachments unpacked here (update), removed with the dialog
    NSUInteger attachLost;           // earlier attachments that could not be unpacked: Update asks before it drops them
    BOOL running, cancelRequested;
@public
    NSDictionary *lastResult;        // test hook
}
- (id) initWithCollected:(NSDictionary*) c previous:(NSDictionary*) p database:(DicomDatabase*) db;
- (void) closeSheet;
@end

static SekhmetTeachingCaseWindow *sekhmetTeachingCaseCurrent = nil;

@implementation SekhmetTeachingCaseWindow

- (NSTextField*) label:(NSString*) text frame:(NSRect) r small:(BOOL) small
{
    NSTextField *f = [[[NSTextField alloc] initWithFrame: r] autorelease];
    [f setStringValue: text ? text : @""];
    [f setEditable: NO]; [f setSelectable: NO]; [f setBordered: NO]; [f setDrawsBackground: NO];
    [f setFont: [NSFont systemFontOfSize: small ? [NSFont smallSystemFontSize] : [NSFont systemFontSize]]];
    if( small) [f setTextColor: [NSColor secondaryLabelColor]];
    [[f cell] setLineBreakMode: NSLineBreakByTruncatingMiddle];
    return f;
}

- (NSTextField*) caption:(NSString*) text y:(CGFloat) y
{
    NSTextField *f = [self label: text frame: NSMakeRect( 16, y, 106, 20) small: NO];
    [f setAlignment: NSTextAlignmentRight];
    return f;
}

- (NSButton*) button:(NSString*) title frame:(NSRect) r action:(SEL) action
{
    NSButton *b = [[[NSButton alloc] initWithFrame: r] autorelease];
    [b setTitle: title];
    [b setBezelStyle: NSBezelStyleRounded];
    [b setTarget: self];
    [b setAction: action];
    return b;
}

- (id) initWithCollected:(NSDictionary*) c previous:(NSDictionary*) p database:(DicomDatabase*) db
{
    NSWindow *w = [[[NSWindow alloc] initWithContentRect: NSMakeRect( 0, 0, 640, 680) styleMask: NSWindowStyleMaskTitled backing: NSBackingStoreBuffered defer: YES] autorelease];
    [w setTitle: NSLocalizedString( @"Export Teaching Case", nil)];
    if( (self = [super initWithWindow: w]) == nil) return nil;
    [w setDelegate: self];
    collected = [c mutableCopy];
    previous = [p retain];
    database = [db retain];
    categories = [[SekhmetTeachingCase categoriesFrom: [[NSUserDefaults standardUserDefaults] objectForKey: SekhmetTeachingCaseCategoriesKey]] retain];
    root = [[[NSUserDefaults standardUserDefaults] stringForKey: SekhmetTeachingCaseFolderKey] copy];
    NSDictionary *old = [previous objectForKey: @"case"];
    NSView *v = [w contentView];

    NSTextField *title = [self label: [collected objectForKey: @"summary"] frame: NSMakeRect( 20, 640, 600, 20) small: NO];
    [title setFont: [NSFont boldSystemFontOfSize: [NSFont systemFontSize] + 1]];
    [v addSubview: title];
    NSString *sub = previous ? [NSString stringWithFormat: NSLocalizedString( @"Already a teaching case: %@ — it will be updated.", nil), [[previous objectForKey: @"zip"] lastPathComponent]]
                             : NSLocalizedString( @"Saved as one ZIP with the images, the report and your comment, and marked in the database (Comments 3, album “Teaching Cases”).", nil);
    [v addSubview: [self label: sub frame: NSMakeRect( 20, 618, 600, 16) small: YES]];

    // category
    [v addSubview: [self caption: NSLocalizedString( @"Category:", nil) y: 578]];
    groupPopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 128, 574, 160, 26) pullsDown: NO] autorelease];
    for( NSDictionary *g in categories) [groupPopup addItemWithTitle: [g objectForKey: @"group"]];
    [groupPopup setTarget: self]; [groupPopup setAction: @selector(groupChanged:)];
    [v addSubview: groupPopup];
    [v addSubview: [self label: @"›" frame: NSMakeRect( 292, 578, 14, 20) small: NO]];
    regionPopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 306, 574, 200, 26) pullsDown: NO] autorelease];
    [regionPopup setTarget: self]; [regionPopup setAction: @selector(fieldChanged:)];
    [v addSubview: regionPopup];
    NSString *group = tcString( [old objectForKey: @"group"]).length ? [old objectForKey: @"group"] : [collected objectForKey: @"group"];
    if( [groupPopup itemWithTitle: group]) [groupPopup selectItemWithTitle: group];
    [self fillRegions];
    NSArray *regions = [[categories objectAtIndex: MAX( 0, [groupPopup indexOfSelectedItem])] objectForKey: @"regions"];
    NSString *region = tcString( [old objectForKey: @"region"]);
    if( region.length == 0) region = [SekhmetTeachingCase regionCategoryForRegion: [collected objectForKey: @"regionText"] group: [groupPopup titleOfSelectedItem] regions: regions];
    if( region.length && [regionPopup itemWithTitle: region]) [regionPopup selectItemWithTitle: region];
    else [regionPopup selectItemAtIndex: 0];   // "Choose…": the export waits for a choice

    // species, breed
    [v addSubview: [self caption: NSLocalizedString( @"Species:", nil) y: 540]];
    speciesBox = [[[NSComboBox alloc] initWithFrame: NSMakeRect( 130, 536, 150, 26)] autorelease];
    [speciesBox addItemsWithObjectValues: [NSArray arrayWithObjects: @"Dog", @"Cat", @"Horse", @"Rabbit", @"Other", nil]];
    [speciesBox setCompletes: YES];
    [speciesBox setStringValue: tcString( [old objectForKey: @"species"]).length ? [old objectForKey: @"species"] : tcString( [collected objectForKey: @"species"])];
    [speciesBox setTarget: self]; [speciesBox setAction: @selector(fieldChanged:)];
    [v addSubview: speciesBox];
    [v addSubview: [self label: NSLocalizedString( @"Breed:", nil) frame: NSMakeRect( 296, 540, 50, 20) small: NO]];
    breedField = [[[NSTextField alloc] initWithFrame: NSMakeRect( 350, 538, 270, 22)] autorelease];
    [breedField setStringValue: tcString( [old objectForKey: @"breed"]).length ? [old objectForKey: @"breed"] : tcString( [collected objectForKey: @"breed"])];
    [breedField setTarget: self]; [breedField setAction: @selector(fieldChanged:)];
    [v addSubview: breedField];

    // keywords
    [v addSubview: [self caption: NSLocalizedString( @"Keywords:", nil) y: 502]];
    keywordField = [[[NSTokenField alloc] initWithFrame: NSMakeRect( 130, 498, 490, 24)] autorelease];
    [keywordField setTokenizingCharacterSet: [NSCharacterSet characterSetWithCharactersInString: @",;\n"]];
    [keywordField setDelegate: self];
    [keywordField setCompletionDelay: 0.1];
    NSArray *oldKw = [[old objectForKey: @"keywords"] isKindOfClass: [NSArray class]] ? [old objectForKey: @"keywords"] : nil;
    if( oldKw.count) [keywordField setObjectValue: oldKw];
    [keywordField setPlaceholderString: NSLocalizedString( @"e.g. lung metastases, osteosarcoma", nil)];
    [v addSubview: keywordField];
    [v addSubview: [self label: NSLocalizedString( @"Comma between keywords. They are searchable in the database (search field) and in the case folder.", nil) frame: NSMakeRect( 130, 478, 490, 16) small: YES]];

    // comment
    [v addSubview: [self caption: NSLocalizedString( @"Comment:", nil) y: 450]];
    NSScrollView *sv = [[[NSScrollView alloc] initWithFrame: NSMakeRect( 130, 356, 490, 114)] autorelease];
    [sv setHasVerticalScroller: YES]; [sv setBorderType: NSBezelBorder];
    commentView = [[[NSTextView alloc] initWithFrame: NSMakeRect( 0, 0, 470, 114)] autorelease];
    [commentView setRichText: NO];
    [commentView setFont: [NSFont systemFontOfSize: [NSFont systemFontSize]]];
    [commentView setAutoresizingMask: NSViewWidthSizable];
    [commentView setString: tcString( [old objectForKey: @"comment"])];
    [sv setDocumentView: commentView];
    [v addSubview: sv];

    // attachments (Paket FM): PDFs dropped into the list or chosen with "Add PDF…"
    attachments = [[NSMutableArray alloc] init];
    NSString *attachNote = @"";
    NSArray *oldAttach = [SekhmetTeachingCase attachmentsOfCase: old];
    if( oldAttach.count && tcString( [previous objectForKey: @"zip"]).length)
    {
        attachTmp = [[NSTemporaryDirectory() stringByAppendingPathComponent: [@"SekhVet-TC-Attachments-" stringByAppendingString: [[NSUUID UUID] UUIDString]]] copy];
        NSArray *got = [SekhmetTeachingCase extractAttachments: oldAttach ofZip: [previous objectForKey: @"zip"] into: attachTmp];
        [attachments addObjectsFromArray: got];
        attachLost = oldAttach.count - got.count;
        if( got.count < oldAttach.count)
            attachNote = [NSString stringWithFormat: NSLocalizedString( @"%lu of the %lu earlier attachments could not be read from the old ZIP.", nil), (unsigned long) (oldAttach.count - got.count), (unsigned long) oldAttach.count];
    }
    [v addSubview: [self caption: NSLocalizedString( @"Attachments:", nil) y: 320]];
    NSScrollView *av = [[[NSScrollView alloc] initWithFrame: NSMakeRect( 130, 246, 330, 94)] autorelease];
    [av setHasVerticalScroller: YES]; [av setBorderType: NSBezelBorder];
    attachTable = [[[NSTableView alloc] initWithFrame: [[av contentView] bounds]] autorelease];
    NSTableColumn *attachColumn = [[[NSTableColumn alloc] initWithIdentifier: @"name"] autorelease];
    [attachColumn setWidth: 310]; [attachColumn setEditable: NO];
    [attachTable addTableColumn: attachColumn];
    [attachTable setHeaderView: nil];
    [attachTable setAllowsMultipleSelection: YES];
    [attachTable setDataSource: self]; [attachTable setDelegate: self];
    [attachTable registerForDraggedTypes: [NSArray arrayWithObject: NSPasteboardTypeFileURL]];
    [attachTable setDraggingDestinationFeedbackStyle: NSTableViewDraggingDestinationFeedbackStyleRegular];
    [av setDocumentView: attachTable];
    [v addSubview: av];
    attachAddButton = [self button: NSLocalizedString( @"Add PDF…", nil) frame: NSMakeRect( 466, 310, 160, 30) action: @selector(chooseAttachments:)];
    [v addSubview: attachAddButton];
    attachRemoveButton = [self button: NSLocalizedString( @"Remove", nil) frame: NSMakeRect( 466, 276, 160, 30) action: @selector(removeAttachments:)];
    [v addSubview: attachRemoveButton];
    [v addSubview: [self label: NSLocalizedString( @"Drag PDFs into the list: a paper, the history … They go into the ZIP (folder “attachments”).", nil) frame: NSMakeRect( 130, 226, 490, 16) small: YES]];

    // report
    [v addSubview: [self caption: NSLocalizedString( @"Report:", nil) y: 200]];
    reportLabel = [self label: @"" frame: NSMakeRect( 130, 200, 330, 20) small: NO];
    [v addSubview: reportLabel];
    reportButton = [self button: NSLocalizedString( @"Add report PDF…", nil) frame: NSMakeRect( 466, 194, 160, 30) action: @selector(chooseReport:)];
    [v addSubview: reportButton];
    reportPath = [tcString( [[collected objectForKey: @"report"] objectForKey: @"path"]) copy];

    // folder
    [v addSubview: [self caption: NSLocalizedString( @"Your folder:", nil) y: 166]];
    folderLabel = [self label: @"" frame: NSMakeRect( 130, 166, 330, 20) small: NO];
    [v addSubview: folderLabel];
    folderButton = [self button: NSLocalizedString( @"Change…", nil) frame: NSMakeRect( 466, 160, 160, 30) action: @selector(chooseFolder:)];
    [v addSubview: folderButton];
    targetLabel = [self label: @"" frame: NSMakeRect( 130, 144, 490, 16) small: YES];   // shows that SekhVet makes <modality>/<region> itself
    [v addSubview: targetLabel];

    progress = [[[NSProgressIndicator alloc] initWithFrame: NSMakeRect( 20, 100, 600, 16)] autorelease];
    [progress setIndeterminate: NO]; [progress setHidden: YES];
    [v addSubview: progress];
    statusLabel = [self label: @"" frame: NSMakeRect( 20, 74, 600, 18) small: YES];
    [v addSubview: statusLabel];
    [statusLabel setStringValue: attachNote];

    // 1.2 (proposal of 30.11., owner's decision 06.12.): the case is stored as it is, not anonymised
    privacyLabel = [self label: NSLocalizedString( @"The case is stored unchanged, with patient and owner data. Share the folder only with authorised colleagues.", nil)
                         frame: NSMakeRect( 20, 12, 376, 34) small: YES];
    [[privacyLabel cell] setLineBreakMode: NSLineBreakByWordWrapping];
    [[privacyLabel cell] setWraps: YES];
    [v addSubview: privacyLabel];

    cancelButton = [self button: NSLocalizedString( @"Cancel", nil) frame: NSMakeRect( 404, 14, 110, 32) action: @selector(cancel:)];
    [cancelButton setKeyEquivalent: @"\033"];
    [v addSubview: cancelButton];
    exportButton = [self button: previous ? NSLocalizedString( @"Update", nil) : NSLocalizedString( @"Export", nil) frame: NSMakeRect( 516, 14, 110, 32) action: @selector(export:)];
    [exportButton setKeyEquivalent: @"\r"];
    [v addSubview: exportButton];

    [self updateLabels];
    return self;
}

- (void) dealloc
{
    [collected release]; [previous release]; [database release]; [categories release];
    [reportPath release]; [root release]; [lastResult release];
    [attachTable setDataSource: nil]; [attachTable setDelegate: nil];
    [attachments release];
    if( attachTmp) [[NSFileManager defaultManager] removeItemAtPath: attachTmp error: NULL];
    [attachTmp release];
    [super dealloc];
}

- (void) fillRegions
{
    NSInteger g = [groupPopup indexOfSelectedItem];
    NSString *was = [regionPopup titleOfSelectedItem];
    [regionPopup removeAllItems];
    [regionPopup addItemWithTitle: NSLocalizedString( @"Choose…", nil)];
    if( g >= 0 && g < (NSInteger) categories.count)
        for( NSString *r in [[categories objectAtIndex: g] objectForKey: @"regions"]) [regionPopup addItemWithTitle: r];
    if( was && [regionPopup itemWithTitle: was]) [regionPopup selectItemWithTitle: was];
}

- (NSString*) region { return [regionPopup indexOfSelectedItem] > 0 ? [regionPopup titleOfSelectedItem] : @""; }
- (NSArray*) keywords
{
    NSArray *tokens = [[keywordField objectValue] isKindOfClass: [NSArray class]] ? [keywordField objectValue] : [NSArray array];
    return [SekhmetTeachingCase keywordsFromText: [tokens componentsJoinedByString: @","]];
}

- (void) updateLabels
{
    NSString *rp = reportPath.length ? [reportPath lastPathComponent] : NSLocalizedString( @"none", nil);
    if( reportPath.length && [[collected objectForKey: @"report"] objectForKey: @"path"] && [reportPath isEqualToString: [[collected objectForKey: @"report"] objectForKey: @"path"]])
        rp = [NSString stringWithFormat: NSLocalizedString( @"%@ (report of the study)", nil), rp];
    [reportLabel setStringValue: rp];
    [reportButton setTitle: reportPath.length ? NSLocalizedString( @"Other PDF…", nil) : NSLocalizedString( @"Add report PDF…", nil)];
    [folderLabel setStringValue: root.length ? root : NSLocalizedString( @"not chosen yet", nil)];
    [folderButton setTitle: root.length ? NSLocalizedString( @"Change…", nil) : NSLocalizedString( @"Choose…", nil)];
    NSString *rel = [SekhmetTeachingCase relativeFolderForGroup: [groupPopup titleOfSelectedItem] region: [self region]];
    NSString *name = [SekhmetTeachingCase zipNameForDate: [[[collected objectForKey: @"objects"] firstObject] date] group: [groupPopup titleOfSelectedItem]
                                                  region: [self region] species: [speciesBox stringValue] breed: [breedField stringValue] keywords: [self keywords]];
    [targetLabel setStringValue: [NSString stringWithFormat: NSLocalizedString( @"SekhVet files it in: %@/%@", nil), rel, name]];
    [exportButton setEnabled: running == NO && root.length > 0 && [self region].length > 0];
    [cancelButton setEnabled: cancelRequested == NO];
    [groupPopup setEnabled: running == NO]; [regionPopup setEnabled: running == NO];
    [attachAddButton setEnabled: running == NO];
    [attachRemoveButton setEnabled: running == NO && [attachTable numberOfSelectedRows] > 0];
}

#pragma mark attachments (Paket FM)

// Adds the PDFs among paths (checked by their first bytes, not the name); the others are named in the status line.
// The same file twice is taken once. Returns how many were added.
- (NSUInteger) addAttachmentPaths:(NSArray*) paths
{
    NSUInteger added = 0;
    NSMutableArray *refused = [NSMutableArray array];
    for( id p in paths)
    {
        NSString *s = [tcString( p) stringByStandardizingPath];
        if( [SekhmetTeachingCase isPDFAtPath: s] == NO) { [refused addObject: s.length ? [s lastPathComponent] : @"?"]; continue; }
        if( [attachments containsObject: s]) continue;
        [attachments addObject: s];
        added++;
    }
    [attachTable reloadData];
    [statusLabel setStringValue: refused.count ? [NSString stringWithFormat: NSLocalizedString( @"Only PDFs can be attached — not taken: %@", nil), [refused componentsJoinedByString: @", "]] : @""];
    if( refused.count) NSBeep();
    [self updateLabels];
    return added;
}

- (NSArray*) filePathsOfDrag:(id <NSDraggingInfo>) info
{
    NSArray *urls = [[info draggingPasteboard] readObjectsForClasses: [NSArray arrayWithObject: [NSURL class]]
                                                              options: [NSDictionary dictionaryWithObject: [NSNumber numberWithBool: YES] forKey: NSPasteboardURLReadingFileURLsOnlyKey]];
    NSMutableArray *r = [NSMutableArray array];
    for( NSURL *u in urls) if( [u isFileURL] && [u path]) [r addObject: [u path]];
    return r;
}

- (NSInteger) numberOfRowsInTableView:(NSTableView*) t { return attachments.count; }
- (id) tableView:(NSTableView*) t objectValueForTableColumn:(NSTableColumn*) c row:(NSInteger) r
{
    return r >= 0 && r < (NSInteger) attachments.count ? [[attachments objectAtIndex: r] lastPathComponent] : nil;
}
- (void) tableViewSelectionDidChange:(NSNotification*) n { [self updateLabels]; }

- (NSDragOperation) tableView:(NSTableView*) t validateDrop:(id <NSDraggingInfo>) info proposedRow:(NSInteger) row proposedDropOperation:(NSTableViewDropOperation) op
{
    if( running) return NSDragOperationNone;
    BOOL anyPDF = NO;
    for( NSString *p in [self filePathsOfDrag: info]) if( [[[p pathExtension] lowercaseString] isEqualToString: @"pdf"]) { anyPDF = YES; break; }
    if( anyPDF == NO) return NSDragOperationNone;
    [t setDropRow: -1 dropOperation: NSTableViewDropOn];   // the whole list lights up
    return NSDragOperationCopy;
}

- (BOOL) tableView:(NSTableView*) t acceptDrop:(id <NSDraggingInfo>) info row:(NSInteger) row dropOperation:(NSTableViewDropOperation) op
{
    if( running) return NO;
    return [self addAttachmentPaths: [self filePathsOfDrag: info]] > 0;
}

- (IBAction) chooseAttachments:(id) sender
{
    NSOpenPanel *op = [NSOpenPanel openPanel];
    [op setAllowedFileTypes: [NSArray arrayWithObject: @"pdf"]];
    [op setAllowsMultipleSelection: YES];
    [op setMessage: NSLocalizedString( @"PDFs that belong to this case: a paper, the history …", nil)];
    [op beginSheetModalForWindow: [self window] completionHandler: ^(NSModalResponse resp) {
        if( resp != NSModalResponseOK) return;
        [self addAttachmentPaths: [[op URLs] valueForKey: @"path"]];
    }];
}

- (IBAction) removeAttachments:(id) sender
{
    NSIndexSet *sel = [attachTable selectedRowIndexes];
    if( running || sel.count == 0 || [sel lastIndex] >= attachments.count) return;
    [attachments removeObjectsAtIndexes: sel];
    [attachTable deselectAll: nil];
    [attachTable reloadData];
    [self updateLabels];
}

- (void) groupChanged:(id) sender { [self fillRegions]; [self updateLabels]; }
- (void) fieldChanged:(id) sender { [self updateLabels]; }
- (void) controlTextDidChange:(NSNotification*) n { [self updateLabels]; }

- (NSArray*) tokenField:(NSTokenField*) tf completionsForSubstring:(NSString*) sub indexOfToken:(NSInteger) i indexOfSelectedItem:(NSInteger*) sel
{
    NSMutableArray *r = [NSMutableArray array];
    for( NSString *k in [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetTeachingCaseKeywordsKey])
        if( [k isKindOfClass: [NSString class]] && [k rangeOfString: sub options: NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch | NSAnchoredSearch].location != NSNotFound) [r addObject: k];
    if( sel) *sel = r.count ? 0 : -1;
    return r;
}

- (IBAction) chooseReport:(id) sender
{
    NSOpenPanel *op = [NSOpenPanel openPanel];
    [op setAllowedFileTypes: [NSArray arrayWithObjects: @"pdf", @"pages", @"docx", @"doc", @"rtf", @"odt", nil]];
    [op setMessage: NSLocalizedString( @"The report for this teaching case (PDF, Pages or Word).", nil)];
    [op beginSheetModalForWindow: [self window] completionHandler: ^(NSModalResponse resp) {
        if( resp != NSModalResponseOK) return;
        [reportPath release];
        reportPath = [[[op URL] path] copy];
        [self updateLabels];
    }];
}

- (IBAction) chooseFolder:(id) sender
{
    NSOpenPanel *op = [NSOpenPanel openPanel];
    [op setCanChooseFiles: NO]; [op setCanChooseDirectories: YES]; [op setCanCreateDirectories: YES];
    [op setMessage: NSLocalizedString( @"Your own teaching case folder (e.g. Teaching Cases/<your name> on the NAS) — not a category folder: SekhVet makes <modality>/<region> inside it.", nil)];
    if( root.length) [op setDirectoryURL: [NSURL fileURLWithPath: root]];
    else if( [[NSFileManager defaultManager] fileExistsAtPath: @"/Volumes/TeachingCases"]) [op setDirectoryURL: [NSURL fileURLWithPath: @"/Volumes/TeachingCases"]];
    [op beginSheetModalForWindow: [self window] completionHandler: ^(NSModalResponse resp) {
        if( resp != NSModalResponseOK) return;
        [root release];
        root = [[[op URL] path] copy];
        [[NSUserDefaults standardUserDefaults] setObject: root forKey: SekhmetTeachingCaseFolderKey];
        [SekhmetTeachingCase rememberVolumeOf: root];
        [self updateLabels];
    }];
}

- (IBAction) cancel:(id) sender
{
    if( running) { cancelRequested = YES; [statusLabel setStringValue: NSLocalizedString( @"Stopping…", nil)]; [self updateLabels]; return; }
    [self closeSheet];
}

- (void) closeSheet
{
    NSWindow *w = [self window];
    if( [w sheetParent]) [[w sheetParent] endSheet: w];
    else
    {
        [w orderOut: nil];
        [sekhmetTeachingCaseCurrent autorelease];
        sekhmetTeachingCaseCurrent = nil;
    }
}

- (void) alert:(NSString*) text info:(NSString*) info
{
    NSAlert *a = [[[NSAlert alloc] init] autorelease];
    [a setMessageText: text];
    if( info) [a setInformativeText: info];
    [a setAlertStyle: NSAlertStyleWarning];
    [a beginSheetModalForWindow: [self window] completionHandler: nil];
}

- (NSDictionary*) values
{
    return [NSDictionary dictionaryWithObjectsAndKeys:
            [groupPopup titleOfSelectedItem] ? : @"", @"group", [self region], @"region",
            [[speciesBox stringValue] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceCharacterSet]], @"species",
            [[breedField stringValue] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceCharacterSet]], @"breed",
            [self keywords], @"keywords", [NSString stringWithString: [commentView string] ? [commentView string] : @""], @"comment",
            root ? root : @"", @"root", reportPath ? reportPath : @"", @"reportPath",
            previous ? [previous objectForKey: @"zip"] : @"", @"replacing",
            [NSArray arrayWithArray: attachments], @"attachments",
            NSFullUserName() ? NSFullUserName() : @"", @"exportedBy", nil];
}

- (IBAction) export:(id) sender
{
    if( running) return;
    if( [[self window] makeFirstResponder: nil] == NO) return;   // commits a token still being typed
    if( [self region].length == 0) { NSBeep(); return; }
    if( attachLost > 0)   // Paket FM: never drop attachments of the old ZIP without asking
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"Earlier attachments could not be read.", nil)];
        [a setInformativeText: [NSString stringWithFormat: NSLocalizedString( @"%lu attachment(s) of the old ZIP could not be unpacked. Updating now drops them from the case.", nil), (unsigned long) attachLost]];
        [a addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Update Anyway", nil)];
        [a setAlertStyle: NSAlertStyleWarning];
        [a beginSheetModalForWindow: [self window] completionHandler: ^(NSModalResponse resp) {
            if( resp != NSAlertSecondButtonReturn) return;
            attachLost = 0;
            dispatch_async( dispatch_get_main_queue(), ^{ [self export: nil]; });
        }];
        return;
    }
    NSDictionary *v = [self values];
    [statusLabel setStringValue: reportPath.length ? NSLocalizedString( @"Making the report PDF…", nil) : @""];
    [statusLabel display];
    NSString *err = nil;
    NSDictionary *job = [SekhmetTeachingCase prepareJobFor: collected values: v error: &err];
    if( job == nil) { [statusLabel setStringValue: @""]; [self alert: NSLocalizedString( @"The teaching case was not saved.", nil) info: err]; return; }
    [collected setObject: v forKey: @"values"];
    running = YES; cancelRequested = NO;
    [progress setMinValue: 0]; [progress setMaxValue: [[job objectForKey: @"entries"] count]]; [progress setDoubleValue: 0]; [progress setHidden: NO];
    [statusLabel setStringValue: NSLocalizedString( @"Writing the ZIP…", nil)];
    [self updateLabels];
    [NSThread detachNewThreadSelector: @selector(exportThread:) toTarget: self withObject: job];   // retains self and job
}

- (void) exportThread:(NSDictionary*) job
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    [[NSThread currentThread] setName: NSLocalizedString( @"Teaching Case", nil)];
    NSDictionary *r = nil;
    @try
    {
        r = [SekhmetTeachingCase writeCase: job progress: ^(NSUInteger done, NSUInteger total) {
            if( done % 20 && done != total) return;
            dispatch_async( dispatch_get_main_queue(), ^{
                [progress setDoubleValue: done];
                [statusLabel setStringValue: done == total ? NSLocalizedString( @"Checking the ZIP…", nil)
                                                           : [NSString stringWithFormat: NSLocalizedString( @"%lu of %lu files", nil), (unsigned long) done, (unsigned long) total]];
            });
        } cancel: &cancelRequested];
    }
    @catch( NSException *e)
    {
        r = [NSDictionary dictionaryWithObjectsAndKeys: @"error", @"status", [e reason] ? [e reason] : @"error", @"message", nil];
    }
    [self performSelectorOnMainThread: @selector(exportFinished:) withObject: r waitUntilDone: NO];
    [pool release];
}

- (void) exportFinished:(NSDictionary*) r
{
    running = NO;
    [lastResult release]; lastResult = [r retain];
    [progress setHidden: YES];
    NSString *status = [r objectForKey: @"status"];
    if( [status isEqualToString: @"ok"])
    {
        NSDictionary *v = [collected objectForKey: @"values"];
        NSArray *uids = [[collected objectForKey: @"studies"] valueForKey: @"uid"];
        [SekhmetTeachingCase rememberZip: [r objectForKey: @"zip"] forUIDs: uids];
        [SekhmetTeachingCase rememberVolumeOf: root];
        NSString *marker = [SekhmetTeachingCase markerForGroup: [v objectForKey: @"group"] region: [v objectForKey: @"region"] species: [v objectForKey: @"species"]
                                                         breed: [v objectForKey: @"breed"] keywords: [v objectForKey: @"keywords"]];
        [SekhmetTeachingCase markStudies: [collected objectForKey: @"objects"] marker: marker database: database];
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        [ud setObject: [SekhmetTeachingCase keywordHistory: [ud arrayForKey: SekhmetTeachingCaseKeywordsKey] adding: [v objectForKey: @"keywords"] max: 300] forKey: SekhmetTeachingCaseKeywordsKey];
        NSLog( @"SekhVet Teaching Case: saved %@ (%@ files)", [r objectForKey: @"zip"], [r objectForKey: @"files"]);
        [self closeSheet];
        return;
    }
    [statusLabel setStringValue: @""];
    [self updateLabels];
    if( [status isEqualToString: @"cancelled"]) { [statusLabel setStringValue: NSLocalizedString( @"Stopped. Nothing was saved.", nil)]; return; }
    [self alert: NSLocalizedString( @"The teaching case was not saved.", nil) info: [r objectForKey: @"message"]];
}

// test hook
- (void) debugSetGroup:(NSString*) g region:(NSString*) r species:(NSString*) s keywords:(NSArray*) k comment:(NSString*) c root:(NSString*) folder
{
    if( g && [groupPopup itemWithTitle: g]) { [groupPopup selectItemWithTitle: g]; [self fillRegions]; }
    if( r && [regionPopup itemWithTitle: r]) [regionPopup selectItemWithTitle: r];
    if( s) [speciesBox setStringValue: s];
    if( k) [keywordField setObjectValue: k];
    if( c) [commentView setString: c];
    if( folder) { [root release]; root = [folder copy]; }
    [self updateLabels];
}
- (NSString*) debugRegion { return [self region]; }
- (NSString*) debugGroup { return [groupPopup titleOfSelectedItem]; }
- (NSButton*) debugExportButton { return exportButton; }
- (NSString*) debugPrivacyNote { return [privacyLabel isHidden] || [privacyLabel superview] == nil ? nil : [privacyLabel stringValue]; }
- (NSUInteger) debugAttachmentCount { return attachments.count; }
- (NSUInteger) debugAddAttachments:(NSArray*) paths { return [self addAttachmentPaths: paths]; }

@end

#pragma mark - Entry

@implementation SekhmetTeachingCase (App)

+ (BOOL) isShowing { return sekhmetTeachingCaseCurrent != nil; }

+ (void) showForStudies:(NSArray*) studies window:(NSWindow*) parent
{
    if( sekhmetTeachingCaseCurrent) { [[sekhmetTeachingCaseCurrent window] makeKeyAndOrderFront: nil]; return; }
    NSString *err = nil;
    NSDictionary *c = [self collectStudies: studies error: &err];
    if( c == nil)
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"No teaching case", nil)];
        [a setInformativeText: err];
        [a runModal];
        return;
    }
    [self resolvedRootMounting: YES];   // connects the NAS when the folder is on a share that is not mounted (Tailscale, keychain)
    NSDictionary *previous = [self recordForUIDs: [[c objectForKey: @"studies"] valueForKey: @"uid"]];
    NSUInteger nichtDa = 0;
    NSArray *mitAllen = previous ? [self studiesForUpdate: studies previous: previous database: [[BrowserController currentBrowser] database] notInDatabase: &nichtDa] : nil;
    if( mitAllen && sekhvetTesthaken( "SEKHVET_TEACHING_CASE_TEST") == NULL)   // 1.2 review R2-4: the case holds more studies than selected
    {
        NSUInteger mehr = mitAllen.count - studies.count;
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"This teaching case holds more studies than you selected.", nil)];
        NSString *info = [NSString stringWithFormat: NSLocalizedString( @"%@\n\nAn update writes the case again. Take the other studies of the case along, or keep only the selected ones?", nil), [previous objectForKey: @"zip"]];
        if( nichtDa) info = [info stringByAppendingFormat: @"\n\n%@", [NSString stringWithFormat: NSLocalizedString( @"%lu of them are not in this database and would drop out of the case either way.", nil), (unsigned long) nichtDa]];
        [a setInformativeText: info];
        if( mehr) [a addButtonWithTitle: [NSString stringWithFormat: NSLocalizedString( @"Take %lu More Along…", nil), (unsigned long) mehr]];
        [a addButtonWithTitle: NSLocalizedString( @"Only the Selected…", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
        NSModalResponse w = [a runModal];
        if( mehr && w == NSAlertFirstButtonReturn)
        {
            NSDictionary *c2 = [self collectStudies: mitAllen error: &err];
            if( c2 == nil)   // e.g. the studies no longer share one patient ID: say so instead of writing only the selection
            {
                NSAlert *f = [[[NSAlert alloc] init] autorelease];
                [f setMessageText: NSLocalizedString( @"The other studies cannot be taken along.", nil)];
                [f setInformativeText: err ? : @""];
                [f runModal];
                return;
            }
            c = c2;
        }
        else if( w != (mehr ? NSAlertSecondButtonReturn : NSAlertFirstButtonReturn)) return;
    }
    else if( previous && parent && sekhvetTesthaken( "SEKHVET_TEACHING_CASE_TEST") == NULL)
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"This study is already a teaching case.", nil)];
        [a setInformativeText: [NSString stringWithFormat: NSLocalizedString( @"%@\n\nUpdate it? The ZIP is written again with what you enter now.", nil), [previous objectForKey: @"zip"]]];
        [a addButtonWithTitle: NSLocalizedString( @"Update…", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
        if( [a runModal] != NSAlertFirstButtonReturn) return;
    }
    sekhmetTeachingCaseCurrent = [[SekhmetTeachingCaseWindow alloc] initWithCollected: c previous: previous database: [[BrowserController currentBrowser] database]];
    if( parent)
    {
        [parent beginSheet: [sekhmetTeachingCaseCurrent window] completionHandler: ^(NSModalResponse r) {
            [[sekhmetTeachingCaseCurrent window] orderOut: nil];
            [sekhmetTeachingCaseCurrent autorelease];
            sekhmetTeachingCaseCurrent = nil;
        }];
    }
    else
    {
        [[sekhmetTeachingCaseCurrent window] center];
        [sekhmetTeachingCaseCurrent showWindow: nil];
    }
}

#pragma mark test hook

static NSArray* tcTestStudies( DicomDatabase *db, NSString *pid)
{
    return [db objectsForEntity: db.studyEntity predicate: [NSPredicate predicateWithFormat: @"patientID == %@", pid]];
}

static void tcSpin( NSTimeInterval s)
{
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow: s];
    while( [end timeIntervalSinceNow] > 0) [[NSRunLoop currentRunLoop] runMode: NSDefaultRunLoopMode beforeDate: [NSDate dateWithTimeIntervalSinceNow: 0.05]];
}

static BOOL tcWaitClosed( NSTimeInterval timeout)
{
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow: timeout];
    while( [SekhmetTeachingCase isShowing] && [end timeIntervalSinceNow] > 0)
    {
        [[NSRunLoop currentRunLoop] runMode: NSDefaultRunLoopMode beforeDate: [NSDate dateWithTimeIntervalSinceNow: 0.1]];
        NSWindow *w = [sekhmetTeachingCaseCurrent window], *a = [w attachedSheet];
        if( a)
        {
            NSMutableArray *texte = [NSMutableArray array];   // what the alert says (its text fields)
            NSMutableArray *offen = [NSMutableArray arrayWithObject: [a contentView]];
            while( offen.count)
            {
                NSView *x = [offen lastObject]; [offen removeLastObject];
                if( [x isKindOfClass: [NSTextField class]] && [[(NSTextField*) x stringValue] length]) [texte addObject: [(NSTextField*) x stringValue]];
                [offen addObjectsFromArray: [x subviews]];
            }
            NSLog( @"Teaching-Case-Test alert on the dialog: %@", [texte componentsJoinedByString: @" / "]);
            [w endSheet: a returnCode: NSAlertFirstButtonReturn];
            return NO;
        }
    }
    return [SekhmetTeachingCase isShowing] == NO;
}

static NSUInteger tcZipEntries( NSString *zip, NSString *mustContain, BOOL *contains)
{
    NSTask *t = [[[NSTask alloc] init] autorelease];
    NSPipe *p = [NSPipe pipe];
    [t setLaunchPath: @"/usr/bin/zipinfo"]; [t setArguments: [NSArray arrayWithObjects: @"-1", zip, nil]];
    [t setStandardOutput: p]; [t setStandardError: [NSFileHandle fileHandleWithNullDevice]];
    @try { [t launch]; } @catch( NSException *e) { return 0; }
    NSData *d = [[p fileHandleForReading] readDataToEndOfFile];
    [t waitUntilExit];
    NSUInteger n = 0;
    if( contains) *contains = NO;
    NSString *text = [[[NSString alloc] initWithData: d encoding: NSUTF8StringEncoding] autorelease];
    if( text == nil) text = [[[NSString alloc] initWithData: d encoding: NSISOLatin1StringEncoding] autorelease];   // zipinfo: umlauts not always UTF-8
    for( NSString *l in [text componentsSeparatedByString: @"\n"])
    {
        if( l.length == 0) continue;
        n++;
        if( contains && mustContain && [l isEqualToString: mustContain]) *contains = YES;
    }
    return n;
}

// SEKHVET_TEACHING_CASE_TEST=<work folder>; SEKHVET_TEACHING_CASE_PID (a small study, e.g. DX), _PID2 (a second patient with a CT),
// _PID3 (a patient with two or more studies).
// Writes only into the work folder (cases + local record). comment3 of the test studies is put back at the end; the smart album
// is removed again when the test made it.
+ (void) debugTestFromEnvironment
{
    const char *w = sekhvetTesthaken( "SEKHVET_TEACHING_CASE_TEST");
    if( w == NULL) return;
    NSString *dir = [NSString stringWithUTF8String: w];
    const char *p1 = sekhvetTesthaken( "SEKHVET_TEACHING_CASE_PID"), *p2 = sekhvetTesthaken( "SEKHVET_TEACHING_CASE_PID2");
    NSString *pid = p1 ? [NSString stringWithUTF8String: p1] : @"", *pid2 = p2 ? [NSString stringWithUTF8String: p2] : @"";
    NSFileManager *fm = [NSFileManager defaultManager];
    DicomDatabase *db = [[BrowserController currentBrowser] database];
    NSString *rootDir = [dir stringByAppendingPathComponent: @"TeachingCases/Tester"];
    [fm createDirectoryAtPath: rootDir withIntermediateDirectories: YES attributes: nil error: NULL];
    tcRecordFolderTest = [[dir stringByAppendingPathComponent: @"record"] retain];
    int ok = 0, n = 0;
    #define PRUEFE( name, bedingung) do { n++; BOOL b_ = (bedingung); if( b_) ok++; NSLog( @"Teaching-Case-Test %@ %@", b_ ? @"ok  " : @"FAIL", name); } while( 0)

    NSArray *s1 = tcTestStudies( db, pid), *s2 = tcTestStudies( db, pid2);
    NSMutableDictionary *saved = [NSMutableDictionary dictionary];   // comment3 to put back
    for( DicomStudy *st in [s1 arrayByAddingObjectsFromArray: s2]) [saved setObject: [st comment3] ? [st comment3] : [NSNull null] forKey: [st objectID]];
    BOOL albumBefore = NO;
    for( DicomAlbum *a in [db albums]) if( [[a name] isEqualToString: SekhmetTeachingCaseAlbum]) albumBefore = YES;
    PRUEFE( @"1 test studies there", s1.count > 0 && s2.count > 0);

    // 2 two patients at once are refused
    NSString *err = nil;
    PRUEFE( @"2 two patients -> no case", [self collectStudies: [s1 arrayByAddingObjectsFromArray: s2] error: &err] == nil && [err rangeOfString: @"one patient"].location != NSNotFound);

    // 3 collect the small study
    NSDictionary *c1 = [self collectStudies: s1 error: &err];
    NSArray *entries = [c1 objectForKey: @"entries"];
    PRUEFE( ([NSString stringWithFormat: @"3 collected: %@ | group %@ | region '%@' | species '%@' | breed '%@'", [c1 objectForKey: @"summary"], [c1 objectForKey: @"group"], [c1 objectForKey: @"regionText"], [c1 objectForKey: @"species"], [c1 objectForKey: @"breed"]]),
            c1 && entries.count > 0 && [[c1 objectForKey: @"group"] length] > 0);

    // 4 export through the core into the test folder
    NSDictionary *v = [NSDictionary dictionaryWithObjectsAndKeys: [c1 objectForKey: @"group"], @"group", @"Other", @"region", @"Dog", @"species", @"Testrasse", @"breed",
                       [NSArray arrayWithObjects: @"Testwort Eins", @"zwei", nil], @"keywords", @"Kommentar mit Umlaut äöü\nzweite Zeile", @"comment",
                       rootDir, @"root", @"", @"reportPath", @"", @"replacing", @"Tester", @"exportedBy", nil];
    NSDictionary *job = [self prepareJobFor: c1 values: v error: &err];
    BOOL cancel = NO;
    NSDictionary *r = job ? [self writeCase: job progress: nil cancel: &cancel] : nil;
    NSString *zip = [r objectForKey: @"zip"];
    BOOL hasJson = NO;
    NSUInteger inZip = zip ? tcZipEntries( zip, @"case.json", &hasJson) : 0;
    PRUEFE( ([NSString stringWithFormat: @"4 ZIP written: %@ | %lu entries (images %lu + 2)", [zip lastPathComponent], (unsigned long) inZip, (unsigned long) entries.count]),
            [[r objectForKey: @"status"] isEqualToString: @"ok"] && inZip == entries.count + 2 && hasJson);
    PRUEFE( @"5 ZIP sits in <root>/<group>/Other/", [[zip stringByDeletingLastPathComponent] isEqualToString: [rootDir stringByAppendingPathComponent: [self relativeFolderForGroup: [c1 objectForKey: @"group"] region: @"Other"]]]);
    NSDictionary *side = [self caseFromJSON: [NSData dataWithContentsOfFile: [zip stringByAppendingPathExtension: @"json"]]];
    PRUEFE( @"6 sidecar .json: keywords + study UID", [[side objectForKey: @"keywords"] containsObject: @"Testwort Eins"] && [[self studyUIDsOfCase: side] containsObject: [[s1 firstObject] studyInstanceUID]]);
    PRUEFE( @"7 no .part left", [fm fileExistsAtPath: [zip stringByAppendingPathExtension: @"part"]] == NO);

    // 8 mark: comment3 + smart album
    [self rememberZip: zip forUIDs: [[c1 objectForKey: @"studies"] valueForKey: @"uid"]];
    NSString *marker = [self markerForGroup: [c1 objectForKey: @"group"] region: @"Other" species: @"Dog" breed: @"Testrasse" keywords: [v objectForKey: @"keywords"]];
    [self markStudies: s1 marker: marker database: db];
    DicomAlbum *album = nil;
    for( DicomAlbum *a in [db albums]) if( [[a name] isEqualToString: SekhmetTeachingCaseAlbum]) album = a;
    NSArray *inAlbum = album ? [db objectsForEntity: db.studyEntity predicate: [NSPredicate predicateWithFormat: album.predicateString]] : nil;
    PRUEFE( ([NSString stringWithFormat: @"8 marked: '%@', smart album has the study", [[s1 firstObject] comment3]]), [[[s1 firstObject] comment3] isEqualToString: marker] && [inAlbum containsObject: [s1 firstObject]]);

    // 9 the user's own comment3 is never replaced
    DicomStudy *other = [s2 firstObject];
    [other setComment3: @"meine eigene Notiz"];
    [self markStudies: [NSArray arrayWithObject: other] marker: @"TC: X" database: db];
    PRUEFE( @"9 own comment 3 stays", [[other comment3] isEqualToString: @"meine eigene Notiz"]);

    // 10 record finds the case again; update with another category moves it, old ZIP + json gone, no second ZIP
    NSDictionary *prev = [self recordForUIDs: [[c1 objectForKey: @"studies"] valueForKey: @"uid"]];
    PRUEFE( @"10 local record finds the case + its keywords", [[prev objectForKey: @"zip"] isEqualToString: zip] && [[[prev objectForKey: @"case"] objectForKey: @"keywords"] count] == 2);
    NSArray *regions1 = nil;
    for( NSDictionary *g in [self defaultCategories]) if( [[g objectForKey: @"group"] isEqualToString: [c1 objectForKey: @"group"]]) regions1 = [g objectForKey: @"regions"];
    NSMutableDictionary *v2 = [NSMutableDictionary dictionaryWithDictionary: v];
    [v2 setObject: [regions1 firstObject] ? [regions1 firstObject] : @"Other" forKey: @"region"];
    [v2 setObject: zip forKey: @"replacing"];
    NSDictionary *r2 = [self writeCase: [self prepareJobFor: c1 values: v2 error: &err] progress: nil cancel: &cancel];
    NSString *zip2 = [r2 objectForKey: @"zip"];
    PRUEFE( ([NSString stringWithFormat: @"11 update moved the case to %@, old ZIP and .json gone", [[zip2 stringByDeletingLastPathComponent] lastPathComponent]]),
            [[r2 objectForKey: @"status"] isEqualToString: @"ok"] && [fm fileExistsAtPath: zip2] && [fm fileExistsAtPath: zip] == NO && [fm fileExistsAtPath: [zip stringByAppendingPathExtension: @"json"]] == NO);
    [self rememberZip: zip2 forUIDs: [[c1 objectForKey: @"studies"] valueForKey: @"uid"]];

    // 12 positive control: a missing source file -> incomplete, nothing left, no mark
    NSString *fake = [dir stringByAppendingPathComponent: @"gone.dcm"];
    NSMutableDictionary *broken = [NSMutableDictionary dictionaryWithDictionary: [self prepareJobFor: c1 values: v error: &err]];
    NSMutableArray *be = [NSMutableArray arrayWithArray: [broken objectForKey: @"entries"]];
    [be addObject: [NSDictionary dictionaryWithObjectsAndKeys: fake, @"src", @"DICOM/S999 Gone/IM0001.dcm", @"name", nil]];
    [broken setObject: be forKey: @"entries"];
    NSDictionary *r3 = [self writeCase: broken progress: nil cancel: &cancel];
    PRUEFE( ([NSString stringWithFormat: @"12 missing file -> %@: %@", [r3 objectForKey: @"status"], [r3 objectForKey: @"message"]]),
            [[r3 objectForKey: @"status"] isEqualToString: @"incomplete"] && [fm fileExistsAtPath: [r3 objectForKey: @"zip"]] == NO && [fm fileExistsAtPath: [[r3 objectForKey: @"zip"] stringByAppendingPathExtension: @"part"]] == NO);

    // 13 folder on a disk that is not there -> clear message, nothing made under /Volumes
    NSMutableDictionary *v3 = [NSMutableDictionary dictionaryWithDictionary: v];
    [v3 setObject: @"/Volumes/SekhVetNoSuchDisk/TeachingCases/Tester" forKey: @"root"];
    err = nil;
    PRUEFE( ([NSString stringWithFormat: @"13 disk missing -> %@", err]), [self prepareJobFor: c1 values: v3 error: &err] == nil && err.length && [fm fileExistsAtPath: @"/Volumes/SekhVetNoSuchDisk"] == NO);

    // 14-16 the real dialog with the CT patient: region proposed, fields set, Export button, sheet closes, case + mark there
    [self showForStudies: s2 window: nil];
    tcSpin( 0.5);
    SekhmetTeachingCaseWindow *win = sekhmetTeachingCaseCurrent;
    PRUEFE( ([NSString stringWithFormat: @"14 dialog open: group %@, region proposed '%@'", [win debugGroup], [win debugRegion]]), win != nil && [[win debugGroup] length] > 0);
    [other setComment3: [saved objectForKey: [other objectID]] == [NSNull null] ? nil : [saved objectForKey: [other objectID]]];
    [win debugSetGroup: nil region: [[win debugRegion] length] ? nil : @"Other" species: @"Cat" keywords: [NSArray arrayWithObject: @"Dialogtest"] comment: @"aus dem Dialog" root: rootDir];
    PRUEFE( ([NSString stringWithFormat: @"14a privacy note in the dialog: %@", [win debugPrivacyNote] ? : @"-"]), [win debugPrivacyNote] != nil && [[win debugPrivacyNote] rangeOfString: @"authorised colleagues"].location != NSNotFound);   // nil: no label
    PRUEFE( @"15 Export enabled", [[win debugExportButton] isEnabled]);
    [[win debugExportButton] performClick: nil];
    BOOL closed = tcWaitClosed( 600);
    NSDictionary *pr = [self recordForUIDs: [NSArray arrayWithObject: [[s2 firstObject] studyInstanceUID]]];
    PRUEFE( ([NSString stringWithFormat: @"16 dialog closed, case %@, marker '%@'", [[pr objectForKey: @"zip"] lastPathComponent], [[s2 firstObject] comment3]]),
            closed && pr && [[[s2 firstObject] comment3] hasPrefix: @"TC: "] && [[[s2 firstObject] comment3] rangeOfString: @"Dialogtest"].location != NSNotFound);

    // 18-21 several studies of one patient + a chosen report: PDF as it is, RTF as PDF + original (SEKHVET_TEACHING_CASE_PID3)
    const char *p3 = sekhvetTesthaken( "SEKHVET_TEACHING_CASE_PID3");
    NSArray *s3 = p3 ? tcTestStudies( db, [NSString stringWithUTF8String: p3]) : [NSArray array];
    for( DicomStudy *st in s3) [saved setObject: [st comment3] ? [st comment3] : [NSNull null] forKey: [st objectID]];
    NSDictionary *c3 = s3.count ? [self collectStudies: s3 error: &err] : nil;
    NSArray *names3 = [[c3 objectForKey: @"entries"] valueForKey: @"name"];
    BOOL two = NO;
    for( NSString *nm in names3) if( [nm hasPrefix: @"DICOM/02 "]) two = YES;
    PRUEFE( ([NSString stringWithFormat: @"18 %lu studies of one patient -> one case, study folders 01/02 (%@)", (unsigned long) s3.count, [names3 firstObject]]), s3.count >= 2 && [[c3 objectForKey: @"studies"] count] == s3.count && two);
    // 1.2 review R2-4: updating with one study of a multi-study case finds the others (here: 2 in the DB, 1 not)
    if( s3.count >= 2)
    {
        NSDictionary *altFall = @{ @"zip": @"/x.zip", @"case": @{ @"studies": @[ @{ @"uid": [[s3 objectAtIndex: 0] studyInstanceUID]}, @{ @"uid": [[s3 objectAtIndex: 1] studyInstanceUID]}, @{ @"uid": @"1.2.826.0.1.3680043.2.1125.999.1"}]}};
        NSUInteger nd = 99, nd2 = 99;
        NSArray *mit = [self studiesForUpdate: @[ [s3 objectAtIndex: 0]] previous: altFall database: db notInDatabase: &nd];
        NSArray *ohne = [self studiesForUpdate: [s3 subarrayWithRange: NSMakeRange( 0, 2)] previous: @{ @"case": @{ @"studies": @[ @{ @"uid": [[s3 objectAtIndex: 0] studyInstanceUID]}]}} database: db notInDatabase: &nd2];
        PRUEFE( ([NSString stringWithFormat: @"18a update with 1 of 3 studies: %lu to write, %lu not in the DB; nothing missing -> %@", (unsigned long) mit.count, (unsigned long) nd, ohne ? @"asks" : @"no question"]),
                mit.count == 2 && [mit objectAtIndex: 1] == [s3 objectAtIndex: 1] && nd == 1 && ohne == nil && nd2 == 0);
    }
    NSTextView *tv = [[[NSTextView alloc] initWithFrame: NSMakeRect( 0, 0, 400, 200)] autorelease];
    [tv setString: @"Testbefund Lehrfall"];
    NSString *pdfIn = [dir stringByAppendingPathComponent: @"befund-test.pdf"], *rtfIn = [dir stringByAppendingPathComponent: @"befund-test.rtf"];
    [[tv dataWithPDFInsideRect: [tv bounds]] writeToFile: pdfIn atomically: YES];
    [[[[[NSAttributedString alloc] initWithString: @"Testbefund RTF"] autorelease] RTFFromRange: NSMakeRange( 0, 14) documentAttributes: @{}] writeToFile: rtfIn atomically: YES];
    NSMutableDictionary *v4 = [NSMutableDictionary dictionaryWithDictionary: v];
    [v4 setObject: pdfIn forKey: @"reportPath"];
    NSDictionary *r4 = c3 ? [self writeCase: [self prepareJobFor: c3 values: v4 error: &err] progress: nil cancel: &cancel] : nil;
    BOOL hasPdf = NO;
    NSUInteger n4 = [r4 objectForKey: @"zip"] ? tcZipEntries( [r4 objectForKey: @"zip"], @"report/report.pdf", &hasPdf) : 0;
    NSDictionary *side4 = [self caseFromJSON: [NSData dataWithContentsOfFile: [[r4 objectForKey: @"zip"] stringByAppendingPathExtension: @"json"]]];
    PRUEFE( ([NSString stringWithFormat: @"19 chosen PDF report in the ZIP: %lu entries (images %lu + 3), sidecar report %@, studies %lu", (unsigned long) n4, (unsigned long) [[c3 objectForKey: @"entries"] count], [side4 objectForKey: @"report"], (unsigned long) [[side4 objectForKey: @"studies"] count]]),
            [[r4 objectForKey: @"status"] isEqualToString: @"ok"] && hasPdf && n4 == [[c3 objectForKey: @"entries"] count] + 3 && [[side4 objectForKey: @"report"] isEqual: @[ @"report/report.pdf"]] && [[side4 objectForKey: @"studies"] count] == s3.count);
    [v4 setObject: rtfIn forKey: @"reportPath"];
    [v4 setObject: [r4 objectForKey: @"zip"] ? [r4 objectForKey: @"zip"] : @"" forKey: @"replacing"];
    NSDictionary *r5 = c3 ? [self writeCase: [self prepareJobFor: c3 values: v4 error: &err] progress: nil cancel: &cancel] : nil;
    BOOL hasRtf = NO, hasPdf5 = NO;
    NSUInteger n5 = [r5 objectForKey: @"zip"] ? tcZipEntries( [r5 objectForKey: @"zip"], @"report/report.rtf", &hasRtf) : 0;
    tcZipEntries( [r5 objectForKey: @"zip"], @"report/report.pdf", &hasPdf5);
    PRUEFE( ([NSString stringWithFormat: @"20 RTF report -> PDF made + original: %lu entries", (unsigned long) n5]), [[r5 objectForKey: @"status"] isEqualToString: @"ok"] && hasRtf && hasPdf5 && n5 == [[c3 objectForKey: @"entries"] count] + 4);
    PRUEFE( @"21 same name replaced in place, one ZIP", [[r5 objectForKey: @"zip"] isEqualToString: [r4 objectForKey: @"zip"]] && [fm fileExistsAtPath: [r5 objectForKey: @"zip"]]);

    // 23-28 Paket FM: attachments. A file that is no PDF stops the export (knockout); two PDFs of the same name both go in;
    // the old ZIP's attachments are unpacked again; the dialog on update takes them over, a dropped PDF joins, an RTF is refused.
    NSString *sub = [dir stringByAppendingPathComponent: @"zweiter"];
    [fm createDirectoryAtPath: sub withIntermediateDirectories: YES attributes: nil error: NULL];
    NSString *pdfSame = [sub stringByAppendingPathComponent: @"befund-test.pdf"], *fakePdf = [dir stringByAppendingPathComponent: @"kein-pdf.pdf"];
    [fm copyItemAtPath: pdfIn toPath: pdfSame error: NULL];
    [@"<html>kein PDF</html>" writeToFile: fakePdf atomically: YES encoding: NSUTF8StringEncoding error: NULL];
    NSMutableDictionary *v6 = [NSMutableDictionary dictionaryWithDictionary: v];
    [v6 setObject: [NSArray arrayWithObjects: pdfIn, fakePdf, nil] forKey: @"attachments"];
    err = nil;
    NSDictionary *job6 = c1 ? [self prepareJobFor: c1 values: v6 error: &err] : nil;
    PRUEFE( ([NSString stringWithFormat: @"23 not a PDF as attachment -> no export: %@", err]), job6 == nil && [err rangeOfString: @"kein-pdf.pdf"].location != NSNotFound);
    [v6 setObject: [NSArray arrayWithObjects: pdfIn, pdfSame, nil] forKey: @"attachments"];
    [v6 setObject: [r2 objectForKey: @"zip"] ? [r2 objectForKey: @"zip"] : @"" forKey: @"replacing"];
    NSDictionary *r6 = c1 ? [self writeCase: [self prepareJobFor: c1 values: v6 error: &err] progress: nil cancel: &cancel] : nil;
    NSString *zip6 = [r6 objectForKey: @"zip"];
    BOOL hasA1 = NO, hasA2 = NO;
    NSUInteger n6 = zip6 ? tcZipEntries( zip6, @"attachments/befund-test.pdf", &hasA1) : 0;
    tcZipEntries( zip6, @"attachments/befund-test 2.pdf", &hasA2);
    NSDictionary *side6 = [self caseFromJSON: [NSData dataWithContentsOfFile: [zip6 stringByAppendingPathExtension: @"json"]]];
    NSTask *cat = [[[NSTask alloc] init] autorelease];
    NSPipe *catPipe = [NSPipe pipe];
    [cat setLaunchPath: @"/usr/bin/unzip"]; [cat setArguments: [NSArray arrayWithObjects: @"-p", zip6 ? zip6 : @"", @"comments.txt", nil]];
    [cat setStandardOutput: catPipe]; [cat setStandardError: [NSFileHandle fileHandleWithNullDevice]];
    NSString *txt6 = @"";
    @try { [cat launch]; txt6 = [[[NSString alloc] initWithData: [[catPipe fileHandleForReading] readDataToEndOfFile] encoding: NSUTF8StringEncoding] autorelease]; [cat waitUntilExit]; } @catch( NSException *e) {}
    PRUEFE( ([NSString stringWithFormat: @"24 two PDFs of one name -> both in the ZIP (%lu entries = images %lu + 4), sidecar %@", (unsigned long) n6, (unsigned long) entries.count, [[side6 objectForKey: @"attachments"] componentsJoinedByString: @" | "]]),
            [[r6 objectForKey: @"status"] isEqualToString: @"ok"] && hasA1 && hasA2 && n6 == entries.count + 4
            && [[side6 objectForKey: @"attachments"] isEqual: (@[ @"attachments/befund-test.pdf", @"attachments/befund-test 2.pdf"])]);
    PRUEFE( @"25 comments.txt names the attachments", [txt6 rangeOfString: @"Attachments: befund-test.pdf, befund-test 2.pdf\n"].location != NSNotFound);
    NSString *outA = [dir stringByAppendingPathComponent: @"anhaenge-aus"];
    NSArray *ex6 = [self extractAttachments: [side6 objectForKey: @"attachments"] ofZip: zip6 into: outA];
    PRUEFE( ([NSString stringWithFormat: @"26 attachments unpacked again: %lu PDFs", (unsigned long) ex6.count]),
            ex6.count == 2 && [self isPDFAtPath: [ex6 firstObject]] && [[NSData dataWithContentsOfFile: [ex6 firstObject]] isEqual: [NSData dataWithContentsOfFile: pdfIn]]);
    [self rememberZip: zip6 forUIDs: [[c1 objectForKey: @"studies"] valueForKey: @"uid"]];
    // the dialog on update: the 2 old attachments are in the list; an RTF is refused, a new PDF joins; Update writes 3
    [self showForStudies: s1 window: nil];
    tcSpin( 0.5);
    SekhmetTeachingCaseWindow *win6 = sekhmetTeachingCaseCurrent;
    NSUInteger before6 = [win6 debugAttachmentCount];
    NSString *pdfNew = [dir stringByAppendingPathComponent: @"Paper Müller – Bällchen 2024.pdf"];   // umlauts + en dash through unzip
    [fm copyItemAtPath: pdfIn toPath: pdfNew error: NULL];
    NSUInteger added6 = [win6 debugAddAttachments: [NSArray arrayWithObjects: rtfIn, pdfNew, pdfNew, nil]];
    PRUEFE( ([NSString stringWithFormat: @"27 dialog on update: %lu old attachments, drop adds %lu (RTF refused, double once)", (unsigned long) before6, (unsigned long) added6]),
            win6 != nil && before6 == 2 && added6 == 1 && [win6 debugAttachmentCount] == 3);
    [win6 debugSetGroup: nil region: [[win6 debugRegion] length] ? nil : @"Other" species: nil keywords: nil comment: nil root: rootDir];
    [[win6 debugExportButton] performClick: nil];
    BOOL closed6 = tcWaitClosed( 600);
    NSDictionary *pr6 = [self recordForUIDs: [[c1 objectForKey: @"studies"] valueForKey: @"uid"]];
    NSArray *att6 = [self attachmentsOfCase: [pr6 objectForKey: @"case"]];
    BOOL hasPaper = [att6 containsObject: @"attachments/Paper Müller – Bällchen 2024.pdf"];   // the ZIP itself: check 29 unpacks it
    NSArray *ex7 = [pr6 objectForKey: @"zip"] ? [self extractAttachments: att6 ofZip: [pr6 objectForKey: @"zip"] into: [dir stringByAppendingPathComponent: @"anhaenge-aus-2"]] : nil;
    PRUEFE( ([NSString stringWithFormat: @"28 updated case keeps the old + the new attachment: %@", [att6 componentsJoinedByString: @" | "]]), closed6 && att6.count == 3 && hasPaper);
    PRUEFE( ([NSString stringWithFormat: @"29 umlaut name unpacked again: %lu of 3", (unsigned long) ex7.count]), ex7.count == 3);

    // put back
    for( DicomStudy *st in [[s1 arrayByAddingObjectsFromArray: s2] arrayByAddingObjectsFromArray: s3])
    {
        id o = [saved objectForKey: [st objectID]];
        [st setComment3: o == [NSNull null] ? nil : o];
    }
    if( albumBefore == NO) for( DicomAlbum *a in [db albums]) if( [[a name] isEqualToString: SekhmetTeachingCaseAlbum]) [[db managedObjectContext] deleteObject: a];
    [db save: nil];
    [[BrowserController currentBrowser] refreshAlbums];
    BOOL back = YES;
    for( DicomStudy *st in [[s1 arrayByAddingObjectsFromArray: s2] arrayByAddingObjectsFromArray: s3])
    {
        id o = [saved objectForKey: [st objectID]];
        if( (o == [NSNull null] && [[st comment3] length]) || (o != [NSNull null] && [[st comment3] isEqualToString: o] == NO)) back = NO;
    }
    PRUEFE( @"22 comment 3 of the test studies put back", back);

    NSLog( @"Teaching-Case-Test ERGEBNIS %d/%d", ok, n);
    [[NSString stringWithFormat: @"%d/%d\n", ok, n] writeToFile: [dir stringByAppendingPathComponent: @"ergebnis.txt"] atomically: YES encoding: NSUTF8StringEncoding error: NULL];
    #undef PRUEFE
}

@end
