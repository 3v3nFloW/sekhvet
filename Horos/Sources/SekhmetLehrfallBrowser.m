/*=========================================================================
 SekhVet Paket FL — the teaching case browser. See header. MRC (no ARC), like the rest of the fork.
 ============================================================================*/

#import "SekhmetLehrfallBrowser.h"

static NSString* lbStr( id o) { return [o isKindOfClass: [NSString class]] ? o : @""; }
static NSString* lbNorm( NSString *s) { return [[lbStr( s) stringByFoldingWithOptions: NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch locale: nil] lowercaseString]; }
static NSString* lbVerbinde( NSArray *teile, NSString *mit)
{
    NSMutableArray *a = [NSMutableArray array];
    for( id t in teile) { NSString *s = [lbStr( t) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]; if( s.length) [a addObject: s]; }
    return [a componentsJoinedByString: mit];
}

@implementation SekhmetLehrfallBrowser

+ (NSString*) personVon:(NSString*) zip root:(NSString*) root
{
    NSString *r = [lbStr( root) stringByStandardizingPath], *z = [lbStr( zip) stringByStandardizingPath];
    if( r.length == 0 || [z hasPrefix: [r stringByAppendingString: @"/"]] == NO) return @"";
    NSArray *teile = [[z substringFromIndex: r.length + 1] pathComponents];
    return teile.count > 1 ? [teile firstObject] : @"";
}

+ (NSDictionary*) zeileAus:(NSDictionary*) fall zip:(NSString*) zip root:(NSString*) root
{
    if( [fall isKindOfClass: [NSDictionary class]] == NO) return nil;
    NSMutableArray *uids = [NSMutableArray array], *beschreibungen = [NSMutableArray array];
    NSString *datum = @"";
    NSInteger bilder = 0;
    id studien = [fall objectForKey: @"studies"];
    for( id s in [studien isKindOfClass: [NSArray class]] ? studien : nil)
    {
        if( [s isKindOfClass: [NSDictionary class]] == NO) continue;
        if( lbStr( [s objectForKey: @"uid"]).length) [uids addObject: [s objectForKey: @"uid"]];
        if( datum.length == 0) datum = lbStr( [s objectForKey: @"date"]);
        [beschreibungen addObject: lbStr( [s objectForKey: @"description"])];
        if( [[s objectForKey: @"images"] isKindOfClass: [NSNumber class]]) bilder += [[s objectForKey: @"images"] integerValue];
    }
    if( uids.count == 0) return nil;
    NSString *gruppe = lbStr( [fall objectForKey: @"group"]), *region = lbStr( [fall objectForKey: @"region"]);
    NSString *kategorie = region.length ? [NSString stringWithFormat: @"%@ › %@", gruppe, region] : gruppe;
    NSString *tier = lbVerbinde( @[ lbStr( [fall objectForKey: @"species"]), lbStr( [fall objectForKey: @"breed"])], @", ");
    id kw = [fall objectForKey: @"keywords"];
    NSString *worte = lbVerbinde( [kw isKindOfClass: [NSArray class]] ? kw : @[], @", ");
    id rep = [fall objectForKey: @"report"];
    BOOL report = [rep isKindOfClass: [NSArray class]] && [rep containsObject: @"report/report.pdf"];
    NSString *person = [self personVon: zip root: root];
    NSMutableArray *anhaenge = [NSMutableArray array];   // Paket FM: "attachments/<name>.pdf"
    id al = [fall objectForKey: @"attachments"];
    for( id a in [al isKindOfClass: [NSArray class]] ? al : nil)
    {
        NSString *n = lbStr( a);
        if( [n hasPrefix: @"attachments/"] && n.length > 12 && [anhaenge containsObject: n] == NO) [anhaenge addObject: n];
    }
    NSMutableArray *anhangNamen = [NSMutableArray array];
    for( NSString *n in anhaenge) [anhangNamen addObject: [[n lastPathComponent] stringByDeletingPathExtension]];
    NSString *suche = lbNorm( lbVerbinde( @[ kategorie, tier, worte, lbStr( [fall objectForKey: @"comment"]), lbStr( [fall objectForKey: @"patient"]),
                                             lbStr( [fall objectForKey: @"patientID"]), person, lbVerbinde( beschreibungen, @" "), [lbStr( zip) lastPathComponent],
                                             lbVerbinde( anhangNamen, @" ")], @" "));
    return @{ @"person": person, @"group": gruppe, @"region": region, @"category": kategorie,
              @"species": lbStr( [fall objectForKey: @"species"]), @"breed": lbStr( [fall objectForKey: @"breed"]), @"animal": tier,
              @"keywords": worte, @"keywordList": [kw isKindOfClass: [NSArray class]] ? kw : @[], @"comment": lbStr( [fall objectForKey: @"comment"]),
              @"patient": lbStr( [fall objectForKey: @"patient"]), @"date": datum, @"exported": lbStr( [fall objectForKey: @"exported"]),
              @"zip": lbStr( zip), @"uids": uids, @"images": [NSNumber numberWithInteger: bilder], @"report": [NSNumber numberWithBool: report], @"search": suche,
              @"attachments": anhaenge, @"clip": anhaenge.count ? [NSString stringWithFormat: @"%lu", (unsigned long) anhaenge.count] : @"" };
}

+ (NSArray*) zeilen:(NSArray*) alle suche:(NSString*) suche person:(NSString*) person gruppe:(NSString*) gruppe
{
    NSMutableArray *worte = [NSMutableArray array];
    for( NSString *w in [lbNorm( suche) componentsSeparatedByCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]) if( w.length) [worte addObject: w];
    NSMutableArray *r = [NSMutableArray array];
    for( NSDictionary *z in alle)
    {
        if( lbStr( person).length && [lbNorm( [z objectForKey: @"person"]) isEqualToString: lbNorm( person)] == NO) continue;
        if( lbStr( gruppe).length && [lbNorm( [z objectForKey: @"group"]) isEqualToString: lbNorm( gruppe)] == NO) continue;
        BOOL passt = YES;
        for( NSString *w in worte) if( [lbStr( [z objectForKey: @"search"]) rangeOfString: w].location == NSNotFound) { passt = NO; break; }
        if( passt) [r addObject: z];
    }
    return r;
}

+ (BOOL) bleibtIn:(NSString*) dir pfad:(NSString*) pfad
{
    NSString *d = [[lbStr( dir) stringByStandardizingPath] stringByResolvingSymlinksInPath];
    NSString *p = [[lbStr( pfad) stringByStandardizingPath] stringByResolvingSymlinksInPath];
    if( d.length == 0 || p.length == 0 || [p isAbsolutePath] == NO) return NO;
    return [p hasPrefix: [d stringByAppendingString: @"/"]];
}

+ (BOOL) istWurzelAllerPersonen:(NSDictionary*) kinder
{
    NSSet *gruppen = [NSSet setWithObjects: @"radiography", @"ct", @"mri", @"ultrasound", nil];
    for( NSString *k in kinder)
    {
        if( [gruppen containsObject: [k lowercaseString]]) return NO;   // a person folder: modality folders right under it
        for( NSString *e in [kinder objectForKey: k]) if( [gruppen containsObject: [lbStr( e) lowercaseString]]) return YES;
    }
    return NO;
}

#pragma mark Paket FO

+ (NSDictionary*) mitSuchfeldern:(NSDictionary*) z katalog:(SekhmetSchlagwortKatalog*) kat
{
    if( kat == nil || z == nil) return z;
    NSMutableDictionary *m = [[z mutableCopy] autorelease];
    // terms from what the person typed (keywords, comment) and the category; the region adds its term like the indexer does
    NSString *roh = lbVerbinde( @[ lbStr( [z objectForKey: @"keywords"]), lbStr( [z objectForKey: @"comment"]), lbStr( [z objectForKey: @"category"]),
                                   lbStr( [z objectForKey: @"breed"])], @" / ");
    NSDictionary *t = [kat findeIn: roh tierart: [z objectForKey: @"species"] region: @[ lbStr( [z objectForKey: @"region"])]];
    NSMutableArray *ja = [NSMutableArray array], *nein = [NSMutableArray array];
    for( NSString *i in t) [[[t objectForKey: i] isEqualToString: @"ja"] ? ja : nein addObject: i];
    NSString *rb = [kat begriffFuerRegion: [z objectForKey: @"region"]];
    if( rb && [ja containsObject: rb] == NO) { [ja addObject: rb]; [nein removeObject: rb]; }
    [ja sortUsingSelector: @selector(compare:)]; [nein sortUsingSelector: @selector(compare:)];
    NSString *alles = lbVerbinde( @[ roh, lbStr( [z objectForKey: @"animal"]), lbStr( [z objectForKey: @"patient"]), lbStr( [z objectForKey: @"person"]),
                                     [lbStr( [z objectForKey: @"zip"]) lastPathComponent], lbStr( [z objectForKey: @"search"])], @" / ");
    [m setObject: lbStr( [z objectForKey: @"species"]) forKey: @"tierart"];
    [m setObject: lbStr( [z objectForKey: @"group"]).length ? @[ [z objectForKey: @"group"]] : @[] forKey: @"modalitaet"];
    [m setObject: ja forKey: @"begriffe"];
    [m setObject: nein forKey: @"verneint"];
    [m setObject: @[] forKey: @"nur_bericht"];
    [m setObject: [SekhmetSchlagwortKatalog norm: alles] forKey: @"pfadNorm"];
    [m setObject: @"" forKey: @"extraNorm"];
    [m setObject: alles forKey: @"pfadRoh"];
    [m setObject: @"" forKey: @"berichtNorm"];
    return m;
}

+ (NSArray*) zeilenAusBildpool:(NSDictionary*) index poolRoot:(NSString*) pool katalog:(SekhmetSchlagwortKatalog*) kat
{
    NSMutableArray *r = [NSMutableArray array];
    id faelle = [index isKindOfClass: [NSDictionary class]] ? [index objectForKey: @"faelle"] : nil;
    if( [faelle isKindOfClass: [NSArray class]] == NO || lbStr( pool).length == 0) return r;
    for( NSDictionary *f in faelle)
    {
        NSDictionary *s = [SekhmetSchlagwortKatalog suchfelderBildpool: f];
        if( s == nil) continue;
        // a path with ".." (or an absolute one) in the index never leaves the pool; checked on the string only -- resolving
        // symlinks would ask the NAS once per case (10 000 round trips); importiereBildpool checks the real folder again
        NSString *rel = [f objectForKey: @"pfad"];
        if( [rel isAbsolutePath] || [[rel pathComponents] containsObject: @".."]) continue;
        NSString *ordner = [pool stringByAppendingPathComponent: rel];
        NSMutableDictionary *z = [[s mutableCopy] autorelease];
        NSArray *mods = [s objectForKey: @"modalitaet"];
        NSArray *regionen = [[f objectForKey: @"region"] isKindOfClass: [NSArray class]] ? [f objectForKey: @"region"] : @[];
        NSMutableArray *namen = [NSMutableArray array];
        for( NSString *i in [s objectForKey: @"begriffe"]) { NSString *en = lbStr( [[kat begriff: i] objectForKey: @"en"]); [namen addObject: en.length ? en : i]; }
        NSString *gruppen = lbVerbinde( mods, @", ");
        NSMutableArray *berichte = [NSMutableArray array];
        for( id b in [[f objectForKey: @"berichte"] isKindOfClass: [NSArray class]] ? [f objectForKey: @"berichte"] : @[])
        {
            NSString *rb = lbStr( b);
            if( rb.length && [rb isAbsolutePath] == NO && [[rb pathComponents] containsObject: @".."] == NO) [berichte addObject: [pool stringByAppendingPathComponent: rb]];
        }
        [z addEntriesFromDictionary: @{ @"person": @"Bildpool", @"bildpool": @YES, @"group": mods.count ? [mods firstObject] : @"", @"groups": mods,
                                        @"region": lbVerbinde( regionen, @", "),
                                        @"category": regionen.count ? [NSString stringWithFormat: @"%@ › %@", gruppen, lbVerbinde( regionen, @", ")] : gruppen,
                                        @"species": lbStr( [f objectForKey: @"tierart"]), @"breed": @"", @"animal": lbStr( [f objectForKey: @"tierart"]),
                                        @"keywords": [namen componentsJoinedByString: @", "], @"keywordList": namen, @"comment": @"",
                                        @"patient": lbStr( [f objectForKey: @"name"]), @"date": @"", @"exported": @"", @"zip": @"", @"ordner": ordner, @"pool": pool,
                                        @"uids": @[], @"images": [[f objectForKey: @"bilder"] isKindOfClass: [NSNumber class]] ? [f objectForKey: @"bilder"] : @0,
                                        @"dicom": [NSNumber numberWithBool: [[f objectForKey: @"dicom"] isKindOfClass: [NSNumber class]] && [[f objectForKey: @"dicom"] boolValue]],
                                        @"report": [NSNumber numberWithBool: berichte.count > 0], @"berichte": berichte,
                                        @"kopien": [[f objectForKey: @"kopien"] isKindOfClass: [NSArray class]] ? [f objectForKey: @"kopien"] : @[],
                                        @"unsortiert": [[f objectForKey: @"unsortiert"] isKindOfClass: [NSArray class]] ? [f objectForKey: @"unsortiert"] : @[],
                                        @"search": [s objectForKey: @"pfadNorm"], @"attachments": @[], @"clip": @""}];
        [r addObject: z];
    }
    return r;
}

