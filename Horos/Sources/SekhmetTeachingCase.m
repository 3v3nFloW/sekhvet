/*=========================================================================
 SekhVet Paket FI — Teaching Cases, pure logic (Foundation only). See header.
 MRC (no ARC), like the rest of the fork.
 ============================================================================*/

#import "SekhmetTeachingCase.h"
#import "SekhmetDICOMExport.h"

static NSString* tcStr( id o) { return [o isKindOfClass: [NSString class]] ? o : @""; }
static NSString* tcTrim( id o) { return [tcStr( o) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]; }

// white space runs -> one space, trimmed
static NSString* tcCollapse( NSString *s)
{
    NSMutableArray *words = [NSMutableArray array];
    for( NSString *w in [tcStr( s) componentsSeparatedByCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]) if( w.length) [words addObject: w];
    return [words componentsJoinedByString: @" "];
}

static NSString* tcFold( NSString *s) { return [tcStr( s) stringByFoldingWithOptions: NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch locale: nil]; }

static NSDateFormatter* tcFormatter( NSString *format)
{
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setLocale: [[[NSLocale alloc] initWithLocaleIdentifier: @"en_US_POSIX"] autorelease]];
    [f setDateFormat: format];
    return f;
}

@implementation SekhmetTeachingCase

+ (NSArray*) defaultCategories
{
    return [NSArray arrayWithObjects:
            [NSDictionary dictionaryWithObjectsAndKeys: @"Radiography", @"group", [NSArray arrayWithObjects: @"Thorax", @"Abdomen", @"Musculoskeletal", @"Head", @"Other", nil], @"regions", nil],
            [NSDictionary dictionaryWithObjectsAndKeys: @"CT", @"group", [NSArray arrayWithObjects: @"Neuro", @"Head", @"Thorax", @"Abdomen", @"Musculoskeletal", @"Other", nil], @"regions", nil],
            [NSDictionary dictionaryWithObjectsAndKeys: @"MRI", @"group", [NSArray arrayWithObjects: @"Neuro", @"Spine", @"Musculoskeletal", @"Other", nil], @"regions", nil],
            [NSDictionary dictionaryWithObjectsAndKeys: @"Ultrasound", @"group", [NSArray arrayWithObjects: @"Abdomen", @"Other", nil], @"regions", nil],
            nil];
}

+ (NSArray*) categoriesFrom:(id) stored
{
    NSMutableArray *valid = [NSMutableArray array];
    if( [stored isKindOfClass: [NSArray class]])
        for( id e in stored)
        {
            if( [e isKindOfClass: [NSDictionary class]] == NO) continue;
            NSString *g = tcTrim( [e objectForKey: @"group"]);
            id regions = [e objectForKey: @"regions"];
            if( g.length == 0 || [regions isKindOfClass: [NSArray class]] == NO || [regions count] == 0) continue;
            BOOL good = YES;
            for( id r in regions) if( tcTrim( r).length == 0) { good = NO; break; }
            if( good) [valid addObject: [NSDictionary dictionaryWithObjectsAndKeys: g, @"group", regions, @"regions", nil]];
        }
    return valid.count ? valid : [self defaultCategories];
}

+ (NSString*) groupForModalities:(NSString*) modalities
{
    NSMutableSet *m = [NSMutableSet set];
    for( NSString *p in [tcStr( modalities) componentsSeparatedByCharactersInSet: [NSCharacterSet characterSetWithCharactersInString: @"\\,"]])
    {
        NSString *t = [[[p componentsSeparatedByCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]] componentsJoinedByString: @""] uppercaseString];
        if( t.length) [m addObject: t];
    }
    if( [m containsObject: @"CT"]) return @"CT";
    if( [m containsObject: @"MR"]) return @"MRI";
    if( [m containsObject: @"US"]) return @"Ultrasound";
    for( NSString *r in [NSArray arrayWithObjects: @"CR", @"DX", @"DR", @"RG", @"RF", @"MG", @"IO", @"PX", nil])
        if( [m containsObject: r]) return @"Radiography";
    return @"";
}

