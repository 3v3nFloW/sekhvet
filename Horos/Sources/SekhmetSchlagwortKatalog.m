/*=========================================================================
 SekhVet Paket FO — keyword catalogue and Bildpool search. See header. MRC (no ARC), like the rest of the fork.
 Mirrors ~/bildpool-sichtung/index.py (class Matcher, def suche) line by line: same order of the patterns, same stable
 "longest wins", same negation rules -- the parity test feeds both the same texts.
 ============================================================================*/

#import "SekhmetSchlagwortKatalog.h"

static NSString* skStr( id o) { return [o isKindOfClass: [NSString class]] ? o : @""; }
static NSArray* skArr( id o) { return [o isKindOfClass: [NSArray class]] ? o : @[]; }
// 1.2 review: katalog.json and bildpool-index.json come from a shared folder - every element is type-checked
static NSDictionary* skDict( id o) { return [o isKindOfClass: [NSDictionary class]] ? o : @{}; }
static NSArray* skDicts( id o) { NSMutableArray *r = [NSMutableArray array]; for( id x in skArr( o)) if( [x isKindOfClass: [NSDictionary class]]) [r addObject: x]; return r; }
static NSArray* skStrArr( id o) { NSMutableArray *r = [NSMutableArray array]; for( id x in skArr( o)) if( [x isKindOfClass: [NSString class]]) [r addObject: x]; return r; }
static BOOL skBool( id o) { return ([o isKindOfClass: [NSNumber class]] || [o isKindOfClass: [NSString class]]) && [o boolValue]; }
static NSRegularExpression* skRx( NSString *muster)
{
    return [NSRegularExpression regularExpressionWithPattern: muster options: 0 error: NULL];
}
static NSString* skEsc( NSString *s) { return [NSRegularExpression escapedPatternForString: s]; }
static NSString* skTrim( NSString *s) { return [s stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]; }

// kein/ohne negate the noun (one word may sit between: "kein deutliches Ileus"); nicht/not only the next word
// ("nicht kardiogenes Lungenödem" does NOT negate the oedema); teaching folders write "Ileus NEIN"
static NSRegularExpression *skVerneinung = nil, *skNachgestellt = nil;

@implementation SekhmetSchlagwortKatalog

@synthesize begriffe;

+ (void) initialize
{
    if( self != [SekhmetSchlagwortKatalog class]) return;
    skVerneinung = [skRx( @"(?:^|[^a-z])(?:(?:kein|keine|keiner|keinen|ohne|no)\\s+(?:\\S+\\s+)?|(?:nicht|not)\\s+)$") retain];
    skNachgestellt = [skRx( @"\\s*[:\\-]?\\s*(nein|neg|negativ|ausgeschlossen)(?![a-z])") retain];
}

+ (NSString*) norm:(NSString*) s
{
    NSString *t = [[skStr( s) precomposedStringWithCanonicalMapping] lowercaseString];
    t = [[t stringByReplacingOccurrencesOfString: @"ß" withString: @"ss"] decomposedStringWithCompatibilityMapping];
    NSCharacterSet *marken = [NSCharacterSet nonBaseCharacterSet];
    NSUInteger n = t.length, k = 0;
    if( n == 0) return @"";
    unichar *buf = malloc( n * sizeof( unichar));
    [t getCharacters: buf range: NSMakeRange( 0, n)];
    for( NSUInteger i = 0; i < n; i++) if( buf[ i] < 0x300 || [marken characterIsMember: buf[ i]] == NO) buf[ k++] = buf[ i];   // ASCII/Latin-1: no marks
    NSString *r = [[[NSString alloc] initWithCharacters: buf length: k] autorelease];
    free( buf);
    return r;
}

+ (SekhmetSchlagwortKatalog*) katalogAusDaten:(NSData*) json
{
    if( json.length == 0) return nil;
    id d = [NSJSONSerialization JSONObjectWithData: json options: 0 error: NULL];
    if( [d isKindOfClass: [NSDictionary class]] == NO || [[d objectForKey: @"begriffe"] isKindOfClass: [NSArray class]] == NO) return nil;
    SekhmetSchlagwortKatalog *k = [[[SekhmetSchlagwortKatalog alloc] init] autorelease];
    return [k ladeAus: d] ? k : nil;
}