+ (NSArray*) tiergruppenReihenfolge { return @[ @"Dog", @"Cat", @"Horse", @"Farm animals", @"Exotics", @"Unknown"]; }

+ (NSString*) tiergruppe:(NSString*) species
{
    NSString *s = [lbStr( species) lowercaseString];
    if( s.length == 0) return @"Unknown";
    if( [s isEqualToString: @"dog"]) return @"Dog";
    if( [s isEqualToString: @"cat"]) return @"Cat";
    if( [s isEqualToString: @"horse"]) return @"Horse";
    if( [@[ @"cattle", @"goat", @"sheep", @"pig", @"llama", @"alpaca"] containsObject: s]) return @"Farm animals";
    return @"Exotics";
}

+ (NSArray*) gruppenVon:(NSDictionary*) z
{
    id g = [z objectForKey: @"groups"];
    if( [g isKindOfClass: [NSArray class]] && [g count]) return g;
    return lbStr( [z objectForKey: @"group"]).length ? @[ [z objectForKey: @"group"]] : @[];
}

+ (BOOL) zeile:(NSDictionary*) z person:(NSString*) person gruppe:(NSString*) gruppe tiergruppe:(NSString*) tg
{
    if( lbStr( person).length && [lbNorm( [z objectForKey: @"person"]) isEqualToString: lbNorm( person)] == NO) return NO;
    if( lbStr( tg).length && [[self tiergruppe: [z objectForKey: @"species"]] isEqualToString: tg] == NO) return NO;
    if( lbStr( gruppe).length)
    {
        for( id g in [self gruppenVon: z]) if( [lbNorm( g) isEqualToString: lbNorm( gruppe)]) return YES;
        return NO;
    }
    return YES;
}

+ (NSArray*) zeilen:(NSArray*) alle suche:(NSString*) suche person:(NSString*) person gruppe:(NSString*) gruppe
             katalog:(SekhmetSchlagwortKatalog*) kat erklaerung:(NSString**) erklaerung
{
    if( erklaerung) *erklaerung = @"";
    if( kat == nil) return [self zeilen: alle suche: suche person: person gruppe: gruppe];
    NSDictionary *l = [kat loeseAuf: suche];
    if( erklaerung) *erklaerung = [l objectForKey: @"kurz"];
    NSArray *bed = [l objectForKey: @"bedingungen"];
    NSMutableArray *r = [NSMutableArray array];
    for( NSDictionary *z in alle)
    {
        if( [self zeile: z person: person gruppe: gruppe tiergruppe: nil] == NO) continue;
        NSInteger st = bed.count ? [kat stufe: z bedingungen: bed] : 0;
        if( st < 0) continue;
        NSMutableDictionary *m = [[z mutableCopy] autorelease];
        [m setObject: [NSNumber numberWithInteger: st] forKey: @"stufe"];
        [m setObject: st == 1 ? NSLocalizedString( @"only in report", nil) : st == 2 ? NSLocalizedString( @"negated", nil) : @"" forKey: @"hint"];
        [r addObject: m];
    }
    return [r sortedArrayWithOptions: NSSortStable usingComparator: ^NSComparisonResult( NSDictionary *a, NSDictionary *b) {
        return [[a objectForKey: @"stufe"] compare: [b objectForKey: @"stufe"]];
    }];
}

@end

#ifndef SEKHVET_LOGIC_TEST

#import "SekhmetTeachingCase.h"
#import "SekhmetZipWriter.h"
#import "SekhmetZipPfad.h"   // SekhVet 1.2: ZIP names with [ ] * ?
#import "SekhmetTesthaken.h"
#import "BrowserController.h"
#import "DicomDatabase.h"
#import "DicomStudy.h"
#import "DicomSeries.h"
#import "DicomImage.h"
#import "Reports.h"
#import "DCM.h"

// SekhmetTeachingCase+App.m (Paket FI), not in its header
@interface SekhmetTeachingCase (LehrfallBrowser)
+ (NSString*) resolvedRootMounting:(BOOL) mount;
+ (void) rememberVolumeOf:(NSString*) root;
+ (void) markStudies:(NSArray*) studies marker:(NSString*) marker database:(DicomDatabase*) db;
+ (NSDictionary*) collectStudies:(NSArray*) studies error:(NSString**) error;
+ (NSDictionary*) prepareJobFor:(NSDictionary*) collected values:(NSDictionary*) v error:(NSString**) error;
+ (NSDictionary*) writeCase:(NSDictionary*) job progress:(void (^)(NSUInteger done, NSUInteger total)) progressBlock cancel:(BOOL*) cancel;
+ (NSArray*) extractAttachments:(NSArray*) names ofZip:(NSString*) zip into:(NSString*) dir;
@end

static NSString * const lbOwnFolderKey = @"SekhmetTeachingCaseFolder";   // Paket FI: this Mac's own folder
static NSString * const lbOffenSchluessel = @"SekhmetTeachingCaseImportOpen";   // SekhVet 1.2 R2-2, see lbImportOffenSetzen

@interface SekhmetLehrfallBrowser (Intern)
+ (NSArray*) studienFuer:(NSArray*) uids database:(DicomDatabase*) db;
+ (BOOL) importOffen:(NSArray*) uids;
+ (NSArray*) anhaengeAuspacken:(NSDictionary*) zeile;
+ (void) importiere:(NSDictionary*) zeile database:(DicomDatabase*) db status:(void (^)(NSString*)) status fertig:(void (^)(NSString *fehler, NSArray *studien)) fertig;
+ (void) importiereBildpool:(NSDictionary*) zeile database:(DicomDatabase*) db status:(void (^)(NSString*)) status fertig:(void (^)(NSString *fehler, NSArray *studien)) fertig;
@end

@implementation SekhmetLehrfallBrowser (Intern)

+ (BOOL) importOffen:(NSArray*) uids
{
    NSArray *a = [[NSUserDefaults standardUserDefaults] arrayForKey: lbOffenSchluessel];
    for( NSString *u in uids) if( [a containsObject: u]) return YES;
    return NO;
}

+ (NSArray*) studienFuer:(NSArray*) uids database:(DicomDatabase*) db
{
    if( db == nil || uids.count == 0) return @[];
    return [db objectsForEntity: db.studyEntity predicate: [NSPredicate predicateWithFormat: @"studyInstanceUID IN %@", uids]];
}

// Paket FM, any thread: the attachments of the case unpacked into ~/Library/Caches/SekhVet/Teaching Case Attachments/<zip name>/
// (made fresh each time; the case on the NAS stays untouched). Returns the PDF paths. They are never imported into the database.
+ (NSArray*) anhaengeAuspacken:(NSDictionary*) zeile
{
    NSArray *namen = [zeile objectForKey: @"attachments"];
    NSString *zip = lbStr( [zeile objectForKey: @"zip"]);
    if( [namen isKindOfClass: [NSArray class]] == NO || namen.count == 0 || zip.length == 0) return @[];
    NSString *caches = [NSSearchPathForDirectoriesInDomains( NSCachesDirectory, NSUserDomainMask, YES) firstObject];
    NSString *ziel = [[[caches stringByAppendingPathComponent: @"SekhVet"] stringByAppendingPathComponent: @"Teaching Case Attachments"]
                      stringByAppendingPathComponent: [[zip lastPathComponent] stringByDeletingPathExtension]];
    NSFileManager *fm = [[[NSFileManager alloc] init] autorelease];
    [fm removeItemAtPath: ziel error: NULL];
    return [SekhmetTeachingCase extractAttachments: namen ofZip: zip into: ziel];
}

// Worker: unzip into a fresh folder, keep only regular files under DICOM/ that stay inside it. Returns { dicom: [paths], report: path|nil, tmp }.
+ (NSDictionary*) entpacke:(NSString*) zip fehler:(NSString**) fehler
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent: [@"SekhVet-TC-Import-" stringByAppendingString: [[NSUUID UUID] UUIDString]]];
    [fm createDirectoryAtPath: tmp withIntermediateDirectories: YES attributes: nil error: NULL];
    NSTask *t = [[[NSTask alloc] init] autorelease];
    [t setLaunchPath: @"/usr/bin/unzip"];   // Info-ZIP: drops "../" and absolute parts of entry names
    NSString *zipAufraeumen = nil;
    [t setArguments: @[ @"-qq", @"-o", sekhmetZipOhneMuster( zip, &zipAufraeumen), @"-d", tmp]];
    [t setStandardOutput: [NSFileHandle fileHandleWithNullDevice]];
    [t setStandardError: [NSFileHandle fileHandleWithNullDevice]];
    @try { [t launch]; [t waitUntilExit]; }
    @catch( NSException *e) { if( fehler) *fehler = [e reason]; [fm removeItemAtPath: tmp error: NULL]; if( zipAufraeumen) [fm removeItemAtPath: zipAufraeumen error: NULL]; return nil; }
    if( zipAufraeumen) [fm removeItemAtPath: zipAufraeumen error: NULL];
    if( [t terminationStatus] > 1) { if( fehler) *fehler = [NSString stringWithFormat: NSLocalizedString( @"The ZIP could not be unpacked (unzip %d).", nil), [t terminationStatus]]; [fm removeItemAtPath: tmp error: NULL]; return nil; }
    NSString *dicomDir = [tmp stringByAppendingPathComponent: @"DICOM"];
    NSMutableArray *dateien = [NSMutableArray array];
    NSDirectoryEnumerator *en = [fm enumeratorAtURL: [NSURL fileURLWithPath: dicomDir] includingPropertiesForKeys: @[ NSURLIsRegularFileKey, NSURLIsSymbolicLinkKey] options: 0 errorHandler: nil];
    for( NSURL *u in en)
    {
        NSNumber *reg = nil, *sym = nil;
        [u getResourceValue: &reg forKey: NSURLIsRegularFileKey error: NULL];
        [u getResourceValue: &sym forKey: NSURLIsSymbolicLinkKey error: NULL];
        if( [reg boolValue] == NO || [sym boolValue]) continue;
        if( [self bleibtIn: dicomDir pfad: [u path]] == NO) continue;
        NSFileHandle *fh = [NSFileHandle fileHandleForReadingAtPath: [u path]];   // only DICOM files ("DICM" at 128): INCOMING never gets junk
        NSData *kopf = [fh readDataOfLength: 132];
        [fh closeFile];
        if( kopf.length < 132 || memcmp( (const char*) [kopf bytes] + 128, "DICM", 4) != 0) continue;
        [dateien addObject: [u path]];
    }
    NSString *report = [tmp stringByAppendingPathComponent: @"report/report.pdf"];
    BOOL ok = [fm fileExistsAtPath: report] && [self bleibtIn: tmp pfad: report];
    NSMutableDictionary *r = [NSMutableDictionary dictionaryWithObjectsAndKeys: dateien, @"dicom", tmp, @"tmp", nil];
    if( ok) [r setObject: report forKey: @"report"];
    if( dateien.count == 0 && fehler) *fehler = NSLocalizedString( @"The ZIP has no DICOM files.", nil);
    return r;
}

// SekhVet 1.2 (Pruefung R2-2): an import is "open" from its start until all images of the case are in. A failed, timed-out or
// interrupted import (full disk, SekhVet quit) stays open: the row shows ◐ instead of ✓ and "Open in Database" imports again
// (the database keeps what it has). Kept per study UID in the defaults, so it survives a restart. Cases that were never
// imported on this Mac carry no mark, so a complete case can never show as incomplete.
static void lbImportOffenSetzen( NSArray *uids, BOOL offen)
{
    NSMutableArray *a = [NSMutableArray arrayWithArray: [[NSUserDefaults standardUserDefaults] arrayForKey: lbOffenSchluessel] ? : @[]];
    for( NSString *u in uids)
    {
        if( [u isKindOfClass: [NSString class]] == NO) continue;
        [a removeObject: u];
        if( offen) [a addObject: u];
    }
    if( a.count) [[NSUserDefaults standardUserDefaults] setObject: a forKey: lbOffenSchluessel];
    else [[NSUserDefaults standardUserDefaults] removeObjectForKey: lbOffenSchluessel];
}

