/*=========================================================================
 SekhVet Paket FF — DICOM Export, pure logic. See header.
 ============================================================================*/

#import "SekhmetDICOMExport.h"

@implementation SekhmetDICOMExport

+ (NSString*) cleanFileName:(NSString*) name
{
    if( name == nil) return @"";
    NSCharacterSet *bad = [NSCharacterSet characterSetWithCharactersInString: @"/\\:*?\"<>|"];
    NSCharacterSet *ctrl = [NSCharacterSet controlCharacterSet];
    NSCharacterSet *ws = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    NSMutableString *s = [NSMutableString stringWithCapacity: name.length];
    BOOL lastSpace = NO;
    NSString *pre = [name precomposedStringWithCanonicalMapping];
    for( NSUInteger i = 0; i < pre.length; i++)
    {
        unichar c = [pre characterAtIndex: i];
        if( c == '^' || [ws characterIsMember: c])
        {
            if( lastSpace == NO && s.length) [s appendString: @" "];
            lastSpace = YES;
            continue;
        }
        lastSpace = NO;
        if( [bad characterIsMember: c] || [ctrl characterIsMember: c]) [s appendString: @"-"];
        else [s appendFormat: @"%C", c];
    }
    NSCharacterSet *ends = [NSCharacterSet characterSetWithCharactersInString: @" -"];
    NSString *r = [s stringByTrimmingCharactersInSet: ends];
    while( [r hasPrefix: @"."]) r = [[r substringFromIndex: 1] stringByTrimmingCharactersInSet: ends];
    // at most 200 bytes UTF-8, never in the middle of a character
    while( [r lengthOfBytesUsingEncoding: NSUTF8StringEncoding] > 200)
    {
        NSRange last = [r rangeOfComposedCharacterSequenceAtIndex: r.length - 1];
        r = [r substringToIndex: last.location];
    }
    return [r stringByTrimmingCharactersInSet: ends];
}

+ (NSString*) baseName:(NSString*) typed
{
    NSString *s = [self cleanFileName: typed];
    while( s.length >= 4 && [[[s substringFromIndex: s.length - 4] lowercaseString] isEqualToString: @".dcm"])
        s = [self cleanFileName: [s substringToIndex: s.length - 4]];
    return s.length ? s : @"export";
}

+ (NSString*) defaultNameForPatient:(NSString*) patient date:(NSDate*) date region:(NSString*) series
{
    NSMutableArray *parts = [NSMutableArray array];
    NSString *p = [self cleanFileName: patient];
    if( p.length) [parts addObject: p];
    if( date)
    {
        NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
        [f setLocale: [[[NSLocale alloc] initWithLocaleIdentifier: @"en_US_POSIX"] autorelease]];
        [f setDateFormat: @"yyyy-MM-dd"];
        [parts addObject: [f stringFromDate: date]];
    }
    NSString *s = [self cleanFileName: series];
    if( s.length) [parts addObject: s];
    return [self baseName: [parts componentsJoinedByString: @"_"]];
}

+ (NSString*) extension:(NSString*) ext
{
    NSString *e = [[ext stringByTrimmingCharactersInSet: [NSCharacterSet characterSetWithCharactersInString: @". "]] lowercaseString];
    return e.length ? e : @"dcm";
}

+ (NSArray*) fileNamesForName:(NSString*) typed count:(NSUInteger) count extension:(NSString*) ext
{
    NSString *base = [self baseName: typed];
    NSString *e = [self extension: ext];
    if( count == 0) return [NSArray array];
    if( count == 1) return [NSArray arrayWithObject: [NSString stringWithFormat: @"%@.%@", base, e]];
    int width = (int) [[NSString stringWithFormat: @"%lu", (unsigned long) count] length];
    int digits = width > 4 ? width : 4;
    NSMutableArray *r = [NSMutableArray arrayWithCapacity: count];
    for( NSUInteger i = 1; i <= count; i++)
        [r addObject: [NSString stringWithFormat: @"%@-%0*lu.%@", base, digits, (unsigned long) i, e]];
    return r;
}

+ (NSString*) previewForName:(NSString*) typed count:(NSUInteger) count
{
    if( count == 0) return @"";
    NSArray *n = [self fileNamesForName: typed count: count extension: nil];
    if( count == 1) return [n objectAtIndex: 0];
    return [NSString stringWithFormat: @"%@ … %@", [n objectAtIndex: 0], [n lastObject]];
}

+ (NSString*) uniquePath:(NSString*) path taken:(NSMutableSet*) taken
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dir = [path stringByDeletingLastPathComponent];
    NSString *ext = [path pathExtension];
    NSString *stem = [[path lastPathComponent] stringByDeletingPathExtension];
    NSString *p = path;
    for( int n = 2; ; n++)
    {
        NSString *key = [[p precomposedStringWithCanonicalMapping] lowercaseString];
        // fileExistsAtPath follows symlinks; a dangling link must count as taken too
        BOOL exists = [fm fileExistsAtPath: p] || [fm attributesOfItemAtPath: p error: NULL] != nil;
        if( exists == NO && [taken containsObject: key] == NO)
        {
            [taken addObject: key];
            return p;
        }
        NSString *name = [NSString stringWithFormat: @"%@_%d", stem, n];
        if( ext.length) name = [name stringByAppendingPathExtension: ext];
        p = [dir stringByAppendingPathComponent: name];
    }
}

+ (BOOL) isInternalSeriesName:(NSString*) name number:(NSInteger) number
{
    if( number >= 5002 && number <= 5006) return YES;
    for( NSString *s in [NSArray arrayWithObjects: @"OsiriX ROI SR", @"OsiriX Report SR", @"OsiriX Annotations SR", @"OsiriX No Autodeletion", @"OsiriX WindowsState SR", nil])
        if( name && [name rangeOfString: s options: NSCaseInsensitiveSearch].location != NSNotFound) return YES;
    return NO;
}

@end
