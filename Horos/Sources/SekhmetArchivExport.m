// Teil des SekhVet-Forks von Horos, LGPL-3.0.
// SekhVet Paket ER (06.11.2026): Archiv-Export. Siehe Header.
//
// Lesen: wie horos_export.py ueber eine Kopie von Database.sql (+ -wal/-shm) in einem Temp-Ordner, abgefragt mit
// /usr/bin/sqlite3 (in macOS enthalten) - fuer die eigene und eine fremde Datenbank derselbe Weg; in den Quellordner
// wird nie geschrieben. Schreiben: eigener ZIP-Schreiber (SekhmetZipWriter: UTF-8-Namen, Zip64, ungepackt wie das Skript oder
// Deflate) nach "<zip>.part", danach unabhaengig nachgelesen mit /usr/bin/zipinfo (Zahl der Eintraege) und /usr/bin/unzip -t
// (jede Pruefsumme), erst dann umbenannt.

#import "SekhmetArchivExport.h"
#import "SekhmetZipWriter.h" // SekhVet Paket FI: interface moved to its own header
#import "SekhmetTesthaken.h"
#import "SekhmetZipPfad.h"   // SekhVet 1.2: ZIP names with [ ] * ?
#import "BrowserController.h"
#import "DicomDatabase.h"
#import "DicomStudy.h"
#include <zlib.h>
#include <libkern/OSByteOrder.h>
#include <sys/mount.h>

static NSString* const kProtokoll = @"export_protokoll.csv";
static NSString* const kFehlliste = @"fehlende_dateien.txt";
static NSString* const kGeloescht = @"geloescht_protokoll.txt";
static const long long kReserve = 200LL * 1024 * 1024;
static const long long kFat32 = (long long) (3.9 * 1024 * 1024 * 1024);
static NSString* const kSep = @"\x1f", *kRow = @"\x1e", *kNull = @"\x15";
static NSArray* sekhmetColumns( void)
{
    return @[ @"zeitpunkt", @"study_uid", @"zip_relpfad", @"datum", @"patient", @"patient_id", @"modalitaet", @"beschreibung",
              @"dateien_ok", @"dateien_fehlend", @"bytes", @"status" ];
}

#pragma mark - ZIP schreiben (wie zipfile im Skript: UTF-8-Namen, Zip64, ungepackt oder Deflate)

// /usr/bin/zip von macOS ist ohne UNICODE_SUPPORT gebaut und markiert Namen nicht als UTF-8 (Windows zeigt Umlaute in
// Serienordnern dann falsch). Darum ein eigener, kleiner Schreiber: lokaler Kopf mit bekannter Groesse, Daten in einem Durchgang,
// CRC (und bei Deflate die gepackte Groesse) danach in den Kopf; zentrales Verzeichnis und, wo noetig, Zip64-Ende.
static void le16( NSMutableData *d, uint16_t v) { uint16_t x = OSSwapHostToLittleInt16( v); [d appendBytes: &x length: 2]; }
static void le32( NSMutableData *d, uint32_t v) { uint32_t x = OSSwapHostToLittleInt32( v); [d appendBytes: &x length: 4]; }
static void le64( NSMutableData *d, uint64_t v) { uint64_t x = OSSwapHostToLittleInt64( v); [d appendBytes: &x length: 8]; }

static void sekhmetDosTime( NSDate *date, uint16_t *t, uint16_t *d)
{
    NSDateComponents *c = [[NSCalendar currentCalendar] components: NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond fromDate: date ?: [NSDate date]];
    NSInteger y = [c year];
    if( y < 1980) { *t = 0; *d = (0 << 9) | (1 << 5) | 1; return; }   // wie strict_timestamps=False: vor 1980 -> 1980-01-01
    if( y > 2107) y = 2107;
    *t = (uint16_t) (([c hour] << 11) | ([c minute] << 5) | ([c second] / 2));
    *d = (uint16_t) (((y - 1980) << 9) | ([c month] << 5) | [c day]);
}



@implementation SekhmetZipWriter

- (id) initWithPath:(NSString*) path deflate:(BOOL) d
{
    if( !(self = [super init])) return nil;
    [[NSFileManager defaultManager] createFileAtPath: path contents: nil attributes: nil];
    fh = [[NSFileHandle fileHandleForWritingAtPath: path] retain];
    central = [[NSMutableData alloc] init];
    useDeflate = d;
    if( fh == nil) { [self release]; return nil; }
    return self;
}

- (void) dealloc { [fh closeFile]; [fh release]; [central release]; [super dealloc]; }

- (int) addFile:(NSString*) src name:(NSString*) name cancel:(BOOL*) cancel
{
    NSDictionary *a = [[NSFileManager defaultManager] attributesOfItemAtPath: src error: NULL];
    NSFileHandle *in = a ? [NSFileHandle fileHandleForReadingAtPath: src] : nil;
    if( in == nil) return 0;
    uint64_t usize = [a fileSize];
    uint16_t dt, dd; sekhmetDosTime( [a fileModificationDate], &dt, &dd);
    NSData *nameData = [[name precomposedStringWithCanonicalMapping] dataUsingEncoding: NSUTF8StringEncoding];
    BOOL z64 = usize >= 0xFFFFFFFFULL - (1 << 20);   // Deflate kann minimal groesser werden
    uint64_t headerAt = offset;
    uint16_t method = useDeflate ? 8 : 0, need = z64 ? 45 : 20;
    NSMutableData *h = [NSMutableData data];
    le32( h, 0x04034b50); le16( h, need); le16( h, 0x0800); le16( h, method); le16( h, dt); le16( h, dd);
    le32( h, 0); le32( h, z64 ? 0xFFFFFFFF : 0); le32( h, z64 ? 0xFFFFFFFF : (uint32_t) usize);
    le16( h, (uint16_t) nameData.length); le16( h, z64 ? 20 : 0);
    [h appendData: nameData];
    if( z64) { le16( h, 0x0001); le16( h, 16); le64( h, usize); le64( h, 0); }
    uint32_t crc = (uint32_t) crc32( 0L, Z_NULL, 0);
    uint64_t readTotal = 0, csize = 0;
    z_stream zs; memset( &zs, 0, sizeof( zs));
    int result = 1;
    @try
    {
        [fh writeData: h];
        if( useDeflate && deflateInit2( &zs, 6, Z_DEFLATED, -15, 8, Z_DEFAULT_STRATEGY) != Z_OK) return -1;
        NSMutableData *outBuf = useDeflate ? [NSMutableData dataWithLength: 1 << 20] : nil;
        while( YES)
        {
            @autoreleasepool
            {
                if( cancel && *cancel) { result = -2; break; }
                NSData *chunk = [in readDataOfLength: 4 << 20];
                BOOL last = chunk.length == 0;
                if( !last) { crc = (uint32_t) crc32( crc, chunk.bytes, (uInt) chunk.length); readTotal += chunk.length; }
                if( useDeflate)
                {
                    zs.next_in = (Bytef*) chunk.bytes; zs.avail_in = (uInt) chunk.length;
                    do {
                        zs.next_out = outBuf.mutableBytes; zs.avail_out = (uInt) outBuf.length;
                        deflate( &zs, last ? Z_FINISH : Z_NO_FLUSH);
                        NSUInteger have = outBuf.length - zs.avail_out;
                        if( have) { [fh writeData: [NSData dataWithBytesNoCopy: outBuf.mutableBytes length: have freeWhenDone: NO]]; csize += have; }
                    } while( zs.avail_out == 0);
                }
                else if( !last) { [fh writeData: chunk]; csize += chunk.length; }
                if( last) break;
            }
        }
        if( useDeflate) deflateEnd( &zs);
        if( result != 1) return result;
        if( readTotal != usize) { NSLog( @"SekhVet archive: %@ changed while reading (%llu of %llu bytes)", src, readTotal, usize); return -1; }
        if( !z64 && csize >= 0xFFFFFFFFULL) return -1;
        // CRC und gepackte Groesse in den lokalen Kopf
        uint64_t end = headerAt + h.length + csize;
        NSMutableData *patch = [NSMutableData data];
        le32( patch, crc); le32( patch, z64 ? 0xFFFFFFFF : (uint32_t) csize);
        [fh seekToFileOffset: headerAt + 14]; [fh writeData: patch];
        if( z64) { NSMutableData *p2 = [NSMutableData data]; le64( p2, csize); [fh seekToFileOffset: headerAt + 30 + nameData.length + 4 + 8]; [fh writeData: p2]; }
        [fh seekToFileOffset: end];
        offset = end;
    }
    @catch (NSException *e) { NSLog( @"SekhVet archive: writing failed: %@", e); if( useDeflate) deflateEnd( &zs); return -1; }
    @finally { [in closeFile]; }

    // Eintrag im zentralen Verzeichnis
    BOOL bigU = usize >= 0xFFFFFFFFULL, bigC = csize >= 0xFFFFFFFFULL, bigO = headerAt >= 0xFFFFFFFFULL;
    NSMutableData *x = [NSMutableData data];
    if( bigU) le64( x, usize);
    if( bigC) le64( x, csize);
    if( bigO) le64( x, headerAt);
    NSMutableData *c = central;
    le32( c, 0x02014b50); le16( c, (3 << 8) | ((bigU || bigC || bigO) ? 45 : 20)); le16( c, (bigU || bigC || bigO) ? 45 : 20); le16( c, 0x0800); le16( c, method);
    le16( c, dt); le16( c, dd); le32( c, crc); le32( c, bigC ? 0xFFFFFFFF : (uint32_t) csize); le32( c, bigU ? 0xFFFFFFFF : (uint32_t) usize);
    le16( c, (uint16_t) nameData.length); le16( c, x.length ? (uint16_t) (x.length + 4) : 0); le16( c, 0); le16( c, 0); le16( c, 0);
    le32( c, (uint32_t) (0100644 << 16)); le32( c, bigO ? 0xFFFFFFFF : (uint32_t) headerAt);
    [c appendData: nameData];
    if( x.length) { le16( c, 0x0001); le16( c, (uint16_t) x.length); [c appendData: x]; }
    count++;
    return 1;
}

- (BOOL) finish
{
    @try
    {
        uint64_t cdAt = offset, cdSize = central.length;
        NSMutableData *e = [NSMutableData dataWithData: central];
        BOOL z64 = count >= 0xFFFF || cdAt >= 0xFFFFFFFFULL || cdSize >= 0xFFFFFFFFULL;
        if( z64)
        {
            uint64_t z64At = cdAt + cdSize;
            le32( e, 0x06064b50); le64( e, 44); le16( e, (3 << 8) | 45); le16( e, 45); le32( e, 0); le32( e, 0);
            le64( e, count); le64( e, count); le64( e, cdSize); le64( e, cdAt);
            le32( e, 0x07064b50); le32( e, 0); le64( e, z64At); le32( e, 1);
        }
        le32( e, 0x06054b50); le16( e, 0); le16( e, 0);
        le16( e, z64 ? 0xFFFF : (uint16_t) count); le16( e, z64 ? 0xFFFF : (uint16_t) count);
        le32( e, z64 ? 0xFFFFFFFF : (uint32_t) cdSize); le32( e, z64 ? 0xFFFFFFFF : (uint32_t) cdAt); le16( e, 0);
        [fh writeData: e];
        [fh synchronizeFile];
        [fh closeFile]; [fh release]; fh = nil;
        return YES;
    }
    @catch (NSException *ex) { NSLog( @"SekhVet archive: closing the ZIP failed: %@", ex); return NO; }
}
@end

static SekhmetArchivExport *sekhmetArchivShared = nil;

@interface SekhmetArchivExport () <NSWindowDelegate>
@end

@implementation SekhmetArchivExport

#pragma mark - Hilfen

// Prozess starten; stdout als Daten (out != NULL) oder verworfen. cancel: Abbruch waehrend des Laufs.
static int sekhmetRun( NSString *tool, NSArray *args, NSString *cwd, NSData **out, BOOL *cancel)
{
    NSTask *t = [[[NSTask alloc] init] autorelease];
    [t setLaunchPath: tool];
    [t setArguments: args];
    if( cwd) [t setCurrentDirectoryPath: cwd];
    NSPipe *p = out ? [NSPipe pipe] : nil;
    [t setStandardOutput: out ? (id) p : (id) [NSFileHandle fileHandleWithNullDevice]];
    [t setStandardError: [NSFileHandle fileHandleWithNullDevice]];
    @try { [t launch]; }
    @catch (NSException *e) { NSLog( @"SekhVet archive: %@ not started: %@", tool, e); return -1; }
    if( out) *out = [[p fileHandleForReading] readDataToEndOfFile];
    while( [t isRunning])
    {
        if( cancel && *cancel) { [t terminate]; [t waitUntilExit]; return -2; }
        [NSThread sleepForTimeInterval: 0.1];
    }
    return [t terminationStatus];
}

