// SekhVet 1.2 (Pruefung): unit test of SekhmetZipPfad.h -- a ZIP name with [ ] must reach unzip/zipinfo as that very file.
// Positive control: the raw name really opens the ZIP beside it (else the test would prove nothing).
#import <Foundation/Foundation.h>
#import "SekhmetZipPfad.h"

static int ok = 0, bad = 0;
static void check( const char *what, NSString *got, NSString *want)
{
    if( [got isEqualToString: want]) { ok++; printf( "ok   %-58s %s\n", what, [got UTF8String]); }
    else { bad++; printf( "FAIL %-58s %s (expected %s)\n", what, [got UTF8String], [want UTF8String]); }
}
static NSString* lauf( NSString *tool, NSArray *args)
{
    NSTask *t = [[[NSTask alloc] init] autorelease];
    NSPipe *p = [NSPipe pipe];
    [t setLaunchPath: tool]; [t setArguments: args]; [t setStandardOutput: p]; [t setStandardError: [NSFileHandle fileHandleWithNullDevice]];
    [t launch];
    NSData *d = [[p fileHandleForReading] readDataToEndOfFile];
    [t waitUntilExit];
    return [[[[NSString alloc] initWithData: d encoding: NSUTF8StringEncoding] autorelease] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
}
int main( void)
{
    @autoreleasepool
    {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent: [@"zip-muster-test-" stringByAppendingString: [[NSUUID UUID] UUIDString]]];
        NSString *sub = [dir stringByAppendingPathComponent: @"Ordner [Bern]"];
        [fm createDirectoryAtPath: sub withIntermediateDirectories: YES attributes: nil error: NULL];
        [@"a" writeToFile: [dir stringByAppendingPathComponent: @"richtig.txt"] atomically: YES encoding: NSUTF8StringEncoding error: NULL];
        [@"b" writeToFile: [dir stringByAppendingPathComponent: @"falsch.txt"] atomically: YES encoding: NSUTF8StringEncoding error: NULL];
        NSString *gemeint = [dir stringByAppendingPathComponent: @"Fall [HD].zip"], *daneben = [dir stringByAppendingPathComponent: @"Fall H.zip"];
        lauf( @"/bin/sh", @[ @"-c", [NSString stringWithFormat: @"cd '%@' && /usr/bin/zip -q 'Fall [HD].zip' richtig.txt && /usr/bin/zip -q 'Fall H.zip' falsch.txt && cp 'Fall [HD].zip' 'Ordner [Bern]/Fall [HD].zip' && cp 'Fall H.zip' 'Ordner [Bern]/Fall H.zip'", dir]]);

        check( "1 control: raw name opens the ZIP beside it", lauf( @"/usr/bin/zipinfo", @[ @"-1", gemeint]), @"falsch.txt");
        NSString *weg = nil;
        NSString *arg = sekhmetZipOhneMuster( gemeint, &weg);
        check( "2 through the helper: zipinfo reads this ZIP", lauf( @"/usr/bin/zipinfo", @[ @"-1", arg]), @"richtig.txt");
        check( "3 unzip -p reads this ZIP", lauf( @"/usr/bin/unzip", @[ @"-p", @"-qq", arg, @"richtig.txt"]), @"a");
        check( "4 unzip -tqq passes", lauf( @"/bin/sh", @[ @"-c", [NSString stringWithFormat: @"/usr/bin/unzip -tqq '%@' && echo pass", arg]]), @"pass");
        if( weg) [fm removeItemAtPath: weg error: NULL];
        check( "5 temporary folder removed, the ZIP itself untouched", ([NSString stringWithFormat: @"%d%d", [fm fileExistsAtPath: weg], [fm fileExistsAtPath: gemeint]]), @"01");
        NSString *weg2 = nil;
        check( "6 brackets in the folder: this ZIP", lauf( @"/usr/bin/zipinfo", @[ @"-1", sekhmetZipOhneMuster( [sub stringByAppendingPathComponent: @"Fall [HD].zip"], &weg2)]), @"richtig.txt");
        if( weg2) [fm removeItemAtPath: weg2 error: NULL];
        NSString *weg3 = @"x";
        check( "7 plain name passes unchanged, nothing to clean", ([NSString stringWithFormat: @"%d%@", [sekhmetZipOhneMuster( daneben, &weg3) isEqualToString: daneben], weg3]), @"1(null)");
        [fm removeItemAtPath: dir error: NULL];
        printf( "\n%d ok, %d failed\n", ok, bad);
    }
    return bad ? 1 : 0;
}