- (BOOL) ladeAus:(NSDictionary*) d
{
    daten = [d retain];
    NSMutableArray *b = [NSMutableArray array];
    NSMutableDictionary *ids = [NSMutableDictionary dictionary], *ki = [NSMutableDictionary dictionary];
    for( id x in skArr( [d objectForKey: @"begriffe"]))
    {
        if( [x isKindOfClass: [NSDictionary class]] == NO || skStr( [x objectForKey: @"id"]).length == 0) continue;
        [b addObject: x];
        [ids setObject: x forKey: [x objectForKey: @"id"]];
    }
    for( NSDictionary *x in b)
    {
        NSString *p = skStr( [x objectForKey: @"parent"]);
        if( p.length == 0) continue;
        NSMutableArray *a = [ki objectForKey: p];
        if( a == nil) [ki setObject: (a = [NSMutableArray array]) forKey: p];
        [a addObject: [x objectForKey: @"id"]];
    }
    begriffe = [b retain]; nachId = [ids retain]; kinder = [ki retain];
    nurToken = [[NSSet setWithArray: skArr( [skDict( [d objectForKey: @"regeln"]) objectForKey: @"nur_token"])] retain];

    NSMutableArray *kx = [NSMutableArray array];
    NSMutableSet *kk = [NSMutableSet set];
    for( id k in skArr( [d objectForKey: @"kontext"]))
    {
        if( [k isKindOfClass: [NSDictionary class]] == NO) continue;
        NSString *n = [SekhmetSchlagwortKatalog norm: [k objectForKey: @"kuerzel"]];
        NSRegularExpression *rx = skRx( [NSString stringWithFormat: @"(?<![a-z])%@(?![a-z0-9])", skEsc( n)]);
        if( rx) { [kx addObject: @[ rx, k]]; [kk addObject: n]; }
    }
    kontext = [kx retain]; kontextKuerzel = [kk retain];

    NSMutableArray *mu = [NSMutableArray array];
    for( NSDictionary *x in b)
    {
        NSString *ident = [x objectForKey: @"id"];
        NSMutableArray *lang = [NSMutableArray arrayWithObject: skStr( [x objectForKey: @"en"])];
        [lang addObjectsFromArray: skArr( [x objectForKey: @"de"])];
        if( skStr( [x objectForKey: @"lat"]).length) [lang addObject: [x objectForKey: @"lat"]];
        for( id s in lang)
            for( NSString *teil in [skStr( s) componentsSeparatedByString: @";"])
            {
                NSString *n = skTrim( [SekhmetSchlagwortKatalog norm: skTrim( teil)]);
                if( n.length == 0) continue;
                NSString *m = (n.length >= 5 && [nurToken containsObject: n] == NO) ? skEsc( n)
                              : [NSString stringWithFormat: @"(?<![a-z])%@(?![a-z])", skEsc( n)];
                NSRegularExpression *rx = skRx( m);
                if( rx) [mu addObject: @[ rx, @NO, ident]];
            }
        for( id k in skArr( [x objectForKey: @"kuerzel"]))
        {
            NSString *n = [SekhmetSchlagwortKatalog norm: k];
            if( n.length == 0 || [kontextKuerzel containsObject: n]) continue;
            NSRegularExpression *rx = skRx( [NSString stringWithFormat: @"(?<![a-z])%@(?![a-z0-9])", skEsc( n)]);
            if( rx) [mu addObject: @[ rx, @NO, ident]];
        }
        for( id k in skArr( [x objectForKey: @"kuerzel_cs"]))
        {
            if( skStr( k).length == 0) continue;
            NSRegularExpression *rx = skRx( [NSString stringWithFormat: @"(?<![A-Za-zÄÖÜäöü])%@(?![A-Za-zÄÖÜäöü0-9])", skEsc( k)]);
            if( rx) [mu addObject: @[ rx, @YES, ident]];
        }
    }
    muster = [mu retain];

    NSMutableDictionary *ar = [NSMutableDictionary dictionary], *mo = [NSMutableDictionary dictionary];
    for( NSDictionary *a in skDicts( [d objectForKey: @"tierarten"]))
        for( id n in [skArr( [a objectForKey: @"namen"]) arrayByAddingObjectsFromArray: skArr( [a objectForKey: @"codes"])])
            [ar setObject: skStr( [a objectForKey: @"id"]) forKey: [SekhmetSchlagwortKatalog norm: n]];
    for( NSDictionary *a in skDicts( [d objectForKey: @"modalitaeten"]))
        for( id n in [skArr( [a objectForKey: @"namen"]) arrayByAddingObjectsFromArray: skArr( [a objectForKey: @"codes"])])
            [mo setObject: skStr( [a objectForKey: @"id"]) forKey: [SekhmetSchlagwortKatalog norm: n]];
    arten = [ar retain]; modalitaeten = [mo retain];
    return begriffe.count > 0;
}