static NSDateFormatter* sekhmetDayFormatter( void)
{
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]];
    [f setTimeZone: [NSTimeZone localTimeZone]];
    [f setDateFormat: @"yyyy-MM-dd"];
    return f;
}

static NSString* sekhmetDay( id date) { return [date isKindOfClass: [NSDate class]] ? [sekhmetDayFormatter() stringFromDate: date] : nil; }

static NSString* sekhmetRegex( NSString *s, NSString *pattern, NSString *with)
{
    NSRegularExpression *r = [NSRegularExpression regularExpressionWithPattern: pattern options: 0 error: NULL];
    return [r stringByReplacingMatchesInString: s options: 0 range: NSMakeRange( 0, s.length) withTemplate: with];
}

+ (NSString*) clean:(NSString*) text max:(NSUInteger) maxlen
{
    NSString *t = [[text description] precomposedStringWithCanonicalMapping];
    t = sekhmetRegex( t, @"[/\\\\:*?\"<>|\\x00-\\x1f\\x7f]", @"-");
    t = sekhmetRegex( t, @"\\s+", @" ");
    NSCharacterSet *ws = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    t = [t stringByTrimmingCharactersInSet: ws];
    while( [t hasPrefix: @"."]) t = [t substringFromIndex: 1];
    t = [t stringByTrimmingCharactersInSet: ws];
    if( t.length > maxlen) t = [t substringWithRange: [t rangeOfComposedCharacterSequencesForRange: NSMakeRange( 0, maxlen)]];
    if( t.length > maxlen) t = [t substringToIndex: maxlen];
    NSCharacterSet *tail = [NSCharacterSet characterSetWithCharactersInString: @" .-_"];
    while( t.length && [tail characterIsMember: [t characterAtIndex: t.length - 1]]) t = [t substringToIndex: t.length - 1];
    return t;
}

+ (NSString*) zipStem:(NSDictionary*) s
{
    NSString *patient = [[[s objectForKey: @"patient"] stringByReplacingOccurrencesOfString: @"^" withString: @"-"] stringByReplacingOccurrencesOfString: @"," withString: @" "];
    patient = sekhmetRegex( [patient stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]], @"\\s*-\\s*", @"-");
    patient = sekhmetRegex( patient, @"-+$", @"");
    NSString *desc = [s objectForKey: @"beschreibung"];
    if( [[[desc stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString] isEqualToString: @"unnamed"]) desc = @"";
    NSArray *teile = @[ sekhmetDay( [s objectForKey: @"datum"]) ?: @"ohne-Datum", patient, [s objectForKey: @"pid"], [s objectForKey: @"modalitaet"], desc ];
    NSMutableArray *ok = [NSMutableArray array];
    for( NSString *t in teile) { NSString *c = [self clean: t max: 60]; if( c.length) [ok addObject: c]; }
    return [self clean: [ok componentsJoinedByString: @"_"] max: 120];
}

+ (NSArray*) seriesFolderNames:(NSArray*) series
{
    NSMutableArray *names = [NSMutableArray array];
    NSMutableSet *used = [NSMutableSet set];
    NSUInteger nr = 0;
    for( NSDictionary *se in series)
    {
        nr++;
        id zid = [se objectForKey: @"zid"];
        long long z = ([zid isKindOfClass: [NSNumber class]] && [zid longLongValue] >= 0) ? [zid longLongValue] : (long long) nr;
        NSString *name = [NSString stringWithFormat: @"S%03lld", z];
        NSString *b = [self clean: [se objectForKey: @"beschreibung"] max: 60];
        if( b.length) name = [name stringByAppendingFormat: @"_%@", b];
        NSString *basis = name; int i = 2;
        while( [used containsObject: [name lowercaseString]]) name = [NSString stringWithFormat: @"%@-%d", basis, i++];
        [used addObject: [name lowercaseString]];
        [names addObject: name];
    }
    return names;
}

+ (NSString*) dataFilePath:(NSString*) folder number:(id) pathNumber string:(id) pathString inDatabase:(id) inDB
{
    NSString *rel = nil;
    if( [pathNumber isKindOfClass: [NSNumber class]]) rel = [NSString stringWithFormat: @"%lld.dcm", [pathNumber longLongValue]];
    else if( [pathString isKindOfClass: [NSString class]]) rel = pathString;
    if( rel.length == 0) return nil;
    BOOL stored = [inDB isKindOfClass: [NSNumber class]] ? [inDB boolValue] : YES;
    if( stored && ![rel hasPrefix: @"/"])
    {
        NSString *base = [[rel lastPathComponent] stringByDeletingPathExtension];
        NSRange r = [base rangeOfString: @"^[0-9]+" options: NSRegularExpressionSearch];
        NSString *db = [folder stringByAppendingPathComponent: @"DATABASE.noindex"];
        if( r.location == NSNotFound) return [db stringByAppendingPathComponent: rel];
        long long n = [[base substringWithRange: r] longLongValue];
        return [[db stringByAppendingPathComponent: [NSString stringWithFormat: @"%lld", (n / 10000 + 1) * 10000]] stringByAppendingPathComponent: rel];
    }
    return rel;
}

+ (NSString*) ownDatabaseFolder
{
    NSString *p = [[[BrowserController currentBrowser] database] baseDirPath];
    return p ?: [DicomDatabase defaultBaseDirPath];
}

#pragma mark - Lesen

static id sekhmetField( NSArray *f, NSUInteger i, BOOL number)
{
    if( i >= f.count) return nil;
    NSString *s = [f objectAtIndex: i];
    if( [s isEqualToString: kNull]) return nil;
    if( !number) return s;
    if( [s rangeOfString: @"^-?[0-9]+(\\.[0-9]+)?$" options: NSRegularExpressionSearch].location == NSNotFound) return nil;
    return [s rangeOfString: @"."].location == NSNotFound ? (id) [NSNumber numberWithLongLong: [s longLongValue]] : (id) [NSNumber numberWithDouble: [s doubleValue]];
}

+ (NSArray*) loadStudiesFrom:(NSString*) folder error:(NSString**) error
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *db = [folder stringByAppendingPathComponent: @"Database.sql"];
    if( ![fm fileExistsAtPath: db]) { if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"No database found in “%@” (Database.sql is missing). Choose the folder “Horos Data”, “OsiriX Data” or “SekhVet Data”.", nil), folder]; return nil; }
    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent: [NSString stringWithFormat: @"sekhvet-archiv-%@", [[NSUUID UUID] UUIDString]]];
    [fm createDirectoryAtPath: tmp withIntermediateDirectories: YES attributes: nil error: NULL];
    for( NSString *e in @[ @"", @"-wal", @"-shm"])
        if( [fm fileExistsAtPath: [db stringByAppendingString: e]])
            [fm copyItemAtPath: [db stringByAppendingString: e] toPath: [[tmp stringByAppendingPathComponent: @"Database.sql"] stringByAppendingString: e] error: NULL];
    NSString *q = @"SELECT st.Z_PK, st.ZSTUDYINSTANCEUID, st.ZNAME, st.ZPATIENTID, st.ZDATE, st.ZMODALITY, st.ZSTUDYNAME, "
                   "se.Z_PK, se.ZID, se.ZSERIESDESCRIPTION, se.ZNAME, im.ZPATHNUMBER, im.ZPATHSTRING, im.ZSTOREDINDATABASEFOLDER "
                   "FROM ZSTUDY st JOIN ZSERIES se ON se.ZSTUDY = st.Z_PK JOIN ZIMAGE im ON im.ZSERIES = se.Z_PK "
                   "ORDER BY st.Z_PK, se.ZID, se.Z_PK, im.ZINSTANCENUMBER, im.Z_PK;";
    NSData *outData = nil;
    int rc = sekhmetRun( @"/usr/bin/sqlite3", @[ @"-batch", @"-noheader", @"-separator", kSep, @"-newline", kRow, @"-nullvalue", kNull,
                                                 [tmp stringByAppendingPathComponent: @"Database.sql"], q ], nil, &outData, NULL);
    [fm removeItemAtPath: tmp error: NULL];
    if( rc != 0) { if( error) *error = [NSString stringWithFormat: NSLocalizedString( @"The database cannot be read (sqlite3 exit %d). Is this really a Horos / OsiriX / SekhVet folder?", nil), rc]; return nil; }
    NSString *text = [[[NSString alloc] initWithData: outData encoding: NSUTF8StringEncoding] autorelease];
    if( text == nil) text = [[[NSString alloc] initWithData: outData encoding: NSISOLatin1StringEncoding] autorelease];

    NSMutableArray *order = [NSMutableArray array];
    NSMutableDictionary *byPK = [NSMutableDictionary dictionary];
    for( NSString *row in [text componentsSeparatedByString: kRow])
    {
        if( row.length == 0) continue;
        NSArray *f = [row componentsSeparatedByString: kSep];
        if( f.count < 14) continue;
        NSNumber *stPK = sekhmetField( f, 0, YES);
        if( stPK == nil) continue;
        NSMutableDictionary *s = [byPK objectForKey: stPK];
        if( s == nil)
        {
            NSNumber *zdate = sekhmetField( f, 4, YES);
            id datum = zdate ? (id) [NSDate dateWithTimeIntervalSinceReferenceDate: [zdate doubleValue]] : (id) [NSNull null];
            NSString *uid = sekhmetField( f, 1, NO);
            s = [NSMutableDictionary dictionaryWithObjectsAndKeys: stPK, @"pk", uid.length ? uid : [NSString stringWithFormat: @"ohne-uid-%@", stPK], @"uid", datum, @"datum",
                 sekhmetField( f, 2, NO) ?: @"", @"patient", sekhmetField( f, 3, NO) ?: @"", @"pid", sekhmetField( f, 5, NO) ?: @"", @"modalitaet",
                 sekhmetField( f, 6, NO) ?: @"", @"beschreibung", [NSMutableArray array], @"serien", [NSMutableDictionary dictionary], @"_serien",
                 [NSMutableSet set], @"_gesehen", nil];
            [byPK setObject: s forKey: stPK];
            [order addObject: s];
        }
        NSNumber *sePK = sekhmetField( f, 7, YES);
        NSMutableDictionary *serie = [[s objectForKey: @"_serien"] objectForKey: sePK ?: @(-1)];
        if( serie == nil)
        {
            NSString *d = sekhmetField( f, 9, NO); if( d.length == 0) d = sekhmetField( f, 10, NO);
            serie = [NSMutableDictionary dictionaryWithObjectsAndKeys: sekhmetField( f, 8, YES) ?: (id) [NSNull null], @"zid", d ?: @"", @"beschreibung", [NSMutableArray array], @"pfade", nil];
            [[s objectForKey: @"_serien"] setObject: serie forKey: sePK ?: @(-1)];
            [[s objectForKey: @"serien"] addObject: serie];
        }
        NSString *pfad = [self dataFilePath: folder number: sekhmetField( f, 11, YES) string: sekhmetField( f, 12, NO) inDatabase: sekhmetField( f, 13, YES)];
        if( pfad && ![[s objectForKey: @"_gesehen"] containsObject: pfad])   // Multiframe: eine Datei, viele Zeilen
        {
            [[s objectForKey: @"_gesehen"] addObject: pfad];
            [[serie objectForKey: @"pfade"] addObject: pfad];
        }
    }
    NSMutableArray *result = [NSMutableArray array];
    for( NSMutableDictionary *s in order)
    {
        [s removeObjectForKey: @"_gesehen"]; [s removeObjectForKey: @"_serien"];
        NSMutableArray *serien = [NSMutableArray array];
        for( NSDictionary *se in [s objectForKey: @"serien"]) if( [[se objectForKey: @"pfade"] count]) [serien addObject: se];
        [s setObject: serien forKey: @"serien"];
        if( serien.count) [result addObject: s];
    }
    return result;
}