+ (NSString*) regionCategoryForRegion:(NSString*) region group:(NSString*) group regions:(NSArray*) regions
{
    NSString *r = tcTrim( region);
    if( r.length == 0) return @"";
    // the FIRST recognised part: "Kopf und HWS" -> Kopf, "BWS-LWS" -> BWS, "Kopf-Hals-Thorax" -> Kopf
    NSRange und = [r rangeOfString: @" und "];
    if( und.location != NSNotFound) r = [r substringToIndex: und.location];
    NSRange dash = [r rangeOfString: @"-"];
    if( dash.location != NSNotFound) r = [r substringToIndex: dash.location];
    r = tcTrim( r);

    NSSet *spine = [NSSet setWithObjects: @"HWS", @"BWS", @"LWS", @"Wirbelsäule", nil];
    NSSet *msk = [NSSet setWithObjects: @"Becken", @"Schultergelenke", @"Ellbogengelenke", @"Karpalgelenke", @"Kniegelenke", @"Tarsalgelenke",
                  @"Vorderextremitäten", @"Hinterextremitäten", nil];
    NSString *g = tcStr( group);
    NSArray *wish = nil;
    if( [r isEqualToString: @"Kopf"])
        wish = [g isEqualToString: @"MRI"] ? [NSArray arrayWithObjects: @"Neuro", @"Head", @"Other", nil] : [NSArray arrayWithObjects: @"Head", @"Neuro", @"Other", nil];
    else if( [spine containsObject: r])
    {
        if( [g isEqualToString: @"MRI"]) wish = [NSArray arrayWithObjects: @"Spine", @"Neuro", @"Other", nil];
        else if( [g isEqualToString: @"CT"]) wish = [NSArray arrayWithObjects: @"Neuro", @"Spine", @"Other", nil];
        else wish = [NSArray arrayWithObjects: @"Musculoskeletal", @"Spine", @"Other", nil];
    }
    else if( [r isEqualToString: @"Thorax"]) wish = [NSArray arrayWithObjects: @"Thorax", @"Other", nil];
    else if( [r isEqualToString: @"Abdomen"]) wish = [NSArray arrayWithObjects: @"Abdomen", @"Other", nil];
    else if( [msk containsObject: r]) wish = [NSArray arrayWithObjects: @"Musculoskeletal", @"Other", nil];
    else if( [r isEqualToString: @"Hals"] || [r isEqualToString: @"Ganzkörper"]) wish = [NSArray arrayWithObject: @"Other"];
    if( wish == nil) return @"";
    for( NSString *w in wish) if( [regions containsObject: w]) return w;
    return @"";
}

+ (NSString*) speciesEnglish:(NSString*) species
{
    NSString *s = tcTrim( species);
    NSDictionary *map = [NSDictionary dictionaryWithObjectsAndKeys:
                         @"Dog", @"hund", @"Dog", @"dog", @"Dog", @"canine", @"Dog", @"cane",
                         @"Cat", @"katze", @"Cat", @"cat", @"Cat", @"feline", @"Cat", @"gatto",
                         @"Horse", @"pferd", @"Horse", @"horse", @"Horse", @"equine", nil];
    NSString *e = [map objectForKey: [s lowercaseString]];
    return e ? e : s;
}

+ (NSArray*) keywordsFromText:(NSString*) text
{
    NSMutableArray *r = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    for( NSString *p in [tcStr( text) componentsSeparatedByCharactersInSet: [NSCharacterSet characterSetWithCharactersInString: @",;\n\r"]])
    {
        NSString *k = tcCollapse( p);
        if( k.length == 0 || [seen containsObject: tcFold( k)]) continue;
        [seen addObject: tcFold( k)];
        [r addObject: k];
    }
    return r;
}

+ (NSArray*) keywordHistory:(NSArray*) old adding:(NSArray*) added max:(NSUInteger) max
{
    NSMutableArray *r = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    for( NSArray *list in [NSArray arrayWithObjects: added ? added : [NSArray array], old ? old : [NSArray array], nil])
        for( id o in list)
        {
            NSString *k = tcCollapse( tcStr( o));
            if( k.length == 0 || [seen containsObject: tcFold( k)]) continue;
            if( r.count >= max) return r;
            [seen addObject: tcFold( k)];
            [r addObject: k];
        }
    return r;
}

