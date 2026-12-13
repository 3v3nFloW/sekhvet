/*=========================================================================
 SekhVet Paket FF — DICOM Export: dialog, export, test hook. See header.
 MRC (no ARC), like the rest of the fork.
 ============================================================================*/

#import "SekhmetDICOMExport.h"
#import "SekhmetTesthaken.h"
#import "BrowserController.h"
#import "DicomDatabase.h"
#import "DicomStudy.h"
#import "DicomSeries.h"
#import "DicomImage.h"
#import "SekhmetBefundFelder.h"
#import "DCM.h"
#import "SekhmetZipWriter.h"     // SekhVet Paket FF: "Pack into one ZIP"
#import "SekhmetArchivExport.h"  // verifyZip
#include <stdio.h>

@interface SekhmetBefundFelder (SekhmetDICOMExport)
+ (NSArray*) serienVon:(DicomStudy*) study;   // in SekhmetBefundFelder+App.m (Paket FC): one dictionary per series
@end

// SekhVet Paket FF (owner 16.11.2026: "Name und Datum und wenn vorhanden Region"): the region as the report templates find it
// (Paket FD) -- the series' own description, else the study description, else all series of the study (one header each, the
// result kept per study); "" when nothing is recognisable.
static NSString* sekhmetDXRegion( DicomSeries *se, DicomStudy *st, NSMutableDictionary *perStudy)
{
    NSString *mod = [[se valueForKey: @"modality"] isKindOfClass: [NSString class]] ? [[se valueForKey: @"modality"] uppercaseString] : @"";
    NSString *r = [SekhmetBefundFelder regionAusSerien: [NSArray arrayWithObject: [NSDictionary dictionaryWithObjectsAndKeys: mod, @"m", [se name] ? [se name] : @"", @"b", nil]]];
    if( r.length || st == nil) return r ? r : @"";
    NSString *key = [[[st objectID] URIRepresentation] absoluteString];
    if( key && [perStudy objectForKey: key]) return [perStudy objectForKey: key];
    NSString *desc = [st studyName];
    if( [[desc lowercaseString] isEqualToString: @"unnamed"]) desc = nil;
    r = desc.length ? [SekhmetBefundFelder regionAusSerien: [NSArray arrayWithObject: [NSDictionary dictionaryWithObjectsAndKeys: mod, @"m", desc, @"b", nil]]] : nil;
    if( r.length == 0)
    {
        @try { r = [SekhmetBefundFelder regionAusSerien: [SekhmetBefundFelder serienVon: st]]; }
        @catch( NSException *e) { r = nil; }
    }
    if( r == nil) r = @"";
    if( key) [perStudy setObject: r forKey: key];
    return r;
}

static NSString * const SekhmetDICOMExportFolderKey = @"SekhmetDICOMExportFolder";
static NSString * const SekhmetDICOMExportCompressionKey = @"SekhmetDICOMExportCompression";   // 0 as stored, 1 uncompressed
static NSString * const SekhmetDICOMExportRevealKey = @"SekhmetDICOMExportReveal";
static NSString * const SekhmetDICOMExportZipKey = @"SekhmetDICOMExportZip";   // owner 19.11.2026: "auswählen können, ob ZIP oder nicht"

#pragma mark - Export core (no UI, also used by the test hook)

// compressed transfer syntax (JPEG family 1.2.840.10008.1.2.4.x, RLE 1.2.840.10008.1.2.5) in the file meta header
static BOOL sekhmetDXIsCompressed( NSString *f)
{
    NSFileHandle *h = [NSFileHandle fileHandleForReadingAtPath: f];
    NSData *d = [h readDataOfLength: 2048];
    [h closeFile];
    if( d == nil) return NO;
    for( NSString *ts in [NSArray arrayWithObjects: @"1.2.840.10008.1.2.4.", @"1.2.840.10008.1.2.5", nil])
        if( [d rangeOfData: [ts dataUsingEncoding: NSASCIIStringEncoding] options: 0 range: NSMakeRange( 0, d.length)].location != NSNotFound) return YES;
    return NO;
}

static BOOL sekhmetDXIsDicom( NSString *f)
{
    NSFileHandle *h = [NSFileHandle fileHandleForReadingAtPath: f];
    if( h == nil) return NO;
    [h seekToFileOffset: 128];
    NSData *d = [h readDataOfLength: 4];
    [h closeFile];
    return [d isEqualToData: [@"DICM" dataUsingEncoding: NSASCIIStringEncoding]];
}

// transfer syntax JPEG 2000 (1.2.840.10008.1.2.4.90 ... .93) in the file meta header
static BOOL sekhmetDXIsJ2K( NSString *f)
{
    NSFileHandle *h = [NSFileHandle fileHandleForReadingAtPath: f];
    NSData *d = [h readDataOfLength: 2048];
    [h closeFile];
    return d && [d rangeOfData: [@"1.2.840.10008.1.2.4.9" dataUsingEncoding: NSASCIIStringEncoding] options: 0 range: NSMakeRange( 0, d.length)].location != NSNotFound;
}

// SekhVet Paket FF (owner 16.11.2026): JPEG 2000 -> Explicit VR Little Endian in this process, with the decoder the viewer uses
// (DCM Framework). The Decompress helper cannot: DCMTK has no JPEG 2000 codec and Horos' DCM Framework path there is commented
// out. The copy is replaced only when the new file is written, is DICOM and no longer compressed.
static BOOL sekhmetDXDecompressJ2K( NSString *f)
{
    BOOL ok = NO;
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    NSString *tmp = [[f stringByDeletingLastPathComponent] stringByAppendingPathComponent: [@".sekhvet-j2k-" stringByAppendingString: [f lastPathComponent]]];
    @try
    {
        [[NSFileManager defaultManager] removeItemAtPath: tmp error: NULL];
        DCMObject *o = [DCMObject objectWithContentsOfFile: f decodingPixelData: NO];
        if( o && [o writeToFile: tmp withTransferSyntax: [DCMTransferSyntax ExplicitVRLittleEndianTransferSyntax] quality: DCMLosslessQuality AET: @"SekhVet" atomically: YES]
            && sekhmetDXIsDicom( tmp) && sekhmetDXIsCompressed( tmp) == NO)
            ok = rename( [tmp fileSystemRepresentation], [f fileSystemRepresentation]) == 0;
    }
    @catch( NSException *e) { NSLog( @"SekhVet DICOM Export: JPEG 2000 not converted (%@)", [e reason]); ok = NO; }
    if( ok == NO) [[NSFileManager defaultManager] removeItemAtPath: tmp error: NULL];
    [pool release];
    return ok;
}


@interface SekhmetDICOMExport (Core)
+ (NSMutableArray*) rowsForImages:(NSArray*) images summary:(NSString**) summary;
+ (NSDictionary*) exportRows:(NSArray*) rows toFolder:(NSString*) folder compression:(NSInteger) compression database:(DicomDatabase*) db
                    progress:(void (^)(NSUInteger done, NSUInteger total)) progressBlock cancel:(BOOL (^)(void)) cancelBlock;
+ (NSDictionary*) zipFiles:(NSArray*) files name:(NSString*) name intoFolder:(NSString*) folder cancel:(BOOL (^)(void)) cancelBlock;
@end

@implementation SekhmetDICOMExport (Core)