static void lbBerichtAnhaengen( DicomStudy *st, NSString *pdf, DicomDatabase *db)
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *aktuell = [st reportURL];
    if( pdf.length == 0 || (aktuell.length && ([aktuell hasPrefix: @"http"] || [fm fileExistsAtPath: aktuell]))) return;   // never over a report
    NSString *ziel = [[[db reportsDirPath] stringByAppendingPathComponent: [Reports getUniqueFilename: st]] stringByAppendingPathExtension: @"pdf"];
    [fm createDirectoryAtPath: [db reportsDirPath] withIntermediateDirectories: YES attributes: nil error: NULL];
    [fm removeItemAtPath: ziel error: NULL];
    if( [fm copyItemAtPath: pdf toPath: ziel error: NULL]) [st setReportURL: ziel];
}

+ (void) importiere:(NSDictionary*) zeile database:(DicomDatabase*) db status:(void (^)(NSString*)) status fertig:(void (^)(NSString *fehler, NSArray *studien)) fertig
{
    status = [[status copy] autorelease];
    fertig = [[fertig copy] autorelease];
    NSString *zip = [zeile objectForKey: @"zip"];
    NSArray *uids = [zeile objectForKey: @"uids"];
    NSString *incoming = [db incomingDirPath];
    // staged next to INCOMING on the same volume, then renamed in: unzip keeps the old file dates, and the importer deletes
    // dot-files in INCOMING older than a day -- a hidden copy inside INCOMING could vanish mid-way
    NSString *stufe = [[db tempDirPath] stringByAppendingPathComponent: [@"SekhVet-TC-" stringByAppendingString: [[NSUUID UUID] UUIDString]]];
    NSString *kennung = [NSString stringWithFormat: @"SekhVet-TC-%@-", [[[NSUUID UUID] UUIDString] substringToIndex: 8]];
    // SekhVet 1.2 R2-2: cleared only when all images are in. Only the studies not in this database yet: an own original that
    // is already here must never turn ◐ because an import of another case with it failed.
    NSArray *schonDa = [[self studienFuer: uids database: db] valueForKey: @"studyInstanceUID"];
    NSMutableArray *neuUIDs = [NSMutableArray array];
    for( NSString *u in uids) if( [schonDa containsObject: u] == NO) [neuUIDs addObject: u];
    lbImportOffenSetzen( neuUIDs, YES);
    if( status) status( NSLocalizedString( @"Unpacking…", nil));
    dispatch_async( dispatch_get_global_queue( DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
        NSString *fehler = nil;
        NSDictionary *e = [self entpacke: zip fehler: &fehler];
        NSFileManager *fm = [[[NSFileManager alloc] init] autorelease];
        NSUInteger n = 0;
        if( e && fehler == nil)
            for( NSString *p in [e objectForKey: @"dicom"])   // copy beside INCOMING, then rename in: the import never sees half a file
            {
                [fm createDirectoryAtPath: stufe withIntermediateDirectories: YES attributes: nil error: NULL];
                NSString *versteckt = [stufe stringByAppendingPathComponent: [NSString stringWithFormat: @"%@%lu.dcm", kennung, (unsigned long) n]];
                NSString *ziel = [incoming stringByAppendingPathComponent: [NSString stringWithFormat: @"%@%lu.dcm", kennung, (unsigned long) n]];
                if( [fm copyItemAtPath: p toPath: versteckt error: NULL] && [fm moveItemAtPath: versteckt toPath: ziel error: NULL]) n++;
                else { fehler = NSLocalizedString( @"A file could not be put into the database's INCOMING folder.", nil); break; }
            }
        [fm removeItemAtPath: stufe error: NULL];
        [fehler retain]; [e retain];
        dispatch_async( dispatch_get_main_queue(), ^{
            [fehler autorelease]; [e autorelease];
            if( fehler || e == nil)
            {
                if( n == 0) lbImportOffenSetzen( neuUIDs, NO);   // nothing reached INCOMING: nothing half there
                if( e) [[NSFileManager defaultManager] removeItemAtPath: [e objectForKey: @"tmp"] error: NULL];
                fertig( fehler ? : NSLocalizedString( @"The ZIP could not be unpacked.", nil), nil);
                return;
            }
            if( status) status( [NSString stringWithFormat: NSLocalizedString( @"Importing %lu files…", nil), (unsigned long) n]);
            // wait until the studies are there and INCOMING has taken all our files (5 min at most)
            __block int runden = 0, leerSeit = 0;
            __block void (^pruefe)(void) = nil;
            pruefe = [^{
                runden++;
                NSArray *rest = [[[NSFileManager defaultManager] contentsOfDirectoryAtPath: incoming error: NULL] filteredArrayUsingPredicate: [NSPredicate predicateWithFormat: @"self CONTAINS %@", kennung]];
                NSArray *studien = [self studienFuer: uids database: db];
                // the study can be there before all its images are (the import merges in steps): wait for the image files of the case
                NSMutableSet *angekommen = [NSMutableSet set];
                for( DicomStudy *st in studien)
                    for( DicomSeries *se in [[st valueForKey: @"series"] allObjects])
                    {
                        if( [[se name] hasPrefix: @"OsiriX "]) continue;   // the database's own SR series
                        for( DicomImage *im in [[se valueForKey: @"images"] allObjects]) if( [im completePath]) [angekommen addObject: [im completePath]];
                    }
                NSUInteger erwartet = MIN( n, (NSUInteger) [[zeile objectForKey: @"images"] integerValue]);
                if( rest.count == 0 && studien.count == uids.count && angekommen.count < erwartet) leerSeit++;   // grace counts from an empty INCOMING
                if( rest.count == 0 && studien.count == uids.count && (angekommen.count >= erwartet || leerSeit > 30))
                {
                    NSString *marker = [SekhmetTeachingCase markerForGroup: [zeile objectForKey: @"group"] region: [zeile objectForKey: @"region"] species: [zeile objectForKey: @"species"]
                                                                     breed: [zeile objectForKey: @"breed"] keywords: [zeile objectForKey: @"keywordList"]];
                    [SekhmetTeachingCase markStudies: studien marker: marker database: db];
                    lbBerichtAnhaengen( [studien firstObject], [e objectForKey: @"report"], db);
                    [db save: nil];
                    [[NSFileManager defaultManager] removeItemAtPath: [e objectForKey: @"tmp"] error: NULL];
                    if( angekommen.count < erwartet)   // the grace ran out with images missing: stays open, can be imported again
                        fertig( [NSString stringWithFormat: NSLocalizedString( @"The import is incomplete: %lu of %lu images arrived. Click Open in Database to import the rest.", nil), (unsigned long) angekommen.count, (unsigned long) erwartet], studien);
                    else
                    {
                        lbImportOffenSetzen( uids, NO);
                        fertig( nil, studien);
                    }
                    [pruefe release];
                    return;
                }
                if( runden > 150)
                {
                    [[NSFileManager defaultManager] removeItemAtPath: [e objectForKey: @"tmp"] error: NULL];
                    fertig( [NSString stringWithFormat: NSLocalizedString( @"The import did not finish in 5 minutes (%lu of %lu studies there).", nil), (unsigned long) studien.count, (unsigned long) uids.count], studien);
                    [pruefe release];
                    return;
                }
                dispatch_after( dispatch_time( DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), pruefe);
            } copy];
            dispatch_after( dispatch_time( DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), pruefe);
        });
        [pool release];
    });
}

// Paket FO (B5): a Bildpool case is imported as a COPY. The NAS folder is only read: every regular DICOM file ("DICM" at 128) under it
// is copied to a staging folder beside INCOMING (same volume), its StudyInstanceUID is read there (first file of each folder), then it
// is renamed into INCOMING. No "TC:" mark: it is no exported teaching case.
+ (void) importiereBildpool:(NSDictionary*) zeile database:(DicomDatabase*) db status:(void (^)(NSString*)) status fertig:(void (^)(NSString *fehler, NSArray *studien)) fertig
{
    status = [[status copy] autorelease];
    fertig = [[fertig copy] autorelease];
    NSString *ordner = lbStr( [zeile objectForKey: @"ordner"]), *poolRoot = lbStr( [zeile objectForKey: @"pool"]);
    if( [self bleibtIn: poolRoot pfad: ordner] == NO) { fertig( NSLocalizedString( @"The folder lies outside the Bildpool.", nil), nil); return; }
    NSString *incoming = [db incomingDirPath];
    NSString *stufe = [[db tempDirPath] stringByAppendingPathComponent: [@"SekhVet-BP-" stringByAppendingString: [[NSUUID UUID] UUIDString]]];
    NSString *kennung = [NSString stringWithFormat: @"SekhVet-BP-%@-", [[[NSUUID UUID] UUIDString] substringToIndex: 8]];
    if( status) status( NSLocalizedString( @"Looking for DICOM files in the Bildpool folder…", nil));
    dispatch_async( dispatch_get_global_queue( DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
        NSFileManager *fm = [[[NSFileManager alloc] init] autorelease];
        NSMutableArray *dateien = [NSMutableArray array];
        NSDirectoryEnumerator *en = [fm enumeratorAtURL: [NSURL fileURLWithPath: ordner] includingPropertiesForKeys: @[ NSURLIsRegularFileKey, NSURLIsSymbolicLinkKey]
                                                options: NSDirectoryEnumerationSkipsHiddenFiles | NSDirectoryEnumerationSkipsPackageDescendants errorHandler: nil];
        for( NSURL *u in en)
        {
            NSAutoreleasePool *p2 = [[NSAutoreleasePool alloc] init];
            NSNumber *reg = nil, *sym = nil;
            [u getResourceValue: &reg forKey: NSURLIsRegularFileKey error: NULL];
            [u getResourceValue: &sym forKey: NSURLIsSymbolicLinkKey error: NULL];
            if( [reg boolValue] && [sym boolValue] == NO && [self bleibtIn: ordner pfad: [u path]])
            {
                NSFileHandle *fh = [NSFileHandle fileHandleForReadingAtPath: [u path]];
                NSData *kopf = [fh readDataOfLength: 132];
                [fh closeFile];
                if( kopf.length == 132 && memcmp( (const char*) [kopf bytes] + 128, "DICM", 4) == 0) [dateien addObject: [u path]];
            }
            [p2 release];
            if( dateien.count >= 30000) break;
        }
        NSString *fehler = dateien.count ? nil : NSLocalizedString( @"No DICOM files in this Bildpool folder.", nil);
        NSMutableSet *uids = [NSMutableSet set], *gelesen = [NSMutableSet set];
        NSUInteger n = 0;
        for( NSString *p in dateien)
        {
            if( fehler) break;
            NSAutoreleasePool *p2 = [[NSAutoreleasePool alloc] init];
            [fm createDirectoryAtPath: stufe withIntermediateDirectories: YES attributes: nil error: NULL];
            NSString *versteckt = [stufe stringByAppendingPathComponent: [NSString stringWithFormat: @"%@%lu.dcm", kennung, (unsigned long) n]];
            NSString *ziel = [incoming stringByAppendingPathComponent: [NSString stringWithFormat: @"%@%lu.dcm", kennung, (unsigned long) n]];
            if( [fm copyItemAtPath: p toPath: versteckt error: NULL])
            {
                NSString *dir = [p stringByDeletingLastPathComponent];
                if( [gelesen containsObject: dir] == NO)
                {
                    [gelesen addObject: dir];
                    NSString *uid = [[[DCMObject objectWithContentsOfFile: versteckt decodingPixelData: NO] attributeValueWithName: @"StudyInstanceUID"] description];
                    if( uid.length) [uids addObject: uid];
                }
                if( [fm moveItemAtPath: versteckt toPath: ziel error: NULL]) n++;
                else fehler = [NSLocalizedString( @"A file could not be put into the database's INCOMING folder.", nil) retain];
            }
            else fehler = [NSLocalizedString( @"A file of the Bildpool folder could not be read (is the NAS still connected?).", nil) retain];
            if( n % 100 == 0 && status)
            {
                NSString *s = [[NSString stringWithFormat: NSLocalizedString( @"Copying from the Bildpool: %lu of %lu files…", nil), (unsigned long) n, (unsigned long) dateien.count] retain];
                dispatch_async( dispatch_get_main_queue(), ^{ status( s); [s release]; });
            }
            [p2 release];
            if( fehler) [fehler autorelease];
        }
        [fm removeItemAtPath: stufe error: NULL];
        NSArray *uidListe = [[uids allObjects] retain];
        [fehler retain];
        dispatch_async( dispatch_get_main_queue(), ^{
            [fehler autorelease]; [uidListe autorelease];
            if( fehler && n == 0) { fertig( fehler, nil); return; }
            if( status) status( [NSString stringWithFormat: NSLocalizedString( @"Importing %lu files…", nil), (unsigned long) n]);
            __block int runden = 0;
            __block void (^pruefe)(void) = nil;
            pruefe = [^{
                runden++;
                NSArray *rest = [[[NSFileManager defaultManager] contentsOfDirectoryAtPath: incoming error: NULL] filteredArrayUsingPredicate: [NSPredicate predicateWithFormat: @"self CONTAINS %@", kennung]];
                NSArray *studien = [self studienFuer: uidListe database: db];
                if( rest.count == 0 && studien.count >= uidListe.count)
                {
                    fertig( fehler, studien);
                    [pruefe release];
                    return;
                }
                if( runden > 300)
                {
                    fertig( [NSString stringWithFormat: NSLocalizedString( @"The import did not finish in 10 minutes (%lu of %lu studies there).", nil), (unsigned long) studien.count, (unsigned long) uidListe.count], studien);
                    [pruefe release];
                    return;
                }
                dispatch_after( dispatch_time( DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), pruefe);
            } copy];
            dispatch_after( dispatch_time( DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), pruefe);
        });
        [pool release];
    });
}