+ (NSString*) markerForGroup:(NSString*) group region:(NSString*) region species:(NSString*) species breed:(NSString*) breed keywords:(NSArray*) keywords
{
    NSMutableArray *head = [NSMutableArray array], *animal = [NSMutableArray array], *kw = [NSMutableArray array];
    if( tcTrim( group).length) [head addObject: tcTrim( group)];
    if( tcTrim( region).length) [head addObject: tcTrim( region)];
    if( tcTrim( species).length) [animal addObject: tcTrim( species)];
    if( tcTrim( breed).length) [animal addObject: tcTrim( breed)];
    for( id k in keywords) if( tcTrim( k).length) [kw addObject: tcTrim( k)];
    NSMutableArray *parts = [NSMutableArray array];
    [parts addObject: head.count ? [@"TC: " stringByAppendingString: [head componentsJoinedByString: @" "]] : @"TC:"];
    if( animal.count) [parts addObject: [animal componentsJoinedByString: @", "]];
    if( kw.count) [parts addObject: [kw componentsJoinedByString: @", "]];
    return [parts componentsJoinedByString: @" · "];
}

+ (BOOL) isMarker:(NSString*) text { return [tcTrim( text) hasPrefix: @"TC:"]; }

+ (BOOL) mayWriteMarkerOver:(NSString*) old { return tcTrim( old).length == 0 || [self isMarker: old]; }

+ (NSString*) zipNameForDate:(NSDate*) date group:(NSString*) group region:(NSString*) region species:(NSString*) species breed:(NSString*) breed keywords:(NSArray*) keywords
{
    NSString *(^pair)(NSString*, NSString*) = ^NSString*( NSString *a, NSString *b) {
        NSMutableArray *x = [NSMutableArray array];
        NSString *ca = [SekhmetDICOMExport cleanFileName: tcStr( a)], *cb = [SekhmetDICOMExport cleanFileName: tcStr( b)];
        if( ca.length) [x addObject: ca];
        if( cb.length) [x addObject: cb];
        return [x componentsJoinedByString: @"-"];
    };
    NSMutableArray *parts = [NSMutableArray array];
    if( date) [parts addObject: [tcFormatter( @"yyyy-MM") stringFromDate: date]];
    NSString *p = pair( group, region);
    if( p.length) [parts addObject: p];
    p = pair( species, breed);
    if( p.length) [parts addObject: p];
    NSString *first = nil;
    for( id k in keywords) if( tcTrim( k).length) { first = tcCollapse( k); break; }
    if( first.length > 40)
    {
        NSRange cut = [first rangeOfComposedCharacterSequencesForRange: NSMakeRange( 0, 40)];
        if( NSMaxRange( cut) > 40) cut = [first rangeOfComposedCharacterSequencesForRange: NSMakeRange( 0, cut.length - 1)];
        first = [first substringWithRange: cut];
    }
    first = [SekhmetDICOMExport cleanFileName: first];
    if( first.length) [parts addObject: first];
    return parts.count ? [[parts componentsJoinedByString: @"_"] stringByAppendingString: @".zip"] : @"teaching-case.zip";
}

+ (NSString*) relativeFolderForGroup:(NSString*) group region:(NSString*) region
{
    NSString *g = [SekhmetDICOMExport cleanFileName: tcStr( group)], *r = [SekhmetDICOMExport cleanFileName: tcStr( region)];
    return [NSString stringWithFormat: @"%@/%@", g.length ? g : @"Other", r.length ? r : @"Other"];
}