// One row per series, in the order of the selection. Row: on, series, number, modality, count, name, items
// (items sorted by instance number: path, ext, dicom, instance). Must run on the main thread (Core Data).
+ (NSMutableArray*) rowsForImages:(NSArray*) images summary:(NSString**) summary
{
    NSMutableArray *rows = [NSMutableArray array];
    NSMutableDictionary *bySeries = [NSMutableDictionary dictionary];
    NSMutableSet *paths = [NSMutableSet set];
    NSMutableArray *studies = [NSMutableArray array];
    NSMutableDictionary *regions = [NSMutableDictionary dictionary];
    for( DicomImage *im in images)
    {
        if( [im isKindOfClass: [DicomImage class]] == NO) continue;
        DicomSeries *se = [im valueForKey: @"series"];
        if( se == nil) continue;
        NSNumber *number = [se valueForKey: @"id"];
        if( [self isInternalSeriesName: [se name] number: [number integerValue]]) continue;
        NSString *path = [im completePath];
        if( path.length == 0 || [paths containsObject: path]) continue;   // multi-frame: one file, several image objects
        [paths addObject: path];
        NSMutableDictionary *row = [bySeries objectForKey: [se objectID]];
        if( row == nil)
        {
            DicomStudy *st = [se valueForKey: @"study"];
            if( st && [studies containsObject: st] == NO) [studies addObject: st];
            NSString *sname = [[se name] length] ? [se name] : [NSString stringWithFormat: @"Series %@", number ? number : @0];
            row = [NSMutableDictionary dictionaryWithObjectsAndKeys:
                   [NSNumber numberWithBool: YES], @"on",
                   sname, @"series",
                   number ? number : [NSNumber numberWithInt: 0], @"number",
                   [se valueForKey: @"modality"] ? [se valueForKey: @"modality"] : @"", @"modality",
                   [NSMutableArray array], @"items",
                   [self defaultNameForPatient: [st name] date: [st date] region: sekhmetDXRegion( se, st, regions)], @"name",
                   [self defaultNameForPatient: [st name] date: [st date] region: nil], @"zipName", nil];
            [bySeries setObject: row forKey: [se objectID]];
            [rows addObject: row];
        }
        BOOL dicom = [[im valueForKey: @"fileType"] hasPrefix: @"DICOM"];
        NSString *ext = dicom ? @"dcm" : [path pathExtension];
        [[row objectForKey: @"items"] addObject: [NSDictionary dictionaryWithObjectsAndKeys: path, @"path", ext.length ? ext : @"dcm", @"ext",
                                                  [NSNumber numberWithBool: dicom], @"dicom", [im instanceNumber] ? [im instanceNumber] : [NSNumber numberWithInt: 0], @"instance", nil]];
    }
    NSArray *order = [NSArray arrayWithObjects: [NSSortDescriptor sortDescriptorWithKey: @"instance" ascending: YES], [NSSortDescriptor sortDescriptorWithKey: @"path" ascending: YES], nil];
    NSCountedSet *names = [NSCountedSet set];
    NSUInteger files = 0;
    for( NSMutableDictionary *row in rows)
    {
        NSArray *items = [[row objectForKey: @"items"] sortedArrayUsingDescriptors: order];
        [row setObject: items forKey: @"items"];
        [row setObject: [NSNumber numberWithUnsignedInteger: items.count] forKey: @"count"];
        [names addObject: [[row objectForKey: @"name"] lowercaseString]];
        files += items.count;
    }
    // two series with the same description (two "Thorax LL" shots): the series number keeps the default names apart
    for( NSMutableDictionary *row in rows)
        if( [names countForObject: [[row objectForKey: @"name"] lowercaseString]] > 1)
            [row setObject: [NSString stringWithFormat: @"%@_%@", [row objectForKey: @"name"], [row objectForKey: @"number"]] forKey: @"name"];

    if( summary)
    {
        NSString *what;
        if( studies.count == 1)
        {
            DicomStudy *st = [studies objectAtIndex: 0];
            NSMutableArray *parts = [NSMutableArray array];
            if( [[st name] length]) [parts addObject: [st name]];
            if( [st date]) [parts addObject: [NSDateFormatter localizedStringFromDate: [st date] dateStyle: NSDateFormatterMediumStyle timeStyle: NSDateFormatterNoStyle]];
            if( [[st studyName] length]) [parts addObject: [st studyName]];
            what = [parts componentsJoinedByString: @" · "];
            while( [what rangeOfString: @"  "].location != NSNotFound) what = [what stringByReplacingOccurrencesOfString: @"  " withString: @" "];   // "Muster^Bello^^^Hund"
        }
        else what = [NSString stringWithFormat: NSLocalizedString( @"%lu studies", nil), (unsigned long) studies.count];
        *summary = [NSString stringWithFormat: NSLocalizedString( @"%@ — %lu series, %lu files", nil), what, (unsigned long) rows.count, (unsigned long) files];
    }
    return rows;
}

// rows: only the ticked ones. Copies, never overwrites (uniquePath), then converts the copies in place when asked.
// compression 0 = byte copy, 1 = uncompressed (JPEG, JPEG-LS, RLE by the Decompress helper, JPEG 2000 in this process; what
// still is compressed afterwards is listed in stillCompressed).
// Result: files (destination paths in order), renamed (pairs planned/actual name), errors, stillCompressed, cancelled.
+ (NSDictionary*) exportRows:(NSArray*) rows toFolder:(NSString*) folder compression:(NSInteger) compression database:(DicomDatabase*) db
                    progress:(void (^)(NSUInteger done, NSUInteger total)) progressBlock cancel:(BOOL (^)(void)) cancelBlock
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSMutableSet *taken = [NSMutableSet set];
    NSMutableArray *files = [NSMutableArray array], *renamed = [NSMutableArray array], *errors = [NSMutableArray array], *dicomFiles = [NSMutableArray array];
    NSUInteger total = 0, done = 0;
    BOOL cancelled = NO;
    for( NSDictionary *row in rows) total += [[row objectForKey: @"items"] count];

    for( NSDictionary *row in rows)
    {
        if( cancelled) break;
        NSArray *items = [row objectForKey: @"items"];
        NSArray *names = [self fileNamesForName: [row objectForKey: @"name"] count: items.count extension: @"dcm"];
        for( NSUInteger i = 0; i < items.count && cancelled == NO; i++)
        {
            NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
            NSDictionary *it = [items objectAtIndex: i];
            NSString *name = [names objectAtIndex: i];
            if( [[it objectForKey: @"dicom"] boolValue] == NO)
                name = [[name stringByDeletingPathExtension] stringByAppendingPathExtension: [it objectForKey: @"ext"]];
            NSString *planned = [folder stringByAppendingPathComponent: name];
            NSString *dest = [self uniquePath: planned taken: taken];
            NSError *err = nil;
            if( [fm copyItemAtPath: [it objectForKey: @"path"] toPath: dest error: &err])
            {
                [files addObject: dest];
                if( [dest isEqualToString: planned] == NO) [renamed addObject: [NSArray arrayWithObjects: [planned lastPathComponent], [dest lastPathComponent], nil]];
                if( [[it objectForKey: @"dicom"] boolValue]) [dicomFiles addObject: dest];
            }
            else [errors addObject: [NSString stringWithFormat: @"%@: %@", name, err ? [err localizedDescription] : @"?"]];
            done++;
            if( progressBlock) progressBlock( done, total);
            if( cancelBlock && cancelBlock()) cancelled = YES;
            [pool release];
        }
    }
    NSMutableArray *stillCompressed = [NSMutableArray array];
    if( cancelled == NO && dicomFiles.count && compression == 1 && db)
    {
        [db processFilesAtPaths: dicomFiles intoDirAtPath: nil mode: Decompress];   // in place: JPEG, JPEG-LS, RLE
        for( NSString *f in dicomFiles)
        {
            if( cancelBlock && cancelBlock()) { cancelled = YES; break; }
            if( sekhmetDXIsCompressed( f) && sekhmetDXIsJ2K( f)) sekhmetDXDecompressJ2K( f);
        }
        for( NSString *f in dicomFiles)
            if( sekhmetDXIsCompressed( f)) [stillCompressed addObject: [f lastPathComponent]];
    }

    NSLog( @"SekhVet DICOM Export: %lu files, %lu renamed, %lu errors, %lu still compressed%@", (unsigned long) files.count, (unsigned long) renamed.count, (unsigned long) errors.count, (unsigned long) stillCompressed.count, cancelled ? @", cancelled" : @"");
    return [NSDictionary dictionaryWithObjectsAndKeys: files, @"files", renamed, @"renamed", errors, @"errors", stillCompressed, @"stillCompressed", [NSNumber numberWithBool: cancelled], @"cancelled", nil];
}

// SekhVet Paket FF (owner 19.11.2026): the exported files flat into "<folder>/<name>.zip" (deflate). Never overwrites (_2, _3),
// written as .part, read back (entry count + every checksum) and only then renamed. Returns { zip } or { error } / { cancelled }.
+ (NSDictionary*) zipFiles:(NSArray*) files name:(NSString*) name intoFolder:(NSString*) folder cancel:(BOOL (^)(void)) cancelBlock
{
    NSString *base = [self cleanFileName: name];
    if( base.length >= 4 && [[[base substringFromIndex: base.length - 4] lowercaseString] isEqualToString: @".zip"]) base = [self cleanFileName: [base substringToIndex: base.length - 4]];
    if( base.length == 0) base = @"export";
    NSString *zip = [self uniquePath: [folder stringByAppendingPathComponent: [base stringByAppendingPathExtension: @"zip"]] taken: [NSMutableSet set]];
    NSString *part = [zip stringByAppendingPathExtension: @"part"];
    [[NSFileManager defaultManager] removeItemAtPath: part error: NULL];
    SekhmetZipWriter *zw = [[[SekhmetZipWriter alloc] initWithPath: part deflate: YES] autorelease];
    BOOL cancel = NO, ok = zw != nil;
    for( NSString *f in files) @autoreleasepool   // 1.2 review: addFile autoreleases a 1 MiB buffer per file
    {
        if( ok == NO) break;
        if( cancelBlock && cancelBlock()) cancel = YES;
        int w = [zw addFile: f name: [f lastPathComponent] cancel: &cancel];
        if( w != 1) ok = NO;
    }
    if( ok && [zw finish] == NO) ok = NO;
    NSUInteger found = 0;
    if( ok && [SekhmetArchivExport verifyZip: part entries: files.count found: &found cancel: &cancel] == NO) ok = NO;
    if( ok && rename( [part fileSystemRepresentation], [zip fileSystemRepresentation]) != 0) ok = NO;
    if( ok) return [NSDictionary dictionaryWithObject: zip forKey: @"zip"];
    [[NSFileManager defaultManager] removeItemAtPath: part error: NULL];
    if( cancel) return [NSDictionary dictionaryWithObject: [NSNumber numberWithBool: YES] forKey: @"cancelled"];
    return [NSDictionary dictionaryWithObject: [NSString stringWithFormat: NSLocalizedString( @"The ZIP %@ could not be written (%lu of %lu entries checked).", nil), [zip lastPathComponent], (unsigned long) found, (unsigned long) files.count] forKey: @"error"];
}

@end

#pragma mark - Dialog