@end

#pragma mark - Window

@interface SekhmetLehrfallFenster : NSWindowController <NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate>
{
    NSArray *alle, *sicht;
    NSSet *imArchiv;            // study UIDs already in this database
    NSString *root;
    NSTableView *table;
    NSSearchField *suchfeld;
    NSPopUpButton *personPopup, *gruppePopup, *tierPopup;
    NSTextField *statusLabel, *rootLabel;
    NSTextView *kommentar;
    NSButton *oeffnenButton, *finderButton, *ordnerButton, *neuButton, *anhangButton;
    NSProgressIndicator *spinner;
    BOOL laeuft;
    SekhmetSchlagwortKatalog *katalog;   // Paket FO: katalog.json in the root (nil: plain search)
    NSTextField *erklaerungLabel;        // Paket FO: "Trauma → trauma + fracture, luxation …"
    NSUInteger anzahlBildpool;
}
- (void) neuLaden;
- (NSInteger) zeilenAnzahl;
- (NSArray*) filterTitel;   // test: the entries of the three filters
- (void) waehleTier:(NSString*) wert;
@end

static SekhmetLehrfallFenster *lbFenster = nil;

@implementation SekhmetLehrfallFenster

- (NSTextField*) label:(NSString*) t frame:(NSRect) r
{
    NSTextField *f = [[[NSTextField alloc] initWithFrame: r] autorelease];
    [f setStringValue: t]; [f setBezeled: NO]; [f setDrawsBackground: NO]; [f setEditable: NO]; [f setSelectable: NO];
    [f setFont: [NSFont systemFontOfSize: [NSFont smallSystemFontSize]]];
    [f setLineBreakMode: NSLineBreakByTruncatingMiddle];
    return f;
}

- (NSButton*) knopf:(NSString*) t frame:(NSRect) r action:(SEL) a
{
    NSButton *b = [[[NSButton alloc] initWithFrame: r] autorelease];
    [b setTitle: t]; [b setBezelStyle: NSBezelStyleRounded]; [b setTarget: self]; [b setAction: a];
    return b;
}

- (id) init
{
    NSRect fr = NSMakeRect( 0, 0, 980, 600);
    NSWindow *w = [[[NSWindow alloc] initWithContentRect: fr styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable backing: NSBackingStoreBuffered defer: YES] autorelease];
    [w setTitle: NSLocalizedString( @"Teaching Case Browser", nil)];
    [w setMinSize: NSMakeSize( 760, 420)];
    [w setReleasedWhenClosed: NO];
    if( (self = [super initWithWindow: w]) == nil) return nil;
    [w setDelegate: self];
    NSView *v = [w contentView];
    CGFloat W = fr.size.width, H = fr.size.height;

    suchfeld = [[[NSSearchField alloc] initWithFrame: NSMakeRect( 20, H - 44, 270, 26)] autorelease];
    [[suchfeld cell] setPlaceholderString: NSLocalizedString( @"Search: keyword, species, breed, comment …", nil)];
    [suchfeld setTarget: self]; [suchfeld setAction: @selector(filtern:)]; [suchfeld setDelegate: self];
    [suchfeld setAutoresizingMask: NSViewMinYMargin];
    [v addSubview: suchfeld];
    // Paket FO: three filters with the number of hits of the current search in each entry ("Cat (9)")
    personPopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 298, H - 45, 125, 28) pullsDown: NO] autorelease];
    [personPopup setTarget: self]; [personPopup setAction: @selector(filtern:)]; [personPopup setAutoresizingMask: NSViewMinYMargin];
    [v addSubview: personPopup];
    tierPopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 426, H - 45, 125, 28) pullsDown: NO] autorelease];
    [tierPopup setTarget: self]; [tierPopup setAction: @selector(filtern:)]; [tierPopup setAutoresizingMask: NSViewMinYMargin];
    [v addSubview: tierPopup];
    gruppePopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 554, H - 45, 120, 28) pullsDown: NO] autorelease];
    [gruppePopup setTarget: self]; [gruppePopup setAction: @selector(filtern:)]; [gruppePopup setAutoresizingMask: NSViewMinYMargin];
    [v addSubview: gruppePopup];
    neuButton = [self knopf: NSLocalizedString( @"Refresh", nil) frame: NSMakeRect( W - 300, H - 46, 100, 30) action: @selector(neu:)];
    [neuButton setAutoresizingMask: NSViewMinXMargin | NSViewMinYMargin];
    [v addSubview: neuButton];
    ordnerButton = [self knopf: NSLocalizedString( @"Your Folder…", nil) frame: NSMakeRect( W - 195, H - 46, 175, 30) action: @selector(ordnerWaehlen:)];
    [ordnerButton setAutoresizingMask: NSViewMinXMargin | NSViewMinYMargin];
    [v addSubview: ordnerButton];
    rootLabel = [self label: @"" frame: NSMakeRect( 20, H - 68, W - 40, 16)];
    [rootLabel setAutoresizingMask: NSViewWidthSizable | NSViewMinYMargin];
    [v addSubview: rootLabel];
    erklaerungLabel = [self label: @"" frame: NSMakeRect( 20, H - 88, W - 40, 16)];   // Paket FO (S10): how the search was widened
    [erklaerungLabel setTextColor: [NSColor secondaryLabelColor]];
    [erklaerungLabel setLineBreakMode: NSLineBreakByTruncatingTail];
    [erklaerungLabel setAutoresizingMask: NSViewWidthSizable | NSViewMinYMargin];
    [v addSubview: erklaerungLabel];

    NSScrollView *sv = [[[NSScrollView alloc] initWithFrame: NSMakeRect( 20, 190, W - 40, H - 286)] autorelease];
    [sv setHasVerticalScroller: YES]; [sv setBorderType: NSBezelBorder]; [sv setAutoresizingMask: NSViewWidthSizable | NSViewHeightSizable];
    table = [[[NSTableView alloc] initWithFrame: [[sv contentView] bounds]] autorelease];
    NSArray *spalten = @[ @[ @"date", NSLocalizedString( @"Study Date", nil), @90], @[ @"person", NSLocalizedString( @"Person", nil), @80],
                          @[ @"category", NSLocalizedString( @"Category", nil), @150], @[ @"animal", NSLocalizedString( @"Species, Breed", nil), @150],
                          @[ @"keywords", NSLocalizedString( @"Keywords", nil), @230], @[ @"patient", NSLocalizedString( @"Patient", nil), @150],
                          @[ @"clip", @"📎", @28], @[ @"indb", NSLocalizedString( @"In DB", nil), @50], @[ @"hint", NSLocalizedString( @"Note", nil), @90]];
    for( NSArray *s in spalten)
    {
        NSTableColumn *c = [[[NSTableColumn alloc] initWithIdentifier: [s objectAtIndex: 0]] autorelease];
        [[c headerCell] setStringValue: [s objectAtIndex: 1]];
        [c setWidth: [[s objectAtIndex: 2] floatValue]];
        [c setSortDescriptorPrototype: [NSSortDescriptor sortDescriptorWithKey: [s objectAtIndex: 0] ascending: YES selector: @selector(localizedCaseInsensitiveCompare:)]];
        [table addTableColumn: c];
    }
    [table setDataSource: self]; [table setDelegate: self];
    [table setTarget: self]; [table setDoubleAction: @selector(oeffnen:)];
    [table setUsesAlternatingRowBackgroundColors: YES];
    [table setSortDescriptors: @[ [NSSortDescriptor sortDescriptorWithKey: @"date" ascending: NO selector: @selector(localizedCaseInsensitiveCompare:)]]];
    [sv setDocumentView: table];
    [v addSubview: sv];

    NSScrollView *kv = [[[NSScrollView alloc] initWithFrame: NSMakeRect( 20, 60, W - 40, 120)] autorelease];
    [kv setHasVerticalScroller: YES]; [kv setBorderType: NSBezelBorder]; [kv setAutoresizingMask: NSViewWidthSizable];
    kommentar = [[[NSTextView alloc] initWithFrame: [[kv contentView] bounds]] autorelease];
    [kommentar setEditable: NO]; [kommentar setAutoresizingMask: NSViewWidthSizable];
    [kv setDocumentView: kommentar];
    [v addSubview: kv];

    statusLabel = [self label: @"" frame: NSMakeRect( 48, 22, W - 640, 16)];
    [statusLabel setAutoresizingMask: NSViewWidthSizable];
    [v addSubview: statusLabel];
    spinner = [[[NSProgressIndicator alloc] initWithFrame: NSMakeRect( 20, 20, 20, 20)] autorelease];
    [spinner setStyle: NSProgressIndicatorStyleSpinning]; [spinner setDisplayedWhenStopped: NO];
    [v addSubview: spinner];
    finderButton = [self knopf: NSLocalizedString( @"Show in Finder", nil) frame: NSMakeRect( W - 400, 14, 150, 32) action: @selector(imFinder:)];
    [finderButton setAutoresizingMask: NSViewMinXMargin];
    [v addSubview: finderButton];
    anhangButton = [self knopf: NSLocalizedString( @"Open Attachments", nil) frame: NSMakeRect( W - 580, 14, 175, 32) action: @selector(anhaengeOeffnen:)];
    [anhangButton setAutoresizingMask: NSViewMinXMargin];
    [v addSubview: anhangButton];
    oeffnenButton = [self knopf: NSLocalizedString( @"Open in Database", nil) frame: NSMakeRect( W - 240, 14, 220, 32) action: @selector(oeffnen:)];
    [oeffnenButton setKeyEquivalent: @"\r"]; [oeffnenButton setAutoresizingMask: NSViewMinXMargin];
    [v addSubview: oeffnenButton];
    [self auswahlGeaendert];
    [w center];
    [w setFrameAutosaveName: @"SekhVetTeachingCaseBrowser"];
    return self;
}

- (void) dealloc
{
    [alle release]; [sicht release]; [imArchiv release]; [root release]; [katalog release];
    [super dealloc];
}

- (NSInteger) zeilenAnzahl { return [table numberOfRows]; }
- (NSArray*) filterTitel { return [[[personPopup itemTitles] arrayByAddingObjectsFromArray: [tierPopup itemTitles]] arrayByAddingObjectsFromArray: [gruppePopup itemTitles]]; }
- (void) waehleTier:(NSString*) wert { [tierPopup selectItemAtIndex: MAX( 0, [tierPopup indexOfItemWithRepresentedObject: wert])]; [self filtern: nil]; }

- (void) setzeStatus:(NSString*) s { [statusLabel setStringValue: s ? : @""]; }

- (void) neu:(id) sender { [self neuLaden]; }