+ (void) assignNames:(NSArray*) studies yearFolders:(BOOL) years
{
    NSMutableSet *used = [NSMutableSet set];
    for( NSMutableDictionary *s in studies)   // Reihenfolge Z_PK = stabil zwischen Laeufen
    {
        NSString *folder = years ? ([[s objectForKey: @"datum"] isKindOfClass: [NSDate class]] ? [sekhmetDay( [s objectForKey: @"datum"]) substringToIndex: 4] : @"ohne-Datum") : @"";
        NSString *stem = [self zipStem: s];
        NSString *rel = folder.length ? [folder stringByAppendingPathComponent: [stem stringByAppendingString: @".zip"]] : [stem stringByAppendingString: @".zip"];
        if( [used containsObject: [rel lowercaseString]])
        {
            NSString *kurz = sekhmetRegex( [s objectForKey: @"uid"], @"[^0-9A-Za-z]", @"");
            kurz = kurz.length > 6 ? [kurz substringFromIndex: kurz.length - 6] : (kurz.length ? kurz : [[s objectForKey: @"pk"] description]);
            NSString *b = [NSString stringWithFormat: @"%@_%@", stem, kurz];
            rel = folder.length ? [folder stringByAppendingPathComponent: [b stringByAppendingString: @".zip"]] : [b stringByAppendingString: @".zip"];
            int i = 2;
            while( [used containsObject: [rel lowercaseString]])
            {
                NSString *c = [NSString stringWithFormat: @"%@-%d.zip", b, i++];
                rel = folder.length ? [folder stringByAppendingPathComponent: c] : c;
            }
        }
        [used addObject: [rel lowercaseString]];
        [s setObject: rel forKey: @"zip_rel"];
    }
}

+ (NSArray*) filter:(NSArray*) studies from:(NSDate*) from to:(NSDate*) to uids:(NSSet*) uids
{
    NSString *von = from ? sekhmetDay( from) : nil, *bis = to ? sekhmetDay( to) : nil;
    NSMutableArray *out = [NSMutableArray array];
    for( NSDictionary *s in studies)
    {
        if( uids && ![uids containsObject: [s objectForKey: @"uid"]]) continue;
        if( von || bis)
        {
            NSString *d = sekhmetDay( [s objectForKey: @"datum"]);   // nach Untersuchungsdatum, Tag genau wie im Skript
            if( d == nil) continue;
            if( von && [d compare: von] == NSOrderedAscending) continue;
            if( bis && [d compare: bis] == NSOrderedDescending) continue;
        }
        [out addObject: s];
    }
    return out;
}

// Warum eine Studie gar keine Datei hat: meist beim Import nur verknuepft (nicht kopiert), der Ordner ist inzwischen weg
+ (NSString*) missingReason:(NSArray*) missing
{
    NSMutableOrderedSet *dirs = [NSMutableOrderedSet orderedSet];
    BOOL linked = YES;
    for( NSString *p in missing)
    {
        if( [p rangeOfString: @"/DATABASE.noindex/"].location != NSNotFound) linked = NO;
        [dirs addObject: [p stringByDeletingLastPathComponent]];
    }
    if( !linked || dirs.count == 0) return @"no image file can be found (not even in the database folder)";
    NSString *more = dirs.count > 1 ? [NSString stringWithFormat: @" (and %lu more folders)", (unsigned long) dirs.count - 1] : @"";
    return [NSString stringWithFormat: @"the images were only linked from %@%@ and are no longer there", [dirs firstObject], more];
}

#pragma mark - Protokoll (Format wie csv.writer(delimiter=";") im Skript)

static NSString* sekhmetCSVField( id v)
{
    NSString *s = v ? [v description] : @"";
    if( [s rangeOfCharacterFromSet: [NSCharacterSet characterSetWithCharactersInString: @";\"\r\n"]].location != NSNotFound)
        s = [NSString stringWithFormat: @"\"%@\"", [s stringByReplacingOccurrencesOfString: @"\"" withString: @"\"\""]];
    return s;
}

static NSArray* sekhmetParseCSV( NSString *text)
{
    NSMutableArray *rows = [NSMutableArray array], *row = [NSMutableArray array];
    NSMutableString *field = [NSMutableString string];
    BOOL quoted = NO;
    NSUInteger n = text.length;
    for( NSUInteger i = 0; i < n; i++)
    {
        unichar c = [text characterAtIndex: i];
        if( quoted)
        {
            if( c == '"') { if( i + 1 < n && [text characterAtIndex: i + 1] == '"') { [field appendString: @"\""]; i++; } else quoted = NO; }
            else [field appendFormat: @"%C", c];
        }
        else if( c == '"') quoted = YES;
        else if( c == ';') { [row addObject: [[field copy] autorelease]]; [field setString: @""]; }
        else if( c == '\r') continue;
        else if( c == '\n') { [row addObject: [[field copy] autorelease]]; [field setString: @""]; [rows addObject: row]; row = [NSMutableArray array]; }
        else [field appendFormat: @"%C", c];
    }
    if( field.length || row.count) { [row addObject: [[field copy] autorelease]]; [rows addObject: row]; }
    return rows;
}

+ (NSArray*) protocolRows:(NSString*) targetFolder
{
    NSString *text = [NSString stringWithContentsOfFile: [targetFolder stringByAppendingPathComponent: kProtokoll] encoding: NSUTF8StringEncoding error: NULL];
    if( text.length == 0) return @[];
    if( [text characterAtIndex: 0] == 0xFEFF) text = [text substringFromIndex: 1];
    NSArray *rows = sekhmetParseCSV( text);
    if( rows.count == 0) return @[];
    NSArray *head = [rows objectAtIndex: 0];
    NSMutableArray *out = [NSMutableArray array];
    for( NSUInteger r = 1; r < rows.count; r++)
    {
        NSArray *f = [rows objectAtIndex: r];
        NSMutableDictionary *d = [NSMutableDictionary dictionary];
        for( NSUInteger k = 0; k < head.count && k < f.count; k++) [d setObject: [f objectAtIndex: k] forKey: [head objectAtIndex: k]];
        if( d.count) [out addObject: d];
    }
    return out;
}

+ (NSDictionary*) readProtocol:(NSString*) targetFolder
{
    NSMutableDictionary *done = [NSMutableDictionary dictionary];
    for( NSDictionary *z in [self protocolRows: targetFolder])
        if( [[z objectForKey: @"status"] isEqualToString: @"ok"] || [[z objectForKey: @"status"] isEqualToString: @"unvollstaendig"])
            if( [z objectForKey: @"study_uid"]) [done setObject: [z objectForKey: @"zip_relpfad"] ?: @"" forKey: [z objectForKey: @"study_uid"]];
    return done;
}

static void sekhmetAppend( NSString *path, NSString *text, BOOL bomIfNew)
{
    NSFileManager *fm = [NSFileManager defaultManager];
    if( ![fm fileExistsAtPath: path]) [fm createFileAtPath: path contents: bomIfNew ? [NSData dataWithBytes: "\xEF\xBB\xBF" length: 3] : [NSData data] attributes: nil];
    NSFileHandle *h = [NSFileHandle fileHandleForWritingAtPath: path];
    [h seekToEndOfFile];
    [h writeData: [text dataUsingEncoding: NSUTF8StringEncoding]];
    [h synchronizeFile];
    [h closeFile];
}

+ (void) protocolLine:(NSDictionary*) s target:(NSString*) target ok:(NSUInteger) ok missing:(NSUInteger) missing bytes:(long long) bytes status:(NSString*) status zip:(NSString*) zip
{
    NSString *path = [target stringByAppendingPathComponent: kProtokoll];
    if( ![[NSFileManager defaultManager] fileExistsAtPath: path])
    {
        NSMutableArray *h = [NSMutableArray array];
        for( NSString *c in sekhmetColumns()) [h addObject: sekhmetCSVField( c)];
        sekhmetAppend( path, [[h componentsJoinedByString: @";"] stringByAppendingString: @"\r\n"], YES);
    }
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]]; [f setDateFormat: @"yyyy-MM-dd HH:mm:ss"];
    NSArray *v = @[ [f stringFromDate: [NSDate date]], [s objectForKey: @"uid"], zip ?: @"", sekhmetDay( [s objectForKey: @"datum"]) ?: @"", [s objectForKey: @"patient"],
                    [s objectForKey: @"pid"], [s objectForKey: @"modalitaet"], [s objectForKey: @"beschreibung"], @(ok), @(missing), @(bytes), status ];
    NSMutableArray *o = [NSMutableArray array];
    for( id x in v) [o addObject: sekhmetCSVField( x)];
    sekhmetAppend( path, [[o componentsJoinedByString: @";"] stringByAppendingString: @"\r\n"], YES);
}

#pragma mark - Export

static NSString* sekhmetFilesystem( NSString *path)
{
    // statfs statt diskutil: diskutil kennt nur Einhaengepunkte, ein Unterordner auf der Platte ergab \"unbekannt\"
    // und hebelte die FAT32-Regeln aus. f_fstypename: apfs, hfs, exfat, msdos (= FAT32), smbfs ...
    struct statfs st;
    if( path == nil || statfs( [path fileSystemRepresentation], &st) != 0) return @"unknown";
    return [NSString stringWithUTF8String: st.f_fstypename] ?: @"unknown";
}

static long long sekhmetFree( NSString *path)
{
    return [[[[NSFileManager defaultManager] attributesOfFileSystemForPath: path error: NULL] objectForKey: NSFileSystemFreeSize] longLongValue];
}

// ZIP nachlesen: Zahl der Eintraege (zipinfo) und jede Pruefsumme (unzip -t)
+ (BOOL) verifyZip:(NSString*) zip entries:(NSUInteger) expected found:(NSUInteger*) found cancel:(BOOL*) cancel
{
    NSData *d = nil;
    NSString *zipAufraeumen = nil;
    NSString *zipArg = sekhmetZipOhneMuster( zip, &zipAufraeumen);   // else "[HD]" checks a ZIP beside it, not this one
    BOOL ok = [self verifyZipArg: zipArg entries: expected found: found cancel: cancel];
    if( zipAufraeumen) [[NSFileManager defaultManager] removeItemAtPath: zipAufraeumen error: NULL];
    return ok;
}

+ (BOOL) verifyZipArg:(NSString*) zip entries:(NSUInteger) expected found:(NSUInteger*) found cancel:(BOOL*) cancel
{
    NSData *d = nil;
    if( sekhmetRun( @"/usr/bin/zipinfo", @[ @"-1", zip], nil, &d, cancel) != 0) return NO;
    // count the lines on the bytes: zipinfo does not always print valid UTF-8 (umlauts in a UTF-8 locale come out broken,
    // in the C locale as "?") -- decoding the whole text then gave nil and 0 entries (Paket FM, 20.11.2026)
    NSUInteger n = 0, start = 0, len = [d length];
    const char *b = [d bytes];
    for( NSUInteger i = 0; i <= len; i++)
        if( i == len || b[i] == '\n') { if( i > start && !(i - start == 1 && b[start] == '\r')) n++; start = i + 1; }
    if( found) *found = n;
    if( n != expected) return NO;
    return sekhmetRun( @"/usr/bin/unzip", @[ @"-tqq", zip], nil, NULL, cancel) == 0;
}