@interface SekhmetDICOMExportWindow : NSWindowController <NSTableViewDataSource, NSTableViewDelegate, NSWindowDelegate>
{
    NSMutableArray *rows;
    NSString *summary, *folder;
    DicomDatabase *database;
    NSTableView *table;
    NSTextField *folderLabel, *statusLabel;
    NSPopUpButton *compressionPopup;
    NSButton *revealButton, *exportButton, *cancelButton, *chooseButton, *allButton, *noneButton, *zipButton;
    NSTextField *zipField;
    NSProgressIndicator *progress;
    BOOL running;
    volatile BOOL cancelRequested;
}
- (id) initWithRows:(NSMutableArray*) r summary:(NSString*) s database:(DicomDatabase*) db;
- (void) closeSheet;
// test hook only
- (BOOL) debugClickTickInRow:(NSInteger) row;
- (BOOL) debugTypeName:(NSString*) name;
- (void) debugSetFolder:(NSString*) f compression:(NSInteger) c;
- (void) debugSetZip:(NSString*) name;
- (NSTableView*) debugTable;
- (NSMutableArray*) debugRows;
- (NSButton*) debugExportButton;
- (NSButton*) debugCancelButton;
@end

static SekhmetDICOMExportWindow *sekhmetDICOMExportCurrent = nil;

@implementation SekhmetDICOMExportWindow

- (NSTextField*) label:(NSString*) text frame:(NSRect) r bold:(BOOL) bold small:(BOOL) small
{
    NSTextField *f = [[[NSTextField alloc] initWithFrame: r] autorelease];
    [f setStringValue: text ? text : @""];
    [f setEditable: NO]; [f setSelectable: NO]; [f setBordered: NO]; [f setDrawsBackground: NO];
    CGFloat size = small ? [NSFont smallSystemFontSize] : [NSFont systemFontSize];
    [f setFont: bold ? [NSFont boldSystemFontOfSize: size + 2] : [NSFont systemFontOfSize: size]];
    if( small) [f setTextColor: [NSColor secondaryLabelColor]];
    [[f cell] setLineBreakMode: NSLineBreakByTruncatingTail];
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

- (NSTableColumn*) column:(NSString*) ident title:(NSString*) title width:(CGFloat) w
{
    NSTableColumn *c = [[[NSTableColumn alloc] initWithIdentifier: ident] autorelease];
    [[c headerCell] setStringValue: title];
    [c setWidth: w];
    [c setEditable: NO];
    [[c dataCell] setLineBreakMode: NSLineBreakByTruncatingTail];
    return c;
}

- (id) initWithRows:(NSMutableArray*) r summary:(NSString*) s database:(DicomDatabase*) db
{
    NSRect frame = NSMakeRect( 0, 0, 800, 480);
    NSWindow *w = [[[NSWindow alloc] initWithContentRect: frame styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskResizable backing: NSBackingStoreBuffered defer: YES] autorelease];
    [w setTitle: NSLocalizedString( @"DICOM Export", nil)];
    [w setMinSize: NSMakeSize( 640, 380)];
    if( (self = [super initWithWindow: w]) == nil) return nil;
    [w setDelegate: self];
    rows = [r retain];
    summary = [s copy];
    database = [db retain];

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    folder = [[ud stringForKey: SekhmetDICOMExportFolderKey] copy];
    BOOL isDir = NO;
    if( folder.length == 0 || [[NSFileManager defaultManager] fileExistsAtPath: folder isDirectory: &isDir] == NO || isDir == NO)
    {
        [folder release];
        folder = [[NSSearchPathForDirectoriesInDomains( NSDesktopDirectory, NSUserDomainMask, YES) firstObject] copy];
    }

    NSView *v = [w contentView];
    CGFloat W = frame.size.width;
    NSTextField *title = [self label: NSLocalizedString( @"DICOM Export", nil) frame: NSMakeRect( 20, 444, W - 40, 22) bold: YES small: NO];
    [title setAutoresizingMask: NSViewWidthSizable | NSViewMinYMargin];
    [v addSubview: title];
    NSTextField *sum = [self label: summary frame: NSMakeRect( 20, 420, W - 40, 18) bold: NO small: NO];
    [sum setAutoresizingMask: NSViewWidthSizable | NSViewMinYMargin];
    [v addSubview: sum];

    NSScrollView *scroll = [[[NSScrollView alloc] initWithFrame: NSMakeRect( 20, 190, W - 40, 222)] autorelease];
    [scroll setHasVerticalScroller: YES];
    [scroll setBorderType: NSBezelBorder];
    [scroll setAutoresizingMask: NSViewWidthSizable | NSViewHeightSizable];
    table = [[NSTableView alloc] initWithFrame: [[scroll contentView] bounds]];
    [table setUsesAlternatingRowBackgroundColors: YES];
    [table setAllowsMultipleSelection: NO];
    [table setColumnAutoresizingStyle: NSTableViewLastColumnOnlyAutoresizingStyle];

    NSTableColumn *on = [self column: @"on" title: @"" width: 24];
    NSButtonCell *check = [[[NSButtonCell alloc] init] autorelease];
    [check setButtonType: NSButtonTypeSwitch];
    [check setTitle: @""];
    [on setDataCell: check];
    [on setEditable: YES];
    [table addTableColumn: on];
    [table addTableColumn: [self column: @"series" title: NSLocalizedString( @"Series", nil) width: 200]];
    [table addTableColumn: [self column: @"modality" title: NSLocalizedString( @"Mod.", nil) width: 44]];
    NSTableColumn *count = [self column: @"count" title: NSLocalizedString( @"Images", nil) width: 52];
    [[count dataCell] setAlignment: NSTextAlignmentRight];
    [table addTableColumn: count];
    NSTableColumn *name = [self column: @"name" title: NSLocalizedString( @"File name (double-click to edit)", nil) width: 230];
    [name setEditable: YES];
    [table addTableColumn: name];
    [table addTableColumn: [self column: @"result" title: NSLocalizedString( @"Becomes", nil) width: 190]];
    [table setDataSource: self];
    [table setDelegate: self];
    [scroll setDocumentView: table];
    [v addSubview: scroll];

    allButton = [self button: NSLocalizedString( @"All", nil) frame: NSMakeRect( 16, 156, 64, 28) action: @selector(selectAll:)];
    noneButton = [self button: NSLocalizedString( @"None", nil) frame: NSMakeRect( 80, 156, 64, 28) action: @selector(selectNone:)];
    [allButton setControlSize: NSControlSizeSmall]; [noneButton setControlSize: NSControlSizeSmall];
    [allButton setFont: [NSFont systemFontOfSize: [NSFont smallSystemFontSize]]]; [noneButton setFont: [NSFont systemFontOfSize: [NSFont smallSystemFontSize]]];
    [v addSubview: allButton]; [v addSubview: noneButton];
    NSTextField *hint = [self label: NSLocalizedString( @"One image: the name is the file name. Several images: name-0001.dcm, name-0002.dcm …  Existing files are never overwritten (_2, _3 …).", nil) frame: NSMakeRect( 152, 162, W - 172, 16) bold: NO small: YES];
    [hint setAutoresizingMask: NSViewWidthSizable];
    [v addSubview: hint];

    [v addSubview: [self label: NSLocalizedString( @"Folder:", nil) frame: NSMakeRect( 20, 128, 96, 18) bold: NO small: NO]];
    folderLabel = [self label: folder frame: NSMakeRect( 118, 128, W - 118 - 150, 18) bold: NO small: NO];
    [[folderLabel cell] setLineBreakMode: NSLineBreakByTruncatingMiddle];
    [folderLabel setAutoresizingMask: NSViewWidthSizable];
    [v addSubview: folderLabel];
    chooseButton = [self button: NSLocalizedString( @"Choose…", nil) frame: NSMakeRect( W - 144, 120, 128, 32) action: @selector(chooseFolder:)];
    [chooseButton setAutoresizingMask: NSViewMinXMargin];
    [v addSubview: chooseButton];

    // SekhVet Paket FF (owner 19.11.2026): everything as one ZIP instead of loose files
    zipButton = [[[NSButton alloc] initWithFrame: NSMakeRect( 18, 96, 150, 20)] autorelease];
    [zipButton setButtonType: NSButtonTypeSwitch];
    [zipButton setTitle: NSLocalizedString( @"Pack into one ZIP:", nil)];
    [zipButton setState: [ud boolForKey: SekhmetDICOMExportZipKey] ? NSControlStateValueOn : NSControlStateValueOff];
    [zipButton setTarget: self]; [zipButton setAction: @selector(zipChanged:)];
    [v addSubview: zipButton];
    zipField = [[[NSTextField alloc] initWithFrame: NSMakeRect( 172, 94, W - 172 - 210, 22)] autorelease];
    [zipField setStringValue: rows.count ? [[rows objectAtIndex: 0] objectForKey: @"zipName"] : @"export"];
    [zipField setAutoresizingMask: NSViewWidthSizable];
    [v addSubview: zipField];
    NSTextField *zipExt = [self label: NSLocalizedString( @".zip  (files flat inside, packed losslessly)", nil) frame: NSMakeRect( W - 206, 96, 196, 18) bold: NO small: YES];
    [zipExt setAutoresizingMask: NSViewMinXMargin];
    [v addSubview: zipExt];

    [v addSubview: [self label: NSLocalizedString( @"Compression:", nil) frame: NSMakeRect( 20, 64, 96, 18) bold: NO small: NO]];
    compressionPopup = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 114, 58, 280, 26) pullsDown: NO] autorelease];
    [compressionPopup addItemsWithTitles: [NSArray arrayWithObjects: NSLocalizedString( @"As stored (exact copy)", nil), NSLocalizedString( @"Uncompressed (most compatible)", nil), nil]];
    NSInteger comp = [ud integerForKey: SekhmetDICOMExportCompressionKey];
    [compressionPopup selectItemAtIndex: comp == 1 ? 1 : 0];   // JPEG 2000 is not offered, see header
    [v addSubview: compressionPopup];
    revealButton = [[[NSButton alloc] initWithFrame: NSMakeRect( 420, 62, 300, 20)] autorelease];
    [revealButton setButtonType: NSButtonTypeSwitch];
    [revealButton setTitle: NSLocalizedString( @"Show in Finder afterwards", nil)];
    [revealButton setState: ([ud objectForKey: SekhmetDICOMExportRevealKey] == nil || [ud boolForKey: SekhmetDICOMExportRevealKey]) ? NSControlStateValueOn : NSControlStateValueOff];
    [v addSubview: revealButton];

    progress = [[[NSProgressIndicator alloc] initWithFrame: NSMakeRect( 20, 24, 200, 16)] autorelease];
    [progress setIndeterminate: NO];
    [progress setHidden: YES];
    [v addSubview: progress];
    statusLabel = [self label: @"" frame: NSMakeRect( 230, 22, W - 230 - 250, 18) bold: NO small: YES];
    [statusLabel setAutoresizingMask: NSViewWidthSizable];
    [v addSubview: statusLabel];
    cancelButton = [self button: NSLocalizedString( @"Cancel", nil) frame: NSMakeRect( W - 236, 14, 110, 32) action: @selector(cancel:)];
    [cancelButton setKeyEquivalent: @"\033"];
    [cancelButton setAutoresizingMask: NSViewMinXMargin];
    exportButton = [self button: NSLocalizedString( @"Export", nil) frame: NSMakeRect( W - 126, 14, 110, 32) action: @selector(export:)];
    [exportButton setKeyEquivalent: @"\r"];
    [exportButton setAutoresizingMask: NSViewMinXMargin];
    [v addSubview: cancelButton];
    [v addSubview: exportButton];
    [self updateButtons];
    return self;
}

