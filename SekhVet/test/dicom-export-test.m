// SekhVet Paket FF: unit test of the pure logic of DICOM Export (SekhmetDICOMExport.m). Invented names only.
#import <Foundation/Foundation.h>
#import "SekhmetDICOMExport.h"

static int ok = 0, bad = 0;
static void check( const char *what, id got, id want)
{
    if( (got == nil && want == nil) || [got isEqual: want]) { ok++; printf( "ok   %-58s %s\n", what, [[got description] UTF8String]); }
    else { bad++; printf( "FAIL %-58s %s (expected %s)\n", what, [[got description] UTF8String], [[want description] UTF8String]); }
}
#define DX SekhmetDICOMExport

int main( void)
{
    @autoreleasepool
    {
        check( "1 nil", [DX cleanFileName: nil], @"");
        check( "2 DICOM name with ^ and empty parts", [DX cleanFileName: @"Muster^Bello^^^Hund"], @"Muster Bello Hund");
        check( "3 forbidden characters", [DX cleanFileName: @"Thorax/LL: re?*\"<>|\\"], @"Thorax-LL- re");
        check( "4 white space and tabs collapse", [DX cleanFileName: @"  a \t\n b  "], @"a b");
        check( "5 leading dots go (no hidden file)", [DX cleanFileName: @"..hidden"], @"hidden");
        check( "6 umlauts stay, composed", [DX cleanFileName: @"Müller Bär"], @"Müller Bär");
        NSString *lang = [@"" stringByPaddingToLength: 150 withString: @"ä" startingAtIndex: 0];
        NSString *cut = [DX cleanFileName: lang];
        check( "7 at most 200 bytes UTF-8, whole characters", [NSNumber numberWithBool: [cut lengthOfBytesUsingEncoding: NSUTF8StringEncoding] <= 200 && cut.length == 100], @YES);
        check( "8 control characters", [DX cleanFileName: @"a\x01" "b"], @"a-b");

        check( "9 base: typed .dcm removed", [DX baseName: @"Bello Thorax.dcm"], @"Bello Thorax");
        check( "10 base: .DCM upper case and twice", [DX baseName: @"x.DCM.dcm"], @"x");
        check( "11 base: only a slash -> export", [DX baseName: @"  / "], @"export");
        check( "12 base: only spaces -> export", [DX baseName: @"   "], @"export");
        check( "13 base: other extension stays", [DX baseName: @"Bild.jpg"], @"Bild.jpg");

        NSDateComponents *dc = [[[NSDateComponents alloc] init] autorelease];
        dc.year = 2026; dc.month = 9; dc.day = 4; dc.hour = 12;
        NSDate *d = [[NSCalendar currentCalendar] dateFromComponents: dc];
        check( "14 default name", [DX defaultNameForPatient: @"Muster^Bello" date: d region: @"Kopf und HWS"], @"Muster Bello_2026-09-04_Kopf und HWS");
        check( "15 default name without date and region", [DX defaultNameForPatient: @"Muster" date: nil region: @""], @"Muster");
        check( "16 default name all empty", [DX defaultNameForPatient: nil date: nil region: nil], @"export");

        check( "17 one file", [DX fileNamesForName: @"Bello" count: 1 extension: nil], (@[ @"Bello.dcm"]));
        check( "18 three files", [DX fileNamesForName: @"CT" count: 3 extension: @"dcm"], (@[ @"CT-0001.dcm", @"CT-0002.dcm", @"CT-0003.dcm"]));
        check( "19 12000 files: 5 digits", [[DX fileNamesForName: @"CT" count: 12000 extension: nil] lastObject], @"CT-12000.dcm");
        check( "20 12000 files: first", [[DX fileNamesForName: @"CT" count: 12000 extension: nil] firstObject], @"CT-00001.dcm");
        check( "21 zero files", [DX fileNamesForName: @"CT" count: 0 extension: nil], @[]);
        check( "22 other extension", [DX fileNamesForName: @"Foto" count: 1 extension: @".JPG"], (@[ @"Foto.jpg"]));
        check( "23 preview one", [DX previewForName: @"Bello.dcm" count: 1], @"Bello.dcm");
        check( "24 preview many", [DX previewForName: @"CT" count: 245], @"CT-0001.dcm … CT-0245.dcm");

        NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent: [[NSUUID UUID] UUIDString]];
        [[NSFileManager defaultManager] createDirectoryAtPath: tmp withIntermediateDirectories: YES attributes: nil error: NULL];
        [@"x" writeToFile: [tmp stringByAppendingPathComponent: @"a.dcm"] atomically: NO encoding: NSUTF8StringEncoding error: NULL];
        [[NSFileManager defaultManager] createSymbolicLinkAtPath: [tmp stringByAppendingPathComponent: @"link.dcm"] withDestinationPath: @"/nonexistent/x" error: NULL];
        NSMutableSet *taken = [NSMutableSet set];
        check( "25 free name stays", [[DX uniquePath: [tmp stringByAppendingPathComponent: @"b.dcm"] taken: taken] lastPathComponent], @"b.dcm");
        check( "26 same name in one export -> _2", [[DX uniquePath: [tmp stringByAppendingPathComponent: @"B.dcm"] taken: taken] lastPathComponent], @"B_2.dcm");
        check( "27 existing file -> _2", [[DX uniquePath: [tmp stringByAppendingPathComponent: @"a.dcm"] taken: taken] lastPathComponent], @"a_2.dcm");
        check( "28 dangling link counts as taken", [[DX uniquePath: [tmp stringByAppendingPathComponent: @"link.dcm"] taken: taken] lastPathComponent], @"link_2.dcm");
        check( "29 existing file again -> _3", [[DX uniquePath: [tmp stringByAppendingPathComponent: @"a.dcm"] taken: taken] lastPathComponent], @"a_3.dcm");
        [[NSFileManager defaultManager] removeItemAtPath: tmp error: NULL];

        check( "30 internal series by name", [NSNumber numberWithBool: [DX isInternalSeriesName: @"OsiriX ROI SR" number: 1]], @YES);
        check( "31 internal series by number", [NSNumber numberWithBool: [DX isInternalSeriesName: @"x" number: 5004]], @YES);
        check( "32 normal series", [NSNumber numberWithBool: [DX isInternalSeriesName: @"Thorax LL" number: 2]], @NO);

        printf( "\nDICOM export logic: %d/%d ok\n", ok, ok + bad);
    }
    return bad ? 1 : 0;
}