+ (NSDictionary*) exportStudies:(NSArray*) studies to:(NSString*) target options:(NSDictionary*) options
                       progress:(void (^)( NSString*, NSUInteger, NSUInteger)) progressBlock cancel:(BOOL*) cancel
{
    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL compress = [[options objectForKey: @"compress"] boolValue], verifyExisting = [[options objectForKey: @"verifyExisting"] boolValue];
    NSMutableDictionary *counts = [NSMutableDictionary dictionaryWithDictionary: @{ @"ok": @0, @"unvollstaendig": @0, @"fehler": @0, @"uebersprungen": @0 }];
    NSMutableArray *deletable = [NSMutableArray array], *empty = [NSMutableArray array];
    NSString *message = nil;
    BOOL stopped = NO;
    NSString *fs = sekhmetFilesystem( target);

    // Reste eines Abbruchs
    NSDirectoryEnumerator *en = [fm enumeratorAtPath: target];
    for( NSString *rel in en) if( [rel hasSuffix: @".zip.part"]) [fm removeItemAtPath: [target stringByAppendingPathComponent: rel] error: NULL];

    NSDictionary *done = [self readProtocol: target];
    NSMutableSet *okBefore = [NSMutableSet set];
    for( NSDictionary *z in [self protocolRows: target]) if( [[z objectForKey: @"status"] isEqualToString: @"ok"] && [z objectForKey: @"study_uid"]) [okBefore addObject: [z objectForKey: @"study_uid"]];
    NSUInteger n = studies.count, i = 0;

    for( NSDictionary *s in studies)
    {
        @autoreleasepool
        {
        i++;
        if( cancel && *cancel) { stopped = YES; break; }
        NSString *kopf = [NSString stringWithFormat: @"[%lu/%lu] %@ %@ %@", (unsigned long) i, (unsigned long) n, sekhmetDay( [s objectForKey: @"datum"]) ?: @"no date",
                          [self clean: [[[s objectForKey: @"patient"] stringByReplacingOccurrencesOfString: @"^" withString: @"-"] stringByReplacingOccurrencesOfString: @"," withString: @" "] max: 32],
                          [s objectForKey: @"modalitaet"]];
        NSUInteger files = 0; long long nbytes = 0;
        NSMutableArray *present = [NSMutableArray array], *missing = [NSMutableArray array];
        for( NSDictionary *se in [s objectForKey: @"serien"])
        {
            NSMutableArray *p = [NSMutableArray array];
            for( NSString *path in [se objectForKey: @"pfade"])
            {
                NSDictionary *a = [fm attributesOfItemAtPath: path error: NULL];
                if( a) { [p addObject: path]; nbytes += [a fileSize]; files++; }
                else [missing addObject: path];
            }
            [present addObject: p];
        }

        NSString *rel = [done objectForKey: [s objectForKey: @"uid"]];
        if( rel.length && [fm fileExistsAtPath: [target stringByAppendingPathComponent: rel]])
        {
            counts[ @"uebersprungen"] = @([counts[ @"uebersprungen"] intValue] + 1);
            NSString *zusatz = @"";
            // fuers Loeschen: ein frueher (auch vom Skript) exportiertes ZIP jetzt nachlesen, mit der heutigen Bildzahl
            if( verifyExisting && [okBefore containsObject: [s objectForKey: @"uid"]] && missing.count == 0)
            {
                NSUInteger found = 0;
                NSString *zip = [target stringByAppendingPathComponent: rel];
                if( [self verifyZip: zip entries: files found: &found cancel: cancel])
                {
                    [deletable addObject: @{ @"uid": [s objectForKey: @"uid"], @"zip": rel, @"files": @(files),
                                             @"bytes": @([[[fm attributesOfItemAtPath: zip error: NULL] objectForKey: NSFileSize] longLongValue]), @"dbBytes": @(nbytes) }];
                    zusatz = @", checked again";
                }
                else zusatz = [NSString stringWithFormat: @", NOT deletable: ZIP has %lu entries, database %lu files", (unsigned long) found, (unsigned long) files];
            }
            if( progressBlock) progressBlock( [NSString stringWithFormat: @"%@  already exported%@", kopf, zusatz], i, n);
            continue;
        }

        NSString *status = nil, *meldung = @"";
        NSUInteger written = 0; long long zipBytes = 0;
        if( files == 0)
        {
            for( NSString *p in missing) sekhmetAppend( [target stringByAppendingPathComponent: kFehlliste], [NSString stringWithFormat: @"%@\t%@\n", [s objectForKey: @"uid"], p], NO);
            status = @"fehler"; meldung = [SekhmetArchivExport missingReason: missing];
            if( missing.count && [[missing filteredArrayUsingPredicate: [NSPredicate predicateWithFormat: @"SELF CONTAINS '/DATABASE.noindex/'"]] count] == 0)
                [empty addObject: @{ @"uid": [s objectForKey: @"uid"], @"label": kopf, @"folder": [[missing firstObject] stringByDeletingLastPathComponent], @"files": @(missing.count) }];
            [self protocolLine: s target: target ok: 0 missing: missing.count bytes: 0 status: status zip: nil];
        }
        else if( [fs isEqualToString: @"msdos"] && nbytes > kFat32)
        {
            status = @"fehler"; meldung = @"FAT32: a ZIP above 4 GB is not possible - format the disk as exFAT or APFS";
            [self protocolLine: s target: target ok: 0 missing: missing.count bytes: nbytes status: status zip: nil];
        }
        else if( sekhmetFree( target) < nbytes + kReserve)
        {
            message = NSLocalizedString( @"Target full - take a larger or a second disk. The next run continues at the same place.", nil);
            stopped = YES;
            break;
        }
        else
        {
            NSString *zip = [target stringByAppendingPathComponent: [s objectForKey: @"zip_rel"]];
            NSString *part = [zip stringByAppendingString: @".part"];
            [fm createDirectoryAtPath: [zip stringByDeletingLastPathComponent] withIntermediateDirectories: YES attributes: nil error: NULL];
            NSArray *names = [self seriesFolderNames: [s objectForKey: @"serien"]];
            NSUInteger found = 0;
            SekhmetZipWriter *zw = [[[SekhmetZipWriter alloc] initWithPath: part deflate: compress] autorelease];
            BOOL abgebrochen = NO;
            if( zw == nil) { status = @"fehler"; meldung = @"the ZIP file cannot be created in the target"; }
            for( NSUInteger k = 0; k < names.count && zw && !status; k++)
            {
                NSUInteger nr = 0;
                for( NSString *p in [present objectAtIndex: k])
                {
                    int rc = [zw addFile: p name: [NSString stringWithFormat: @"%@/IM%05lu.dcm", [names objectAtIndex: k], (unsigned long) (nr + 1)] cancel: cancel];
                    if( rc == 1) { nr++; written++; }
                    else if( rc == 0) [missing addObject: p];   // zwischen Zaehlen und Lesen verschwunden (wie FileNotFoundError im Skript)
                    else if( rc == -2) { abgebrochen = YES; break; }
                    else { status = @"fehler"; meldung = @"writing the ZIP failed (disk full or removed?)"; break; }
                }
                if( abgebrochen) break;
            }
            if( abgebrochen) { [zw finish]; [fm removeItemAtPath: part error: NULL]; stopped = YES; break; }
            if( !status && zw && ![zw finish]) { status = @"fehler"; meldung = @"closing the ZIP failed"; }
            if( !status && ![self verifyZip: part entries: written found: &found cancel: cancel])
            {
                if( cancel && *cancel) { [fm removeItemAtPath: part error: NULL]; stopped = YES; break; }
                status = @"fehler"; meldung = [NSString stringWithFormat: @"check failed (%lu entries, expected %lu, or a checksum is wrong)", (unsigned long) found, (unsigned long) written];
            }
            if( status)
            {
                [fm removeItemAtPath: part error: NULL];
                [self protocolLine: s target: target ok: 0 missing: 0 bytes: 0 status: status zip: nil];
            }
            else
            {
                [fm removeItemAtPath: zip error: NULL];
                if( ![fm moveItemAtPath: part toPath: zip error: NULL]) { status = @"fehler"; meldung = @"rename failed"; [self protocolLine: s target: target ok: 0 missing: 0 bytes: 0 status: status zip: nil]; }
                else
                {
                    for( NSString *p in missing) sekhmetAppend( [target stringByAppendingPathComponent: kFehlliste], [NSString stringWithFormat: @"%@\t%@\n", [s objectForKey: @"uid"], p], NO);
                    status = missing.count ? @"unvollstaendig" : @"ok";
                    zipBytes = [[[fm attributesOfItemAtPath: zip error: NULL] objectForKey: NSFileSize] longLongValue];
                    [self protocolLine: s target: target ok: written missing: missing.count bytes: zipBytes status: status zip: [s objectForKey: @"zip_rel"]];
                    if( [status isEqualToString: @"ok"])
                        [deletable addObject: @{ @"uid": [s objectForKey: @"uid"], @"zip": [s objectForKey: @"zip_rel"], @"files": @(written), @"bytes": @(zipBytes), @"dbBytes": @(nbytes) }];
                }
            }
        }
        counts[ status] = @([counts[ status] intValue] + 1);
        NSString *text = [status isEqualToString: @"ok"] ? @"ok" : [status isEqualToString: @"unvollstaendig"] ? [NSString stringWithFormat: @"incomplete (%lu missing)", (unsigned long) missing.count]
                                                                                                                : [NSString stringWithFormat: @"ERROR: %@", meldung];
        if( progressBlock) progressBlock( [NSString stringWithFormat: @"%@  %lu files  %.2f GB  %@", kopf, (unsigned long) written, nbytes / 1073741824.0, text], i, n);
        }
    }
    NSMutableDictionary *r = [NSMutableDictionary dictionaryWithObjectsAndKeys: counts, @"counts", deletable, @"deletable", empty, @"empty", @(stopped), @"stopped", fs, @"filesystem", nil];
    if( message) [r setObject: message forKey: @"message"];
    NSLog( @"SekhVet archive export to %@: %@, deletable %lu%@", target, counts, (unsigned long) deletable.count, stopped ? @", stopped" : @"");
    return r;
}

#pragma mark - Loeschen

// Leere Eintraege (keine einzige Datei mehr vorhanden) entfernen. Direkt davor nochmals pruefen: jede Datei fehlt, nicht gesperrt.
+ (NSDictionary*) deleteEmpty:(NSArray*) empty targetFolder:(NSString*) target
{
    BrowserController *b = [BrowserController currentBrowser];
    NSManagedObjectContext *ctx = [[b database] managedObjectContext];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSMutableArray *skipped = [NSMutableArray array], *images = [NSMutableArray array], *approved = [NSMutableArray array], *deleted = [NSMutableArray array];
    NSMutableDictionary *byUID = [NSMutableDictionary dictionary];
    for( NSDictionary *d in empty) [byUID setObject: d forKey: [d objectForKey: @"uid"]];
    [ctx lock];
    @try
    {
        NSFetchRequest *fr = [NSFetchRequest fetchRequestWithEntityName: @"Study"];
        [fr setPredicate: [NSPredicate predicateWithFormat: @"studyInstanceUID IN %@", [byUID allKeys]]];
        for( DicomStudy *st in [ctx executeFetchRequest: fr error: NULL])
        {
            NSDictionary *d = [byUID objectForKey: [st studyInstanceUID]];
            NSUInteger present = 0;
            for( NSString *p in [NSSet setWithArray: [[[st images] allObjects] valueForKey: @"completePath"]]) if( [p isKindOfClass: [NSString class]] && [fm fileExistsAtPath: p]) present++;
            if( present) [skipped addObject: [NSString stringWithFormat: @"%@: %lu files are there again", [d objectForKey: @"label"], (unsigned long) present]];
            else if( [[st valueForKey: @"lockedStudy"] boolValue]) [skipped addObject: [NSString stringWithFormat: @"%@: study is locked", [d objectForKey: @"label"]]];
            else { [images addObjectsFromArray: [[st images] allObjects]]; [approved addObject: d]; }
        }
    }
    @catch (NSException *e) { NSLog( @"SekhVet archive empty delete: %@", e); }
    [ctx unlock];
    if( images.count) [b delObjects: images];
    [ctx lock];
    @try
    {
        NSFetchRequest *fr = [NSFetchRequest fetchRequestWithEntityName: @"Study"];
        [fr setPredicate: [NSPredicate predicateWithFormat: @"studyInstanceUID IN %@", [approved valueForKey: @"uid"]]];
        NSSet *left = [NSSet setWithArray: [[ctx executeFetchRequest: fr error: NULL] valueForKey: @"studyInstanceUID"]];
        NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
        [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]]; [f setDateFormat: @"yyyy-MM-dd HH:mm:ss"];
        for( NSDictionary *d in approved)
            if( ![left containsObject: [d objectForKey: @"uid"]])
            {
                [deleted addObject: d];
                sekhmetAppend( [target stringByAppendingPathComponent: kGeloescht], [NSString stringWithFormat: @"%@\t%@\tleer (verknuepft aus %@)\t0 von %@ Dateien\n", [f stringFromDate: [NSDate date]], [d objectForKey: @"uid"], [d objectForKey: @"folder"], [d objectForKey: @"files"]], NO);
            }
            else [skipped addObject: [NSString stringWithFormat: @"%@: still in the database (deletion cancelled?)", [d objectForKey: @"label"]]];
    }
    @catch (NSException *e) { NSLog( @"SekhVet archive empty delete check: %@", e); }
    [ctx unlock];
    NSLog( @"SekhVet archive empty delete: %lu deleted, %lu kept (%@)", (unsigned long) deleted.count, (unsigned long) skipped.count, [skipped componentsJoinedByString: @"; "]);
    return @{ @"deleted": deleted, @"skipped": skipped };
}