- (void) dealloc
{
    [table setDataSource: nil];
    [table setDelegate: nil];
    [table release];
    [rows release];
    [summary release];
    [folder release];
    [database release];
    [super dealloc];
}

- (NSArray*) chosenRows
{
    NSMutableArray *r = [NSMutableArray array];
    for( NSDictionary *row in rows)
        if( [[row objectForKey: @"on"] boolValue]) [r addObject: [[row copy] autorelease]];
    return r;
}

- (void) updateButtons
{
    NSUInteger files = 0;
    for( NSDictionary *row in [self chosenRows]) files += [[row objectForKey: @"count"] unsignedIntegerValue];
    [exportButton setEnabled: running == NO && files > 0];
    [cancelButton setEnabled: running == NO || cancelRequested == NO];
    for( NSControl *c in [NSArray arrayWithObjects: chooseButton, allButton, noneButton, compressionPopup, revealButton, table, zipButton, nil]) [c setEnabled: running == NO];
    BOOL zip = [zipButton state] == NSControlStateValueOn;
    [zipField setEnabled: running == NO && zip];
    if( running == NO)
        [statusLabel setStringValue: files ? [NSString stringWithFormat: zip ? NSLocalizedString( @"%lu files will be exported into one ZIP.", nil) : NSLocalizedString( @"%lu files will be exported.", nil), (unsigned long) files] : NSLocalizedString( @"Nothing ticked.", nil)];
}

// the name field of the first row is ready for typing (single image: rename right away)
- (void) startEditingFirstName
{
    if( rows.count == 0 || running) return;
    NSInteger col = [table columnWithIdentifier: @"name"];
    [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 0] byExtendingSelection: NO];
    [table editColumn: col row: 0 withEvent: nil select: YES];
}

#pragma mark table

- (NSInteger) numberOfRowsInTableView:(NSTableView*) tv { return rows.count; }

- (id) tableView:(NSTableView*) tv objectValueForTableColumn:(NSTableColumn*) col row:(NSInteger) i
{
    if( i < 0 || i >= (NSInteger) rows.count) return nil;
    NSDictionary *row = [rows objectAtIndex: i];
    NSString *k = [col identifier];
    if( [k isEqualToString: @"result"])
        return [SekhmetDICOMExport previewForName: [row objectForKey: @"name"] count: [[row objectForKey: @"count"] unsignedIntegerValue]];
    if( [k isEqualToString: @"series"])
        return [NSString stringWithFormat: @"%@  %@", [row objectForKey: @"number"], [row objectForKey: @"series"]];
    return [row objectForKey: k];
}

- (void) tableView:(NSTableView*) tv setObjectValue:(id) value forTableColumn:(NSTableColumn*) col row:(NSInteger) i
{
    if( running || i < 0 || i >= (NSInteger) rows.count) return;
    NSMutableDictionary *row = [rows objectAtIndex: i];
    if( [[col identifier] isEqualToString: @"on"]) [row setObject: [NSNumber numberWithBool: [value boolValue]] forKey: @"on"];
    else if( [[col identifier] isEqualToString: @"name"])
    {
        NSString *s = [value isKindOfClass: [NSString class]] ? value : [value description];
        if( [[SekhmetDICOMExport cleanFileName: s] length]) [row setObject: s forKey: @"name"];   // empty: keep the old name
    }
    [tv reloadData];
    [self updateButtons];
}

- (BOOL) tableView:(NSTableView*) tv shouldEditTableColumn:(NSTableColumn*) col row:(NSInteger) i
{
    return running == NO && ([[col identifier] isEqualToString: @"name"] || [[col identifier] isEqualToString: @"on"]);
}

#pragma mark actions

- (IBAction) zipChanged:(id) sender { [self updateButtons]; }

- (IBAction) selectAll:(id) sender
{
    for( NSMutableDictionary *row in rows) [row setObject: [NSNumber numberWithBool: YES] forKey: @"on"];
    [table reloadData];
    [self updateButtons];
}

- (IBAction) selectNone:(id) sender
{
    for( NSMutableDictionary *row in rows) [row setObject: [NSNumber numberWithBool: NO] forKey: @"on"];
    [table reloadData];
    [self updateButtons];
}

- (IBAction) chooseFolder:(id) sender
{
    NSOpenPanel *p = [NSOpenPanel openPanel];
    [p setCanChooseDirectories: YES];
    [p setCanChooseFiles: NO];
    [p setCanCreateDirectories: YES];
    [p setAllowsMultipleSelection: NO];
    [p setPrompt: NSLocalizedString( @"Choose", nil)];
    [p setMessage: NSLocalizedString( @"Folder for the DICOM files:", nil)];
    [p setDirectoryURL: [NSURL fileURLWithPath: folder isDirectory: YES]];
    if( [p runModal] != NSModalResponseOK) return;
    NSString *chosen = [[p URL] path];
    if( chosen.length == 0) return;
    [folder release];
    folder = [chosen copy];
    [folderLabel setStringValue: folder];
    [folderLabel setToolTip: folder];
}

- (IBAction) cancel:(id) sender
{
    if( running)
    {
        cancelRequested = YES;
        [statusLabel setStringValue: NSLocalizedString( @"Stopping…", nil)];
        [self updateButtons];
        return;
    }
    [self closeSheet];
}

- (void) closeSheet
{
    NSWindow *w = [self window];
    if( [w sheetParent]) [[w sheetParent] endSheet: w];
    else
    {
        [w orderOut: nil];
        [sekhmetDICOMExportCurrent autorelease];
        sekhmetDICOMExportCurrent = nil;
    }
}

- (IBAction) export:(id) sender
{
    if( running) return;
    if( [[self window] makeFirstResponder: nil] == NO) return;   // commits a name still being typed
    NSArray *chosen = [self chosenRows];
    if( chosen.count == 0) { NSBeep(); return; }
    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isDir = NO;
    if( [fm fileExistsAtPath: folder isDirectory: &isDir] == NO || isDir == NO || [fm isWritableFileAtPath: folder] == NO)
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"The folder is not available or not writable.", nil)];
        [a setInformativeText: folder];
        [a beginSheetModalForWindow: [self window] completionHandler: nil];
        return;
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setObject: folder forKey: SekhmetDICOMExportFolderKey];
    [ud setInteger: [compressionPopup indexOfSelectedItem] forKey: SekhmetDICOMExportCompressionKey];
    [ud setBool: [revealButton state] == NSControlStateValueOn forKey: SekhmetDICOMExportRevealKey];
    BOOL zip = [zipButton state] == NSControlStateValueOn;
    [ud setBool: zip forKey: SekhmetDICOMExportZipKey];

    NSUInteger total = 0;
    for( NSDictionary *row in chosen) total += [[row objectForKey: @"count"] unsignedIntegerValue];
    running = YES;
    cancelRequested = NO;
    [progress setMinValue: 0];
    [progress setMaxValue: total];
    [progress setDoubleValue: 0];
    [progress setHidden: NO];
    [statusLabel setStringValue: NSLocalizedString( @"Exporting…", nil)];
    [self updateButtons];
    NSMutableDictionary *job = [NSMutableDictionary dictionaryWithObjectsAndKeys: chosen, @"rows", folder, @"folder", [NSNumber numberWithInteger: [compressionPopup indexOfSelectedItem]], @"compression", nil];
    if( zip) [job setObject: [zipField stringValue] ? [zipField stringValue] : @"" forKey: @"zip"];
    [NSThread detachNewThreadSelector: @selector(exportThread:) toTarget: self withObject: job];   // retains self and job
}