+ (NSString*) commentsTextFor:(NSDictionary*) info
{
    NSMutableArray *l = [NSMutableArray arrayWithObject: @"Teaching case"];
    NSString *g = tcTrim( [info objectForKey: @"group"]), *r = tcTrim( [info objectForKey: @"region"]);
    NSString *cat = g.length && r.length ? [NSString stringWithFormat: @"%@ › %@", g, r] : (g.length ? g : r);
    void (^line)(NSString*, NSString*) = ^( NSString *label, NSString *value) { if( tcTrim( value).length) [l addObject: [NSString stringWithFormat: @"%@: %@", label, tcTrim( value)]]; };
    line( @"Category", cat);
    line( @"Patient", [info objectForKey: @"patient"]);
    line( @"Patient ID", [info objectForKey: @"patientID"]);
    line( @"Species", [info objectForKey: @"species"]);
    line( @"Breed", [info objectForKey: @"breed"]);
    NSArray *studies = [[info objectForKey: @"studies"] isKindOfClass: [NSArray class]] ? [info objectForKey: @"studies"] : nil;
    NSMutableArray *dates = [NSMutableArray array], *descs = [NSMutableArray array];
    for( NSDictionary *s in studies)
    {
        if( [s isKindOfClass: [NSDictionary class]] == NO) continue;
        id d = [s objectForKey: @"date"];
        if( [d isKindOfClass: [NSDate class]] && [d isEqual: [NSDate distantPast]] == NO) [dates addObject: [tcFormatter( @"yyyy-MM-dd") stringFromDate: d]];
        if( tcTrim( [s objectForKey: @"description"]).length) [descs addObject: tcTrim( [s objectForKey: @"description"])];
    }
    line( @"Study date", [dates componentsJoinedByString: @", "]);
    line( @"Studies", [descs componentsJoinedByString: @"; "]);
    NSArray *kw = [[info objectForKey: @"keywords"] isKindOfClass: [NSArray class]] ? [info objectForKey: @"keywords"] : nil;
    line( @"Keywords", [kw componentsJoinedByString: @", "]);
    line( @"Attachments", [[[self attachmentsOfCase: info] valueForKey: @"lastPathComponent"] componentsJoinedByString: @", "]);
    id ex = [info objectForKey: @"exported"];
    if( [ex isKindOfClass: [NSDate class]])
    {
        NSString *by = tcTrim( [info objectForKey: @"exportedBy"]);
        [l addObject: [NSString stringWithFormat: @"Exported: %@%@", [tcFormatter( @"yyyy-MM-dd HH:mm") stringFromDate: ex], by.length ? [@" by " stringByAppendingString: by] : @""]];
    }
    if( tcTrim( [info objectForKey: @"comment"]).length)
    {
        [l addObject: @""];
        [l addObject: @"Comment:"];
        [l addObject: tcStr( [info objectForKey: @"comment"])];
    }
    return [[l componentsJoinedByString: @"\n"] stringByAppendingString: @"\n"];
}

+ (NSData*) caseJSONFor:(NSDictionary*) info
{
    NSMutableDictionary *j = [NSMutableDictionary dictionary];
    [j setObject: @"sekhvet-teaching-case" forKey: @"format"];
    [j setObject: [NSNumber numberWithInt: 1] forKey: @"version"];
    for( NSString *k in [NSArray arrayWithObjects: @"group", @"region", @"patient", @"patientID", @"species", @"breed", @"comment", @"exportedBy", @"zip", nil])
        [j setObject: tcStr( [info objectForKey: k]) forKey: k];
    NSMutableArray *kw = [NSMutableArray array];
    for( id k in [[info objectForKey: @"keywords"] isKindOfClass: [NSArray class]] ? [info objectForKey: @"keywords"] : nil) if( tcTrim( k).length) [kw addObject: tcTrim( k)];
    [j setObject: kw forKey: @"keywords"];
    NSMutableArray *rep = [NSMutableArray array];
    for( id k in [[info objectForKey: @"report"] isKindOfClass: [NSArray class]] ? [info objectForKey: @"report"] : nil) if( tcStr( k).length) [rep addObject: k];
    [j setObject: rep forKey: @"report"];
    [j setObject: [self attachmentsOfCase: info] forKey: @"attachments"];
    if( [[info objectForKey: @"files"] isKindOfClass: [NSNumber class]]) [j setObject: [info objectForKey: @"files"] forKey: @"files"];
    if( [[info objectForKey: @"exported"] isKindOfClass: [NSDate class]]) [j setObject: [tcFormatter( @"yyyy-MM-dd'T'HH:mm:ssZZZZZ") stringFromDate: [info objectForKey: @"exported"]] forKey: @"exported"];
    NSMutableArray *studies = [NSMutableArray array];
    for( NSDictionary *s in [[info objectForKey: @"studies"] isKindOfClass: [NSArray class]] ? [info objectForKey: @"studies"] : nil)
    {
        if( [s isKindOfClass: [NSDictionary class]] == NO) continue;
        NSMutableDictionary *o = [NSMutableDictionary dictionary];
        id d = [s objectForKey: @"date"];
        [o setObject: [d isKindOfClass: [NSDate class]] && [d isEqual: [NSDate distantPast]] == NO ? [tcFormatter( @"yyyy-MM-dd") stringFromDate: d] : @"" forKey: @"date"];
        for( NSString *k in [NSArray arrayWithObjects: @"description", @"uid", @"modality", nil]) [o setObject: tcStr( [s objectForKey: k]) forKey: k];
        [o setObject: [[s objectForKey: @"images"] isKindOfClass: [NSNumber class]] ? [s objectForKey: @"images"] : [NSNumber numberWithInt: 0] forKey: @"images"];
        [studies addObject: o];
    }
    [j setObject: studies forKey: @"studies"];
    NSJSONWritingOptions opt = NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys;
    if( @available( macOS 10.15, *)) opt |= NSJSONWritingWithoutEscapingSlashes;
    return [NSJSONSerialization dataWithJSONObject: j options: opt error: NULL];
}

