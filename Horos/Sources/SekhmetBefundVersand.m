// SekhVet Paket EV — Send Report: pure logic (Foundation only). Part of the SekhVet fork of Horos, LGPL-3.0.
// Unit test: bash SekhVet/test/befund-versand-test.sh   Manual retain/release.

#import "SekhmetBefundVersand.h"

NSString* const SekhmetReportSendPracticesKey = @"SekhmetReportSendPractices";
NSString* const SekhmetReportSendSettingsKey = @"SekhmetReportSendSettings";
NSString* const SekhmetReportSendLearnedKey = @"SekhmetReportSendLearned";
NSString* const SekhmetReportSendLastCodesKey = @"SekhmetReportSendLastCodes";
NSString* const SekhmetReportSendAddressChoiceKey = @"SekhmetReportSendAddressChoice";

static NSString* bvText( id o) { return [o isKindOfClass: [NSString class]] ? o : @""; }

@implementation SekhmetBefundVersand

+ (NSString*) normalisiert:(NSString*) s
{
    if( [s isKindOfClass: [NSString class]] == NO || [s length] == 0) return @"";
    NSString *f = [s stringByReplacingOccurrencesOfString: @"ß" withString: @"ss"];
    f = [[f stringByFoldingWithOptions: NSDiacriticInsensitiveSearch | NSCaseInsensitiveSearch locale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]] lowercaseString];
    NSArray *teile = [f componentsSeparatedByCharactersInSet: [[NSCharacterSet alphanumericCharacterSet] invertedSet]];
    NSMutableArray *gut = [NSMutableArray array];
    for( NSString *t in teile) if( [t length]) [gut addObject: t];
    return [gut componentsJoinedByString: @" "];
}

+ (NSString*) lernSchluesselFuerZuweiser:(NSString*) zuweiser institution:(NSString*) institution
{
    NSString *z = [self normalisiert: zuweiser], *i = [self normalisiert: institution];
    if( [z length] == 0 && [i length] == 0) return nil;
    return [NSString stringWithFormat: @"%@|%@", z, i];
}

+ (NSArray*) stichworteAus:(NSString*) match
{
    NSMutableArray *r = [NSMutableArray array];
    for( NSString *t in [bvText( match) componentsSeparatedByCharactersInSet: [NSCharacterSet characterSetWithCharactersInString: @";,\n\r"]])
    {
        NSString *n = [self normalisiert: t];
        if( [n length] >= 3 && [r containsObject: n] == NO) [r addObject: n];
    }
    return r;
}

+ (NSDictionary*) praxisFuerZuweiser:(NSString*) zuweiser institution:(NSString*) institution praxen:(NSArray*) praxen
                             gelernt:(NSDictionary*) gelernt grund:(NSString**) grund
{
    NSString *schluessel = [self lernSchluesselFuerZuweiser: zuweiser institution: institution];
    NSString *pid = schluessel ? [gelernt objectForKey: schluessel] : nil;
    if( [pid isKindOfClass: [NSString class]])
        for( NSDictionary *p in praxen)
            if( [[p objectForKey: @"id"] isEqual: pid]) { if( grund) *grund = @"learned"; return p; }

    NSString *z = [NSString stringWithFormat: @" %@ ", [self normalisiert: zuweiser]];
    NSString *i = [NSString stringWithFormat: @" %@ ", [self normalisiert: institution]];
    NSMutableArray *treffer = [NSMutableArray array];
    for( NSDictionary *p in praxen)
        for( NSString *w in [self stichworteAus: [p objectForKey: @"match"]])
        {
            NSString *ww = [NSString stringWithFormat: @" %@ ", w];
            if( [z rangeOfString: ww].location != NSNotFound || [i rangeOfString: ww].location != NSNotFound) { [treffer addObject: p]; break; }
        }
    if( [treffer count] == 1) { if( grund) *grund = @"match"; return [treffer firstObject]; }
    if( grund) *grund = [treffer count] > 1 ? @"ambiguous" : @"none";
    return nil;
}

+ (NSString*) bereinigt:(NSString*) s
{
    NSMutableString *m = [NSMutableString stringWithString: bvText( s)];
    [m replaceOccurrencesOfString: @"^" withString: @" " options: 0 range: NSMakeRange( 0, [m length])];
    NSMutableCharacterSet *weg = [NSMutableCharacterSet controlCharacterSet];
    [weg addCharactersInString: @"/:\\"];
    NSString *r = [[m componentsSeparatedByCharactersInSet: weg] componentsJoinedByString: @""];
    NSMutableArray *worte = [NSMutableArray array];
    for( NSString *w in [r componentsSeparatedByCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]) if( [w length]) [worte addObject: w];
    r = [worte componentsJoinedByString: @" "];
    while( [r hasPrefix: @"."]) r = [[r substringFromIndex: 1] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceCharacterSet]];
    if( [r length] > 100) r = [[r substringWithRange: [r rangeOfComposedCharacterSequencesForRange: NSMakeRange( 0, 100)]] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceCharacterSet]];
    if( [r length] > 100) r = [r substringToIndex: [r rangeOfComposedCharacterSequenceAtIndex: 99].location];
    return r;
}

+ (NSString*) dateinameTeil:(NSString*) s
{
    NSString *r = [self bereinigt: s];
    return [r length] ? r : @"Report";
}

+ (NSString*) fuelle:(NSString*) muster werte:(NSDictionary*) werte
{
    NSMutableString *r = [NSMutableString string];
    NSString *m = bvText( muster);
    NSUInteger pos = 0;
    while( pos < [m length])
    {
        NSRange auf = [m rangeOfString: @"«" options: 0 range: NSMakeRange( pos, [m length] - pos)];
        if( auf.location == NSNotFound) { [r appendString: [m substringFromIndex: pos]]; break; }
        NSRange zu = [m rangeOfString: @"»" options: 0 range: NSMakeRange( NSMaxRange( auf), [m length] - NSMaxRange( auf))];
        if( zu.location == NSNotFound) { [r appendString: [m substringFromIndex: pos]]; break; }
        [r appendString: [m substringWithRange: NSMakeRange( pos, auf.location - pos)]];
        NSString *k = [m substringWithRange: NSMakeRange( NSMaxRange( auf), zu.location - NSMaxRange( auf))];
        // a value never brings its own folder levels
        [r appendString: [[self bereinigt: [werte objectForKey: k]] stringByReplacingOccurrencesOfString: @"/" withString: @""]];
        pos = NSMaxRange( zu);
    }
    NSMutableArray *teile = [NSMutableArray array];
    for( NSString *t in [r componentsSeparatedByString: @"/"])
    {
        NSString *b = [self bereinigt: t];
        if( [b length] && [b isEqualToString: @"."] == NO && [b isEqualToString: @".."] == NO) [teile addObject: b];
    }
    return [teile componentsJoinedByString: @"/"];
}