- (void) neuLaden
{
    if( laeuft) return;
    NSString *eigener = [SekhmetTeachingCase resolvedRootMounting: YES];
    BOOL dir = NO;
    if( eigener.length == 0 || [[NSFileManager defaultManager] fileExistsAtPath: eigener isDirectory: &dir] == NO || dir == NO)
    {
        [root release]; root = nil;
        [rootLabel setStringValue: eigener.length ? [NSString stringWithFormat: NSLocalizedString( @"Not available: %@ (is the NAS connected? Tailscale on?)", nil), eigener]
                                                  : NSLocalizedString( @"Choose your teaching case folder first (Teaching Cases/<your name>) — the browser shows it and the folders next to it.", nil)];
        [alle release]; alle = [@[] retain];
        [self filtern: nil];
        return;
    }
    [root release]; root = [[eigener stringByDeletingLastPathComponent] retain];
    [rootLabel setStringValue: [NSString stringWithFormat: NSLocalizedString( @"Teaching cases in %@", nil), root]];
    laeuft = YES; [spinner startAnimation: nil]; [self setzeStatus: NSLocalizedString( @"Reading the teaching cases…", nil)];
    NSString *r = [[root copy] autorelease];
    dispatch_async( dispatch_get_global_queue( DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
        NSArray *tc = [SekhmetLehrfallBrowser scanne: r];
        // Paket FO: the catalogue and the Bildpool index lie in the root; the Bildpool itself is the folder above ("1 BILDPOOL")
        SekhmetSchlagwortKatalog *kat = nil;
        NSMutableArray *zeilen = [[NSMutableArray alloc] init];
        NSUInteger nbp = 0;
        @try   // 1.2 review: a damaged katalog.json / bildpool-index.json in the shared folder must not end SekhVet
        {
        kat = [[SekhmetSchlagwortKatalog katalogAusDaten: [NSData dataWithContentsOfFile: [r stringByAppendingPathComponent: @"katalog.json"]]] retain];
        for( NSDictionary *z in tc) [zeilen addObject: [SekhmetLehrfallBrowser mitSuchfeldern: z katalog: kat]];
        NSData *idx = kat ? [NSData dataWithContentsOfFile: [r stringByAppendingPathComponent: @"bildpool-index.json"]] : nil;
        id index = idx ? [NSJSONSerialization JSONObjectWithData: idx options: 0 error: NULL] : nil;
        NSArray *bp = [SekhmetLehrfallBrowser zeilenAusBildpool: index poolRoot: [r stringByDeletingLastPathComponent] katalog: kat];
        [zeilen addObjectsFromArray: bp];
        nbp = bp.count;
        }
        @catch( NSException *ex)
        {
            NSLog( @"SekhVet Case Browser: katalog.json / bildpool-index.json not usable (%@) - plain text search", ex.reason);
            [kat release]; kat = nil; nbp = 0;
            [zeilen removeAllObjects];
            for( NSDictionary *z in tc) [zeilen addObject: [SekhmetLehrfallBrowser mitSuchfeldern: z katalog: nil]];
        }
        [pool release];
        dispatch_async( dispatch_get_main_queue(), ^{
            [zeilen autorelease]; [kat autorelease];
            laeuft = NO; [spinner stopAnimation: nil];
            [katalog release]; katalog = [kat retain];
            anzahlBildpool = nbp;
            [alle release]; alle = [zeilen retain];
            [self archivNeu];
            [self filtern: nil];
        });
    });
}

- (void) archivNeu
{
    NSMutableArray *uids = [NSMutableArray array];
    for( NSDictionary *z in alle) [uids addObjectsFromArray: [z objectForKey: @"uids"]];
    NSArray *da = [SekhmetLehrfallBrowser studienFuer: uids database: [DicomDatabase activeLocalDatabase]];
    [imArchiv release]; imArchiv = [[NSSet setWithArray: [da valueForKey: @"studyInstanceUID"]] retain];
}

// "All …" first (represented object nil), then the values with the hit count; the selection is kept by value, also at 0 hits
- (void) fuelle:(NSPopUpButton*) b alle:(NSString*) alleTitel werte:(NSArray*) werte zahlen:(NSDictionary*) zahlen
{
    id wahl = [[[[b selectedItem] representedObject] retain] autorelease];
    [b removeAllItems];
    [b addItemWithTitle: alleTitel];
    NSMutableArray *w = [[werte mutableCopy] autorelease];
    if( wahl && [w containsObject: wahl] == NO) [w addObject: wahl];
    for( NSString *x in w)
    {
        [b addItemWithTitle: [NSString stringWithFormat: @"%@ (%lu)", NSLocalizedString( x, nil), (unsigned long) [[zahlen objectForKey: x] unsignedIntegerValue]]];
        [[b lastItem] setRepresentedObject: x];
    }
    if( wahl) [b selectItemAtIndex: [b indexOfItemWithRepresentedObject: wahl]];
}

- (NSString*) wahl:(NSPopUpButton*) b { return lbStr( [[b selectedItem] representedObject]); }

- (NSString*) indbFuer:(NSDictionary*) z
{
    if( [[z objectForKey: @"bildpool"] boolValue]) return @"";
    for( NSString *u in [z objectForKey: @"uids"]) if( [imArchiv containsObject: u] == NO) return @"";
    return [SekhmetLehrfallBrowser importOffen: [z objectForKey: @"uids"]] ? @"◐" : @"✓";   // 1.2 R2-2: ◐ = import did not finish
}

- (void) filtern:(id) sender
{
    NSString *erkl = nil;
    // search once, then the three filters; each filter counts the hits that the OTHER two let through
    NSArray *treffer = [SekhmetLehrfallBrowser zeilen: alle ? : @[] suche: [suchfeld stringValue] person: @"" gruppe: @"" katalog: katalog erklaerung: &erkl];
    NSString *p = [self wahl: personPopup], *g = [self wahl: gruppePopup], *t = [self wahl: tierPopup];
    NSMutableDictionary *nP = [NSMutableDictionary dictionary], *nG = [NSMutableDictionary dictionary], *nT = [NSMutableDictionary dictionary];
    NSMutableSet *personen = [NSMutableSet set], *gruppen = [NSMutableSet set];
    NSMutableArray *m = [NSMutableArray array];
    #define ZAEHLE( d, k) [d setObject: [NSNumber numberWithUnsignedInteger: [[d objectForKey: k] unsignedIntegerValue] + 1] forKey: k]
    for( NSDictionary *z in alle) { [personen addObject: lbStr( [z objectForKey: @"person"])]; [gruppen addObjectsFromArray: [SekhmetLehrfallBrowser gruppenVon: z]]; }
    for( NSDictionary *z in treffer)
    {
        BOOL okP = [SekhmetLehrfallBrowser zeile: z person: p gruppe: nil tiergruppe: nil], okG = [SekhmetLehrfallBrowser zeile: z person: nil gruppe: g tiergruppe: nil],
             okT = [SekhmetLehrfallBrowser zeile: z person: nil gruppe: nil tiergruppe: t];
        if( okG && okT) ZAEHLE( nP, lbStr( [z objectForKey: @"person"]));
        if( okP && okT) for( NSString *x in [SekhmetLehrfallBrowser gruppenVon: z]) ZAEHLE( nG, x);
        if( okP && okG) ZAEHLE( nT, [SekhmetLehrfallBrowser tiergruppe: [z objectForKey: @"species"]]);
        if( okP && okG && okT) { NSMutableDictionary *d = [[z mutableCopy] autorelease]; [d setObject: [self indbFuer: z] forKey: @"indb"]; [m addObject: d]; }
    }
    #undef ZAEHLE
    [personen removeObject: @""];
    NSArray *pl = [[[personen allObjects] filteredArrayUsingPredicate: [NSPredicate predicateWithFormat: @"self != 'Bildpool'"]] sortedArrayUsingSelector: @selector(localizedCaseInsensitiveCompare:)];
    if( [personen containsObject: @"Bildpool"]) pl = [pl arrayByAddingObject: @"Bildpool"];
    [self fuelle: personPopup alle: NSLocalizedString( @"All People", nil) werte: pl zahlen: nP];
    [self fuelle: tierPopup alle: NSLocalizedString( @"All Species", nil) werte: [SekhmetLehrfallBrowser tiergruppenReihenfolge] zahlen: nT];
    [self fuelle: gruppePopup alle: NSLocalizedString( @"All Modalities", nil) werte: [[gruppen allObjects] sortedArrayUsingSelector: @selector(localizedCaseInsensitiveCompare:)] zahlen: nG];
    // hits first, "only in report" / "negated" last (S3, S13); inside each the column the user sorts by
    [m sortUsingDescriptors: [@[ [NSSortDescriptor sortDescriptorWithKey: @"stufe" ascending: YES]] arrayByAddingObjectsFromArray: [table sortDescriptors]]];
    [sicht release]; sicht = [m retain];
    [table reloadData];
    [erklaerungLabel setStringValue: erkl.length ? erkl : (katalog || root == nil ? @"" : NSLocalizedString( @"No keyword catalogue (katalog.json) in the root: plain text search.", nil))];
    if( laeuft == NO) [self setzeStatus: root ? [NSString stringWithFormat: NSLocalizedString( @"%lu of %lu cases (%lu teaching cases, %lu from the Bildpool)", nil), (unsigned long) sicht.count,
                                                  (unsigned long) alle.count, (unsigned long) (alle.count - anzahlBildpool), (unsigned long) anzahlBildpool] : @""];
    [self auswahlGeaendert];
}

- (void) controlTextDidChange:(NSNotification*) n { [self filtern: nil]; }

- (NSInteger) numberOfRowsInTableView:(NSTableView*) t { return sicht.count; }
- (id) tableView:(NSTableView*) t objectValueForTableColumn:(NSTableColumn*) c row:(NSInteger) r { return r < (NSInteger) sicht.count ? [[sicht objectAtIndex: r] objectForKey: [c identifier]] : nil; }
- (void) tableView:(NSTableView*) t sortDescriptorsDidChange:(NSArray*) old { [self filtern: nil]; }
- (void) tableViewSelectionDidChange:(NSNotification*) n { [self auswahlGeaendert]; }

- (NSDictionary*) gewaehlt { NSInteger r = [table selectedRow]; return r >= 0 && r < (NSInteger) sicht.count ? [sicht objectAtIndex: r] : nil; }

- (void) auswahlGeaendert
{
    NSDictionary *z = [self gewaehlt];
    [oeffnenButton setEnabled: z != nil && laeuft == NO];
    [finderButton setEnabled: z != nil];
    [anhangButton setEnabled: z != nil && laeuft == NO && [[z objectForKey: @"attachments"] count] > 0];
    BOOL bp = [[z objectForKey: @"bildpool"] boolValue];
    [oeffnenButton setTitle: bp && [[z objectForKey: @"dicom"] boolValue] == NO ? NSLocalizedString( @"Show in Finder", nil) : NSLocalizedString( @"Open in Database", nil)];
    if( z == nil) { [kommentar setString: @""]; return; }
    if( bp)   // Paket FO: a Bildpool case -- the folder on the NAS, its terms, copies, reports
    {
        NSMutableString *s = [NSMutableString string];
        [s appendFormat: @"%@ · %@ · %@\n", [z objectForKey: @"category"], [z objectForKey: @"animal"], [z objectForKey: @"patient"]];
        if( [[z objectForKey: @"keywords"] length]) [s appendFormat: @"%@: %@\n", NSLocalizedString( @"Keywords", nil), [z objectForKey: @"keywords"]];
        if( [[z objectForKey: @"unsortiert"] count]) [s appendFormat: @"%@: %@\n", NSLocalizedString( @"Unsorted", nil), [[z objectForKey: @"unsortiert"] componentsJoinedByString: @", "]];
        if( [[z objectForKey: @"hint"] length]) [s appendFormat: @"%@: %@\n", NSLocalizedString( @"Note", nil), [z objectForKey: @"hint"]];
        [s appendFormat: @"\n%@\n%@ %@%@", [z objectForKey: @"ordner"], [z objectForKey: @"images"], NSLocalizedString( @"images", nil),
            [[z objectForKey: @"dicom"] boolValue] ? @" · DICOM" : NSLocalizedString( @" · no DICOM (opens in the Finder)", nil)];
        for( NSString *b in [z objectForKey: @"berichte"]) [s appendFormat: @"\n%@: %@", NSLocalizedString( @"Report", nil), [b lastPathComponent]];
        if( [[z objectForKey: @"kopien"] count]) [s appendFormat: @"\n%@: %lu", NSLocalizedString( @"Copies elsewhere in the Bildpool", nil), (unsigned long) [[z objectForKey: @"kopien"] count]];
        [kommentar setString: s];
        return;
    }
    NSMutableString *s = [NSMutableString string];
    [s appendFormat: @"%@ · %@ · %@\n", [z objectForKey: @"category"], [z objectForKey: @"animal"], [z objectForKey: @"patient"]];
    if( [[z objectForKey: @"keywords"] length]) [s appendFormat: @"%@: %@\n", NSLocalizedString( @"Keywords", nil), [z objectForKey: @"keywords"]];
    if( [[z objectForKey: @"attachments"] count])
    {
        NSMutableArray *namen = [NSMutableArray array];
        for( NSString *n in [z objectForKey: @"attachments"]) [namen addObject: [n lastPathComponent]];
        [s appendFormat: @"%@: %@\n", NSLocalizedString( @"Attachments", nil), [namen componentsJoinedByString: @", "]];
    }
    if( [[z objectForKey: @"comment"] length]) [s appendFormat: @"\n%@\n", [z objectForKey: @"comment"]];
    [s appendFormat: @"\n%@ · %@ %@%@", [[z objectForKey: @"zip"] lastPathComponent], [z objectForKey: @"images"], NSLocalizedString( @"images", nil),
        [[z objectForKey: @"report"] boolValue] ? NSLocalizedString( @" · with report", nil) : @""];
    if( [[z objectForKey: @"indb"] isEqualToString: @"◐"])
        [s appendFormat: @"\n\n%@", NSLocalizedString( @"◐ The import of this case did not finish. Open in Database imports the rest.", nil)];
    [kommentar setString: s];
}