- (void) dealloc
{
    [daten release]; [begriffe release]; [nachId release]; [kinder release]; [muster release]; [kontext release];
    [kontextKuerzel release]; [nurToken release]; [arten release]; [modalitaeten release];
    [super dealloc];
}

- (NSDictionary*) begriff:(NSString*) ident { return [nachId objectForKey: skStr( ident)]; }

- (NSString*) begriffFuerRegion:(NSString*) region
{
    id r = [[daten objectForKey: @"region_begriff"] isKindOfClass: [NSDictionary class]] ? [[daten objectForKey: @"region_begriff"] objectForKey: skStr( region)] : nil;
    return skStr( r).length && [nachId objectForKey: r] ? r : nil;
}

static void skTreffer( NSRegularExpression *rx, NSString *text, NSString *ziel, NSMutableArray *liste)
{
    for( NSTextCheckingResult *m in [rx matchesInString: text options: 0 range: NSMakeRange( 0, text.length)])
        [liste addObject: @[ [NSNumber numberWithUnsignedInteger: m.range.location], [NSNumber numberWithUnsignedInteger: NSMaxRange( m.range)], ziel]];
}

- (NSDictionary*) findeIn:(NSString*) text tierart:(NSString*) tierart region:(NSArray*) region
{
    NSString *tcs = [skStr( text) precomposedStringWithCanonicalMapping];
    NSString *t = [SekhmetSchlagwortKatalog norm: text];
    NSMutableArray *treffer = [NSMutableArray array];
    for( NSArray *kx in kontext)
    {
        NSDictionary *k = [kx objectAtIndex: 1];
        id ziel = [k objectForKey: @"standard"];
        for( NSDictionary *r in skDicts( [k objectForKey: @"regeln"]))
        {
            BOOL art = [r objectForKey: @"wenn_tierart"] && [skStr( [r objectForKey: @"wenn_tierart"]) isEqualToString: skStr( tierart)] && tierart != nil;
            BOOL reg = NO;
            for( id x in skArr( [r objectForKey: @"wenn_region"])) if( [skArr( region) containsObject: x]) reg = YES;
            if( art || reg) { ziel = [r objectForKey: @"begriff"]; break; }
        }
        if( skStr( ziel).length) skTreffer( [kx objectAtIndex: 0], t, ziel, treffer);
    }
    for( NSArray *m in muster) skTreffer( [m objectAtIndex: 0], [[m objectAtIndex: 1] boolValue] ? tcs : t, [m objectAtIndex: 2], treffer);
    NSArray *sortiert = [treffer sortedArrayWithOptions: NSSortStable usingComparator: ^NSComparisonResult( NSArray *a, NSArray *b) {
        NSInteger la = [[a objectAtIndex: 1] integerValue] - [[a objectAtIndex: 0] integerValue], lb = [[b objectAtIndex: 1] integerValue] - [[b objectAtIndex: 0] integerValue];
        return la > lb ? NSOrderedAscending : la < lb ? NSOrderedDescending : NSOrderedSame;
    }];
    NSMutableArray *belegt = [NSMutableArray array];
    NSMutableDictionary *aus = [NSMutableDictionary dictionary];
    for( NSArray *x in sortiert)
    {
        NSUInteger a = [[x objectAtIndex: 0] unsignedIntegerValue], e = [[x objectAtIndex: 1] unsignedIntegerValue];
        BOOL frei = YES;
        for( NSArray *b in belegt) if( a < [[b objectAtIndex: 1] unsignedIntegerValue] && e > [[b objectAtIndex: 0] unsignedIntegerValue]) { frei = NO; break; }
        if( frei == NO) continue;
        [belegt addObject: x];
        NSUInteger av = MIN( a, t.length), ev = MIN( e, t.length);
        BOOL verneint = [skVerneinung firstMatchInString: t options: 0 range: NSMakeRange( 0, av)] != nil
                     || [skNachgestellt firstMatchInString: t options: NSMatchingAnchored range: NSMakeRange( ev, t.length - ev)] != nil;
        NSString *ziel = [x objectAtIndex: 2];
        if( [[aus objectForKey: ziel] isEqualToString: @"ja"] == NO) [aus setObject: verneint ? @"verneint" : @"ja" forKey: ziel];
    }
    return aus;
}