+ (NSString*) ordnerFuerPraxis:(NSDictionary*) praxis einstellungen:(NSDictionary*) einstellungen werte:(NSDictionary*) werte
{
    NSString *o = [bvText( [praxis objectForKey: @"folder"]) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if( [o length] == 0)
    {
        NSString *b = [bvText( [einstellungen objectForKey: @"baseFolder"]) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if( [b length] == 0) return nil;
        o = [b stringByAppendingPathComponent: [self dateinameTeil: [praxis objectForKey: @"name"]]];
    }
    o = [o stringByExpandingTildeInPath];
    NSMutableDictionary *w = [NSMutableDictionary dictionaryWithDictionary: werte ? werte : @{}];
    [w setObject: bvText( [praxis objectForKey: @"name"]) forKey: @"practice"];
    NSString *u = [self fuelle: [einstellungen objectForKey: @"subfolderPattern"] werte: w];
    return [u length] ? [o stringByAppendingPathComponent: u] : o;
}

+ (NSString*) freierPfad:(NSString*) pfad existiert:(BOOL (^)(NSString *p)) existiert
{
    if( existiert == nil || existiert( pfad) == NO) return pfad;
    NSString *ext = [pfad pathExtension], *stamm = [pfad stringByDeletingPathExtension];
    for( int n = 2; n < 10000; n++)
    {
        NSString *p = [NSString stringWithFormat: @"%@_%d", stamm, n];
        if( [ext length]) p = [p stringByAppendingPathExtension: ext];
        if( existiert( p) == NO) return p;
    }
    return nil;
}

+ (NSArray*) adressenAus:(NSString*) s
{
    NSMutableArray *r = [NSMutableArray array];
    NSMutableSet *schon = [NSMutableSet set];
    // "Name <a@b.c>" first, so that the name does not count as an entry of its own
    NSMutableString *m = [NSMutableString stringWithString: bvText( s)];
    NSRegularExpression *klammer = [NSRegularExpression regularExpressionWithPattern: @"[^,;<>\\n]*<([^<>]*)>" options: 0 error: nil];
    [klammer replaceMatchesInString: m options: 0 range: NSMakeRange( 0, [m length]) withTemplate: @" $1 "];
    for( NSString *t in [m componentsSeparatedByCharactersInSet: [NSCharacterSet characterSetWithCharactersInString: @",; \t\r\n"]])
    {
        NSArray *at = [t componentsSeparatedByString: @"@"];
        if( [at count] != 2 || [[at objectAtIndex: 0] length] == 0) continue;
        NSString *domain = [at objectAtIndex: 1];
        NSRange punkt = [domain rangeOfString: @"."];
        if( punkt.location == NSNotFound || punkt.location == 0 || NSMaxRange( punkt) >= [domain length]) continue;
        if( [schon containsObject: [t lowercaseString]]) continue;
        [schon addObject: [t lowercaseString]];
        [r addObject: t];
    }
    return r;
}

// ---- SekhVet Paket GJ: which addresses of a practice are ticked ----

+ (NSArray*) adressVorwahl:(NSArray*) adressen institution:(NSString*) institution zuweiser:(NSString*) zuweiser
                   gemerkt:(NSArray*) gemerkt grund:(NSString**) grund
{
    NSArray *alle = [adressen isKindOfClass: [NSArray class]] ? adressen : @[];
    if( [gemerkt isKindOfClass: [NSArray class]] && [gemerkt count])
    {
        NSMutableSet *g = [NSMutableSet set];
        for( id a in gemerkt) if( [a isKindOfClass: [NSString class]]) [g addObject: [a lowercaseString]];
        NSMutableArray *r = [NSMutableArray array];
        for( NSString *a in alle) if( [g containsObject: [a lowercaseString]]) [r addObject: a];
        if( [r count]) { if( grund) *grund = @"learned"; return r; }
    }
    // words of each address; a word counts only if no other address of the practice has it
    NSMutableArray *worte = [NSMutableArray array];
    NSCountedSet *zahl = [NSCountedSet set];
    for( NSString *a in alle)
    {
        NSMutableSet *w = [NSMutableSet set];
        for( NSString *t in [[self normalisiert: a] componentsSeparatedByString: @" "]) if( [t length] >= 4) [w addObject: t];
        [worte addObject: w];
        for( NSString *t in w) [zahl addObject: t];
    }
    NSString *wer = [NSString stringWithFormat: @" %@ %@ ", [self normalisiert: institution], [self normalisiert: zuweiser]];
    NSInteger beste = 0, besterIndex = -1;
    BOOL gleichstand = NO;
    for( NSUInteger i = 0; i < [alle count]; i++)
    {
        NSInteger n = 0;
        for( NSString *t in [worte objectAtIndex: i])
            if( [zahl countForObject: t] == 1 && [wer rangeOfString: [NSString stringWithFormat: @" %@ ", t]].location != NSNotFound) n++;
        if( n > beste) { beste = n; besterIndex = (NSInteger) i; gleichstand = NO; }
        else if( n > 0 && n == beste) gleichstand = YES;
    }
    if( [alle count] > 1 && besterIndex >= 0 && gleichstand == NO)
    {
        if( grund) *grund = @"guess";
        return @[ [alle objectAtIndex: (NSUInteger) besterIndex]];
    }
    if( grund) *grund = @"all";
    return alle;
}

+ (NSString*) adressSchluesselFuerPraxis:(NSString*) praxisID institution:(NSString*) institution zuweiser:(NSString*) zuweiser
{
    NSString *pid = bvText( praxisID);
    if( [pid length] == 0) return nil;
    NSString *i = [self normalisiert: institution];
    if( [i length]) return [NSString stringWithFormat: @"%@|%@", pid, i];
    NSString *z = [self normalisiert: zuweiser];
    return [z length] ? [NSString stringWithFormat: @"%@||%@", pid, z] : nil;
}

+ (NSString*) kodiert:(NSString*) s erlaubt:(NSString*) extra
{
    NSMutableCharacterSet *ok = [NSMutableCharacterSet characterSetWithCharactersInString: @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"];
    if( extra) [ok addCharactersInString: extra];
    return [bvText( s) stringByAddingPercentEncodingWithAllowedCharacters: ok];
}

+ (NSURL*) mailtoAn:(NSArray*) an cc:(NSArray*) cc betreff:(NSString*) betreff text:(NSString*) text
{
    NSMutableArray *a = [NSMutableArray array], *c = [NSMutableArray array], *q = [NSMutableArray array];
    for( NSString *x in an) [a addObject: [self kodiert: x erlaubt: @"@+"]];
    for( NSString *x in cc) [c addObject: [self kodiert: x erlaubt: @"@+"]];
    if( [c count]) [q addObject: [@"cc=" stringByAppendingString: [c componentsJoinedByString: @","]]];
    if( [bvText( betreff) length]) [q addObject: [@"subject=" stringByAppendingString: [self kodiert: betreff erlaubt: nil]]];
    if( [bvText( text) length])
    {
        NSString *t = [[text stringByReplacingOccurrencesOfString: @"\r\n" withString: @"\n"] stringByReplacingOccurrencesOfString: @"\r" withString: @"\n"];
        t = [t stringByReplacingOccurrencesOfString: @"\n" withString: @"\r\n"];
        [q addObject: [@"body=" stringByAppendingString: [self kodiert: t erlaubt: nil]]];
    }
    NSMutableString *u = [NSMutableString stringWithFormat: @"mailto:%@", [a componentsJoinedByString: @","]];
    if( [q count]) [u appendFormat: @"?%@", [q componentsJoinedByString: @"&"]];
    return [NSURL URLWithString: u];
}

+ (NSDictionary*) vorgabeEinstellungen
{
    return @{
        @"baseFolder": @"",
        @"subfolderPattern": @"«year»",
        @"filePattern": @"«name» «studyDate» Report",
        @"createPDF": @YES, @"filePDF": @YES, @"filePages": @NO, @"dicomPDF": @NO, @"openMail": @YES,
        @"commentField": @4,
        @"templateByPractice": @YES,   // SekhVet Paket FA (only acts when a practice has a template)
        @"mailApp": @"",   // SekhVet Paket EX: bundle id of the mail program, "" = default of the Mac
        @"billing": @YES, @"billingRequired": @NO,   // SekhVet Paket EY
        @"billingCodes": @"X-ray\nCT\nMRI\nUltrasound\nSecond opinion",
        @"texts": @[
            @{ @"title": @"Report", @"subject": @"Report «name» («date»)",
               @"body": @"Dear colleagues,\n\nplease find attached the report for «name» of «date».\n\nKind regards" },
            @{ @"title": @"Addendum", @"subject": @"Addendum to the report «name» («date»)",
               @"body": @"Dear colleagues,\n\nplease find attached an addendum to the report for «name» of «date».\n\nKind regards" } ],
        @"defaultText": @0 };
}

+ (NSDictionary*) einstellungenMitVorgaben:(NSDictionary*) gespeichert
{
    NSDictionary *v = [self vorgabeEinstellungen];
    NSMutableDictionary *r = [NSMutableDictionary dictionaryWithDictionary: v];
    if( [gespeichert isKindOfClass: [NSDictionary class]] == NO) return r;
    for( NSString *k in v)
    {
        id w = [gespeichert objectForKey: k], d = [v objectForKey: k];
        if( w == nil) continue;
        BOOL gleich = ([d isKindOfClass: [NSString class]] && [w isKindOfClass: [NSString class]])
                   || ([d isKindOfClass: [NSNumber class]] && [w isKindOfClass: [NSNumber class]])
                   || ([d isKindOfClass: [NSArray class]] && [w isKindOfClass: [NSArray class]]);
        if( gleich) [r setObject: w forKey: k];
    }
    return r;
}

+ (NSArray*) gueltigeTexte:(id) t
{
    NSMutableArray *r = [NSMutableArray array];
    if( [t isKindOfClass: [NSArray class]])
        for( id d in t) if( [d isKindOfClass: [NSDictionary class]]) [r addObject: d];
    return r;
}

+ (NSArray*) texteFuerPraxis:(NSDictionary*) praxis einstellungen:(NSDictionary*) einstellungen
{
    NSArray *t = [self gueltigeTexte: [praxis objectForKey: @"texts"]];
    if( [t count]) return t;
    t = [self gueltigeTexte: [einstellungen objectForKey: @"texts"]];
    if( [t count]) return t;
    return [[self vorgabeEinstellungen] objectForKey: @"texts"];
}

+ (NSUInteger) vorgabeTextFuerPraxis:(NSDictionary*) praxis einstellungen:(NSDictionary*) einstellungen
{
    NSArray *t = [self texteFuerPraxis: praxis einstellungen: einstellungen];
    id i = nil;
    if( [[self gueltigeTexte: [praxis objectForKey: @"texts"]] count]) i = [praxis objectForKey: @"defaultText"];
    else if( [[self gueltigeTexte: [einstellungen objectForKey: @"texts"]] count]) i = [einstellungen objectForKey: @"defaultText"];
    NSInteger n = [i isKindOfClass: [NSNumber class]] ? [i integerValue] : 0;
    if( n < 0) n = 0;
    if( n >= (NSInteger) [t count]) n = [t count] - 1;
    return n;
}

+ (NSString*) vermerkAm:(NSDate*) datum praxis:(NSString*) praxis gesendet:(BOOL) gesendet
{
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]];
    [f setTimeZone: [NSTimeZone localTimeZone]];
    [f setDateFormat: @"yyyy-MM-dd"];
    NSString *r = [NSString stringWithFormat: @"%@ %@", gesendet ? @"Report sent" : @"Report filed", [f stringFromDate: datum ? datum : [NSDate date]]];
    NSString *p = [bvText( praxis) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return [p length] ? [r stringByAppendingFormat: @" %@", p] : r;
}

+ (BOOL) darfKommentarErsetzen:(NSString*) alt
{
    NSString *a = [bvText( alt) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return [a length] == 0 || [a hasPrefix: @"Report sent "] || [a hasPrefix: @"Report filed "];
}

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark SekhVet Paket FA — report template per practice

static NSString* bvOhneVorlagenEndung( NSString *s)
{
    NSString *k = [s lowercaseString];
    for( NSString *e in @[ @".pages", @".docx", @".doc"])
        if( [k hasSuffix: e] && [s length] > [e length]) return [s substringToIndex: [s length] - [e length]];
    return s;
}

+ (NSString*) vorlage:(NSString*) name aus:(NSArray*) vorlagen
{
    NSString *n = [bvText( name) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if( [n length] == 0) return nil;
    for( id v in vorlagen) if( [v isKindOfClass: [NSString class]] && [v isEqualToString: n]) return v;
    NSString *kurz = bvOhneVorlagenEndung( n);
    for( id v in vorlagen)
        if( [v isKindOfClass: [NSString class]] && [bvOhneVorlagenEndung( v) caseInsensitiveCompare: kurz] == NSOrderedSame) return v;
    return nil;
}

+ (NSString*) berichtsVorlageFuerPraxis:(NSDictionary*) praxis einstellungen:(NSDictionary*) einstellungen
                               vorlagen:(NSArray*) vorlagen grund:(NSString**) grund
{
    NSString *g = nil, *r = nil;
    id an = [[self einstellungenMitVorgaben: einstellungen] objectForKey: @"templateByPractice"];
    if( [an boolValue] == NO) g = @"off";
    else if( [praxis isKindOfClass: [NSDictionary class]] == NO) g = @"no practice";
    else if( [[bvText( [praxis objectForKey: @"template"]) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]] length] == 0) g = @"none";
    else if( (r = [self vorlage: [praxis objectForKey: @"template"] aus: vorlagen]) == nil) g = @"not found";
    else g = @"practice";
    if( grund) *grund = g;
    return r;
}

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark SekhVet Paket FH — setting up a practice from a study

// General words of practice and clinic names (normalised: lower case, no diacritics). Never proposed as match word.
static NSSet* bvAllgemeineWoerter( void)
{
    static NSSet *s = nil;
    if( s == nil) s = [[NSSet alloc] initWithArray: @[
        // clinic / practice / centre
        @"clinic", @"clinica", @"clinique", @"klinik", @"tierklinik", @"kleintierklinik", @"pferdeklinik", @"hospital", @"ospedale", @"hopital",
        @"spital", @"tierspital", @"praxis", @"tierarztpraxis", @"tierarztpraxen", @"kleintierpraxis", @"pferdepraxis", @"pferdpraxis", @"gemeinschaftspraxis",
        @"practice", @"studio", @"ambulatorio", @"cabinet", @"centro", @"center", @"centre", @"zentrum", @"tierzentrum", @"gruppe", @"group",
        @"universitat", @"university", @"universita", @"universite", @"institut", @"institute", @"istituto",
        // veterinary / animals / specialities
        @"veterinaria", @"veterinario", @"veterinari", @"veterinarie", @"veterinaire", @"veterinary", @"vet", @"vets", @"veterinar", @"tierarzt",
        @"tierarzte", @"tierarztin", @"tierarztliche", @"tierarztlicher", @"tiermedizin", @"tiermedizinisches", @"kleintier", @"kleintiere", @"kleintierpraxis",
        @"pferde", @"pferd", @"animal", @"animali", @"animaux", @"animals", @"tiere", @"tier", @"small", @"equine", @"radiologie", @"radiology",
        @"radiologia", @"imaging", @"diagnostik", @"diagnostica", @"zahnheilkunde",
        // legal forms and titles
        @"ag", @"gmbh", @"sa", @"sagl", @"sarl", @"srl", @"spa", @"og", @"kg", @"ltd", @"llc", @"inc", @"co", @"dr", @"med", @"vet", @"mag",
        @"prof", @"dvm", @"phd", @"fvh", @"dipl",
        // articles, prepositions
        @"der", @"die", @"das", @"des", @"dem", @"den", @"und", @"fur", @"im", @"am", @"an", @"in", @"zum", @"zur", @"the", @"and", @"of", @"for",
        @"di", @"del", @"della", @"dello", @"dei", @"degli", @"il", @"lo", @"la", @"le", @"les", @"de", @"du", @"et", @"e", @"per" ]];
    return s;
}

+ (NSString*) stichwortVorschlagFuerInstitution:(NSString*) institution
{
    NSString *roh = [bvText( institution) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if( [roh length] == 0) return @"";
    NSString *beste = nil;
    for( NSString *w in [roh componentsSeparatedByCharactersInSet: [[NSCharacterSet alphanumericCharacterSet] invertedSet]])
    {
        NSString *n = [self normalisiert: w];
        if( [n length] < 3 || [bvAllgemeineWoerter() containsObject: n]) continue;
        if( [[n stringByTrimmingCharactersInSet: [NSCharacterSet decimalDigitCharacterSet]] length] == 0) continue;
        if( beste == nil || [n length] > [[self normalisiert: beste] length]) beste = w;
    }
    return beste ? beste : roh;
}

static NSArray* bvPraxenMit( NSArray *praxen, NSDictionary *praxis)
{
    NSMutableArray *r = [NSMutableArray array];
    BOOL drin = NO;
    for( id p in praxen)
    {
        if( [p isKindOfClass: [NSDictionary class]] == NO) continue;
        if( praxis && [bvText( [p objectForKey: @"id"]) length] && [[p objectForKey: @"id"] isEqual: [praxis objectForKey: @"id"]]) { [r addObject: praxis]; drin = YES; }
        else [r addObject: p];
    }
    if( praxis && drin == NO) [r addObject: praxis];
    return r;
}

+ (NSDictionary*) vorschauFuerPraxis:(NSDictionary*) praxis praxen:(NSArray*) praxen paare:(NSArray*) paare
{
    NSArray *alle = bvPraxenMit( praxen, praxis);
    NSArray *nurDiese = praxis ? @[ praxis] : @[];
    NSUInteger studien = 0, geteilt = 0;
    NSMutableDictionary *jeInstitution = [NSMutableDictionary dictionary];
    NSMutableArray *reihenfolge = [NSMutableArray array];
    for( NSDictionary *paar in paare)
    {
        if( [paar isKindOfClass: [NSDictionary class]] == NO) continue;
        NSUInteger n = [[paar objectForKey: @"count"] unsignedIntegerValue];
        NSString *inst = bvText( [paar objectForKey: @"institution"]), *zuw = bvText( [paar objectForKey: @"referrer"]);
        if( [self praxisFuerZuweiser: zuw institution: inst praxen: nurDiese gelernt: nil grund: NULL] == nil) continue;
        NSString *grund = nil;
        NSDictionary *p = [self praxisFuerZuweiser: zuw institution: inst praxen: alle gelernt: nil grund: &grund];
        if( p == nil) { geteilt += n; continue; }
        if( p != praxis) continue;   // cannot happen (its words match, so it is in every match) - kept for safety
        studien += n;
        NSString *name = [inst length] ? inst : zuw;
        if( [jeInstitution objectForKey: name] == nil) [reihenfolge addObject: name];
        [jeInstitution setObject: @([[jeInstitution objectForKey: name] unsignedIntegerValue] + n) forKey: name];
    }
    NSMutableArray *inst = [NSMutableArray array];
    for( NSString *name in reihenfolge) [inst addObject: @{ @"name": name, @"count": [jeInstitution objectForKey: name]}];
    [inst sortWithOptions: NSSortStable usingComparator: ^NSComparisonResult( NSDictionary *a, NSDictionary *b) {
        return [[b objectForKey: @"count"] compare: [a objectForKey: @"count"]]; }];
    return @{ @"studies": @(studien), @"shared": @(geteilt), @"institutions": inst };
}

static NSSet* bvWichtigeWoerter( NSString *s)
{
    NSMutableSet *r = [NSMutableSet set];
    for( NSString *w in [[SekhmetBefundVersand normalisiert: s] componentsSeparatedByString: @" "])
        if( [w length] >= 3 && [bvAllgemeineWoerter() containsObject: w] == NO) [r addObject: w];
    return r;
}

+ (NSDictionary*) aehnlichePraxisFuerInstitution:(NSString*) institution praxen:(NSArray*) praxen
{
    NSSet *woerter = bvWichtigeWoerter( institution);
    if( [woerter count] == 0) return nil;
    NSDictionary *gefunden = nil;
    for( id p in praxen)
    {
        if( [p isKindOfClass: [NSDictionary class]] == NO) continue;
        NSString *text = [NSString stringWithFormat: @"%@ %@", bvText( [p objectForKey: @"name"]), bvText( [p objectForKey: @"match"])];
        if( [bvWichtigeWoerter( text) intersectsSet: woerter] == NO) continue;
        if( gefunden) return nil;   // more than one: let the user choose
        gefunden = p;
    }
    return gefunden;
}

+ (NSString*) nachfrageSchluesselFuerInstitution:(NSString*) institution zuweiser:(NSString*) zuweiser
{
    NSString *i = [self normalisiert: institution];
    if( [i length]) return i;
    NSString *z = [self normalisiert: zuweiser];
    return [z length] ? [@"|" stringByAppendingString: z] : nil;
}

+ (BOOL) sollPraxisNachfragen:(NSUInteger) anzahlPraxen grund:(NSString*) grund institution:(NSString*) institution
                     zuweiser:(NSString*) zuweiser nichtFragen:(NSArray*) nichtFragen
{
    if( anzahlPraxen == 0 || [grund isEqual: @"none"] == NO) return NO;
    NSString *k = [self nachfrageSchluesselFuerInstitution: institution zuweiser: zuweiser];
    if( k == nil) return NO;
    return [nichtFragen isKindOfClass: [NSArray class]] == NO || [nichtFragen containsObject: k] == NO;
}

+ (BOOL) sollNachVorlageFragen:(NSDictionary*) herkunft praxisVorlage:(NSString*) praxisVorlage
{
    if( [herkunft isKindOfClass: [NSDictionary class]] == NO || [bvText( praxisVorlage) length] == 0) return NO;
    if( [[herkunft objectForKey: @"keepOpen"] boolValue]) return NO;
    NSString *alt = bvOhneVorlagenEndung( bvText( [herkunft objectForKey: @"template"]));
    return [alt caseInsensitiveCompare: bvOhneVorlagenEndung( praxisVorlage)] != NSOrderedSame;
}

+ (NSArray*) platzhalterImText:(NSString*) text
{
    NSMutableSet *r = [NSMutableSet set];
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern: @"«[^«»\\n\\r]{1,60}»" options: 0 error: nil];
    NSString *t = bvText( text);
    for( NSTextCheckingResult *m in [re matchesInString: t options: 0 range: NSMakeRange( 0, [t length])])
        [r addObject: [t substringWithRange: [m range]]];
    return [[r allObjects] sortedArrayUsingSelector: @selector(compare:)];
}

+ (NSArray*) platzhalterInDaten:(NSData*) d
{
    NSMutableSet *r = [NSMutableSet set];
    const uint8_t *b = [d bytes];
    NSUInteger n = [d length];
    for( NSUInteger i = 0; i + 1 < n; i++)
    {
        if( b[i] != 0xC2 || b[i + 1] != 0xAB) continue;   // «
        for( NSUInteger j = i + 2; j + 1 < n && j < i + 2 + 180; j++)
        {
            if( b[j] < 0x20 || (b[j] == 0xC2 && b[j + 1] == 0xAB)) break;   // control character or a second «: not one placeholder
            if( b[j] == 0xC2 && b[j + 1] == 0xBB)   // »
            {
                NSString *s = [[[NSString alloc] initWithBytes: b + i length: j + 2 - i encoding: NSUTF8StringEncoding] autorelease];
                if( s && [s length] > 2) [r addObject: s];
                break;
            }
        }
    }
    return [[r allObjects] sortedArrayUsingSelector: @selector(compare:)];
}

// Snappy block (without the framing format) as used inside the IWA chunks of Pages: varint length, then literals and
// copies. nil when the data do not decode exactly to the announced length.
static NSData* bvSnappy( const uint8_t *b, NSUInteger len)
{
    NSUInteger i = 0, soll = 0; int s = 0;
    while( i < len)
    {
        uint8_t c = b[i++];
        soll |= (NSUInteger) (c & 0x7f) << s; s += 7;
        if( (c & 0x80) == 0) break;
        if( s > 35) return nil;
    }
    if( soll > 64 * 1024 * 1024) return nil;
    NSMutableData *out = [NSMutableData dataWithCapacity: soll];
    while( i < len)
    {
        uint8_t t = b[i++];
        NSUInteger l = 0, o = 0;
        if( (t & 3) == 0)
        {
            l = t >> 2;
            if( l >= 60) { NSUInteger nb = l - 59; if( i + nb > len) return nil; l = 0; for( NSUInteger k = 0; k < nb; k++) l |= (NSUInteger) b[i + k] << (8 * k); i += nb; }
            l += 1;
            if( i + l > len) return nil;
            [out appendBytes: b + i length: l]; i += l;
            continue;
        }
        if( (t & 3) == 1) { if( i + 1 > len) return nil; l = ((t >> 2) & 7) + 4; o = ((NSUInteger) (t >> 5) << 8) | b[i]; i += 1; }
        else if( (t & 3) == 2) { if( i + 2 > len) return nil; l = (t >> 2) + 1; o = b[i] | ((NSUInteger) b[i + 1] << 8); i += 2; }
        else { if( i + 4 > len) return nil; l = (t >> 2) + 1; o = b[i] | ((NSUInteger) b[i + 1] << 8) | ((NSUInteger) b[i + 2] << 16) | ((NSUInteger) b[i + 3] << 24); i += 4; }
        NSUInteger n = [out length];
        if( o == 0 || o > n) return nil;
        [out setLength: n + l];
        uint8_t *p = [out mutableBytes];
        for( NSUInteger k = 0; k < l; k++) p[n + k] = p[n - o + k];   // byte by byte: copies may overlap
    }
    return [out length] == soll ? out : nil;
}

+ (NSData*) iwaEntpackt:(NSData*) iwa
{
    if( [iwa length] < 4) return nil;
    const uint8_t *b = [iwa bytes];
    NSUInteger i = 0, len = [iwa length];
    NSMutableData *alles = [NSMutableData data];
    while( i < len)
    {
        if( b[i] != 0 || i + 4 > len) return nil;
        NSUInteger l = b[i + 1] | ((NSUInteger) b[i + 2] << 8) | ((NSUInteger) b[i + 3] << 16);
        if( i + 4 + l > len) return nil;
        NSData *d = bvSnappy( b + i + 4, l);
        if( d == nil) return nil;
        [alles appendData: d];
        i += 4 + l;
    }
    return alles;
}

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark SekhVet Paket EY — billing codes and the monthly list

static NSString* bvTrim( id o) { return [bvText( o) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]; }

+ (NSArray*) leistungsCodesAus:(NSString*) s
{
    NSMutableArray *r = [NSMutableArray array];
    NSMutableSet *schon = [NSMutableSet set];
    for( NSString *z in [bvText( s) componentsSeparatedByCharactersInSet: [NSCharacterSet newlineCharacterSet]])
    {
        NSString *c = bvTrim( z);
        if( [c length] == 0 || [schon containsObject: [c lowercaseString]]) continue;
        [schon addObject: [c lowercaseString]];
        [r addObject: c];
    }
    return r;
}

+ (NSArray*) bereinigteLeistungen:(NSArray*) l
{
    NSMutableArray *r = [NSMutableArray array];
    NSMutableDictionary *index = [NSMutableDictionary dictionary];
    if( [l isKindOfClass: [NSArray class]] == NO) return r;
    for( NSDictionary *d in l)
    {
        if( [d isKindOfClass: [NSDictionary class]] == NO) continue;
        NSString *c = bvTrim( [d objectForKey: @"code"]);
        if( [c length] == 0) continue;
        id q = [d objectForKey: @"qty"];
        NSInteger n = ([q isKindOfClass: [NSNumber class]] || [q isKindOfClass: [NSString class]]) ? [q integerValue] : 1;
        if( n < 1) n = 1;
        NSNumber *i = [index objectForKey: [c lowercaseString]];
        if( i)
        {
            NSInteger summe = [[[r objectAtIndex: [i integerValue]] objectForKey: @"qty"] integerValue] + n;
            [r replaceObjectAtIndex: [i integerValue] withObject: @{ @"code": [[r objectAtIndex: [i integerValue]] objectForKey: @"code"], @"qty": @(MIN( summe, 999)) }];
        }
        else
        {
            [index setObject: @([r count]) forKey: [c lowercaseString]];
            [r addObject: @{ @"code": c, @"qty": @(MIN( n, 999)) }];
        }
    }
    return r;
}

+ (NSString*) leistungsText:(NSArray*) codes nichtVerrechnet:(BOOL) notBilled
{
    if( notBilled) return @"not billed";
    NSMutableArray *t = [NSMutableArray array];
    for( NSDictionary *d in [self bereinigteLeistungen: codes])
    {
        NSInteger n = [[d objectForKey: @"qty"] integerValue];
        [t addObject: n > 1 ? [NSString stringWithFormat: @"%@ ×%d", [d objectForKey: @"code"], (int) n] : [d objectForKey: @"code"]];
    }
    return [t componentsJoinedByString: @", "];
}

static NSArray* bvSchnappschussSchluessel( void)
{
    return @[ @"practice", @"practiceID", @"patient", @"patientID", @"studyDate", @"modality", @"study"];
}

+ (NSDictionary*) leistungsSatzNeu:(NSDictionary*) neu alt:(NSDictionary*) alt jetzt:(NSDate*) jetzt
{
    if( jetzt == nil) jetzt = [NSDate date];
    NSArray *codes = [self bereinigteLeistungen: [neu objectForKey: @"codes"]];
    BOOL nicht = [[neu objectForKey: @"notBilled"] boolValue];
    if( nicht) codes = @[];
    BOOL altGueltig = [alt isKindOfClass: [NSDictionary class]] && [[alt objectForKey: @"date"] isKindOfClass: [NSDate class]];
    if( altGueltig == NO && [codes count] == 0 && nicht == NO) return nil;

    NSMutableDictionary *r = [NSMutableDictionary dictionary];
    for( NSString *k in bvSchnappschussSchluessel())
    {
        NSString *v = bvTrim( [neu objectForKey: k]);
        if( [v length] == 0 && altGueltig) v = bvText( [alt objectForKey: k]);
        [r setObject: v forKey: k];
    }
    [r setObject: codes forKey: @"codes"];
    [r setObject: @(nicht) forKey: @"notBilled"];
    if( altGueltig == NO) { [r setObject: jetzt forKey: @"date"]; return r; }

    [r setObject: [alt objectForKey: @"date"] forKey: @"date"];   // the month never moves
    NSArray *altCodes = [self bereinigteLeistungen: [alt objectForKey: @"codes"]];
    BOOL anders = [altCodes isEqualToArray: codes] == NO || [[alt objectForKey: @"notBilled"] boolValue] != nicht;
    if( anders) [r setObject: jetzt forKey: @"changed"];
    else if( [[alt objectForKey: @"changed"] isKindOfClass: [NSDate class]]) [r setObject: [alt objectForKey: @"changed"] forKey: @"changed"];
    return r;
}

static NSDateFormatter* bvFormat( NSString *muster, NSTimeZone *tz)
{
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]];
    [f setCalendar: [[[NSCalendar alloc] initWithCalendarIdentifier: NSCalendarIdentifierGregorian] autorelease]];
    [f setTimeZone: tz ? tz : [NSTimeZone localTimeZone]];
    [f setDateFormat: muster];
    return f;
}

+ (NSString*) monatVon:(NSDate*) d zeitzone:(NSTimeZone*) tz
{
    if( [d isKindOfClass: [NSDate class]] == NO) return nil;
    return [bvFormat( @"yyyy-MM", tz) stringFromDate: d];
}

/** Earliest log entry with a date, or nil. */
static NSDictionary* bvErsterEintrag( id eintraege)
{
    NSDictionary *erster = nil;
    if( [eintraege isKindOfClass: [NSArray class]] == NO) return nil;
    for( NSDictionary *e in eintraege)
    {
        if( [e isKindOfClass: [NSDictionary class]] == NO || [[e objectForKey: @"date"] isKindOfClass: [NSDate class]] == NO) continue;
        if( erster == nil || [[e objectForKey: @"date"] compare: [erster objectForKey: @"date"]] == NSOrderedAscending) erster = e;
    }
    return erster;
}

/** Latest log entry with a date (for the snapshot of a study without a billing record). */
static NSDictionary* bvLetzterEintrag( id eintraege)
{
    NSDictionary *letzter = nil;
    if( [eintraege isKindOfClass: [NSArray class]] == NO) return nil;
    for( NSDictionary *e in eintraege)
    {
        if( [e isKindOfClass: [NSDictionary class]] == NO || [[e objectForKey: @"date"] isKindOfClass: [NSDate class]] == NO) continue;
        if( letzter == nil || [[e objectForKey: @"date"] compare: [letzter objectForKey: @"date"]] != NSOrderedAscending) letzter = e;
    }
    return letzter;
}

+ (NSArray*) abrechnungsZeilenFuerMonat:(NSString*) monat saetze:(NSDictionary*) saetze protokoll:(NSDictionary*) protokoll zeitzone:(NSTimeZone*) tz
{
    NSMutableArray *r = [NSMutableArray array];
    if( [saetze isKindOfClass: [NSDictionary class]] == NO) saetze = @{};
    if( [protokoll isKindOfClass: [NSDictionary class]] == NO) protokoll = @{};
    NSMutableSet *uids = [NSMutableSet setWithArray: [saetze allKeys]];
    [uids addObjectsFromArray: [protokoll allKeys]];
    for( NSString *uid in uids)
    {
        if( [uid isKindOfClass: [NSString class]] == NO) continue;
        NSDictionary *s = [saetze objectForKey: uid];
        BOOL mitSatz = [s isKindOfClass: [NSDictionary class]] && [[s objectForKey: @"date"] isKindOfClass: [NSDate class]];
        NSDictionary *quelle = mitSatz ? s : bvLetzterEintrag( [protokoll objectForKey: uid]);
        NSDate *datum = mitSatz ? [s objectForKey: @"date"] : [bvErsterEintrag( [protokoll objectForKey: uid]) objectForKey: @"date"];
        if( datum == nil || [[self monatVon: datum zeitzone: tz] isEqualToString: monat] == NO) continue;

        NSMutableDictionary *basis = [NSMutableDictionary dictionaryWithObjectsAndKeys: datum, @"date", uid, @"uid", nil];
        for( NSString *k in bvSchnappschussSchluessel()) [basis setObject: bvText( [quelle objectForKey: k]) forKey: k];
        if( mitSatz && [[s objectForKey: @"changed"] isKindOfClass: [NSDate class]]) [basis setObject: [s objectForKey: @"changed"] forKey: @"changed"];

        NSArray *codes = mitSatz ? [self bereinigteLeistungen: [s objectForKey: @"codes"]] : @[];
        if( mitSatz && [[s objectForKey: @"notBilled"] boolValue])
        {
            NSMutableDictionary *z = [NSMutableDictionary dictionaryWithDictionary: basis];
            [z addEntriesFromDictionary: @{ @"code": @"", @"qty": @0, @"status": @"not billed" }];
            [r addObject: z];
        }
        else if( [codes count] == 0)
        {
            NSMutableDictionary *z = [NSMutableDictionary dictionaryWithDictionary: basis];
            [z addEntriesFromDictionary: @{ @"code": @"", @"qty": @0, @"status": @"no code" }];
            [r addObject: z];
        }
        else for( NSDictionary *c in codes)
        {
            NSMutableDictionary *z = [NSMutableDictionary dictionaryWithDictionary: basis];
            [z addEntriesFromDictionary: @{ @"code": [c objectForKey: @"code"], @"qty": [c objectForKey: @"qty"], @"status": @"billed" }];
            [r addObject: z];
        }
    }
    [r sortUsingComparator: ^NSComparisonResult( NSDictionary *a, NSDictionary *b) {
        NSString *pa = [[a objectForKey: @"practice"] length] ? [a objectForKey: @"practice"] : @"\U0010FFFF";   // no practice last
        NSString *pb = [[b objectForKey: @"practice"] length] ? [b objectForKey: @"practice"] : @"\U0010FFFF";
        NSComparisonResult c = [pa localizedCaseInsensitiveCompare: pb];
        if( c == NSOrderedSame) c = [[a objectForKey: @"practiceID"] compare: [b objectForKey: @"practiceID"]];
        if( c == NSOrderedSame) c = [[a objectForKey: @"date"] compare: [b objectForKey: @"date"]];
        if( c == NSOrderedSame) c = [[a objectForKey: @"patient"] localizedCaseInsensitiveCompare: [b objectForKey: @"patient"]];
        if( c == NSOrderedSame) c = [[a objectForKey: @"code"] localizedStandardCompare: [b objectForKey: @"code"]];
        return c; }];
    return r;
}

+ (NSDictionary*) protokoll:(NSDictionary*) protokoll mitPraxisIDsAus:(NSArray*) praxen
{
    if( [protokoll isKindOfClass: [NSDictionary class]] == NO) return @{};
    NSMutableDictionary *idFuer = [NSMutableDictionary dictionary];
    NSMutableSet *doppelt = [NSMutableSet set];
    for( NSDictionary *p in praxen)
    {
        if( [p isKindOfClass: [NSDictionary class]] == NO) continue;
        NSString *n = [bvTrim( [p objectForKey: @"name"]) lowercaseString], *i = bvTrim( [p objectForKey: @"id"]);
        if( [n length] == 0 || [i length] == 0) continue;
        if( [idFuer objectForKey: n]) [doppelt addObject: n]; else [idFuer setObject: i forKey: n];
    }
    for( NSString *n in doppelt) [idFuer removeObjectForKey: n];
    NSMutableDictionary *r = [NSMutableDictionary dictionary];
    for( id uid in protokoll)
    {
        id eintraege = [protokoll objectForKey: uid];
        if( [eintraege isKindOfClass: [NSArray class]] == NO) { [r setObject: eintraege forKey: uid]; continue; }
        NSMutableArray *neu = [NSMutableArray array];
        for( id e in eintraege)
        {
            NSString *pid = [e isKindOfClass: [NSDictionary class]] ? bvTrim( [e objectForKey: @"practiceID"]) : @"x";
            NSString *i = [pid length] ? nil : [idFuer objectForKey: [bvTrim( [e objectForKey: @"practice"]) lowercaseString]];
            if( i == nil) { [neu addObject: e]; continue; }
            NSMutableDictionary *m = [NSMutableDictionary dictionaryWithDictionary: e];
            [m setObject: i forKey: @"practiceID"];
            [neu addObject: m];
        }
        [r setObject: neu forKey: uid];
    }
    return r;
}

+ (NSArray*) monateMitLeistungen:(NSDictionary*) saetze protokoll:(NSDictionary*) protokoll zeitzone:(NSTimeZone*) tz
{
    NSMutableSet *m = [NSMutableSet set];
    if( [saetze isKindOfClass: [NSDictionary class]])
        for( NSString *uid in saetze)
        {
            NSDictionary *s = [saetze objectForKey: uid];
            if( [s isKindOfClass: [NSDictionary class]] && [[s objectForKey: @"date"] isKindOfClass: [NSDate class]]) [m addObject: [self monatVon: [s objectForKey: @"date"] zeitzone: tz]];
        }
    if( [protokoll isKindOfClass: [NSDictionary class]])
        for( NSString *uid in protokoll)
        {
            NSDictionary *s = [saetze isKindOfClass: [NSDictionary class]] ? [saetze objectForKey: uid] : nil;
            if( [s isKindOfClass: [NSDictionary class]] && [[s objectForKey: @"date"] isKindOfClass: [NSDate class]]) continue;
            NSDate *d = [bvErsterEintrag( [protokoll objectForKey: uid]) objectForKey: @"date"];
            if( d) [m addObject: [self monatVon: d zeitzone: tz]];
        }
    return [[m allObjects] sortedArrayUsingComparator: ^NSComparisonResult( NSString *a, NSString *b) { return [b compare: a]; }];
}

+ (NSArray*) zusammenfassung:(NSArray*) zeilen zeitzone:(NSTimeZone*) tz
{
    NSDateFormatter *f = bvFormat( @"yyyy-MM-dd", tz);
    NSMutableArray *gruppen = [NSMutableArray array];          // keys in order of appearance
    NSMutableDictionary *jeGruppe = [NSMutableDictionary dictionary];
    for( NSDictionary *z in zeilen)
    {
        NSString *pid = bvText( [z objectForKey: @"practiceID"]);
        NSString *k = [pid length] ? pid : [@"name:" stringByAppendingString: bvText( [z objectForKey: @"practice"])];
        NSMutableArray *l = [jeGruppe objectForKey: k];
        if( l == nil) { l = [NSMutableArray array]; [jeGruppe setObject: l forKey: k]; [gruppen addObject: k]; }
        [l addObject: z];
    }
    NSMutableArray *r = [NSMutableArray array];
    for( NSString *k in gruppen)
    {
        NSArray *l = [jeGruppe objectForKey: k];
        NSString *praxis = bvText( [[l firstObject] objectForKey: @"practice"]);
        NSMutableArray *codes = [NSMutableArray array];
        NSMutableDictionary *menge = [NSMutableDictionary dictionary], *patienten = [NSMutableDictionary dictionary];
        NSMutableArray *nicht = [NSMutableArray array], *ohne = [NSMutableArray array];
        NSMutableSet *studien = [NSMutableSet set];
        for( NSDictionary *z in l)
        {
            [studien addObject: bvText( [z objectForKey: @"uid"])];
            NSString *name = [bvText( [z objectForKey: @"patient"]) length] ? [z objectForKey: @"patient"] : @"(no name)";
            NSString *tag = [f stringFromDate: [z objectForKey: @"date"]];
            NSString *wer = [NSString stringWithFormat: @"%@ (%@)", name, tag];
            NSString *status = [z objectForKey: @"status"];
            if( [status isEqual: @"not billed"]) { [nicht addObject: wer]; continue; }
            if( [status isEqual: @"no code"]) { [ohne addObject: wer]; continue; }
            NSString *c = [z objectForKey: @"code"], *ck = [c lowercaseString];
            NSInteger n = [[z objectForKey: @"qty"] integerValue];
            if( [menge objectForKey: ck] == nil) { [codes addObject: c]; [menge setObject: @0 forKey: ck]; [patienten setObject: [NSMutableArray array] forKey: ck]; }
            [menge setObject: @([[menge objectForKey: ck] integerValue] + n) forKey: ck];
            [[patienten objectForKey: ck] addObject: n > 1 ? [NSString stringWithFormat: @"%@ (%@, ×%d)", name, tag, (int) n] : wer];
        }
        [codes sortUsingSelector: @selector(localizedStandardCompare:)];
        for( NSString *c in codes)
            [r addObject: @{ @"practice": praxis, @"code": c, @"qty": [menge objectForKey: [c lowercaseString]],
                             @"patients": [[patienten objectForKey: [c lowercaseString]] componentsJoinedByString: @"; "], @"kind": @"code" }];
        if( [nicht count]) [r addObject: @{ @"practice": praxis, @"code": @"Not billed", @"qty": @([nicht count]), @"patients": [nicht componentsJoinedByString: @"; "], @"kind": @"notBilled" }];
        if( [ohne count]) [r addObject: @{ @"practice": praxis, @"code": @"No code recorded", @"qty": @([ohne count]), @"patients": [ohne componentsJoinedByString: @"; "], @"kind": @"noCode" }];
        [r addObject: @{ @"practice": praxis, @"code": @"Studies", @"qty": @([studien count]), @"patients": @"", @"kind": @"studies" }];
    }
    return r;
}

+ (NSString*) xmlText:(NSString*) s
{
    NSString *t = bvText( s);
    NSMutableString *m = [NSMutableString stringWithCapacity: [t length]];
    NSUInteger n = [t length];
    for( NSUInteger i = 0; i < n; i++)
    {
        unichar c = [t characterAtIndex: i];
        if( CFStringIsSurrogateHighCharacter( c))
        {
            if( i + 1 < n && CFStringIsSurrogateLowCharacter( [t characterAtIndex: i + 1])) { [m appendFormat: @"%C%C", c, [t characterAtIndex: i + 1]]; i++; }
            continue;   // lone high surrogate
        }
        if( CFStringIsSurrogateLowCharacter( c)) continue;   // lone low surrogate
        if( (c < 0x20 && c != 0x09 && c != 0x0A && c != 0x0D) || c == 0xFFFE || c == 0xFFFF) continue;
        switch( c)
        {
            case '&': [m appendString: @"&amp;"]; break;
            case '<': [m appendString: @"&lt;"]; break;
            case '>': [m appendString: @"&gt;"]; break;
            case '"': [m appendString: @"&quot;"]; break;
            default: [m appendFormat: @"%C", c];
        }
    }
    return m;
}

+ (long) excelTag:(NSDate*) d zeitzone:(NSTimeZone*) tz
{
    NSCalendar *g = [[[NSCalendar alloc] initWithCalendarIdentifier: NSCalendarIdentifierGregorian] autorelease];
    [g setTimeZone: tz ? tz : [NSTimeZone localTimeZone]];
    NSDateComponents *k = [g components: NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate: d];
    NSCalendar *utc = [[[NSCalendar alloc] initWithCalendarIdentifier: NSCalendarIdentifierGregorian] autorelease];
    [utc setTimeZone: [NSTimeZone timeZoneForSecondsFromGMT: 0]];
    NSDateComponents *null = [[[NSDateComponents alloc] init] autorelease];
    [null setYear: 1899]; [null setMonth: 12]; [null setDay: 30];
    NSDateComponents *tag = [[[NSDateComponents alloc] init] autorelease];
    [tag setYear: [k year]]; [tag setMonth: [k month]]; [tag setDay: [k day]];
    return [[utc components: NSCalendarUnitDay fromDate: [utc dateFromComponents: null] toDate: [utc dateFromComponents: tag] options: 0] day];
}

static NSString* bvSpalte( NSUInteger i) { return [NSString stringWithFormat: @"%c", (char) ('A' + i)]; }   // up to 26 columns

/** One cell: NSString -> inline string, NSNumber -> number, NSDate -> date (style 2); nil/"" -> no cell. */
static NSString* bvZelle( NSUInteger spalte, NSUInteger zeile, id wert, int stil, NSTimeZone *tz)
{
    NSString *ref = [NSString stringWithFormat: @"%@%d", bvSpalte( spalte), (int) zeile];
    NSString *s = stil ? [NSString stringWithFormat: @" s=\"%d\"", stil] : @"";
    if( [wert isKindOfClass: [NSDate class]])
        return [NSString stringWithFormat: @"<c r=\"%@\" s=\"2\"><v>%ld</v></c>", ref, [SekhmetBefundVersand excelTag: wert zeitzone: tz]];
    if( [wert isKindOfClass: [NSNumber class]])
        return [NSString stringWithFormat: @"<c r=\"%@\"%@><v>%ld</v></c>", ref, s, (long) [wert integerValue]];
    NSString *t = bvText( wert);
    if( [t length] == 0) return @"";
    return [NSString stringWithFormat: @"<c r=\"%@\" t=\"inlineStr\"%@><is><t xml:space=\"preserve\">%@</t></is></c>", ref, s, [SekhmetBefundVersand xmlText: t]];
}

static NSData* bvBlatt( NSArray *kopf, NSArray *zeilen, NSArray *breiten, NSArray *fett, BOOL filter, NSTimeZone *tz)
{
    NSMutableString *x = [NSMutableString stringWithString: @"<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
        "<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">"];
    [x appendFormat: @"<dimension ref=\"A1:%@%d\"/>", bvSpalte( [kopf count] - 1), (int) [zeilen count] + 1];
    [x appendString: @"<sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"1\" topLeftCell=\"A2\" activePane=\"bottomLeft\" state=\"frozen\"/></sheetView></sheetViews>"];
    [x appendString: @"<sheetFormatPr defaultRowHeight=\"15\"/><cols>"];
    for( NSUInteger i = 0; i < [breiten count]; i++) [x appendFormat: @"<col min=\"%d\" max=\"%d\" width=\"%@\" customWidth=\"1\"/>", (int) i + 1, (int) i + 1, [breiten objectAtIndex: i]];
    [x appendString: @"</cols><sheetData><row r=\"1\">"];
    for( NSUInteger i = 0; i < [kopf count]; i++) [x appendString: bvZelle( i, 1, [kopf objectAtIndex: i], 1, tz)];
    [x appendString: @"</row>"];
    for( NSUInteger z = 0; z < [zeilen count]; z++)
    {
        NSArray *w = [zeilen objectAtIndex: z];
        int stil = [[fett objectAtIndex: z] boolValue] ? 1 : 0;
        [x appendFormat: @"<row r=\"%d\">", (int) z + 2];
        for( NSUInteger i = 0; i < [w count]; i++) [x appendString: bvZelle( i, z + 2, [w objectAtIndex: i], stil, tz)];
        [x appendString: @"</row>"];
    }
    [x appendString: @"</sheetData>"];
    if( filter) [x appendFormat: @"<autoFilter ref=\"A1:%@%d\"/>", bvSpalte( [kopf count] - 1), (int) [zeilen count] + 1];
    [x appendString: @"<pageMargins left=\"0.7\" right=\"0.7\" top=\"0.75\" bottom=\"0.75\" header=\"0.3\" footer=\"0.3\"/></worksheet>"];
    return [x dataUsingEncoding: NSUTF8StringEncoding];
}

+ (NSDictionary*) xlsxTeileFuerMonat:(NSString*) monat zeilen:(NSArray*) zeilen zeitzone:(NSTimeZone*) tz
{
    NSMutableDictionary *t = [NSMutableDictionary dictionary];
    NSString *kopfXML = @"<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n";
    [t setObject: [[kopfXML stringByAppendingString: @"<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">"
        "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/>"
        "<Default Extension=\"xml\" ContentType=\"application/xml\"/>"
        "<Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>"
        "<Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>"
        "<Override PartName=\"/xl/worksheets/sheet2.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>"
        "<Override PartName=\"/xl/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/>"
        "</Types>"] dataUsingEncoding: NSUTF8StringEncoding] forKey: @"[Content_Types].xml"];
    [t setObject: [[kopfXML stringByAppendingString: @"<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
        "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/>"
        "</Relationships>"] dataUsingEncoding: NSUTF8StringEncoding] forKey: @"_rels/.rels"];
    NSString *mappe = [NSString stringWithFormat: @"%@<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">"
        "<bookViews><workbookView/></bookViews><sheets>"
        "<sheet name=\"Summary\" sheetId=\"1\" r:id=\"rId1\"/><sheet name=\"Details\" sheetId=\"2\" r:id=\"rId2\"/></sheets>"
        "<definedNames><definedName name=\"_xlnm._FilterDatabase\" localSheetId=\"1\" hidden=\"1\">Details!$A$1:$L$%d</definedName></definedNames></workbook>",
        kopfXML, (int) [zeilen count] + 1];
    [t setObject: [mappe dataUsingEncoding: NSUTF8StringEncoding] forKey: @"xl/workbook.xml"];
    [t setObject: [[kopfXML stringByAppendingString: @"<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
        "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet1.xml\"/>"
        "<Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet2.xml\"/>"
        "<Relationship Id=\"rId3\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/>"
        "</Relationships>"] dataUsingEncoding: NSUTF8StringEncoding] forKey: @"xl/_rels/workbook.xml.rels"];
    // styles: 0 normal, 1 bold, 2 date (built-in format 14, shown in the date format of the computer)
    [t setObject: [[kopfXML stringByAppendingString: @"<styleSheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
        "<fonts count=\"2\"><font><sz val=\"11\"/><name val=\"Calibri\"/></font><font><b/><sz val=\"11\"/><name val=\"Calibri\"/></font></fonts>"
        "<fills count=\"2\"><fill><patternFill patternType=\"none\"/></fill><fill><patternFill patternType=\"gray125\"/></fill></fills>"
        "<borders count=\"1\"><border><left/><right/><top/><bottom/><diagonal/></border></borders>"
        "<cellStyleXfs count=\"1\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\"/></cellStyleXfs>"
        "<cellXfs count=\"3\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\"/>"
        "<xf numFmtId=\"0\" fontId=\"1\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyFont=\"1\"/>"
        "<xf numFmtId=\"14\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\" applyNumberFormat=\"1\"/></cellXfs>"
        "<cellStyles count=\"1\"><cellStyle name=\"Normal\" xfId=\"0\" builtinId=\"0\"/></cellStyles>"
        "</styleSheet>"] dataUsingEncoding: NSUTF8StringEncoding] forKey: @"xl/styles.xml"];

    // sheet 1: summary per practice
    NSMutableArray *z1 = [NSMutableArray array], *f1 = [NSMutableArray array];
    for( NSDictionary *s in [self zusammenfassung: zeilen zeitzone: tz])
    {
        NSString *p = [bvText( [s objectForKey: @"practice"]) length] ? [s objectForKey: @"practice"] : @"(no practice)";
        BOOL studien = [[s objectForKey: @"kind"] isEqual: @"studies"];
        [z1 addObject: @[ monat ? : @"", p, [s objectForKey: @"code"], [s objectForKey: @"qty"], [s objectForKey: @"patients"]]];
        [f1 addObject: @(studien)];
    }
    [t setObject: bvBlatt( @[ @"Month", @"Practice", @"Code", @"Quantity", @"Patients (report date)"], z1, @[ @"9", @"28", @"20", @"10", @"90"], f1, NO, tz) forKey: @"xl/worksheets/sheet1.xml"];

    // sheet 2: one row per study and code
    NSMutableArray *z2 = [NSMutableArray array], *f2 = [NSMutableArray array];
    for( NSDictionary *z in zeilen)
    {
        NSString *p = [bvText( [z objectForKey: @"practice"]) length] ? [z objectForKey: @"practice"] : @"(no practice)";
        NSString *sd = bvText( [z objectForKey: @"studyDate"]);
        NSDate *studienTag = nil;
        if( [sd length] == 10) studienTag = [bvFormat( @"yyyy-MM-dd", tz) dateFromString: sd];
        id menge = [[z objectForKey: @"status"] isEqual: @"billed"] ? [z objectForKey: @"qty"] : @"";
        [z2 addObject: @[ [z objectForKey: @"date"], p, bvText( [z objectForKey: @"patient"]), bvText( [z objectForKey: @"patientID"]),
            studienTag ? studienTag : sd, bvText( [z objectForKey: @"modality"]), bvText( [z objectForKey: @"study"]), bvText( [z objectForKey: @"code"]),
            menge, [z objectForKey: @"status"], [z objectForKey: @"changed"] ? : @"", bvText( [z objectForKey: @"uid"])]];
        [f2 addObject: @NO];
    }
    [t setObject: bvBlatt( @[ @"Report date", @"Practice", @"Patient", @"Patient ID", @"Study date", @"Modality", @"Study", @"Code", @"Quantity", @"Status", @"Changed", @"Study UID"],
        z2, @[ @"12", @"28", @"28", @"14", @"12", @"10", @"30", @"16", @"10", @"12", @"12", @"20"], f2, YES, tz) forKey: @"xl/worksheets/sheet2.xml"];
    return t;
}

@end