+ (NSDictionary*) deleteExported:(NSArray*) deletable targetFolder:(NSString*) target
{
    BrowserController *b = [BrowserController currentBrowser];
    NSManagedObjectContext *ctx = [[b database] managedObjectContext];
    NSMutableArray *skipped = [NSMutableArray array], *images = [NSMutableArray array], *approved = [NSMutableArray array];
    NSMutableDictionary *byUID = [NSMutableDictionary dictionary];
    for( NSDictionary *d in deletable) [byUID setObject: d forKey: [d objectForKey: @"uid"]];
    NSArray *studies = nil;
    [ctx lock];
    @try
    {
        NSFetchRequest *fr = [NSFetchRequest fetchRequestWithEntityName: @"Study"];
        [fr setPredicate: [NSPredicate predicateWithFormat: @"studyInstanceUID IN %@", [byUID allKeys]]];
        studies = [ctx executeFetchRequest: fr error: NULL];
        for( DicomStudy *st in studies)
        {
            NSDictionary *d = [byUID objectForKey: [st studyInstanceUID]];
            NSSet *imgs = [st images];
            NSUInteger files = [[NSSet setWithArray: [[imgs allObjects] valueForKey: @"completePath"]] count];   // Multiframe: eine Datei
            if( ![[NSFileManager defaultManager] fileExistsAtPath: [target stringByAppendingPathComponent: [d objectForKey: @"zip"]]])
                [skipped addObject: [NSString stringWithFormat: @"%@: ZIP is gone", [d objectForKey: @"zip"]]];
            else if( files != [[d objectForKey: @"files"] unsignedIntegerValue])
                [skipped addObject: [NSString stringWithFormat: @"%@: the database now has %lu files, the ZIP %@", [d objectForKey: @"zip"], (unsigned long) files, [d objectForKey: @"files"]]];
            else if( [[st valueForKey: @"lockedStudy"] boolValue])
                [skipped addObject: [NSString stringWithFormat: @"%@: study is locked", [d objectForKey: @"zip"]]];
            else { [images addObjectsFromArray: [imgs allObjects]]; [approved addObject: d]; }
        }
    }
    @catch (NSException *e) { NSLog( @"SekhVet archive delete: %@", e); }
    [ctx unlock];
    if( images.count) [b delObjects: images];   // SekhVets normale Loeschfunktion (Alben, verknuepfte Dateien: ihre eigenen Rueckfragen)
    // was wirklich weg ist, festhalten
    NSMutableArray *deleted = [NSMutableArray array];
    [ctx lock];
    @try
    {
        NSFetchRequest *fr = [NSFetchRequest fetchRequestWithEntityName: @"Study"];
        [fr setPredicate: [NSPredicate predicateWithFormat: @"studyInstanceUID IN %@", [approved valueForKey: @"uid"]]];
        NSSet *left = [NSSet setWithArray: [[ctx executeFetchRequest: fr error: NULL] valueForKey: @"studyInstanceUID"]];
        NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
        [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]]; [f setDateFormat: @"yyyy-MM-dd HH:mm:ss"];
        for( NSDictionary *d in approved)
            if( ![left containsObject: [d objectForKey: @"uid"]])
            {
                [deleted addObject: d];
                sekhmetAppend( [target stringByAppendingPathComponent: kGeloescht], [NSString stringWithFormat: @"%@\t%@\t%@\t%@ Dateien\n", [f stringFromDate: [NSDate date]], [d objectForKey: @"uid"], [d objectForKey: @"zip"], [d objectForKey: @"files"]], NO);
            }
            else [skipped addObject: [NSString stringWithFormat: @"%@: still in the database (deletion cancelled?)", [d objectForKey: @"zip"]]];
    }
    @catch (NSException *e) { NSLog( @"SekhVet archive delete check: %@", e); }
    [ctx unlock];
    NSLog( @"SekhVet archive delete: %lu deleted, %lu kept (%@)", (unsigned long) deleted.count, (unsigned long) skipped.count, [skipped componentsJoinedByString: @"; "]);
    return @{ @"deleted": deleted, @"skipped": skipped };
}

#pragma mark - Fenster

+ (SekhmetArchivExport*) shared
{
    if( sekhmetArchivShared == nil) sekhmetArchivShared = [[SekhmetArchivExport alloc] init];
    return sekhmetArchivShared;
}

- (NSTextField*) label:(NSString*) t frame:(NSRect) r bold:(BOOL) bold
{
    NSTextField *l = [NSTextField labelWithString: t];
    [l setFrame: r];
    if( bold) [l setFont: [NSFont boldSystemFontOfSize: 13]];
    return l;
}

- (NSButton*) radio:(NSString*) t frame:(NSRect) r
{
    NSButton *b = [[[NSButton alloc] initWithFrame: r] autorelease];
    [b setButtonType: NSButtonTypeRadio]; [b setTitle: t];
    [b setTarget: self]; [b setAction: @selector(periodChanged:)];
    return b;
}

- (NSButton*) check:(NSString*) t frame:(NSRect) r
{
    NSButton *b = [[[NSButton alloc] initWithFrame: r] autorelease];
    [b setButtonType: NSButtonTypeSwitch]; [b setTitle: t];
    return b;
}

- (id) init
{
    NSWindow *w = [[[NSWindow alloc] initWithContentRect: NSMakeRect( 0, 0, 760, 648) styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable
                                                 backing: NSBackingStoreBuffered defer: YES] autorelease];
    [w setTitle: NSLocalizedString( @"Archive Studies to ZIP", nil)];
    self = [super initWithWindow: w];
    if( self == nil) return nil;
    [w setDelegate: self];
    NSView *v = [w contentView];
    float y = 608;
    NSTextField *info = [NSTextField wrappingLabelWithString: NSLocalizedString( @"Every study becomes one ZIP file, sorted by year, with date, patient and examination in the name, plus a protocol (export_protokoll.csv). A second run continues where the first stopped and skips what is done. The source is only read.", nil)];
    [info setFrame: NSMakeRect( 20, y - 46, 720, 54)];
    [v addSubview: info];
    y -= 78;

    [v addSubview: [self label: NSLocalizedString( @"Source:", nil) frame: NSMakeRect( 20, y + 3, 90, 20) bold: YES]];
    sourcePopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 110, y - 1, 300, 26) pullsDown: NO] autorelease];
    [sourcePopup addItemsWithTitles: @[ NSLocalizedString( @"This SekhVet database", nil), NSLocalizedString( @"Other database folder (read only)…", nil) ]];
    [sourcePopup setTarget: self]; [sourcePopup setAction: @selector(sourceChanged:)];
    [v addSubview: sourcePopup];
    y -= 22;
    sourceLabel = [self label: @"" frame: NSMakeRect( 110, y, 630, 18) bold: NO];
    [sourceLabel setTextColor: [NSColor secondaryLabelColor]]; [sourceLabel setLineBreakMode: NSLineBreakByTruncatingMiddle];
    [v addSubview: sourceLabel];
    y -= 34;

    [v addSubview: [self label: NSLocalizedString( @"Studies:", nil) frame: NSMakeRect( 20, y + 1, 90, 20) bold: YES]];
    allButton = [self radio: NSLocalizedString( @"All", nil) frame: NSMakeRect( 110, y, 80, 20)];
    [v addSubview: allButton];
    olderButton = [self radio: NSLocalizedString( @"Examined more than", nil) frame: NSMakeRect( 190, y, 150, 20)];
    [v addSubview: olderButton];
    olderPopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 340, y - 3, 110, 26) pullsDown: NO] autorelease];
    [olderPopup addItemsWithTitles: @[ NSLocalizedString( @"1 year ago", nil), NSLocalizedString( @"2 years ago", nil), NSLocalizedString( @"5 years ago", nil) ]];
    [olderPopup selectItemAtIndex: 1];
    [v addSubview: olderPopup];
    y -= 28;
    rangeButton = [self radio: NSLocalizedString( @"Examined from", nil) frame: NSMakeRect( 190, y, 120, 20)];
    [v addSubview: rangeButton];
    fromPicker = [[[NSDatePicker alloc] initWithFrame: NSMakeRect( 310, y - 2, 110, 24)] autorelease];
    toPicker = [[[NSDatePicker alloc] initWithFrame: NSMakeRect( 450, y - 2, 110, 24)] autorelease];
    for( NSDatePicker *p in @[ fromPicker, toPicker]) { [p setDatePickerElements: NSDatePickerElementFlagYearMonthDay]; [p setDatePickerStyle: NSDatePickerStyleTextFieldAndStepper]; [v addSubview: p]; }
    [fromPicker setDateValue: [NSDate dateWithTimeIntervalSinceNow: -3 * 365.25 * 86400]];
    [toPicker setDateValue: [NSDate dateWithTimeIntervalSinceNow: -365.25 * 86400]];
    [v addSubview: [self label: NSLocalizedString( @"to", nil) frame: NSMakeRect( 425, y + 1, 20, 20) bold: NO]];
    y -= 26;
    selectedButton = [self check: NSLocalizedString( @"Only the studies selected in the database", nil) frame: NSMakeRect( 190, y, 550, 20)];
    [selectedButton setTarget: self]; [selectedButton setAction: @selector(selectedChanged:)];
    [v addSubview: selectedButton];
    [olderButton setState: NSControlStateValueOn];
    y -= 36;

    [v addSubview: [self label: NSLocalizedString( @"Target:", nil) frame: NSMakeRect( 20, y + 3, 90, 20) bold: YES]];
    NSButton *choose = [NSButton buttonWithTitle: NSLocalizedString( @"Choose…", nil) target: self action: @selector(chooseTarget:)];
    [choose setFrame: NSMakeRect( 106, y - 2, 110, 30)];
    [v addSubview: choose];
    targetLabel = [self label: NSLocalizedString( @"no folder chosen (e.g. on an external disk)", nil) frame: NSMakeRect( 222, y + 4, 518, 18) bold: NO];
    [targetLabel setLineBreakMode: NSLineBreakByTruncatingMiddle];
    [v addSubview: targetLabel];
    y -= 22;
    targetInfo = [self label: @"" frame: NSMakeRect( 110, y, 630, 18) bold: NO];
    [targetInfo setTextColor: [NSColor secondaryLabelColor]];
    [v addSubview: targetInfo];
    y -= 30;

    yearButton = [self check: NSLocalizedString( @"One folder per year", nil) frame: NSMakeRect( 110, y, 200, 20)];
    [yearButton setState: NSControlStateValueOn];
    [v addSubview: yearButton];
    compressButton = [self check: NSLocalizedString( @"Compress (smaller, slower)", nil) frame: NSMakeRect( 330, y, 260, 20)];
    [v addSubview: compressButton];
    y -= 26;
    deleteButton = [self check: NSLocalizedString( @"Then delete the exported studies from SekhVet (only checked ones; asks first)", nil) frame: NSMakeRect( 110, y, 630, 20)];
    [deleteButton setState: NSControlStateValueOff];
    [v addSubview: deleteButton];
    y -= 40;

    countButton = [NSButton buttonWithTitle: NSLocalizedString( @"Count", nil) target: self action: @selector(count:)];
    [countButton setFrame: NSMakeRect( 106, y, 110, 30)]; [v addSubview: countButton];
    exportButton = [NSButton buttonWithTitle: NSLocalizedString( @"Export…", nil) target: self action: @selector(export:)];
    [exportButton setFrame: NSMakeRect( 222, y, 110, 30)]; [exportButton setKeyEquivalent: @"\r"]; [v addSubview: exportButton];
    stopButton = [NSButton buttonWithTitle: NSLocalizedString( @"Stop", nil) target: self action: @selector(stop:)];
    [stopButton setFrame: NSMakeRect( 338, y, 90, 30)]; [stopButton setEnabled: NO]; [v addSubview: stopButton];
    NSButton *reveal = [NSButton buttonWithTitle: NSLocalizedString( @"Show in Finder", nil) target: self action: @selector(reveal:)];
    [reveal setFrame: NSMakeRect( 600, y, 140, 30)]; [v addSubview: reveal];
    y -= 30;
    progress = [[[NSProgressIndicator alloc] initWithFrame: NSMakeRect( 20, y, 720, 16)] autorelease];
    [progress setIndeterminate: NO]; [progress setMinValue: 0]; [progress setMaxValue: 1];
    [v addSubview: progress];
    y -= 24;
    statusField = [self label: @"" frame: NSMakeRect( 20, y, 720, 18) bold: NO];
    [v addSubview: statusField];
    NSScrollView *sv = [[[NSScrollView alloc] initWithFrame: NSMakeRect( 20, 16, 720, y - 24)] autorelease];
    [sv setHasVerticalScroller: YES]; [sv setBorderType: NSBezelBorder];
    logView = [[[NSTextView alloc] initWithFrame: [[sv contentView] bounds]] autorelease];
    [logView setEditable: NO]; [logView setFont: [NSFont monospacedSystemFontOfSize: 11 weight: NSFontWeightRegular]];
    [logView setAutoresizingMask: NSViewWidthSizable];
    [sv setDocumentView: logView];
    [v addSubview: sv];
    [w center];
    [self sourceChanged: nil];
    return self;
}