- (void) exportThread:(NSDictionary*) job
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    [[NSThread currentThread] setName: NSLocalizedString( @"DICOM Export", nil)];
    NSInteger compression = [[job objectForKey: @"compression"] integerValue];
    NSDictionary *r = nil;
    NSString *zipName = [job objectForKey: @"zip"];
    NSString *target = [job objectForKey: @"folder"], *tmp = nil;
    if( zipName)   // ZIP: export into a fresh temporary folder first, then pack it into the chosen folder
    {
        tmp = [NSTemporaryDirectory() stringByAppendingPathComponent: [@"SekhVet-DICOM-Export-" stringByAppendingString: [[NSUUID UUID] UUIDString]]];
        [[NSFileManager defaultManager] createDirectoryAtPath: tmp withIntermediateDirectories: YES attributes: nil error: NULL];
    }
    @try
    {
        r = [SekhmetDICOMExport exportRows: [job objectForKey: @"rows"] toFolder: tmp ? tmp : target compression: compression database: database
                                  progress: ^(NSUInteger done, NSUInteger total) {
                                      if( done % 10 && done != total) return;   // the progress bar does not need every file
                                      dispatch_async( dispatch_get_main_queue(), ^{
                                          [progress setDoubleValue: done];
                                          if( done == total && compression != 0) [statusLabel setStringValue: NSLocalizedString( @"Converting compression…", nil)];
                                          else [statusLabel setStringValue: [NSString stringWithFormat: NSLocalizedString( @"%lu of %lu files", nil), (unsigned long) done, (unsigned long) total]];
                                      });
                                  }
                                    cancel: ^BOOL { return cancelRequested; }];
    }
    @catch (NSException *e)
    {
        r = [NSDictionary dictionaryWithObjectsAndKeys: [NSArray array], @"files", [NSArray arrayWithObject: [e reason] ? [e reason] : @"error"], @"errors", nil];
    }
    if( tmp)
    {
        NSMutableDictionary *z = [NSMutableDictionary dictionaryWithDictionary: r];
        NSArray *files = [r objectForKey: @"files"];
        [z setObject: [NSArray array] forKey: @"files"];
        if( files.count && [[r objectForKey: @"cancelled"] boolValue] == NO)
        {
            dispatch_async( dispatch_get_main_queue(), ^{ [statusLabel setStringValue: NSLocalizedString( @"Packing the ZIP…", nil)]; });
            NSDictionary *zr = nil;
            @try { zr = [SekhmetDICOMExport zipFiles: files name: zipName intoFolder: target cancel: ^BOOL { return cancelRequested; }]; }
            @catch (NSException *e) { zr = [NSDictionary dictionaryWithObject: [e reason] ? [e reason] : @"error" forKey: @"error"]; }
            if( [zr objectForKey: @"zip"]) [z setObject: [NSArray arrayWithObject: [zr objectForKey: @"zip"]] forKey: @"files"];
            if( [zr objectForKey: @"cancelled"]) [z setObject: [NSNumber numberWithBool: YES] forKey: @"cancelled"];
            if( [zr objectForKey: @"error"]) [z setObject: [[r objectForKey: @"errors"] arrayByAddingObject: [zr objectForKey: @"error"]] forKey: @"errors"];
        }
        [z setObject: [NSNumber numberWithBool: YES] forKey: @"zipped"];
        [z setObject: [NSNumber numberWithUnsignedInteger: files.count] forKey: @"zippedCount"];
        [[NSFileManager defaultManager] removeItemAtPath: tmp error: NULL];
        r = z;
    }
    [self performSelectorOnMainThread: @selector(exportFinished:) withObject: r waitUntilDone: NO];
    [pool release];
}

- (void) exportFinished:(NSDictionary*) r
{
    running = NO;
    [progress setHidden: YES];
    NSArray *files = [r objectForKey: @"files"], *errors = [r objectForKey: @"errors"], *renamed = [r objectForKey: @"renamed"], *still = [r objectForKey: @"stillCompressed"];
    BOOL cancelled = [[r objectForKey: @"cancelled"] boolValue];

    if( files.count && [revealButton state] == NSControlStateValueOn)
    {
        NSMutableArray *urls = [NSMutableArray array];
        for( NSString *f in files)
        {
            [urls addObject: [NSURL fileURLWithPath: f]];
            if( urls.count >= 200) break;
        }
        [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs: urls];
    }

    if( errors.count || renamed.count || still.count || cancelled)
    {
        NSMutableArray *lines = [NSMutableArray array];
        if( cancelled) [lines addObject: [[r objectForKey: @"zipped"] boolValue] ? NSLocalizedString( @"Stopped. No ZIP was written.", nil) : NSLocalizedString( @"Stopped. Files already copied stay in the folder.", nil)];
        if( renamed.count)
        {
            [lines addObject: NSLocalizedString( @"A file of that name already existed, so these got a number:", nil)];
            for( NSUInteger i = 0; i < renamed.count && i < 8; i++)
                [lines addObject: [NSString stringWithFormat: @"   %@ → %@", [[renamed objectAtIndex: i] objectAtIndex: 0], [[renamed objectAtIndex: i] objectAtIndex: 1]]];
            if( renamed.count > 8) [lines addObject: [NSString stringWithFormat: NSLocalizedString( @"   … and %lu more", nil), (unsigned long) renamed.count - 8]];
        }
        if( still.count)
        {
            [lines addObject: [NSString stringWithFormat: NSLocalizedString( @"%lu files could not be decompressed and are exported as stored, e.g. %@", nil), (unsigned long) still.count, [still objectAtIndex: 0]]];
        }
        if( errors.count)
        {
            [lines addObject: NSLocalizedString( @"Not exported:", nil)];
            for( NSUInteger i = 0; i < errors.count && i < 8; i++) [lines addObject: [NSString stringWithFormat: @"   %@", [errors objectAtIndex: i]]];
            if( errors.count > 8) [lines addObject: [NSString stringWithFormat: NSLocalizedString( @"   … and %lu more", nil), (unsigned long) errors.count - 8]];
        }
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: [[r objectForKey: @"zipped"] boolValue] ? (files.count ? [NSString stringWithFormat: NSLocalizedString( @"%@ files exported into %@.", nil), [r objectForKey: @"zippedCount"], [[files firstObject] lastPathComponent]] : NSLocalizedString( @"No ZIP was written.", nil))
                                                                : [NSString stringWithFormat: NSLocalizedString( @"%lu files exported.", nil), (unsigned long) files.count]];
        [a setInformativeText: [lines componentsJoinedByString: @"\n"]];
        if( errors.count) [a setAlertStyle: NSAlertStyleWarning];
        [a beginSheetModalForWindow: [self window] completionHandler: ^(NSModalResponse resp) { [self closeSheet]; }];
        return;
    }
    [self closeSheet];
}

#pragma mark test hook support

- (NSTableView*) debugTable { return table; }
- (NSMutableArray*) debugRows { return rows; }
- (NSButton*) debugExportButton { return exportButton; }
- (NSButton*) debugCancelButton { return cancelButton; }

- (void) debugSetFolder:(NSString*) f compression:(NSInteger) c
{
    [folder release];
    folder = [f copy];
    [folderLabel setStringValue: folder];
    [compressionPopup selectItemAtIndex: c];
    [revealButton setState: NSControlStateValueOff];   // no Finder windows during the test
    [zipButton setState: NSControlStateValueOff];      // loose files unless the test asks for a ZIP (debugSetZip:)
    [self updateButtons];
}

// a real click into the tick of a row: mouse-up queued first, then mouseDown: runs the table's own tracking loop
- (void) debugSetZip:(NSString*) name
{
    [zipButton setState: name ? NSControlStateValueOn : NSControlStateValueOff];
    if( name) [zipField setStringValue: name];
    [self updateButtons];
}

- (BOOL) debugClickTickInRow:(NSInteger) row
{
    NSInteger col = [table columnWithIdentifier: @"on"];
    NSRect r = [table frameOfCellAtColumn: col row: row];
    NSPoint p = [table convertPoint: NSMakePoint( NSMidX( r), NSMidY( r)) toView: nil];
    NSInteger wn = [[self window] windowNumber];
    NSTimeInterval t = [[NSProcessInfo processInfo] systemUptime];
    NSEvent *down = [NSEvent mouseEventWithType: NSEventTypeLeftMouseDown location: p modifierFlags: 0 timestamp: t windowNumber: wn context: nil eventNumber: 1 clickCount: 1 pressure: 1];
    NSEvent *up = [NSEvent mouseEventWithType: NSEventTypeLeftMouseUp location: p modifierFlags: 0 timestamp: t + 0.05 windowNumber: wn context: nil eventNumber: 2 clickCount: 1 pressure: 0];
    BOOL before = [[[rows objectAtIndex: row] objectForKey: @"on"] boolValue];
    [NSApp postEvent: up atStart: NO];
    [table mouseDown: down];
    return [[[rows objectAtIndex: row] objectForKey: @"on"] boolValue] != before;
}