- (NSSet*) unterbaum:(NSString*) ident
{
    NSMutableSet *s = [NSMutableSet setWithObject: ident];
    NSMutableArray *stapel = [NSMutableArray arrayWithObject: ident];
    while( stapel.count)
    {
        NSString *x = [[[stapel lastObject] retain] autorelease];
        [stapel removeLastObject];
        for( NSString *c in [kinder objectForKey: x]) if( [s containsObject: c] == NO) { [s addObject: c]; [stapel addObject: c]; }
    }
    return s;
}

- (NSDictionary*) loeseAuf:(NSString*) suche
{
    NSMutableArray *bed = [NSMutableArray array], *erkl = [NSMutableArray array], *kurz = [NSMutableArray array];
    for( NSString *wort in [skStr( suche) componentsSeparatedByCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]])
    {
        if( wort.length == 0) continue;
        NSString *n = [SekhmetSchlagwortKatalog norm: wort];
        if( [arten objectForKey: n])
        {
            [bed addObject: @{ @"art": @"art", @"id": [arten objectForKey: n]}];
            [erkl addObject: [NSString stringWithFormat: @"%@ → Tierart %@", wort, [arten objectForKey: n]]];
            continue;
        }
        if( [modalitaeten objectForKey: n])
        {
            [bed addObject: @{ @"art": @"mod", @"id": [modalitaeten objectForKey: n]}];
            [erkl addObject: [NSString stringWithFormat: @"%@ → %@", wort, [modalitaeten objectForKey: n]]];
            continue;
        }
        NSMutableDictionary *t = [[[self findeIn: wort tierart: nil region: @[]] mutableCopy] autorelease];
        if( t.count && n.length >= 5 && [nurToken containsObject: n] == NO)
            for( NSDictionary *b in begriffe)   // the word sits in longer synonyms (septisch -> septische Arthritis): take those terms too
            {
                NSMutableArray *namen = [NSMutableArray arrayWithObject: skStr( [b objectForKey: @"en"])];
                [namen addObjectsFromArray: skArr( [b objectForKey: @"de"])];
                for( id x in namen) if( [[SekhmetSchlagwortKatalog norm: x] rangeOfString: n].location != NSNotFound) { [t setObject: @"ja" forKey: [b objectForKey: @"id"]]; break; }
            }
        if( t.count)
        {
            NSMutableSet *ids = [NSMutableSet set];
            for( NSString *i in t) [ids unionSet: [self unterbaum: i]];
            NSArray *direkt = [[t allKeys] sortedArrayUsingSelector: @selector(compare:)];
            [bed addObject: @{ @"art": @"begriff", @"ids": ids, @"n": n}];
            [erkl addObject: [NSString stringWithFormat: @"%@ → %@ (+%lu Unterbegriffe)", wort, [direkt componentsJoinedByString: @", "], (unsigned long) (ids.count - t.count)]];
            NSMutableArray *mehr = [NSMutableArray array];
            for( NSString *i in ids) if( [t objectForKey: i] == nil) [mehr addObject: skStr( [[nachId objectForKey: i] objectForKey: @"en"])];
            [mehr sortUsingSelector: @selector(localizedCaseInsensitiveCompare:)];
            NSMutableArray *haupt = [NSMutableArray array];
            for( NSString *i in direkt) [haupt addObject: skStr( [[nachId objectForKey: i] objectForKey: @"en"])];
            NSString *z = [haupt componentsJoinedByString: @", "];
            if( mehr.count) z = [z stringByAppendingFormat: @" + %@%@", [[mehr subarrayWithRange: NSMakeRange( 0, MIN( (NSUInteger) 5, mehr.count))] componentsJoinedByString: @", "],
                                 mehr.count > 5 ? [NSString stringWithFormat: @" … (%lu)", (unsigned long) mehr.count] : @""];
            [kurz addObject: [NSString stringWithFormat: @"%@ → %@", wort, z]];
            continue;
        }
        // abbreviations without a term: "leichtgradig" also finds "lgr" (whole word; cs = exact spelling)
        NSMutableArray *alt = [NSMutableArray array];
        if( n.length >= 4)
            for( NSDictionary *z in skDicts( [daten objectForKey: @"zusatz"]))
            {
                if( [[SekhmetSchlagwortKatalog norm: [z objectForKey: @"bedeutung"]] rangeOfString: n].location == NSNotFound) continue;
                BOOL cs = skBool( [z objectForKey: @"cs"]);
                for( id k in skArr( [z objectForKey: @"kuerzel"]))
                {
                    NSRegularExpression *rx = cs ? skRx( [NSString stringWithFormat: @"(?<![A-Za-zÄÖÜäöü])%@(?![A-Za-zÄÖÜäöü0-9])", skEsc( skStr( k))])
                                                 : skRx( [NSString stringWithFormat: @"(?<![a-z])%@(?![a-z0-9])", skEsc( [SekhmetSchlagwortKatalog norm: k])]);
                    if( rx) [alt addObject: @[ rx, [NSNumber numberWithBool: cs]]];
                }
            }
        [bed addObject: @{ @"art": @"text", @"n": n, @"alt": alt}];
        [erkl addObject: alt.count ? [NSString stringWithFormat: @"%@ → Text (+%lu Kürzel)", wort, (unsigned long) alt.count] : [NSString stringWithFormat: @"%@ → Text", wort]];
    }
    return @{ @"bedingungen": bed, @"erklaerung": erkl, @"kurz": [kurz componentsJoinedByString: @" · "]};
}