- (void) dealloc
{
    [otherSource release]; [target release];
    [super dealloc];
}

- (IBAction) show:(id) sender
{
    [self sourceChanged: nil];
    [self showWindow: sender];
    [[self window] makeKeyAndOrderFront: sender];
}

- (BOOL) ownSource { return [sourcePopup indexOfSelectedItem] == 0; }
- (NSString*) sourceFolder { return [self ownSource] ? [SekhmetArchivExport ownDatabaseFolder] : otherSource; }

- (void) log:(NSString*) line
{
    NSString *t = [[logView string] length] ? [@"\n" stringByAppendingString: line] : line;
    [[logView textStorage] appendAttributedString: [[[NSAttributedString alloc] initWithString: t attributes: @{ NSFontAttributeName: [logView font] ?: [NSFont systemFontOfSize: 11], NSForegroundColorAttributeName: [NSColor textColor] }] autorelease]];
    [logView scrollRangeToVisible: NSMakeRange( [[logView string] length], 0)];
}

- (IBAction) sourceChanged:(id) sender
{
    if( sender && ![self ownSource])
    {
        NSOpenPanel *p = [NSOpenPanel openPanel];
        [p setCanChooseDirectories: YES]; [p setCanChooseFiles: NO];
        [p setMessage: NSLocalizedString( @"Choose the database folder (“Horos Data”, “OsiriX Data” or “SekhVet Data”). It is only read.", nil)];
        [p setDirectoryURL: [NSURL fileURLWithPath: [NSSearchPathForDirectoriesInDomains( NSDocumentDirectory, NSUserDomainMask, YES) firstObject]]];
        if( [p runModal] == NSModalResponseOK && [[NSFileManager defaultManager] fileExistsAtPath: [[[p URL] path] stringByAppendingPathComponent: @"Database.sql"]])
        { [otherSource release]; otherSource = [[[p URL] path] retain]; }
        else
        {
            if( [p URL]) NSBeep();
            if( otherSource == nil) [sourcePopup selectItemAtIndex: 0];
        }
    }
    BOOL own = [self ownSource];
    [sourceLabel setStringValue: own ? [SekhmetArchivExport ownDatabaseFolder] ?: @"" : [NSString stringWithFormat: NSLocalizedString( @"%@ — read only, nothing is deleted there", nil), otherSource ?: @""]];
    [selectedButton setEnabled: own];
    if( !own) [selectedButton setState: NSControlStateValueOff];
    [deleteButton setEnabled: own];
    if( !own) [deleteButton setState: NSControlStateValueOff];
    [self updatePeriodControls];
}

// Mit "nur markierte" gilt die Auswahl allein: der Zeitraum wird ignoriert und ausgegraut
- (BOOL) onlySelected { return [selectedButton state] == NSControlStateValueOn && [self ownSource]; }

- (NSSet*) selectedStudyUIDs
{
    NSMutableSet *uids = [NSMutableSet set];
    for( id o in [[BrowserController currentBrowser] databaseSelection])
    {
        id st = [[o valueForKey: @"type"] isEqualToString: @"Study"] ? o : [o valueForKey: @"study"];
        if( [st valueForKey: @"studyInstanceUID"]) [uids addObject: [st valueForKey: @"studyInstanceUID"]];
    }
    return uids;
}

- (void) updatePeriodControls
{
    BOOL on = !running && ![self onlySelected];
    for( NSControl *c in @[ allButton, olderButton, rangeButton, olderPopup, fromPicker, toPicker]) [c setEnabled: on];
    NSUInteger n = [self ownSource] ? [[self selectedStudyUIDs] count] : 0;
    [selectedButton setTitle: [self ownSource] ? [NSString stringWithFormat: NSLocalizedString( @"Only the studies selected in the database (%lu selected; ignores the dates)", nil), (unsigned long) n]
                                                : NSLocalizedString( @"Only the studies selected in the database", nil)];
}

- (IBAction) selectedChanged:(id) sender { [self updatePeriodControls]; }

- (void) windowDidBecomeKey:(NSNotification*) n { if( !running) [self updatePeriodControls]; }

- (IBAction) periodChanged:(id) sender
{
    for( NSButton *b in @[ allButton, olderButton, rangeButton]) [b setState: b == sender ? NSControlStateValueOn : NSControlStateValueOff];
}

- (IBAction) chooseTarget:(id) sender
{
    NSOpenPanel *p = [NSOpenPanel openPanel];
    [p setCanChooseDirectories: YES]; [p setCanChooseFiles: NO]; [p setCanCreateDirectories: YES];
    [p setMessage: NSLocalizedString( @"Choose the target folder, e.g. on an external disk.", nil)];
    [p setDirectoryURL: [NSURL fileURLWithPath: @"/Volumes"]];
    if( [p runModal] != NSModalResponseOK) return;
    [target release]; target = [[[p URL] path] retain];
    [targetLabel setStringValue: target];
    NSString *fs = sekhmetFilesystem( target);
    [targetInfo setStringValue: [NSString stringWithFormat: NSLocalizedString( @"File system %@, free %.1f GB%@", nil), fs, sekhmetFree( target) / 1073741824.0,
                                 [fs isEqualToString: @"msdos"] ? NSLocalizedString( @" — FAT32: studies above 4 GB cannot be exported, use exFAT or APFS", nil) : @""]];
    [targetInfo setTextColor: [fs isEqualToString: @"msdos"] ? [NSColor systemRedColor] : [NSColor secondaryLabelColor]];
}

- (IBAction) reveal:(id) sender
{
    if( target) [[NSWorkspace sharedWorkspace] selectFile: [target stringByAppendingPathComponent: kProtokoll] inFileViewerRootedAtPath: target];
}

static BOOL sekhmetCancel = NO;

- (IBAction) stop:(id) sender { sekhmetCancel = YES; [statusField setStringValue: NSLocalizedString( @"Stopping after the current study…", nil)]; }

- (void) setRunning:(BOOL) r
{
    running = r;
    for( NSControl *c in @[ sourcePopup, yearButton, compressButton, countButton, exportButton])
        [c setEnabled: !r];
    [selectedButton setEnabled: !r && [self ownSource]];
    [deleteButton setEnabled: !r && [self ownSource]];
    [stopButton setEnabled: r];
    [self updatePeriodControls];
}

// Zeitraum und Auswahl, wie im Fenster eingestellt
- (NSDictionary*) selection
{
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    if( [self onlySelected]) { [d setObject: [self selectedStudyUIDs] forKey: @"uids"]; return d; }
    if( [olderButton state] == NSControlStateValueOn)
    {
        static const NSInteger kYears[3] = { 1, 2, 5 };
        NSInteger years = kYears[ MAX( 0, MIN( 2, [olderPopup indexOfSelectedItem]))];
        NSDateComponents *c = [[[NSDateComponents alloc] init] autorelease]; [c setYear: -years]; [c setDay: -1];   // "mehr als N Jahre": bis gestern vor N Jahren
        [d setObject: [[NSCalendar currentCalendar] dateByAddingComponents: c toDate: [NSDate date] options: 0] forKey: @"to"];
    }
    else if( [rangeButton state] == NSControlStateValueOn)
    {
        [d setObject: [fromPicker dateValue] forKey: @"from"];
        [d setObject: [toPicker dateValue] forKey: @"to"];
    }
    return d;
}