// types into the name field of the row being edited, as the user would (committed by Export)
- (BOOL) debugTypeName:(NSString*) name
{
    NSText *ed = [table currentEditor];
    if( ed == nil) return NO;
    [ed setString: name];
    return YES;
}

@end

#pragma mark - Public entry

@implementation SekhmetDICOMExport (App)

+ (BOOL) isShowing { return sekhmetDICOMExportCurrent != nil; }

+ (void) showForImages:(NSArray*) images window:(NSWindow*) parent
{
    if( sekhmetDICOMExportCurrent)
    {
        [[sekhmetDICOMExportCurrent window] makeKeyAndOrderFront: nil];
        return;
    }
    NSString *summary = nil;
    NSMutableArray *rows = [self rowsForImages: images summary: &summary];
    if( rows.count == 0)
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"Nothing to export.", nil)];
        [a setInformativeText: NSLocalizedString( @"Select one or more studies, series or images in the database window first.", nil)];
        [a runModal];
        return;
    }
    sekhmetDICOMExportCurrent = [[SekhmetDICOMExportWindow alloc] initWithRows: rows summary: summary database: [[BrowserController currentBrowser] database]];
    if( parent)
    {
        [parent beginSheet: [sekhmetDICOMExportCurrent window] completionHandler: ^(NSModalResponse r) {
            [[sekhmetDICOMExportCurrent window] orderOut: nil];
            [sekhmetDICOMExportCurrent autorelease];
            sekhmetDICOMExportCurrent = nil;
        }];
    }
    else
    {
        [[sekhmetDICOMExportCurrent window] center];
        [sekhmetDICOMExportCurrent showWindow: nil];
    }
    [sekhmetDICOMExportCurrent performSelector: @selector(startEditingFirstName) withObject: nil afterDelay: 0.2];
}

#pragma mark test hook

static NSArray* sekhmetDXTestImages( DicomDatabase *db, NSString *pid)
{
    NSArray *studies = [db objectsForEntity: db.studyEntity predicate: [NSPredicate predicateWithFormat: @"patientID == %@", pid]];
    NSMutableArray *images = [NSMutableArray array];
    for( DicomStudy *st in studies)
        for( DicomSeries *se in [[st valueForKey: @"series"] allObjects])
            [images addObjectsFromArray: [[se valueForKey: @"images"] allObjects]];
    return images;
}

// keeps the main run loop going (sheet, export thread, result alert) until the dialog is gone; an alert on the dialog
// is answered with its first button. Returns NO on timeout; *alert = an alert was shown.
static BOOL sekhmetDXWaitClosed( NSTimeInterval timeout, BOOL *alert)
{
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow: timeout];
    while( [SekhmetDICOMExport isShowing] && [end timeIntervalSinceNow] > 0)
    {
        [[NSRunLoop currentRunLoop] runMode: NSDefaultRunLoopMode beforeDate: [NSDate dateWithTimeIntervalSinceNow: 0.1]];
        NSWindow *w = [sekhmetDICOMExportCurrent window], *a = [w attachedSheet];
        if( a)
        {
            if( alert) *alert = YES;
            [w endSheet: a returnCode: NSAlertFirstButtonReturn];
        }
    }
    return [SekhmetDICOMExport isShowing] == NO;
}

static void sekhmetDXSpin( NSTimeInterval s)
{
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow: s];
    while( [end timeIntervalSinceNow] > 0) [[NSRunLoop currentRunLoop] runMode: NSDefaultRunLoopMode beforeDate: [NSDate dateWithTimeIntervalSinceNow: 0.05]];
}

// first frame decoded from the database file (as the viewer decodes it) == first frame of the exported file
static BOOL sekhmetDXSamePixels( NSString *src, NSString *dst)
{
    BOOL same = NO;
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    @try
    {
        DCMObject *a = [DCMObject objectWithContentsOfFile: src decodingPixelData: NO], *b = [DCMObject objectWithContentsOfFile: dst decodingPixelData: NO];
        NSData *pa = [(DCMPixelDataAttribute*) [a attributeWithName: @"PixelData"] decodeFrameAtIndex: 0];
        NSData *pb = [(DCMPixelDataAttribute*) [b attributeWithName: @"PixelData"] decodeFrameAtIndex: 0];
        same = pa.length > 0 && [pa isEqualToData: pb];
        if( same == NO) NSLog( @"DICOM-Export-Test pixels differ: %lu vs %lu bytes", (unsigned long) pa.length, (unsigned long) pb.length);
    }
    @catch( NSException *e) { NSLog( @"DICOM-Export-Test pixel compare: %@", [e reason]); }
    [pool release];
    return same;
}

static BOOL sekhmetDXSame( NSString *a, NSString *b)
{
    NSData *da = [NSData dataWithContentsOfFile: a options: NSDataReadingMappedIfSafe error: NULL];
    NSData *dbb = [NSData dataWithContentsOfFile: b options: NSDataReadingMappedIfSafe error: NULL];
    return da != nil && [da isEqualToData: dbb];
}