+ (NSDictionary*) caseFromJSON:(NSData*) data
{
    if( data.length == 0) return nil;
    id o = [NSJSONSerialization JSONObjectWithData: data options: 0 error: NULL];
    if( [o isKindOfClass: [NSDictionary class]] == NO || [tcStr( [o objectForKey: @"format"]) isEqualToString: @"sekhvet-teaching-case"] == NO) return nil;
    return o;
}

+ (NSArray*) studyUIDsOfCase:(NSDictionary*) c
{
    NSMutableArray *r = [NSMutableArray array];
    id studies = [c isKindOfClass: [NSDictionary class]] ? [c objectForKey: @"studies"] : nil;
    if( [studies isKindOfClass: [NSArray class]])
        for( id s in studies) if( [s isKindOfClass: [NSDictionary class]] && tcStr( [s objectForKey: @"uid"]).length) [r addObject: [s objectForKey: @"uid"]];
    return r;
}

+ (NSString*) attachmentEntryNameFor:(NSString*) fileName taken:(NSMutableSet*) taken
{
    NSString *stem = [tcStr( fileName) lastPathComponent];
    if( [[stem lowercaseString] hasSuffix: @".pdf"]) stem = [stem substringToIndex: stem.length - 4];
    stem = [SekhmetDICOMExport cleanFileName: stem];
    while( [stem hasPrefix: @"."]) stem = [stem substringFromIndex: 1];   // no hidden files in the ZIP
    if( stem.length == 0) stem = @"attachment";
    NSString *name = [NSString stringWithFormat: @"attachments/%@.pdf", stem];
    for( NSUInteger i = 2; [taken containsObject: [name lowercaseString]]; i++)
        name = [NSString stringWithFormat: @"attachments/%@ %lu.pdf", stem, (unsigned long) i];
    [taken addObject: [name lowercaseString]];
    return name;
}

+ (BOOL) isPDFAtPath:(NSString*) path
{
    BOOL dir = YES;
    if( tcStr( path).length == 0 || [[NSFileManager defaultManager] fileExistsAtPath: path isDirectory: &dir] == NO || dir) return NO;
    NSFileHandle *fh = [NSFileHandle fileHandleForReadingAtPath: path];
    NSData *head = [fh readDataOfLength: 5];
    [fh closeFile];
    return head.length >= 4 && memcmp( [head bytes], "%PDF", 4) == 0;
}

+ (NSArray*) attachmentsOfCase:(NSDictionary*) c
{
    NSMutableArray *r = [NSMutableArray array];
    id list = [c isKindOfClass: [NSDictionary class]] ? [c objectForKey: @"attachments"] : nil;
    if( [list isKindOfClass: [NSArray class]] == NO) return r;
    for( id a in list)
    {
        NSString *s = tcStr( a);
        NSArray *parts = [s componentsSeparatedByString: @"/"];
        if( parts.count != 2 || [[parts objectAtIndex: 0] isEqualToString: @"attachments"] == NO) continue;
        NSString *file = [parts objectAtIndex: 1];
        if( file.length < 5 || [file hasPrefix: @"."] || [file rangeOfString: @".."].location != NSNotFound || [[[file pathExtension] lowercaseString] isEqualToString: @"pdf"] == NO) continue;
        if( [r containsObject: s] == NO) [r addObject: s];
    }
    return r;
}

@end