- (void) imFinder:(id) sender
{
    NSDictionary *z = [self gewaehlt];
    if( z) [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs: @[ [NSURL fileURLWithPath: [[z objectForKey: @"bildpool"] boolValue] ? [z objectForKey: @"ordner"] : [z objectForKey: @"zip"]]]];
}

- (void) anhaengeOeffnen:(id) sender
{
    NSDictionary *z = [self gewaehlt];
    if( z == nil || laeuft || [[z objectForKey: @"attachments"] count] == 0) return;
    laeuft = YES; [spinner startAnimation: nil]; [self auswahlGeaendert];
    [self setzeStatus: NSLocalizedString( @"Unpacking the attachments…", nil)];
    NSDictionary *zeile = [[z copy] autorelease];
    dispatch_async( dispatch_get_global_queue( DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSArray *pfade = [[SekhmetLehrfallBrowser anhaengeAuspacken: zeile] retain];
        dispatch_async( dispatch_get_main_queue(), ^{
            [pfade autorelease];
            laeuft = NO; [spinner stopAnimation: nil]; [self auswahlGeaendert];
            for( NSString *p in pfade) [[NSWorkspace sharedWorkspace] openURL: [NSURL fileURLWithPath: p]];
            NSUInteger soll = [[zeile objectForKey: @"attachments"] count];
            if( pfade.count == soll) [self setzeStatus: [NSString stringWithFormat: NSLocalizedString( @"%lu attachment(s) opened (a copy; the case stays as it is)", nil), (unsigned long) pfade.count]];
            else { [self setzeStatus: [NSString stringWithFormat: NSLocalizedString( @"Only %lu of %lu attachments could be read from the ZIP.", nil), (unsigned long) pfade.count, (unsigned long) soll]]; NSBeep(); }
        });
    });
}

- (void) zeigeInDatenbank:(NSArray*) studien
{
    BrowserController *b = [BrowserController currentBrowser];
    if( studien.count == 0 || b == nil) return;
    [[b window] makeKeyAndOrderFront: nil];
    [b selectThisStudy: [studien firstObject]];
}

- (void) oeffnen:(id) sender
{
    NSDictionary *z = [self gewaehlt];
    if( z == nil || laeuft) return;
    DicomDatabase *db = [DicomDatabase activeLocalDatabase];
    if( [[z objectForKey: @"bildpool"] boolValue])   // Paket FO (B5): DICOM -> a COPY is imported, the NAS folder stays untouched; else the Finder
    {
        if( [[z objectForKey: @"dicom"] boolValue] == NO) { [self imFinder: nil]; [self setzeStatus: NSLocalizedString( @"No DICOM in this case: shown in the Finder.", nil)]; return; }
        laeuft = YES; [spinner startAnimation: nil]; [self auswahlGeaendert];
        [SekhmetLehrfallBrowser importiereBildpool: z database: db status: ^( NSString *s) { [self setzeStatus: s]; } fertig: ^( NSString *fehler, NSArray *studien) {
            laeuft = NO; [spinner stopAnimation: nil]; [self auswahlGeaendert];
            if( fehler) { [self setzeStatus: fehler]; NSBeep(); }
            else { [self setzeStatus: [NSString stringWithFormat: NSLocalizedString( @"Imported from the Bildpool (a copy): %@", nil), [z objectForKey: @"patient"]]]; [self zeigeInDatenbank: studien]; }
        }];
        return;
    }
    NSArray *da = [SekhmetLehrfallBrowser studienFuer: [z objectForKey: @"uids"] database: db];
    if( da.count == [[z objectForKey: @"uids"] count] && [SekhmetLehrfallBrowser importOffen: [z objectForKey: @"uids"]] == NO) { [self setzeStatus: NSLocalizedString( @"Already in this database: selected there.", nil)]; [self zeigeInDatenbank: da]; return; }
    laeuft = YES; [spinner startAnimation: nil]; [self auswahlGeaendert];
    [SekhmetLehrfallBrowser importiere: z database: db status: ^( NSString *s) { [self setzeStatus: s]; } fertig: ^( NSString *fehler, NSArray *studien) {
        laeuft = NO; [spinner stopAnimation: nil];
        [self archivNeu]; [self filtern: nil];
        if( fehler) { [self setzeStatus: fehler]; NSBeep(); }
        else { [self setzeStatus: [NSString stringWithFormat: NSLocalizedString( @"Imported: %@ (album Teaching Cases)", nil), [z objectForKey: @"category"]]]; [self zeigeInDatenbank: studien]; }
    }];
}

- (void) ordnerWaehlen:(id) sender
{
    NSOpenPanel *op = [NSOpenPanel openPanel];
    [op setCanChooseDirectories: YES]; [op setCanChooseFiles: NO]; [op setCanCreateDirectories: YES];
    [op setMessage: NSLocalizedString( @"Choose YOUR teaching case folder, e.g. Teaching Cases/<your name> on the NAS. The browser also shows the folders next to it.", nil)];
    NSString *eigener = [[NSUserDefaults standardUserDefaults] stringForKey: lbOwnFolderKey];
    if( eigener.length) [op setDirectoryURL: [NSURL fileURLWithPath: eigener]];
    if( [op runModal] != NSModalResponseOK) return;
    NSString *p = [[op URL] path];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSMutableDictionary *kinder = [NSMutableDictionary dictionary];
    for( NSString *k in [fm contentsOfDirectoryAtPath: p error: NULL])
    {
        BOOL d = NO;
        if( [k hasPrefix: @"."] || [fm fileExistsAtPath: [p stringByAppendingPathComponent: k] isDirectory: &d] == NO || d == NO) continue;
        [kinder setObject: [fm contentsOfDirectoryAtPath: [p stringByAppendingPathComponent: k] error: NULL] ? : @[] forKey: k];
    }
    if( [SekhmetLehrfallBrowser istWurzelAllerPersonen: kinder])
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"This is the folder of all people.", nil)];
        [a setInformativeText: NSLocalizedString( @"Choose your own folder inside it (e.g. Teaching Cases/<your name>). Your exports go there; the browser shows the others too.", nil)];
        [a runModal];
        return;
    }
    [[NSUserDefaults standardUserDefaults] setObject: p forKey: lbOwnFolderKey];
    [SekhmetTeachingCase rememberVolumeOf: p];
    [self neuLaden];
}

- (void) windowWillClose:(NSNotification*) n
{
    if( laeuft) return;   // an import is still running: the window object stays until it is done
    [lbFenster autorelease]; lbFenster = nil;
}

@end

@implementation SekhmetLehrfallBrowser (App)

+ (void) zeige:(id) sender
{
    if( lbFenster == nil) lbFenster = [[SekhmetLehrfallFenster alloc] init];
    [lbFenster showWindow: nil];
    [[lbFenster window] makeKeyAndOrderFront: nil];
    [lbFenster neuLaden];
}

+ (NSArray*) scanne:(NSString*) root
{
    NSFileManager *fm = [[[NSFileManager alloc] init] autorelease];
    NSMutableArray *r = [NSMutableArray array];
    if( root.length == 0) return r;
    NSDirectoryEnumerator *en = [fm enumeratorAtURL: [NSURL fileURLWithPath: root] includingPropertiesForKeys: @[ NSURLIsRegularFileKey]
                                            options: NSDirectoryEnumerationSkipsHiddenFiles | NSDirectoryEnumerationSkipsPackageDescendants errorHandler: nil];
    for( NSURL *u in en)
    {
        if( [en level] > 5) { [en skipDescendants]; continue; }
        NSString *p = [u path];
        if( [p hasSuffix: @".zip.json"] == NO) continue;
        NSString *zip = [p stringByDeletingPathExtension];
        if( [fm fileExistsAtPath: zip] == NO) continue;   // a ZIP being written (.part) or one removed by hand
        NSDictionary *fall = [SekhmetTeachingCase caseFromJSON: [NSData dataWithContentsOfFile: p]];
        NSDictionary *z = [self zeileAus: fall zip: zip root: root];
        if( z) [r addObject: z];
    }
    [r sortUsingDescriptors: @[ [NSSortDescriptor sortDescriptorWithKey: @"exported" ascending: NO], [NSSortDescriptor sortDescriptorWithKey: @"date" ascending: NO]]];
    return r;
}

#pragma mark - test hook

#if SEKHVET_TESTHAKEN
// A case that is NOT in the database: one image of the test study, rewritten with new UIDs and patient, + case.json + report PDF.
static NSString* lbFremderFall( NSString *ordner, DicomStudy *vorlage, NSString **studyUID, BOOL ausbruch)
{
    NSString *quelle = nil;
    for( DicomSeries *se in [[vorlage valueForKey: @"series"] allObjects])
    {
        // an image, not the database's own SR series ("OsiriX Annotations SR" appears once a test marked the study): those
        // would be imported as "OsiriX …" series, which check 11 does not count
        if( [[se name] hasPrefix: @"OsiriX "] || [[[se valueForKey: @"modality"] description] isEqualToString: @"SR"]) continue;
        for( DicomImage *im in [[se valueForKey: @"images"] allObjects]) if( [[NSFileManager defaultManager] fileExistsAtPath: [im completePath]]) { quelle = [im completePath]; break; }
        if( quelle) break;
    }
    if( quelle == nil) return nil;
    NSString *tmp = [ordner stringByAppendingPathComponent: @"bau"];
    [[NSFileManager defaultManager] createDirectoryAtPath: tmp withIntermediateDirectories: YES attributes: nil error: NULL];
    DCMObject *o = [DCMObject objectWithContentsOfFile: quelle decodingPixelData: NO];
    [o newStudyInstanceUID]; [o newSeriesInstanceUID]; [o newSOPInstanceUID];
    NSString *uid = [[o attributeValueWithName: @"StudyInstanceUID"] description];
    [o setAttributeValues: [NSMutableArray arrayWithObject: @"FL-Browser^Testfall"] forName: @"PatientsName"];
    [o setAttributeValues: [NSMutableArray arrayWithObject: @"FL-BROWSER-TEST"] forName: @"PatientID"];
    NSString *dcm = [tmp stringByAppendingPathComponent: @"IM0001.dcm"];
    if( [o writeToFile: dcm withTransferSyntax: [o transferSyntax] quality: DCMLosslessQuality atomically: YES] == NO) return nil;
    NSDictionary *info = @{ @"group": @"CT", @"region": @"Thorax", @"species": @"Cat", @"breed": @"Testkatze", @"keywords": @[ @"Browsertest", @"Fremdfall"],
                            @"comment": @"Fall von der anderen Person", @"patient": @"FL-Browser Testfall", @"patientID": @"FL-BROWSER-TEST", @"exportedBy": @"Andere",
                            @"report": @[ @"report/report.pdf"], @"exported": [NSDate date], @"attachments": @[ @"attachments/Paper Fremd Müller.pdf"],
                            @"studies": @[ @{ @"date": [NSDate date], @"description": @"Browsertest", @"uid": uid, @"modality": @"CT", @"images": @1}]};
    NSData *json = [SekhmetTeachingCase caseJSONFor: info];
    NSString *jp = [tmp stringByAppendingPathComponent: @"case.json"], *pdf = [tmp stringByAppendingPathComponent: @"report.pdf"];
    [json writeToFile: jp atomically: YES];
    NSTextView *tv = [[[NSTextView alloc] initWithFrame: NSMakeRect( 0, 0, 300, 100)] autorelease];
    [tv setString: @"Befund Fremdfall"];
    [[tv dataWithPDFInsideRect: [tv bounds]] writeToFile: pdf atomically: YES];
    NSString *zielOrdner = [ordner stringByAppendingPathComponent: @"TC/Ben/CT/Thorax"];
    [[NSFileManager defaultManager] createDirectoryAtPath: zielOrdner withIntermediateDirectories: YES attributes: nil error: NULL];
    NSString *zip = [zielOrdner stringByAppendingPathComponent: @"2026-11_CT-Thorax_Cat-Testkatze_Browsertest.zip"];
    SekhmetZipWriter *zw = [[[SekhmetZipWriter alloc] initWithPath: zip deflate: YES] autorelease];
    BOOL c = NO;
    [zw addFile: jp name: @"case.json" cancel: &c];
    [zw addFile: pdf name: @"report/report.pdf" cancel: &c];
    [zw addFile: pdf name: @"attachments/Paper Fremd Müller.pdf" cancel: &c];   // Paket FM
    [zw addFile: dcm name: @"DICOM/S001 Test/IM0001.dcm" cancel: &c];
    if( ausbruch) [zw addFile: jp name: @"DICOM/../../ausbruch.dcm" cancel: &c];
    [zw finish];
    [json writeToFile: [zip stringByAppendingPathExtension: @"json"] atomically: YES];
    if( studyUID) *studyUID = uid;
    return zip;
}