static BOOL skSchnitt( NSSet *ids, id liste)
{
    for( id x in skArr( liste)) if( [ids containsObject: x]) return YES;
    return NO;
}

- (NSInteger) stufe:(NSDictionary*) z bedingungen:(NSArray*) bedingungen
{
    NSInteger stufe = 0;
    for( NSDictionary *b in bedingungen)
    {
        NSString *art = [b objectForKey: @"art"];
        if( [art isEqualToString: @"art"]) { if( [skStr( [z objectForKey: @"tierart"]) isEqualToString: [b objectForKey: @"id"]] == NO) return -1; }
        else if( [art isEqualToString: @"mod"]) { if( [skArr( [z objectForKey: @"modalitaet"]) containsObject: [b objectForKey: @"id"]] == NO) return -1; }
        else if( [art isEqualToString: @"begriff"])
        {
            NSSet *ids = [b objectForKey: @"ids"];
            if( skSchnitt( ids, [z objectForKey: @"begriffe"])) ;
            else if( skSchnitt( ids, [z objectForKey: @"nur_bericht"])) stufe = MAX( stufe, 1);
            else if( skSchnitt( ids, [z objectForKey: @"verneint"])) stufe = MAX( stufe, 2);
            else return -1;
        }
        else
        {
            NSString *n = [b objectForKey: @"n"], *pn = skStr( [z objectForKey: @"pfadNorm"]);
            BOOL da = [pn rangeOfString: n].location != NSNotFound || [skStr( [z objectForKey: @"extraNorm"]) rangeOfString: n].location != NSNotFound;
            if( da == NO)
                for( NSArray *a in [b objectForKey: @"alt"])
                {
                    NSString *ziel = [[a objectAtIndex: 1] boolValue] ? [skStr( [z objectForKey: @"pfadRoh"]) precomposedStringWithCanonicalMapping] : pn;
                    if( [[a objectAtIndex: 0] firstMatchInString: ziel options: 0 range: NSMakeRange( 0, ziel.length)]) { da = YES; break; }
                }
            if( da) ;
            else if( [skStr( [z objectForKey: @"berichtNorm"]) rangeOfString: n].location != NSNotFound) stufe = MAX( stufe, 1);
            else return -1;
        }
    }
    return stufe;
}

+ (NSDictionary*) suchfelderBildpool:(NSDictionary*) f
{
    if( [f isKindOfClass: [NSDictionary class]] == NO || skStr( [f objectForKey: @"pfad"]).length == 0) return nil;
    NSMutableArray *extra = [NSMutableArray array];
    for( id u in skArr( [f objectForKey: @"unsortiert"])) [extra addObject: [self norm: u]];
    return @{ @"tierart": skStr( [f objectForKey: @"tierart"]), @"modalitaet": skStrArr( [f objectForKey: @"modalitaet"]),
              @"begriffe": skStrArr( [f objectForKey: @"begriffe"]), @"nur_bericht": skStrArr( [f objectForKey: @"nur_bericht"]),
              @"verneint": skStrArr( [f objectForKey: @"verneint"]), @"pfadNorm": [self norm: [f objectForKey: @"pfad"]],
              @"extraNorm": [extra componentsJoinedByString: @"\n"], @"pfadRoh": skStr( [f objectForKey: @"pfad"]),
              @"berichtNorm": [self norm: [f objectForKey: @"bericht_text"]]};
}

@end