- (void) runWithExport:(BOOL) doExport
{
    NSString *src = [self sourceFolder];
    if( src == nil) { NSBeep(); return; }
    if( doExport && target == nil) { [self chooseTarget: nil]; if( target == nil) return; }
    if( doExport && ([[target stringByStandardizingPath] isEqualToString: [src stringByStandardizingPath]] || [[target stringByStandardizingPath] hasPrefix: [[src stringByStandardizingPath] stringByAppendingString: @"/"]]))
    {
        [statusField setStringValue: NSLocalizedString( @"The target must not lie inside the database folder.", nil)]; NSBeep(); return;
    }
    NSDictionary *sel = [self selection];
    if( [sel objectForKey: @"uids"] && [[sel objectForKey: @"uids"] count] == 0) { [statusField setStringValue: NSLocalizedString( @"No study is selected in the database.", nil)]; NSBeep(); return; }
    BOOL years = [yearButton state] == NSControlStateValueOn, compress = [compressButton state] == NSControlStateValueOn;
    BOOL wantDelete = doExport && [self ownSource] && [deleteButton state] == NSControlStateValueOn;
    NSString *dst = [[target copy] autorelease];
    sekhmetCancel = NO;
    [self setRunning: YES];
    [progress setDoubleValue: 0];
    [statusField setStringValue: NSLocalizedString( @"Reading the database…", nil)];
    [self log: [NSString stringWithFormat: @"— %@: %@", doExport ? @"Export" : @"Count", src]];
    id activity = [[[NSProcessInfo processInfo] beginActivityWithOptions: NSActivityUserInitiated | NSActivityIdleSystemSleepDisabled reason: @"SekhVet archive export"] retain];
    dispatch_async( dispatch_get_global_queue( QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool
        {
            NSString *err = nil;
            NSArray *all = [SekhmetArchivExport loadStudiesFrom: src error: &err];
            NSArray *studies = nil;
            long long bytes = 0; NSUInteger files = 0, missing = 0;
            if( all)
            {
                [SekhmetArchivExport assignNames: all yearFolders: years];   // vor dem Filtern: Namen bleiben stabil
                studies = [SekhmetArchivExport filter: all from: [sel objectForKey: @"from"] to: [sel objectForKey: @"to"] uids: [sel objectForKey: @"uids"]];
                NSFileManager *fm = [NSFileManager defaultManager];
                for( NSDictionary *s in studies) for( NSDictionary *se in [s objectForKey: @"serien"]) for( NSString *p in [se objectForKey: @"pfade"])
                {
                    NSDictionary *a = [fm attributesOfItemAtPath: p error: NULL];
                    if( a) { bytes += [a fileSize]; files++; } else missing++;
                }
            }
            [studies retain];
            dispatch_async( dispatch_get_main_queue(), ^{
                [studies autorelease];
                if( all == nil) { [statusField setStringValue: err ?: @""]; [self log: err ?: @""]; [self setRunning: NO]; [[NSProcessInfo processInfo] endActivity: activity]; [activity release]; return; }
                NSString *sum = [NSString stringWithFormat: NSLocalizedString( @"%lu studies, %lu files, %.1f GB, %lu files missing", nil), (unsigned long) studies.count, (unsigned long) files, bytes / 1073741824.0, (unsigned long) missing];
                [statusField setStringValue: sum];
                [self log: sum];
                for( NSUInteger k = 0; k < MIN( (NSUInteger) 10, studies.count); k++) [self log: [@"   " stringByAppendingString: [[studies objectAtIndex: k] objectForKey: @"zip_rel"]]];
                if( studies.count > 10) [self log: [NSString stringWithFormat: @"   … and %lu more", (unsigned long) (studies.count - 10)]];
                if( !doExport || studies.count == 0) { [self setRunning: NO]; [[NSProcessInfo processInfo] endActivity: activity]; [activity release]; return; }
                NSAlert *a = [[[NSAlert alloc] init] autorelease];
                [a setMessageText: NSLocalizedString( @"Start the export?", nil)];
                [a setInformativeText: [NSString stringWithFormat: NSLocalizedString( @"%@\n\nTarget: %@ (free %.1f GB)%@", nil), sum, dst, sekhmetFree( dst) / 1073741824.0,
                                        wantDelete ? NSLocalizedString( @"\n\nAfterwards you are asked before anything is deleted.", nil) : @""]];
                [a addButtonWithTitle: NSLocalizedString( @"Export", nil)]; [a addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
                if( [a runModal] != NSAlertFirstButtonReturn) { [self setRunning: NO]; [[NSProcessInfo processInfo] endActivity: activity]; [activity release]; return; }
                [self startExport: studies target: dst compress: compress wantDelete: wantDelete activity: activity];
            });
        }
    });
}

- (void) startExport:(NSArray*) studies target:(NSString*) dst compress:(BOOL) compress wantDelete:(BOOL) wantDelete activity:(id) activity
{
    [studies retain];
    NSDate *start = [NSDate date];
    dispatch_async( dispatch_get_global_queue( QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool
        {
            NSDictionary *r = [SekhmetArchivExport exportStudies: studies to: dst options: @{ @"compress": @(compress), @"verifyExisting": @(wantDelete) }
                                                        progress: ^( NSString *line, NSUInteger i, NSUInteger n) {
                dispatch_async( dispatch_get_main_queue(), ^{ [self log: line]; [progress setDoubleValue: (double) i / MAX( 1, n)];
                                                              [statusField setStringValue: [NSString stringWithFormat: @"%lu / %lu", (unsigned long) i, (unsigned long) n]]; });
            } cancel: &sekhmetCancel];
            [r retain];
            dispatch_async( dispatch_get_main_queue(), ^{
                [r autorelease]; [studies release];
                NSDictionary *c = [r objectForKey: @"counts"];
                NSString *sum = [NSString stringWithFormat: NSLocalizedString( @"%@ in %.1f min: exported %@, incomplete %@, skipped %@, errors %@", nil),
                                 [[r objectForKey: @"stopped"] boolValue] ? NSLocalizedString( @"Stopped", nil) : NSLocalizedString( @"Done", nil), -[start timeIntervalSinceNow] / 60.0,
                                 c[ @"ok"], c[ @"unvollstaendig"], c[ @"uebersprungen"], c[ @"fehler"]];
                [self log: sum]; if( [r objectForKey: @"message"]) [self log: [r objectForKey: @"message"]];
                [self log: [NSString stringWithFormat: @"Protocol: %@", [dst stringByAppendingPathComponent: kProtokoll]]];
                [statusField setStringValue: [r objectForKey: @"message"] ?: sum];
                [self setRunning: NO];
                [[NSProcessInfo processInfo] endActivity: activity]; [activity release];
                NSArray *del = [r objectForKey: @"deletable"];
                NSArray *leer = [r objectForKey: @"empty"];
                if( wantDelete && del.count == 0 && leer.count == 0 && ![[r objectForKey: @"stopped"] boolValue])
                {
                    NSString *nix = [NSString stringWithFormat: NSLocalizedString( @"Nothing deleted: only studies exported with status ok are deleted (%@ incomplete, %@ with errors stay in SekhVet).", nil),
                                     c[ @"unvollstaendig"] ?: @0, c[ @"fehler"] ?: @0];
                    [self log: nix];
                    [statusField setStringValue: nix];
                }
                if( wantDelete && del.count)
                {
                    long long gb = 0; for( NSDictionary *d in del) gb += [[d objectForKey: @"dbBytes"] longLongValue];
                    NSAlert *a = [[[NSAlert alloc] init] autorelease];
                    [a setAlertStyle: NSAlertStyleWarning];
                    [a setMessageText: [NSString stringWithFormat: NSLocalizedString( @"Delete %lu exported studies (%.1f GB) from SekhVet?", nil), (unsigned long) del.count, gb / 1073741824.0]];
                    [a setInformativeText: [NSString stringWithFormat: NSLocalizedString( @"Their ZIP files in “%@” are complete and were read back in full. Incomplete studies and errors stay in SekhVet. Before deleting, SekhVet compares the number of images once more. Deleted studies are listed in geloescht_protokoll.txt next to the protocol.", nil), dst]];
                    [a addButtonWithTitle: NSLocalizedString( @"Delete", nil)]; [a addButtonWithTitle: NSLocalizedString( @"Keep", nil)];
                    if( [a runModal] == NSAlertFirstButtonReturn)
                    {
                        NSDictionary *dr = [SekhmetArchivExport deleteExported: del targetFolder: dst];
                        [self log: [NSString stringWithFormat: @"Deleted from SekhVet: %lu studies", (unsigned long) [[dr objectForKey: @"deleted"] count]]];
                        for( NSString *k in [dr objectForKey: @"skipped"]) [self log: [@"   kept: " stringByAppendingString: k]];
                    }
                    else [self log: @"Nothing deleted."];
                }
                if( wantDelete && leer.count && ![[r objectForKey: @"stopped"] boolValue])
                {
                    NSAlert *a = [[[NSAlert alloc] init] autorelease];
                    [a setAlertStyle: NSAlertStyleWarning];
                    [a setMessageText: [NSString stringWithFormat: NSLocalizedString( @"Remove %lu empty entries from SekhVet?", nil), (unsigned long) leer.count]];
                    [a setInformativeText: [NSString stringWithFormat: NSLocalizedString( @"These studies have no image file left: they were only linked (not copied into the database) from folders that no longer exist, e.g. “%@”. Removing them loses no images, but their comments and report links in SekhVet go too. They are listed in geloescht_protokoll.txt.", nil), [[leer firstObject] objectForKey: @"folder"]]];
                    [a addButtonWithTitle: NSLocalizedString( @"Remove", nil)]; [a addButtonWithTitle: NSLocalizedString( @"Keep", nil)];
                    if( [a runModal] == NSAlertFirstButtonReturn)
                    {
                        NSDictionary *dr = [SekhmetArchivExport deleteEmpty: leer targetFolder: dst];
                        [self log: [NSString stringWithFormat: @"Removed empty entries: %lu", (unsigned long) [[dr objectForKey: @"deleted"] count]]];
                        for( NSString *k in [dr objectForKey: @"skipped"]) [self log: [@"   kept: " stringByAppendingString: k]];
                    }
                    else [self log: @"Empty entries kept."];
                }
            });
        }
    });
}

- (IBAction) count:(id) sender { [self runWithExport: NO]; }
- (IBAction) export:(id) sender { [self runWithExport: YES]; }

- (BOOL) windowShouldClose:(id) sender { return YES; }   // der Lauf geht weiter, das Fenster kommt ueber das Menue zurueck

#pragma mark - Testhaken

#if SEKHVET_TESTHAKEN
// SEKHVET_ARCHIVE_TEST=<plist>: uids (Array), target, foreign (optional: fremder Datenordner, nur zaehlen), delete (BOOL).
// Schritte: 1 laden + filtern, 2 exportieren, 3 jedes ZIP unabhaengig pruefen, 4 nochmals (alles uebersprungen), 5 loeschen
// (nur ok), 6 fremde Datenbank lesen und unveraendert lassen. Ergebnis als JSON nach /tmp/sekhvet-archive-test.json.
+ (void) debugFromEnvironment
{
    NSDictionary *t = [NSDictionary dictionaryWithContentsOfFile: [NSString stringWithUTF8String: sekhvetTesthaken( "SEKHVET_ARCHIVE_TEST")]];
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    NSString *dst = [t objectForKey: @"target"];
    NSString *err = nil;
    NSArray *all = [self loadStudiesFrom: [self ownDatabaseFolder] error: &err];
    [self assignNames: all yearFolders: YES];
    NSArray *studies = [self filter: all from: nil to: nil uids: [NSSet setWithArray: [t objectForKey: @"uids"]]];
    {   // 0 Fenster: Teststudien (2001) im Datenbankfenster markieren, Zeitraum 2023-2025 einstellen, "nur markierte" an
        BrowserController *b = [BrowserController currentBrowser];
        NSManagedObjectContext *ctx = [[b database] managedObjectContext];
        NSMutableIndexSet *rows = [NSMutableIndexSet indexSet];
        [ctx lock];
        NSFetchRequest *fr = [NSFetchRequest fetchRequestWithEntityName: @"Study"];
        [fr setPredicate: [NSPredicate predicateWithFormat: @"studyInstanceUID IN %@", [t objectForKey: @"uids"]]];
        for( DicomStudy *st in [ctx executeFetchRequest: fr error: NULL]) { NSInteger r = [[b databaseOutline] rowForItem: st]; if( r >= 0) [rows addIndex: r]; }
        [ctx unlock];
        [[b databaseOutline] selectRowIndexes: rows byExtendingSelection: NO];
        SekhmetArchivExport *w = [self shared];
        [w window];
        NSDateComponents *c = [[[NSDateComponents alloc] init] autorelease];
        [c setYear: 2023]; [c setMonth: 11]; [c setDay: 7]; [w->fromPicker setDateValue: [[NSCalendar currentCalendar] dateFromComponents: c]];
        [c setYear: 2025]; [w->toPicker setDateValue: [[NSCalendar currentCalendar] dateFromComponents: c]];
        [w periodChanged: w->rangeButton];
        [w->selectedButton setState: NSControlStateValueOff]; [w selectedChanged: nil];
        NSDictionary *s0 = [w selection];
        NSUInteger ohne = [[self filter: all from: [s0 objectForKey: @"from"] to: [s0 objectForKey: @"to"] uids: [s0 objectForKey: @"uids"]] count];
        [w->selectedButton setState: NSControlStateValueOn]; [w selectedChanged: nil];
        NSDictionary *s1 = [w selection];
        NSUInteger mit = [[self filter: all from: [s1 objectForKey: @"from"] to: [s1 objectForKey: @"to"] uids: [s1 objectForKey: @"uids"]] count];
        BOOL grau = ![w->rangeButton isEnabled] && ![w->fromPicker isEnabled] && ![w->olderPopup isEnabled];
        NSString *titel = [w->selectedButton title];
        [w->selectedButton setState: NSControlStateValueOff]; [w selectedChanged: nil];
        BOOL wieder = [w->rangeButton isEnabled] && [w->fromPicker isEnabled];
        NSLog( @"SekhVet Archiv-Test 0 Fenster: markiert %lu Zeilen, Zeitraum 2023-2025 ohne Haekchen %lu, mit Haekchen %lu, ausgegraut %d, wieder frei %d, Titel \"%@\"",
              (unsigned long) rows.count, (unsigned long) ohne, (unsigned long) mit, grau, wieder, titel);
        [out setObject: @{ @"rows": @(rows.count), @"ohne": @(ohne), @"mit": @(mit), @"grau": @(grau), @"wieder": @(wieder), @"titel": titel ?: @"" } forKey: @"fenster"];
    }
    NSLog( @"SekhVet Archiv-Test 1 laden: %lu Studien gesamt, %lu ausgewaehlt (erwartet %lu)%@ -> %@", (unsigned long) all.count, (unsigned long) studies.count,
          (unsigned long) [[t objectForKey: @"uids"] count], err ? err : @"", studies.count == [[t objectForKey: @"uids"] count] ? @"OK" : @"FEHLER");
    NSMutableArray *names = [NSMutableArray array]; for( NSDictionary *s in studies) [names addObject: [s objectForKey: @"zip_rel"]];
    [out setObject: names forKey: @"zip_rel"];
    BOOL no = NO;
    NSDictionary *r1 = [self exportStudies: studies to: dst options: @{} progress: ^( NSString *l, NSUInteger i, NSUInteger n) { NSLog( @"SekhVet Archiv-Test   %@", l); } cancel: &no];
    NSLog( @"SekhVet Archiv-Test 2 Export: %@", [r1 objectForKey: @"counts"]);
    {
        NSMutableDictionary *geist = [NSMutableDictionary dictionaryWithObjectsAndKeys: @"1.2.3.4.5.6.7.8.9.geist", @"uid", [NSDate dateWithTimeIntervalSinceReferenceDate: 0], @"datum",
            @"Geist^Test", @"patient", @"GEIST", @"pid", @"DX", @"modalitaet", @"Weg", @"beschreibung", @"2001/geist.zip", @"zip_rel",
            @[ @{ @"zid": @1, @"beschreibung": @"S", @"pfade": @[ @"/Volumes/Weg/Downloads/Verschwunden 5J/a.dcm", @"/Volumes/Weg/Downloads/Verschwunden 5J/b.dcm" ] } ], @"serien", nil];
        __block NSString *zeile = @"";
        BOOL nein = NO;
        NSDictionary *rg = [self exportStudies: @[ geist] to: [dst stringByAppendingString: @"-geist"] options: @{} progress: ^( NSString *l, NSUInteger i, NSUInteger n) { zeile = [l retain]; } cancel: &nein];
        NSLog( @"SekhVet Archiv-Test 2b ohne Dateien: %@ / %@", [rg objectForKey: @"counts"], zeile);
        [out setObject: @{ @"zeile": zeile ?: @"", @"loeschbar": @([[rg objectForKey: @"deletable"] count]) } forKey: @"geist"];
    }
    [out setObject: [r1 objectForKey: @"counts"] forKey: @"run1"];
    int zipsOK = 0;
    for( NSDictionary *z in [self protocolRows: dst])
    {
        if( ![[z objectForKey: @"status"] isEqualToString: @"ok"] && ![[z objectForKey: @"status"] isEqualToString: @"unvollstaendig"]) continue;
        NSUInteger found = 0;
        if( [self verifyZip: [dst stringByAppendingPathComponent: [z objectForKey: @"zip_relpfad"]] entries: [[z objectForKey: @"dateien_ok"] integerValue] found: &found cancel: &no]) zipsOK++;
    }
    NSLog( @"SekhVet Archiv-Test 3 ZIPs nachgelesen: %d gueltig", zipsOK);
    [out setObject: @(zipsOK) forKey: @"zipsVerified"];
    NSDictionary *r2 = [self exportStudies: studies to: dst options: @{ @"verifyExisting": @YES } progress: ^( NSString *l, NSUInteger i, NSUInteger n) { NSLog( @"SekhVet Archiv-Test   %@", l); } cancel: &no];
    NSLog( @"SekhVet Archiv-Test 4 nochmals: %@, loeschbar %lu", [r2 objectForKey: @"counts"], (unsigned long) [[r2 objectForKey: @"deletable"] count]);
    [out setObject: [r2 objectForKey: @"counts"] forKey: @"run2"];
    [out setObject: [[r2 objectForKey: @"deletable"] valueForKey: @"uid"] forKey: @"deletable"];
    if( [[t objectForKey: @"delete"] boolValue])
    {
        NSDictionary *dr = [self deleteExported: [r2 objectForKey: @"deletable"] targetFolder: dst];
        NSArray *rest = [self filter: [self loadStudiesFrom: [self ownDatabaseFolder] error: NULL] from: nil to: nil uids: [NSSet setWithArray: [t objectForKey: @"uids"]]];
        NSLog( @"SekhVet Archiv-Test 5 Loeschen: %lu geloescht, %lu behalten, in der Datenbank noch %lu der Teststudien", (unsigned long) [[dr objectForKey: @"deleted"] count],
              (unsigned long) [[dr objectForKey: @"skipped"] count], (unsigned long) rest.count);
        [out setObject: [[dr objectForKey: @"deleted"] valueForKey: @"uid"] forKey: @"deleted"];
        [out setObject: [rest valueForKey: @"uid"] forKey: @"left"];
        if( rest.count == 1)
        {
            NSDictionary *c = @{ @"uid": [[rest firstObject] objectForKey: @"uid"], @"label": @"Archiv-Test C", @"folder": @"/test", @"files": @5 };
            NSDictionary *e1 = [self deleteEmpty: @[ c] targetFolder: dst];
            NSManagedObjectContext *ctx = [[[BrowserController currentBrowser] database] managedObjectContext];
            NSMutableArray *paths = [NSMutableArray array];
            [ctx lock];
            NSFetchRequest *fr = [NSFetchRequest fetchRequestWithEntityName: @"Study"];
            [fr setPredicate: [NSPredicate predicateWithFormat: @"studyInstanceUID == %@", [c objectForKey: @"uid"]]];
            for( DicomStudy *st in [ctx executeFetchRequest: fr error: NULL]) [paths addObjectsFromArray: [[[st images] allObjects] valueForKey: @"completePath"]];
            [ctx unlock];
            for( NSString *p in paths) [[NSFileManager defaultManager] removeItemAtPath: p error: NULL];
            NSDictionary *e2 = [self deleteEmpty: @[ c] targetFolder: dst];
            NSUInteger still = [[self filter: [self loadStudiesFrom: [self ownDatabaseFolder] error: NULL] from: nil to: nil uids: [NSSet setWithObject: [c objectForKey: @"uid"]]] count];
            NSLog( @"SekhVet Archiv-Test 5b leere Eintraege: mit Dateien %lu entfernt, ohne Dateien %lu entfernt, C noch in der Datenbank %lu", (unsigned long) [[e1 objectForKey: @"deleted"] count], (unsigned long) [[e2 objectForKey: @"deleted"] count], (unsigned long) still);
            [out setObject: @{ @"mitDateien": @([[e1 objectForKey: @"deleted"] count]), @"ohneDateien": @([[e2 objectForKey: @"deleted"] count]), @"noch": @(still) } forKey: @"leer"];
        }
    }
    if( [t objectForKey: @"foreign"])
    {
        NSString *f = [t objectForKey: @"foreign"];
        NSDate *m0 = [[[NSFileManager defaultManager] attributesOfItemAtPath: [f stringByAppendingPathComponent: @"Database.sql"] error: NULL] fileModificationDate];
        NSArray *fs = [self loadStudiesFrom: f error: &err];
        NSDate *m1 = [[[NSFileManager defaultManager] attributesOfItemAtPath: [f stringByAppendingPathComponent: @"Database.sql"] error: NULL] fileModificationDate];
        NSLog( @"SekhVet Archiv-Test 6 fremde Datenbank: %lu Studien, Database.sql unveraendert %@", (unsigned long) fs.count, [m0 isEqualToDate: m1] ? @"ja" : @"NEIN");
        [out setObject: @(fs.count) forKey: @"foreignStudies"];
        [out setObject: @([m0 isEqualToDate: m1]) forKey: @"foreignUntouched"];
    }
    if( [[t objectForKey: @"cleanup"] boolValue])   // Teststudien, die stehen blieben (unvollstaendig), wieder weg - nur im Test
    {
        BrowserController *b = [BrowserController currentBrowser];
        NSManagedObjectContext *ctx = [[b database] managedObjectContext];
        NSMutableArray *imgs = [NSMutableArray array];
        [ctx lock];
        NSFetchRequest *fr = [NSFetchRequest fetchRequestWithEntityName: @"Study"];
        [fr setPredicate: [NSPredicate predicateWithFormat: @"studyInstanceUID IN %@", [t objectForKey: @"uids"]]];
        for( DicomStudy *st in [ctx executeFetchRequest: fr error: NULL]) [imgs addObjectsFromArray: [[st images] allObjects]];
        [ctx unlock];
        if( imgs.count) [b delObjects: imgs];
        NSLog( @"SekhVet Archiv-Test aufgeraeumt: %lu Bilder", (unsigned long) imgs.count);
    }
    [[NSJSONSerialization dataWithJSONObject: out options: NSJSONWritingPrettyPrinted error: NULL] writeToFile: @"/tmp/sekhvet-archive-test.json" atomically: YES];
    // das Fenster einmal hell zeichnen (Layout-Kontrolle) -> ~/Projects/sekhvet-archiv-fenster.png
    NSWindow *w = [[self shared] window];
    [w setAppearance: [NSAppearance appearanceNamed: NSAppearanceNameAqua]];
    [[self shared] log: @"[3/3] 2001-02-03 Archiv-Test A CT  4 files  0.00 GB  ok"];
    NSView *cv = [w contentView];
    [cv layoutSubtreeIfNeeded];
    NSBitmapImageRep *rep = [cv bitmapImageRepForCachingDisplayInRect: [cv bounds]];
    [cv cacheDisplayInRect: [cv bounds] toBitmapImageRep: rep];
    [[rep representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [@"~/Projects/sekhvet-archiv-fenster.png" stringByExpandingTildeInPath] atomically: YES];
    NSLog( @"SekhVet Archiv-Test fertig");
}

// SEKHVET_ZIP64_TEST=<Ordner>: grosse duenn belegte Dateien (3 x 2,1 GB -> Kopf-Positionen ueber 4 GB, 1 x 4,3 GB -> Zip64 im
// lokalen Kopf), eine kleine Datei mit Umlaut-Pfad; ungepackt nach zip64.zip, dazu deflate.zip (20 MB Muster + klein).
// Die Pruefung (unzip -t, Python zipfile) macht das Testskript.
+ (void) debugZip64FromEnvironment
{
    NSString *dir = [NSString stringWithUTF8String: sekhvetTesthaken( "SEKHVET_ZIP64_TEST")];
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath: dir withIntermediateDirectories: YES attributes: nil error: NULL];
    NSArray *spec = @[ @[ @"big1", @(2100ULL << 20)], @[ @"big2", @(2100ULL << 20)], @[ @"big3", @(2100ULL << 20)], @[ @"huge", @(4400ULL << 20)] ];
    for( NSArray *f in spec)
    {
        NSString *p = [dir stringByAppendingPathComponent: f[0]];
        [fm createFileAtPath: p contents: nil attributes: nil];
        NSFileHandle *h = [NSFileHandle fileHandleForWritingAtPath: p];
        unsigned long long n = [f[1] unsignedLongLongValue];
        [h truncateFileAtOffset: n];
        [h seekToFileOffset: 0]; [h writeData: [f[0] dataUsingEncoding: NSUTF8StringEncoding]];
        [h seekToFileOffset: n - 8]; [h writeData: [@"ENDENDEN" dataUsingEncoding: NSUTF8StringEncoding]];
        [h closeFile];
    }
    [@"hallo" writeToFile: [dir stringByAppendingPathComponent: @"klein"] atomically: YES encoding: NSUTF8StringEncoding error: NULL];
    NSMutableData *muster = [NSMutableData dataWithLength: 20 << 20];
    for( NSUInteger k = 0; k < muster.length; k += 4096) ((char*) muster.mutableBytes)[ k] = (char) (k / 4096);
    [muster writeToFile: [dir stringByAppendingPathComponent: @"muster"] atomically: YES];
    BOOL no = NO;
    NSDate *t0 = [NSDate date];
    SekhmetZipWriter *w = [[[SekhmetZipWriter alloc] initWithPath: [dir stringByAppendingPathComponent: @"zip64.zip"] deflate: NO] autorelease];
    int r = 1;
    r &= [w addFile: [dir stringByAppendingPathComponent: @"big1"] name: @"S001_Schädel/IM00001.dcm" cancel: &no] == 1;
    r &= [w addFile: [dir stringByAppendingPathComponent: @"big2"] name: @"S001_Schädel/IM00002.dcm" cancel: &no] == 1;
    r &= [w addFile: [dir stringByAppendingPathComponent: @"big3"] name: @"S001_Schädel/IM00003.dcm" cancel: &no] == 1;
    r &= [w addFile: [dir stringByAppendingPathComponent: @"huge"] name: @"S002_gross/IM00001.dcm" cancel: &no] == 1;
    r &= [w addFile: [dir stringByAppendingPathComponent: @"klein"] name: @"S003_ä ö ü/IM00001.dcm" cancel: &no] == 1;
    r &= [w addFile: [dir stringByAppendingPathComponent: @"fehlt"] name: @"S003_ä ö ü/IM00002.dcm" cancel: &no] == 0;   // fehlende Quelle: nichts geschrieben
    r &= [w finish];
    SekhmetZipWriter *d = [[[SekhmetZipWriter alloc] initWithPath: [dir stringByAppendingPathComponent: @"deflate.zip"] deflate: YES] autorelease];
    r &= [d addFile: [dir stringByAppendingPathComponent: @"muster"] name: @"S001/IM00001.dcm" cancel: &no] == 1;
    r &= [d addFile: [dir stringByAppendingPathComponent: @"klein"] name: @"S001/IM00002.dcm" cancel: &no] == 1;
    r &= [d finish];
    NSUInteger found = 0;
    BOOL v64 = [self verifyZip: [dir stringByAppendingPathComponent: @"zip64.zip"] entries: 5 found: &found cancel: &no];
    NSUInteger found2 = 0;
    BOOL vd = [self verifyZip: [dir stringByAppendingPathComponent: @"deflate.zip"] entries: 2 found: &found2 cancel: &no];
    NSLog( @"SekhVet Zip64-Test: schreiben %@, zip64.zip %llu Bytes, nachgelesen %@ (%lu Eintraege), deflate.zip nachgelesen %@ (%lu), %.0f s",
          r ? @"ok" : @"FEHLER", [[[fm attributesOfItemAtPath: [dir stringByAppendingPathComponent: @"zip64.zip"] error: NULL] objectForKey: NSFileSize] unsignedLongLongValue],
          v64 ? @"ok" : @"FEHLER", (unsigned long) found, vd ? @"ok" : @"FEHLER", (unsigned long) found2, -[t0 timeIntervalSinceNow]);
    NSLog( @"SekhVet Zip64-Test fertig");
}
#endif

@end