// SEKHVET_DICOM_EXPORT_TEST=<work folder>; patient IDs of local test studies (no defaults, they are not in the repository):
// SEKHVET_DICOM_EXPORT_PID (few uncompressed images, e.g. DX), _PID2 (a series with many images), _PID3 (stored as
// JPEG 2000), _PIDLS (stored as JPEG-LS). Writes only into the work folder; the database is only read.
+ (void) debugTestFromEnvironment
{
    const char *w = sekhvetTesthaken( "SEKHVET_DICOM_EXPORT_TEST");
    if( w == NULL) return;
    NSString *dir = [NSString stringWithUTF8String: w];
    const char *p1 = sekhvetTesthaken( "SEKHVET_DICOM_EXPORT_PID"), *p2 = sekhvetTesthaken( "SEKHVET_DICOM_EXPORT_PID2");
    NSString *pid = p1 ? [NSString stringWithUTF8String: p1] : @"", *pid2 = p2 ? [NSString stringWithUTF8String: p2] : @"";
    const char *p3 = sekhvetTesthaken( "SEKHVET_DICOM_EXPORT_PID3");
    const char *p4 = sekhvetTesthaken( "SEKHVET_DICOM_EXPORT_PIDLS");
    NSString *pid3 = p3 ? [NSString stringWithUTF8String: p3] : @"", *pidLS = p4 ? [NSString stringWithUTF8String: p4] : @"";
    NSFileManager *fm = [NSFileManager defaultManager];
    DicomDatabase *db = [[BrowserController currentBrowser] database];
    int ok = 0, n = 0;
    #define PRUEFE( name, bedingung) do { n++; BOOL b_ = (bedingung); if( b_) ok++; NSLog( @"DICOM-Export-Test %@ %@", b_ ? @"ok  " : @"FAIL", name); } while( 0)

    // 1 rows from the DX study
    NSString *summary = nil;
    NSMutableArray *rows = [self rowsForImages: sekhmetDXTestImages( db, pid) summary: &summary];
    NSUInteger total = 0;
    BOOL allOn = YES;
    for( NSDictionary *r in rows) { total += [[r objectForKey: @"count"] unsignedIntegerValue]; allOn = allOn && [[r objectForKey: @"on"] boolValue]; }
    NSLog( @"DICOM-Export-Test summary: %@ / rows %lu", summary, (unsigned long) rows.count);
    for( NSDictionary *r in rows) NSLog( @"DICOM-Export-Test default name: %@ -> %@", [r objectForKey: @"series"], [r objectForKey: @"name"]);
    PRUEFE( @"1 rows built, all ticked, files counted", rows.count > 0 && total > 0 && allOn);
    if( rows.count == 0) { NSLog( @"DICOM-Export-Test ERGEBNIS %d/%d", ok, n); return; }

    // 2 typed name with forbidden characters and a typed .dcm; a file of that name is already there
    NSString *out1 = [dir stringByAppendingPathComponent: @"out1"];
    [fm createDirectoryAtPath: out1 withIntermediateDirectories: YES attributes: nil error: NULL];
    NSMutableDictionary *r0 = [rows objectAtIndex: 0];
    [r0 setObject: @"Bello Thorax/LL: test.dcm" forKey: @"name"];
    NSUInteger c0 = [[r0 objectForKey: @"count"] unsignedIntegerValue];
    NSString *first = c0 == 1 ? @"Bello Thorax-LL- test.dcm" : @"Bello Thorax-LL- test-0001.dcm";
    PRUEFE( @"2 planned name: forbidden characters replaced, no double .dcm", [[[SekhmetDICOMExport fileNamesForName: [r0 objectForKey: @"name"] count: c0 extension: nil] objectAtIndex: 0] isEqualToString: first]);
    NSString *keep = [out1 stringByAppendingPathComponent: first];
    [@"keep" writeToFile: keep atomically: NO encoding: NSUTF8StringEncoding error: NULL];

    NSDictionary *res = [self exportRows: rows toFolder: out1 compression: 0 database: db progress: nil cancel: nil];
    NSArray *files = [res objectForKey: @"files"];
    PRUEFE( @"3 every file exported, no error", files.count == total && [[res objectForKey: @"errors"] count] == 0);
    PRUEFE( @"4 existing file untouched", [[NSString stringWithContentsOfFile: keep encoding: NSUTF8StringEncoding error: NULL] isEqualToString: @"keep"]);
    PRUEFE( @"5 collision got _2 and is reported", [[[res objectForKey: @"renamed"] firstObject] isEqual: ([NSArray arrayWithObjects: first, [[[first stringByDeletingPathExtension] stringByAppendingString: @"_2"] stringByAppendingPathExtension: @"dcm"], nil])]);
    BOOL same = YES; NSUInteger k = 0;
    for( NSDictionary *r in rows) for( NSDictionary *it in [r objectForKey: @"items"]) { same = same && k < files.count && sekhmetDXSame( [it objectForKey: @"path"], [files objectAtIndex: k]); k++; }
    PRUEFE( @"6 as stored: every file byte-identical with the database file, in name order", same);
    BOOL flat = YES;
    for( NSString *f in [fm contentsOfDirectoryAtPath: out1 error: NULL]) { BOOL d = NO; [fm fileExistsAtPath: [out1 stringByAppendingPathComponent: f] isDirectory: &d]; flat = flat && d == NO; }
    PRUEFE( @"7 flat: no subfolders", flat);
    BOOL named = YES;
    for( NSUInteger i = 1; i < rows.count; i++)
    {
        NSDictionary *r = [rows objectAtIndex: i];
        NSString *want = [[SekhmetDICOMExport fileNamesForName: [r objectForKey: @"name"] count: [[r objectForKey: @"count"] unsignedIntegerValue] extension: nil] objectAtIndex: 0];
        named = named && [fm fileExistsAtPath: [out1 stringByAppendingPathComponent: want]];
    }
    PRUEFE( @"8 other series under their default names", named);

    // 9 the same export again: nothing overwritten, everything numbered
    NSArray *before = [[fm contentsOfDirectoryAtPath: out1 error: NULL] sortedArrayUsingSelector: @selector(compare:)];
    NSDictionary *res2 = [self exportRows: rows toFolder: out1 compression: 0 database: db progress: nil cancel: nil];
    BOOL firstStill = YES;
    k = 0;
    for( NSDictionary *r in rows) for( NSDictionary *it in [r objectForKey: @"items"]) { firstStill = firstStill && sekhmetDXSame( [it objectForKey: @"path"], [files objectAtIndex: k]); k++; }
    PRUEFE( @"9 second export: all numbered, first files unchanged", [[res2 objectForKey: @"files"] count] == total && [[res2 objectForKey: @"renamed"] count] == total
            && [[fm contentsOfDirectoryAtPath: out1 error: NULL] count] == before.count + total && firstStill);

    // 10 only ticked rows
    NSString *out2 = [dir stringByAppendingPathComponent: @"out2"];
    [fm createDirectoryAtPath: out2 withIntermediateDirectories: YES attributes: nil error: NULL];
    NSDictionary *res3 = [self exportRows: [NSArray arrayWithObject: r0] toFolder: out2 compression: 0 database: db progress: nil cancel: nil];
    PRUEFE( @"10 one row: only its files", [[res3 objectForKey: @"files"] count] == c0 && [[fm contentsOfDirectoryAtPath: out2 error: NULL] count] == c0);

    // 11 uncompressed from an uncompressed source: valid DICOM, same names
    NSString *out3 = [dir stringByAppendingPathComponent: @"out3"];
    [fm createDirectoryAtPath: out3 withIntermediateDirectories: YES attributes: nil error: NULL];
    NSArray *f3 = [[self exportRows: rows toFolder: out3 compression: 1 database: db progress: nil cancel: nil] objectForKey: @"files"];
    BOOL d3 = f3.count == total;
    for( NSString *f in f3) d3 = d3 && sekhmetDXIsDicom( f) && sekhmetDXIsCompressed( f) == NO;
    PRUEFE( @"11 uncompressed (source uncompressed): DICOM files, same names", d3 && [[fm contentsOfDirectoryAtPath: out3 error: NULL] count] == total);

    // 12 uncompressed: JPEG-LS (_PIDLS, Decompress helper) and JPEG 2000 (_PID3, in this process) are decompressed with the same
    //    pixels as the viewer decodes them; the database files stay as they are
    BOOL d12 = YES;
    int seen = 0;
    for( NSString *p in [NSArray arrayWithObjects: pidLS, pid3, nil])
    {
        NSDictionary *rj = nil;
        for( NSDictionary *r in [self rowsForImages: sekhmetDXTestImages( db, p) summary: NULL])
            if( sekhmetDXIsCompressed( [[[r objectForKey: @"items"] firstObject] objectForKey: @"path"])) { rj = r; break; }
        if( rj == nil) { d12 = NO; NSLog( @"DICOM-Export-Test no compressed series for %@", p); continue; }
        seen++;
        NSString *o = [dir stringByAppendingPathComponent: [@"out4-" stringByAppendingString: p]];
        [fm createDirectoryAtPath: o withIntermediateDirectories: YES attributes: nil error: NULL];
        NSDictionary *res4 = [self exportRows: [NSArray arrayWithObject: rj] toFolder: o compression: 1 database: db progress: nil cancel: nil];
        NSArray *f4 = [res4 objectForKey: @"files"], *items = [rj objectForKey: @"items"];
        NSUInteger left = 0, samePix = 0, checked = 0;
        for( NSUInteger i = 0; i < f4.count; i++)
        {
            d12 = d12 && sekhmetDXIsDicom( [f4 objectAtIndex: i]) && sekhmetDXIsCompressed( [[items objectAtIndex: i] objectForKey: @"path"]);
            if( sekhmetDXIsCompressed( [f4 objectAtIndex: i])) left++;
            if( i % MAX( 1, f4.count / 6) == 0 || i == f4.count - 1)
            {
                checked++;
                if( sekhmetDXSamePixels( [[items objectAtIndex: i] objectForKey: @"path"], [f4 objectAtIndex: i])) samePix++;
            }
        }
        NSLog( @"DICOM-Export-Test compressed series %@ (%@): %lu files, %lu still compressed, reported %lu, pixels equal %lu/%lu", [rj objectForKey: @"series"], p, (unsigned long) f4.count, (unsigned long) left, (unsigned long) [[res4 objectForKey: @"stillCompressed"] count], (unsigned long) samePix, (unsigned long) checked);
        d12 = d12 && f4.count == items.count && f4.count > 0 && left == 0 && [[res4 objectForKey: @"stillCompressed"] count] == 0 && samePix == checked && checked > 0;
    }
    PRUEFE( @"12 uncompressed: JPEG-LS and JPEG 2000 decompressed, same pixels, database files untouched", d12 && seen == 2);

    // 13 series with many images (CT): name-0001 ... in instance number order
    NSMutableArray *rowsCT = [self rowsForImages: sekhmetDXTestImages( db, pid2) summary: NULL];
    NSDictionary *big = nil;
    for( NSDictionary *r in rowsCT) if( big == nil || [[r objectForKey: @"count"] unsignedIntegerValue] > [[big objectForKey: @"count"] unsignedIntegerValue]) big = r;
    if( big)
    {
        NSMutableDictionary *b = [[big mutableCopy] autorelease];
        [b setObject: @"CT Elbow" forKey: @"name"];
        NSString *out5 = [dir stringByAppendingPathComponent: @"out5"];
        [fm createDirectoryAtPath: out5 withIntermediateDirectories: YES attributes: nil error: NULL];
        NSArray *f5 = [[self exportRows: [NSArray arrayWithObject: b] toFolder: out5 compression: 0 database: db progress: nil cancel: nil] objectForKey: @"files"];
        NSArray *items = [b objectForKey: @"items"];
        BOOL order = f5.count == items.count && f5.count > 1;
        for( NSUInteger i = 0; order && i < items.count; i += MAX( 1, items.count / 7))
            order = sekhmetDXSame( [[items objectAtIndex: i] objectForKey: @"path"], [f5 objectAtIndex: i])
                    && [[[f5 objectAtIndex: i] lastPathComponent] isEqualToString: [NSString stringWithFormat: @"CT Elbow-%04lu.dcm", (unsigned long) i + 1]];
        BOOL sorted = YES;
        for( NSUInteger i = 1; i < items.count; i++) sorted = sorted && [[[items objectAtIndex: i - 1] objectForKey: @"instance"] intValue] <= [[[items objectAtIndex: i] objectForKey: @"instance"] intValue];
        NSLog( @"DICOM-Export-Test CT series %@: %lu files", [big objectForKey: @"series"], (unsigned long) f5.count);
        PRUEFE( @"13 many images: name-0001 ... in instance order, byte-identical", order && sorted);
    }
    else PRUEFE( @"13 many images (no CT study found)", NO);

    // 14 cancel after the first file
    NSString *out6 = [dir stringByAppendingPathComponent: @"out6"];
    [fm createDirectoryAtPath: out6 withIntermediateDirectories: YES attributes: nil error: NULL];
    NSDictionary *res6 = [self exportRows: rows toFolder: out6 compression: 0 database: db progress: nil cancel: ^BOOL { return YES; }];
    PRUEFE( @"14 cancel stops after the current file", [[res6 objectForKey: @"cancelled"] boolValue] && [[res6 objectForKey: @"files"] count] == 1);

    // 15 the dialog opens on the database window with the rows of the selection
    [self showForImages: sekhmetDXTestImages( db, pid) window: [[BrowserController currentBrowser] window]];
    PRUEFE( @"15 dialog opens", [self isShowing] && [[sekhmetDICOMExportCurrent window] isSheet]);
    [sekhmetDICOMExportCurrent closeSheet];

    sekhmetDXWaitClosed( 5, NULL);

    // 16-18 the dialog as the user drives it (JPEG-LS study): first name field ready, tick click, typed name, Export button
    NSWindow *dbw = [[BrowserController currentBrowser] window];
    [self showForImages: sekhmetDXTestImages( db, pidLS) window: dbw];
    sekhmetDXSpin( 0.6);
    SekhmetDICOMExportWindow *dlg = sekhmetDICOMExportCurrent;
    NSTableView *tv = [dlg debugTable];
    PRUEFE( @"16 first row's name field is ready for typing", dlg && [tv editedRow] == 0 && [tv editedColumn] == [tv columnWithIdentifier: @"name"]);
    NSMutableArray *drows = [dlg debugRows];
    BOOL click1 = [dlg debugClickTickInRow: 0];
    BOOL off = [[[drows objectAtIndex: 0] objectForKey: @"on"] boolValue] == NO;
    BOOL click2 = [dlg debugClickTickInRow: 0];
    PRUEFE( @"17 a click on the tick unticks and ticks the series again", click1 && off && click2 && [[[drows objectAtIndex: 0] objectForKey: @"on"] boolValue]);
    NSString *out7 = [dir stringByAppendingPathComponent: @"out7"];
    [fm createDirectoryAtPath: out7 withIntermediateDirectories: YES attributes: nil error: NULL];
    [dlg debugSetFolder: out7 compression: 1];
    [tv editColumn: [tv columnWithIdentifier: @"name"] row: 0 withEvent: nil select: YES];
    BOOL typed = [dlg debugTypeName: @"Bello CT/LS"];
    NSUInteger want = 0, c7 = [[[drows objectAtIndex: 0] objectForKey: @"count"] unsignedIntegerValue];
    for( NSDictionary *r in drows) want += [[r objectForKey: @"count"] unsignedIntegerValue];
    [[dlg debugExportButton] performClick: nil];
    BOOL alert7 = NO, closed7 = sekhmetDXWaitClosed( 180, &alert7);
    NSArray *got7 = [fm contentsOfDirectoryAtPath: out7 error: NULL];
    NSString *n7 = c7 == 1 ? @"Bello CT-LS.dcm" : @"Bello CT-LS-0001.dcm";
    BOOL plain7 = got7.count > 0;
    for( NSString *f in got7) plain7 = plain7 && sekhmetDXIsDicom( [out7 stringByAppendingPathComponent: f]) && sekhmetDXIsCompressed( [out7 stringByAppendingPathComponent: f]) == NO;
    NSLog( @"DICOM-Export-Test dialog export: %lu of %lu files, closed %d, alert %d", (unsigned long) got7.count, (unsigned long) want, closed7, alert7);
    PRUEFE( @"18 Export button: typed name, every ticked file, uncompressed, dialog closed", typed && closed7 && alert7 == NO && got7.count == want && [got7 containsObject: n7] && plain7);

    // 19 Export button with a name that is taken: result alert shown, old file kept, new one numbered
    NSString *out8 = [dir stringByAppendingPathComponent: @"out8"];
    [fm createDirectoryAtPath: out8 withIntermediateDirectories: YES attributes: nil error: NULL];
    [self showForImages: sekhmetDXTestImages( db, pid) window: dbw];
    sekhmetDXSpin( 0.6);
    dlg = sekhmetDICOMExportCurrent;
    NSDictionary *d0 = [[dlg debugRows] objectAtIndex: 0];
    NSString *taken8 = [[SekhmetDICOMExport fileNamesForName: [d0 objectForKey: @"name"] count: [[d0 objectForKey: @"count"] unsignedIntegerValue] extension: nil] objectAtIndex: 0];
    [@"keep" writeToFile: [out8 stringByAppendingPathComponent: taken8] atomically: NO encoding: NSUTF8StringEncoding error: NULL];
    [dlg debugSetFolder: out8 compression: 0];
    [[dlg debugExportButton] performClick: nil];
    BOOL alert8 = NO, closed8 = sekhmetDXWaitClosed( 60, &alert8);
    NSString *second8 = [[[taken8 stringByDeletingPathExtension] stringByAppendingString: @"_2"] stringByAppendingPathExtension: @"dcm"];
    PRUEFE( @"19 taken name: alert shown and answered, old file kept, new one _2", closed8 && alert8
            && [[NSString stringWithContentsOfFile: [out8 stringByAppendingPathComponent: taken8] encoding: NSUTF8StringEncoding error: NULL] isEqualToString: @"keep"]
            && sekhmetDXIsDicom( [out8 stringByAppendingPathComponent: second8]));

    // 20 Cancel closes the dialog without writing anything
    NSString *out9 = [dir stringByAppendingPathComponent: @"out9"];
    [fm createDirectoryAtPath: out9 withIntermediateDirectories: YES attributes: nil error: NULL];
    [self showForImages: sekhmetDXTestImages( db, pid) window: dbw];
    sekhmetDXSpin( 0.4);
    [sekhmetDICOMExportCurrent debugSetFolder: out9 compression: 0];
    [[sekhmetDICOMExportCurrent debugCancelButton] performClick: nil];
    PRUEFE( @"20 Cancel closes the dialog, nothing written", sekhmetDXWaitClosed( 5, NULL) && [[fm contentsOfDirectoryAtPath: out9 error: NULL] count] == 0);

    // 21 Export as one ZIP: one .zip in the folder with every ticked file, nothing loose, temporary folder gone
    NSString *out10 = [dir stringByAppendingPathComponent: @"out10"];
    [fm createDirectoryAtPath: out10 withIntermediateDirectories: YES attributes: nil error: NULL];
    [self showForImages: sekhmetDXTestImages( db, pid2) window: dbw];
    sekhmetDXSpin( 0.6);
    dlg = sekhmetDICOMExportCurrent;
    NSUInteger want10 = 0;
    for( NSDictionary *r in [dlg debugRows]) want10 += [[r objectForKey: @"count"] unsignedIntegerValue];
    [dlg debugSetFolder: out10 compression: 0];
    [dlg debugSetZip: @"Bello Paket/CT"];
    NSArray *tmpBefore = [fm contentsOfDirectoryAtPath: NSTemporaryDirectory() error: NULL];
    [[dlg debugExportButton] performClick: nil];
    BOOL alert10 = NO, closed10 = sekhmetDXWaitClosed( 300, &alert10);
    NSArray *got10 = [fm contentsOfDirectoryAtPath: out10 error: NULL];
    NSUInteger entries10 = 0;
    if( got10.count == 1)
    {
        NSTask *t = [[[NSTask alloc] init] autorelease];
        NSPipe *pp = [NSPipe pipe];
        [t setLaunchPath: @"/usr/bin/zipinfo"]; [t setArguments: [NSArray arrayWithObjects: @"-1", [out10 stringByAppendingPathComponent: [got10 objectAtIndex: 0]], nil]];
        [t setStandardOutput: pp]; [t launch];
        NSData *d10 = [[pp fileHandleForReading] readDataToEndOfFile]; [t waitUntilExit];
        for( NSString *l in [[[[NSString alloc] initWithData: d10 encoding: NSUTF8StringEncoding] autorelease] componentsSeparatedByString: @"\n"]) if( l.length) entries10++;
    }
    NSUInteger leftTmp = 0;
    for( NSString *f in [fm contentsOfDirectoryAtPath: NSTemporaryDirectory() error: NULL]) if( [f hasPrefix: @"SekhVet-DICOM-Export-"] && [tmpBefore containsObject: f] == NO) leftTmp++;
    PRUEFE( ([NSString stringWithFormat: @"21 one ZIP: %@ with %lu of %lu files, alert %d, temp left %lu", [got10 firstObject], (unsigned long) entries10, (unsigned long) want10, alert10, (unsigned long) leftTmp]),
            closed10 && alert10 == NO && got10.count == 1 && [[got10 firstObject] isEqualToString: @"Bello Paket-CT.zip"] && entries10 == want10 && leftTmp == 0);

    // 22 the same ZIP name again: the first ZIP stays, the new one is _2
    [self showForImages: sekhmetDXTestImages( db, pid) window: dbw];
    sekhmetDXSpin( 0.6);
    dlg = sekhmetDICOMExportCurrent;
    [dlg debugSetFolder: out10 compression: 0];
    [dlg debugSetZip: @"Bello Paket/CT.zip"];
    [[dlg debugExportButton] performClick: nil];
    BOOL closed11 = sekhmetDXWaitClosed( 120, NULL);
    NSArray *got11 = [[fm contentsOfDirectoryAtPath: out10 error: NULL] sortedArrayUsingSelector: @selector(compare:)];
    PRUEFE( ([NSString stringWithFormat: @"22 taken ZIP name -> %@", got11]), closed11 && [got11 isEqual: (@[ @"Bello Paket-CT.zip", @"Bello Paket-CT_2.zip"])]);

    NSLog( @"DICOM-Export-Test ERGEBNIS %d/%d", ok, n);
    #undef PRUEFE
}

@end