+ (void) debugTestFromEnvironment
{
    const char *w = sekhvetTesthaken( "SEKHVET_TC_BROWSER_TEST");
    if( w == NULL) return;
    NSString *dir = [NSString stringWithUTF8String: w];
    const char *p1 = sekhvetTesthaken( "SEKHVET_TC_BROWSER_PID");
    NSString *pid = p1 ? [NSString stringWithUTF8String: p1] : @"";
    NSFileManager *fm = [NSFileManager defaultManager];
    DicomDatabase *db = [DicomDatabase activeLocalDatabase];
    __block int ok = 0, n = 0;
    #define PRUEFE( name, bedingung) do { n++; BOOL b_ = (bedingung); if( b_) ok++; NSLog( @"TC-Browser-Test %@ %@", b_ ? @"ok  " : @"FAIL", name); } while( 0)
    NSString *root = [dir stringByAppendingPathComponent: @"TC"];
    NSString *eigen = [root stringByAppendingPathComponent: @"Anna"];
    [fm createDirectoryAtPath: eigen withIntermediateDirectories: YES attributes: nil error: NULL];
    NSArray *s1 = [db objectsForEntity: db.studyEntity predicate: [NSPredicate predicateWithFormat: @"patientID == %@", pid]];
    PRUEFE( @"1 test study there", s1.count > 0);

    // 2 own case exported by FI's core into Anna/
    NSString *err = nil;
    NSDictionary *c1 = [SekhmetTeachingCase collectStudies: s1 error: &err];
    NSDictionary *v = @{ @"group": [c1 objectForKey: @"group"] ? : @"CT", @"region": @"Other", @"species": @"Dog", @"breed": @"Testrasse", @"keywords": @[ @"Eigenfall", @"Lunge"],
                         @"comment": @"Eigener Fall", @"root": eigen, @"reportPath": @"", @"replacing": @"", @"exportedBy": @"Anna"};
    NSDictionary *job = c1 ? [SekhmetTeachingCase prepareJobFor: c1 values: v error: &err] : nil;
    BOOL cancel = NO;
    NSDictionary *r = job ? [SekhmetTeachingCase writeCase: job progress: nil cancel: &cancel] : nil;
    PRUEFE( @"2 own case exported", [[r objectForKey: @"status"] isEqualToString: @"ok"]);
    // 3 a foreign case (not in the DB) in Ben/, with an entry trying to leave the folder; junk next to it
    NSString *fremdUID = nil;
    NSString *fremdZip = lbFremderFall( dir, [s1 firstObject], &fremdUID, YES);
    [fm createDirectoryAtPath: [root stringByAppendingPathComponent: @"Ben/MRI/Neuro"] withIntermediateDirectories: YES attributes: nil error: NULL];
    [@"{kaputt" writeToFile: [root stringByAppendingPathComponent: @"Ben/MRI/Neuro/x.zip.json"] atomically: YES encoding: NSUTF8StringEncoding error: NULL];
    [@"{}" writeToFile: [root stringByAppendingPathComponent: @"Ben/MRI/Neuro/y.zip.json"] atomically: YES encoding: NSUTF8StringEncoding error: NULL];
    [@"x" writeToFile: [root stringByAppendingPathComponent: @"Ben/MRI/Neuro/y.zip"] atomically: YES encoding: NSUTF8StringEncoding error: NULL];
    PRUEFE( @"3 foreign case built", fremdZip != nil);

    // 4 scan: two cases, persons right, junk ignored
    NSArray *zeilen = [self scanne: root];
    NSArray *personen = [[zeilen valueForKey: @"person"] sortedArrayUsingSelector: @selector(compare:)];
    PRUEFE( ([NSString stringWithFormat: @"4 scan: %lu cases, persons %@", (unsigned long) zeilen.count, [personen componentsJoinedByString: @","]]), (zeilen.count == 2 && [personen isEqualToArray: @[ @"Anna", @"Ben"]]));
    NSArray *treffer = [self zeilen: zeilen suche: @"TESTKATZE browsertest" person: @"" gruppe: @""];
    PRUEFE( ([NSString stringWithFormat: @"5 search 'testkatze browsertest' finds the foreign case only: %@", [[treffer valueForKey: @"person"] componentsJoinedByString: @","]]),
            (treffer.count == 1 && [[[treffer firstObject] objectForKey: @"zip"] lastPathComponent] && [[[[treffer firstObject] objectForKey: @"zip"] lastPathComponent] isEqualToString: [fremdZip lastPathComponent]]));
    PRUEFE( @"6 filter person Anna", [[[self zeilen: zeilen suche: @"" person: @"anna" gruppe: @""] valueForKey: @"person"] isEqualToArray: @[ @"Anna"]]);
    // Paket FM: the foreign case has one attachment -- found by its name, unpacked as a PDF copy (never imported)
    NSArray *mitPaper = [self zeilen: zeilen suche: @"paper muller" person: @"" gruppe: @""];
    NSArray *ausgepackt = mitPaper.count ? [self anhaengeAuspacken: [mitPaper firstObject]] : nil;
    PRUEFE( ([NSString stringWithFormat: @"6a search finds the attachment name, clip '%@', unpacked %lu: %@", [[mitPaper firstObject] objectForKey: @"clip"], (unsigned long) ausgepackt.count, [[ausgepackt firstObject] lastPathComponent]]),
            mitPaper.count == 1 && [[[mitPaper firstObject] objectForKey: @"clip"] isEqualToString: @"1"] && ausgepackt.count == 1
            && [SekhmetTeachingCase isPDFAtPath: [ausgepackt firstObject]] && [[[[ausgepackt firstObject] lastPathComponent] precomposedStringWithCanonicalMapping] isEqualToString: @"Paper Fremd Müller.pdf"]);
    NSDictionary *eigenZ = [[self zeilen: zeilen suche: @"" person: @"Anna" gruppe: @""] firstObject];
    PRUEFE( @"6b own case without attachments: no clip, nothing to unpack", [[eigenZ objectForKey: @"clip"] isEqualToString: @""] && [[self anhaengeAuspacken: eigenZ] count] == 0);
    if( ausgepackt.count) [fm removeItemAtPath: [[ausgepackt firstObject] stringByDeletingLastPathComponent] error: NULL];

    // 7 own case is in the DB already: found, no import needed
    NSDictionary *eigeneZeile = [[self zeilen: zeilen suche: @"" person: @"Anna" gruppe: @""] firstObject];
    PRUEFE( @"7 own case: all studies already in the DB", [[self studienFuer: [eigeneZeile objectForKey: @"uids"] database: db] count] == [[eigeneZeile objectForKey: @"uids"] count]);
    // 1.2 R2-2: a case that was never imported here carries no mark; an unfinished import does, and only that
    NSArray *vorherOffen = [[[[NSUserDefaults standardUserDefaults] arrayForKey: @"SekhmetTeachingCaseImportOpen"] retain] autorelease];
    BOOL eigenOffenVorher = [self importOffen: [eigeneZeile objectForKey: @"uids"]];
    lbImportOffenSetzen( [eigeneZeile objectForKey: @"uids"], YES);
    BOOL eigenOffen = [self importOffen: [eigeneZeile objectForKey: @"uids"]];
    lbImportOffenSetzen( [eigeneZeile objectForKey: @"uids"], NO);
    PRUEFE( ([NSString stringWithFormat: @"7a unfinished mark: before %d, set %d, cleared %d", eigenOffenVorher, eigenOffen, [self importOffen: [eigeneZeile objectForKey: @"uids"]]]),
            eigenOffenVorher == NO && eigenOffen == YES && [self importOffen: [eigeneZeile objectForKey: @"uids"]] == NO);

    // 8-11 import the foreign case (async), then check and clean up
    NSDictionary *fremd = [[self zeilen: zeilen suche: @"browsertest" person: @"" gruppe: @""] firstObject];
    PRUEFE( @"8 foreign case not in the DB before", [[self studienFuer: @[ fremdUID] database: db] count] == 0);
    __block BOOL offenWaehrend = NO;
    [self importiere: fremd database: db status: ^( NSString *t) { offenWaehrend = offenWaehrend || [self importOffen: @[ fremdUID]]; } fertig: ^( NSString *fehler, NSArray *studien) {
        DicomStudy *st = [studien firstObject];
        PRUEFE( ([NSString stringWithFormat: @"9 imported: %@ (%@)", st ? [st studyInstanceUID] : @"-", fehler ? : @"ok"]), fehler == nil && studien.count == 1);
        PRUEFE( ([NSString stringWithFormat: @"9a open while importing %d, cleared when complete %d", offenWaehrend, [self importOffen: @[ fremdUID]] == NO]), offenWaehrend && [self importOffen: @[ fremdUID]] == NO);
        if( vorherOffen) [[NSUserDefaults standardUserDefaults] setObject: vorherOffen forKey: @"SekhmetTeachingCaseImportOpen"];
        PRUEFE( ([NSString stringWithFormat: @"10 marked '%@' + report '%@'", [st comment3], [[st reportURL] lastPathComponent]]),
                [[st comment3] hasPrefix: @"TC: CT Thorax · Cat, Testkatze"] && [[[st reportURL] pathExtension] isEqualToString: @"pdf"] && [fm fileExistsAtPath: [st reportURL]]);
        NSMutableSet *dateien = [NSMutableSet set];   // files, not image objects (a multi-frame file has several)
        NSMutableArray *serienNamen = [NSMutableArray array];   // the database adds its own SR series for comments/report ("OsiriX … SR"): not imported
        for( DicomSeries *se in [[st valueForKey: @"series"] allObjects])
        {
            [serienNamen addObject: [NSString stringWithFormat: @"%@(%lu)", [se name], (unsigned long) [[se valueForKey: @"images"] count]]];
            if( [[se name] hasPrefix: @"OsiriX "]) continue;
            for( DicomImage *im in [[se valueForKey: @"images"] allObjects]) if( [im completePath]) [dateien addObject: [im completePath]];
        }
        NSUInteger bilder = dateien.count;
        BOOL draussen = [fm fileExistsAtPath: [NSTemporaryDirectory() stringByAppendingPathComponent: @"ausbruch.dcm"]] || [fm fileExistsAtPath: [[NSTemporaryDirectory() stringByDeletingLastPathComponent] stringByAppendingPathComponent: @"ausbruch.dcm"]];
        PRUEFE( ([NSString stringWithFormat: @"11 nothing written outside the unpack folder (outside: %@), only the 1 DICOM file imported (%lu; series %@)", draussen ? @"YES" : @"no", (unsigned long) bilder, [serienNamen componentsJoinedByString: @" | "]]), (draussen == NO && bilder == 1));
        // clean up: the imported study goes (files, report), the test DB is as before
        if( st)
        {
            if( [st reportURL]) [fm removeItemAtPath: [st reportURL] error: NULL];
            for( DicomSeries *se in [[st valueForKey: @"series"] allObjects])
                for( DicomImage *im in [[se valueForKey: @"images"] allObjects]) [fm removeItemAtPath: [im completePath] error: NULL];
            [[db managedObjectContext] deleteObject: st];
            [db save: nil];
        }
        PRUEFE( @"12 cleaned up", [[self studienFuer: @[ fremdUID] database: db] count] == 0);

        // ---- Paket FO: keyword catalogue + Bildpool (pool root = the folder above the teaching case root, like "1 BILDPOOL") ----
        NSString *bpDicom = [dir stringByAppendingPathComponent: @"BP/2299999Kz Trümmerfraktur Tibia /CT/1 Serie"];   // trailing space as on the NAS
        NSString *bpJpg = [dir stringByAppendingPathComponent: @"BP/2299998Hd Ileus kein FK"];
        [fm createDirectoryAtPath: bpDicom withIntermediateDirectories: YES attributes: nil error: NULL];
        [fm createDirectoryAtPath: bpJpg withIntermediateDirectories: YES attributes: nil error: NULL];
        [@"jpg" writeToFile: [bpJpg stringByAppendingPathComponent: @"a.jpg"] atomically: YES encoding: NSUTF8StringEncoding error: NULL];
        NSString *quelle = nil;
        for( DicomSeries *se in [[[s1 firstObject] valueForKey: @"series"] allObjects])
        {
            if( [[se name] hasPrefix: @"OsiriX "] || [[[se valueForKey: @"modality"] description] isEqualToString: @"SR"]) continue;
            for( DicomImage *im in [[se valueForKey: @"images"] allObjects]) if( [fm fileExistsAtPath: [im completePath]]) { quelle = [im completePath]; break; }
            if( quelle) break;
        }
        DCMObject *o = quelle ? [DCMObject objectWithContentsOfFile: quelle decodingPixelData: NO] : nil;
        [o newStudyInstanceUID]; [o newSeriesInstanceUID]; [o newSOPInstanceUID];
        NSString *bpUID = [[o attributeValueWithName: @"StudyInstanceUID"] description];
        [o setAttributeValues: [NSMutableArray arrayWithObject: @"FO-Bildpool^Testfall"] forName: @"PatientsName"];
        [o setAttributeValues: [NSMutableArray arrayWithObject: @"FO-BILDPOOL-TEST"] forName: @"PatientID"];
        NSString *bpDatei = [bpDicom stringByAppendingPathComponent: @"IM0001.dcm"];
        BOOL geschrieben = o && [o writeToFile: bpDatei withTransferSyntax: [o transferSyntax] quality: DCMLosslessQuality atomically: YES];
        NSDictionary *katDaten = @{ @"regeln": @{ @"nur_token": @[]}, @"region_begriff": @{ @"Thorax": @"thorax"},
            @"begriffe": @[ @{ @"id": @"trauma", @"en": @"trauma", @"de": @[ @"Trauma", @"Unfall"], @"lat": @"", @"achse": @"U", @"kuerzel": @[], @"kuerzel_cs": @[]},
                            @{ @"id": @"fracture", @"en": @"fracture", @"de": @[ @"Fraktur"], @"lat": @"", @"achse": @"B", @"parent": @"trauma", @"kuerzel": @[ @"Fx"], @"kuerzel_cs": @[]},
                            @{ @"id": @"comminuted-fracture", @"en": @"comminuted fracture", @"de": @[ @"Trümmerfraktur"], @"lat": @"", @"achse": @"B", @"parent": @"fracture", @"kuerzel": @[], @"kuerzel_cs": @[]},
                            @{ @"id": @"tibia", @"en": @"tibia", @"de": @[ @"Tibia"], @"lat": @"", @"achse": @"A", @"kuerzel": @[], @"kuerzel_cs": @[]},
                            @{ @"id": @"foreign-body", @"en": @"foreign body", @"de": @[ @"Fremdkörper"], @"lat": @"", @"achse": @"B", @"kuerzel": @[ @"FK"], @"kuerzel_cs": @[]},
                            @{ @"id": @"ileus", @"en": @"ileus", @"de": @[ @"Ileus"], @"lat": @"", @"achse": @"B", @"kuerzel": @[], @"kuerzel_cs": @[]},
                            @{ @"id": @"lung", @"en": @"lung", @"de": @[ @"Lunge"], @"lat": @"Pulmo", @"achse": @"A", @"kuerzel": @[], @"kuerzel_cs": @[]},
                            @{ @"id": @"thorax", @"en": @"thorax", @"de": @[ @"Thorax"], @"lat": @"", @"achse": @"A", @"kuerzel": @[], @"kuerzel_cs": @[]}],
            @"tierarten": @[ @{ @"id": @"Cat", @"namen": @[ @"Katze"], @"codes": @[ @"Kz", @"Kt"]}, @{ @"id": @"Dog", @"namen": @[ @"Hund"], @"codes": @[ @"Hd"]}],
            @"modalitaeten": @[ @{ @"id": @"CT", @"namen": @[], @"codes": @[ @"CT"]}], @"zusatz": @[], @"kontext": @[]};
        NSDictionary *idxDaten = @{ @"format": @1, @"faelle": @[
            @{ @"key": @"nr:a", @"name": @"2299999Kz Trümmerfraktur Tibia ", @"pfad": @"BP/2299999Kz Trümmerfraktur Tibia ", @"kopien": @[], @"tierart": @"Cat", @"modalitaet": @[ @"CT"],
               @"region": @[ @"Musculoskeletal"], @"begriffe": @[ @"comminuted-fracture", @"tibia"], @"verneint": @[], @"nur_bericht": @[], @"unsortiert": @[], @"berichte": @[],
               @"bericht_text": @"", @"bilder": @1, @"dicom": @YES},
            @{ @"key": @"nr:b", @"name": @"2299998Hd Ileus kein FK", @"pfad": @"BP/2299998Hd Ileus kein FK", @"kopien": @[], @"tierart": @"Dog", @"modalitaet": @[ @"Radiography"],
               @"region": @[ @"Abdomen"], @"begriffe": @[ @"ileus"], @"verneint": @[ @"foreign-body"], @"nur_bericht": @[], @"unsortiert": @[], @"berichte": @[],
               @"bericht_text": @"", @"bilder": @1, @"dicom": @NO},
            @{ @"key": @"nr:c", @"name": @"boese", @"pfad": @"../../etc", @"tierart": @"Cat", @"begriffe": @[ @"fracture"], @"dicom": @YES}]};
        [[NSJSONSerialization dataWithJSONObject: katDaten options: 0 error: NULL] writeToFile: [root stringByAppendingPathComponent: @"katalog.json"] atomically: YES];
        [[NSJSONSerialization dataWithJSONObject: idxDaten options: 0 error: NULL] writeToFile: [root stringByAppendingPathComponent: @"bildpool-index.json"] atomically: YES];
        SekhmetSchlagwortKatalog *kat = [SekhmetSchlagwortKatalog katalogAusDaten: [NSData dataWithContentsOfFile: [root stringByAppendingPathComponent: @"katalog.json"]]];
        NSArray *bpZeilen = [self zeilenAusBildpool: idxDaten poolRoot: dir katalog: kat];
        PRUEFE( ([NSString stringWithFormat: @"13 Bildpool rows %lu (a path leaving the pool dropped), test DICOM written %@", (unsigned long) bpZeilen.count, geschrieben ? @"yes" : @"NO"]),
                kat && bpZeilen.count == 2 && geschrieben);
        NSMutableArray *alle2 = [NSMutableArray array];
        for( NSDictionary *z in [self scanne: root]) [alle2 addObject: [self mitSuchfeldern: z katalog: kat]];
        [alle2 addObjectsFromArray: bpZeilen];
        NSString *erkl = nil;
        NSArray *t1 = [self zeilen: alle2 suche: @"Katze Trauma" person: @"" gruppe: @"" katalog: kat erklaerung: &erkl];
        PRUEFE( ([NSString stringWithFormat: @"14 'Katze Trauma' finds the comminuted tibia fracture of a cat in the Bildpool (%lu; '%@')", (unsigned long) t1.count, erkl]),
                t1.count == 1 && [[[t1 firstObject] objectForKey: @"bildpool"] boolValue] && [[[t1 firstObject] objectForKey: @"stufe"] integerValue] == 0 && [erkl rangeOfString: @"comminuted fracture"].location != NSNotFound);
        NSArray *t2 = [self zeilen: alle2 suche: @"Fremdkörper" person: @"" gruppe: @"Radiography" katalog: kat erklaerung: NULL];
        PRUEFE( ([NSString stringWithFormat: @"15 'Fremdkörper' + Radiography: the 'kein FK' case comes negated (%lu, '%@')", (unsigned long) t2.count, [[t2 firstObject] objectForKey: @"hint"]]),
                t2.count == 1 && [[[t2 firstObject] objectForKey: @"stufe"] integerValue] == 2);
        NSArray *t3 = [self zeilen: alle2 suche: @"Lunge" person: @"Anna" gruppe: @"" katalog: kat erklaerung: NULL];
        PRUEFE( ([NSString stringWithFormat: @"16 own teaching case found through the catalogue ('Lunge' -> lung): %lu", (unsigned long) t3.count]), t3.count == 1);
        NSDictionary *vorher = [fm attributesOfItemAtPath: bpDatei error: NULL];
        NSUInteger dateienVorher = [[fm subpathsOfDirectoryAtPath: [dir stringByAppendingPathComponent: @"BP"] error: NULL] count];
        NSDictionary *bpZeile = [t1 firstObject];
        [self importiereBildpool: bpZeile database: db status: nil fertig: ^( NSString *fehler2, NSArray *studien2) {
            DicomStudy *st2 = [studien2 firstObject];
            PRUEFE( ([NSString stringWithFormat: @"17 Bildpool case imported as a copy: %@ (%@)", st2 ? [st2 studyInstanceUID] : @"-", fehler2 ? : @"ok"]),
                    fehler2 == nil && studien2.count == 1 && [[st2 studyInstanceUID] isEqualToString: bpUID]);
            NSDictionary *nachher = [fm attributesOfItemAtPath: bpDatei error: NULL];
            NSUInteger dateienNachher = [[fm subpathsOfDirectoryAtPath: [dir stringByAppendingPathComponent: @"BP"] error: NULL] count];
            PRUEFE( ([NSString stringWithFormat: @"18 the Bildpool folder is untouched (files %lu -> %lu, size and date same)", (unsigned long) dateienVorher, (unsigned long) dateienNachher]),
                    dateienVorher == dateienNachher && [[vorher fileModificationDate] isEqualToDate: [nachher fileModificationDate]] && [vorher fileSize] == [nachher fileSize] && nachher != nil);
            BOOL ohneTC = st2 && [[st2 comment3] hasPrefix: @"TC:"] == NO;
            if( st2)
            {
                for( DicomSeries *se in [[st2 valueForKey: @"series"] allObjects])
                    for( DicomImage *im in [[se valueForKey: @"images"] allObjects]) [fm removeItemAtPath: [im completePath] error: NULL];
                [[db managedObjectContext] deleteObject: st2];
                [db save: nil];
            }
            PRUEFE( @"19 no TC: mark on a Bildpool import; cleaned up", ohneTC && [[self studienFuer: @[ bpUID ? : @"-"] database: db] count] == 0);

        // the window opens and lists (smoke test, owner folder pointed at the test folder)
        NSString *alt = [[[NSUserDefaults standardUserDefaults] stringForKey: lbOwnFolderKey] retain];
        [[NSUserDefaults standardUserDefaults] setObject: eigen forKey: lbOwnFolderKey];
        // Paket FP: opened through the "Case Browser" button of the database toolbar (colour symbol), like a click
        NSToolbarItem *knopf = nil;
        for( NSToolbarItem *it in [[[[BrowserController currentBrowser] window] toolbar] items])
            if( [[it itemIdentifier] isEqualToString: @"SekhmetTeachingCaseBrowser"]) knopf = it;
        BOOL farbig = [[[knopf image] accessibilityDescription] isEqualToString: @"teachingcasebrowser"];
        BOOL geklickt = knopf && [NSApp sendAction: [knopf action] to: [knopf target] from: knopf];
        if( geklickt == NO) [self zeige: nil];
        PRUEFE( ([NSString stringWithFormat: @"22 toolbar button '%@' there with the colour symbol, a click opens the browser", [knopf label] ? : @"-"]), knopf && farbig && geklickt && lbFenster != nil);
        dispatch_after( dispatch_time( DISPATCH_TIME_NOW, 4 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            PRUEFE( ([NSString stringWithFormat: @"20 window lists %ld cases (2 teaching cases + 2 Bildpool)", (long) [lbFenster zeilenAnzahl]]), lbFenster && [lbFenster zeilenAnzahl] == 4);
            NSArray *titel = [lbFenster filterTitel];
            [lbFenster waehleTier: @"Cat"];
            NSInteger katzen = [lbFenster zeilenAnzahl];
            [lbFenster waehleTier: nil];
            PRUEFE( ([NSString stringWithFormat: @"21 filters with counts (%@), species Cat -> %ld rows", [titel componentsJoinedByString: @" | "], (long) katzen]),
                    [titel containsObject: @"Bildpool (2)"] && [titel containsObject: @"Cat (2)"] && [titel containsObject: @"Exotics (0)"] && katzen == 2);
            [[lbFenster window] close];
            if( alt) [[NSUserDefaults standardUserDefaults] setObject: alt forKey: lbOwnFolderKey]; else [[NSUserDefaults standardUserDefaults] removeObjectForKey: lbOwnFolderKey];
            [alt release];
            NSLog( @"TC-Browser-Test ERGEBNIS %d/%d", ok, n);
        });
        }];
    }];
}
#else
+ (void) debugTestFromEnvironment {}
#endif

@end
#endif
