// SekhVet Paket EW — fields for report templates: pure logic (Foundation only). Part of the SekhVet fork of Horos, LGPL-3.0.
// Unit test: bash SekhVet/test/befund-felder-test.sh   Manual retain/release.

#import "SekhmetBefundFelder.h"

static NSString* bfText( id o) { return [o isKindOfClass: [NSString class]] ? o : @""; }
static NSString* bfTrim( NSString *s) { return [bfText( s) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]; }

/** Quotes out, trailing commas out, runs of spaces to one. */
static NSString* bfOhneAnfuehrung( NSString *s)
{
    NSString *r = [[bfText( s) componentsSeparatedByCharactersInSet: [NSCharacterSet characterSetWithCharactersInString: @"\"«»„“”"]] componentsJoinedByString: @""];
    r = bfTrim( r);
    while( [r hasSuffix: @","]) r = bfTrim( [r substringToIndex: [r length] - 1]);
    NSMutableArray *w = [NSMutableArray array];
    for( NSString *x in [r componentsSeparatedByCharactersInSet: [NSCharacterSet whitespaceCharacterSet]]) if( [x length]) [w addObject: x];
    return [w componentsJoinedByString: @" "];
}

static NSDictionary* bfArten( void)
{
    return @{ @"hund": @"Hund", @"katze": @"Katze", @"pferd": @"Pferd", @"cane": @"Hund", @"gatto": @"Katze", @"c": @"Hund", @"g": @"Katze",
              @"dog": @"Hund", @"cat": @"Katze", @"horse": @"Pferd", @"canine": @"Hund", @"feline": @"Katze", @"equine": @"Pferd" };
}

static NSString* bfNachname( NSString *teil)
{
    NSString *b = bfOhneAnfuehrung( teil);
    if( [b rangeOfString: @","].location != NSNotFound) return bfTrim( [[b componentsSeparatedByString: @","] firstObject]);
    NSArray *w = [b componentsSeparatedByString: @" "];
    return [w count] ? [w firstObject] : @"";
}

@implementation SekhmetBefundFelder

// ---- MRI sequence list (SekhVet Paket FC, 13.11.2026); expected lines in
// SekhVet/test/sequenzliste-faelle.json (22 real studies of the Esaote Vet-MR Grande + edge cases).
static NSRegularExpression* bfRe( NSString *muster)
{
    return [NSRegularExpression regularExpressionWithPattern: muster options: NSRegularExpressionCaseInsensitive error: nil];
}
static BOOL bfPasst( NSRegularExpression *re, NSString *t)
{
    t = bfText( t);
    return re != nil && [re firstMatchInString: t options: 0 range: NSMakeRange( 0, [t length])] != nil;
}
/** word boundary: no letter/digit (or *) before, no letter/digit after */
static NSRegularExpression* bfWort( NSString *kern)
{
    return bfRe( [NSString stringWithFormat: @"(?:^|[^a-z0-9*])(?:%@)(?![a-z0-9])", kern]);
}
static NSString* bfSerie( NSDictionary *s, NSString *k) { return bfText( [s objectForKey: k]); }

/** [regex, name] in output order; first match wins */
static NSArray* bfSequenzNamen( void)
{
    static NSArray *liste = nil;
    if( liste == nil) liste = [@[
        @[ bfWort( @"3d\\s*sst\\s*1"), @"3D SST1"], @[ bfWort( @"3d\\s*sst\\s*2"), @"3D SST2"],
        @[ bfWort( @"3d\\s*t1w?"), @"3D T1W"], @[ bfWort( @"3d\\s*t2w?"), @"3D T2W"],
        @[ bfWort( @"(?:3d\\s*)?hyce"), @"3D HYCE"],
        @[ bfWort( @"flair"), @"FLAIR"], @[ bfWort( @"stir"), @"STIR"],
        @[ bfWort( @"t2\\s*\\*|t2star|swi|gradient\\s*echo\\s*t2|gre\\s*t2"), @"T2*"],
        @[ bfWort( @"ge\\s*t2w?"), @"GE T2W"],
        @[ bfWort( @"(?:fse|tse|se)?\\s*t2w?"), @"T2W"],
        @[ bfWort( @"(?:fse|tse|se|spin\\s*echo|sag)?\\s*t1w?"), @"T1W"],
        @[ bfWort( @"pdw?|proton\\s*density"), @"PD"],
        @[ bfWort( @"dwi|diff|diffusion|trace"), @"DWI"],
        @[ bfWort( @"adc"), @"ADC"]] retain];
    return liste;
}
static NSArray* bfSequenzReihe( void)
{
    return @[ @"T2W", @"STIR", @"FLAIR", @"T1W", @"T2*", @"GE T2W", @"PD", @"DWI", @"ADC", @"3D SST1", @"3D SST2", @"3D T1W", @"3D T2W", @"3D HYCE"];
}
static NSArray* bfEbenen( void)
{
    static NSArray *liste = nil;
    if( liste == nil) liste = [@[
        @[ bfWort( @"sag|sagittal|sagittale?"), @"sagittal"],
        @[ bfWort( @"tra|trans|transversal|transverse|ax|axial"), @"transversal"],
        @[ bfWort( @"dor|dorsal|cor|coronal|koronal"), @"dorsal"]] retain];
    return liste;
}

static BOOL bfHilfsserie( NSDictionary *s)
{
    NSSet *hilfs = [NSSet setWithObjects: @"SR", @"KO", @"PR", @"DOC", @"OT", @"REG", @"SEG", @"RWV", nil];
    if( [hilfs containsObject: [bfSerie( s, @"m") uppercaseString]]) return YES;
    if( bfPasst( bfRe( @"LOCALIZER"), bfSerie( s, @"i")) || bfPasst( bfRe( @"^FL0\\d"), bfSerie( s, @"k"))) return YES;
    NSInteger n = [[s objectForKey: @"n"] respondsToSelector: @selector( integerValue)] ? [[s objectForKey: @"n"] integerValue] : 0;
    if( bfPasst( bfRe( @"SECONDARY"), bfSerie( s, @"i")) && n > 0 && n <= 3) return YES;
    return bfPasst( bfRe( @"topogram|scout|locali[sz]er|surview|patientenprotokoll|patient ?protocol|dose ?report|dosis|saved ?state|rohdaten|raw ?data|screen ?save|\\bbericht\\b"),
                    [NSString stringWithFormat: @"%@ %@", bfSerie( s, @"b"), bfSerie( s, @"p")]);
}

/** contrast per series: the description first ("nativ" wins), then contrast words or the contrast field of the header */
static BOOL bfKontrastserie( NSDictionary *s)
{
    NSString *b = bfSerie( s, @"b");
    if( bfPasst( bfRe( @"nativ|\\bnative\\b|\\bplain\\b|(^|\\s)n(\\s|$)|\\bpre\\b|senza|ohne km|non.?contrast"), b)) return NO;
    return bfPasst( bfRe( @"\\bkm\\b|kontrast|contrast|(^|\\s)c(\\s|$)|\\+ ?c\\b|\\bpost\\b|ven(oe|ö)s|venous|\\bven\\b|\\bart\\b|arteri|portal|\\bmdc\\b|\\bce\\b|angio|\\bgd\\b|gadolin"), b)
        || [bfTrim( bfSerie( s, @"c")) length] > 0;
}

/** unknown name: site code in front (HKCL, MK …), device and plane words out */
static NSString* bfGesaeubert( NSString *b)
{
    NSString *t = [bfRe( @"\\b(hawk ?ai|hr|fc|fast|post|pre|km|kontrast|contrast|gd|ce|\\+c|sag|tra|dor|cor|ax|sagittal|transversal|dorsal|koronal|coronal|axial)\\b")
                    stringByReplacingMatchesInString: [b stringByReplacingOccurrencesOfString: @"_" withString: @" "] options: 0 range: NSMakeRange( 0, [b length]) withTemplate: @" "];
    NSMutableArray *w = [NSMutableArray array];
    for( NSString *x in [t componentsSeparatedByCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]]) if( [x length]) [w addObject: x];
    NSRegularExpression *kuerzel = [NSRegularExpression regularExpressionWithPattern: @"^[A-Z]{2,5}$" options: 0 error: nil];
    if( [w count] > 1 && bfPasst( kuerzel, [w firstObject])) [w removeObjectAtIndex: 0];
    return [w componentsJoinedByString: @" "];
}

/** { name, ebene, km } or nil (auxiliary series, subtraction, nothing left) */
static NSDictionary* bfSequenz( NSDictionary *s)
{
    NSString *text = [bfSerie( s, @"b") stringByReplacingOccurrencesOfString: @"_" withString: @" "];
    if( bfHilfsserie( s) || bfPasst( bfWort( @"sub|subtraktion|subtraction"), text)) return nil;
    NSString *name = nil;
    for( NSArray *p in bfSequenzNamen()) if( bfPasst( p[ 0], text)) { name = p[ 1]; break; }
    if( name == nil) name = bfGesaeubert( bfSerie( s, @"b"));
    if( [name length] == 0) return nil;
    NSString *ebene = @"";
    for( NSArray *p in bfEbenen()) if( bfPasst( p[ 0], text)) { ebene = p[ 1]; break; }
    return @{ @"name": name, @"ebene": ebene, @"km": @( bfKontrastserie( s)) };
}

/** "T2W sagittal und transversal, STIR dorsal, T1W" — same sequence with its planes together, fixed order */
static NSString* bfSequenzListe( NSArray *liste, BOOL en)
{
    NSMutableArray *namen = [NSMutableArray array];
    NSMutableDictionary *je = [NSMutableDictionary dictionary];
    for( NSDictionary *q in liste)
    {
        if( [je objectForKey: q[ @"name"]] == nil) { [je setObject: [NSMutableSet set] forKey: q[ @"name"]]; [namen addObject: q[ @"name"]]; }
        [[je objectForKey: q[ @"name"]] addObject: q[ @"ebene"]];
    }
    NSArray *reihe = bfSequenzReihe();
    NSArray *sortiert = [namen sortedArrayWithOptions: NSSortStable usingComparator: ^NSComparisonResult( NSString *a, NSString *b) {
        NSUInteger ia = [reihe indexOfObject: a], ib = [reihe indexOfObject: b];
        if( ia == NSNotFound) ia = [reihe count];
        if( ib == NSNotFound) ib = [reihe count];
        return ia < ib ? NSOrderedAscending : (ia > ib ? NSOrderedDescending : NSOrderedSame);
    }];
    NSMutableArray *teile = [NSMutableArray array];
    for( NSString *n in sortiert)
    {
        NSMutableArray *eb = [NSMutableArray array];
        for( NSString *e in @[ @"sagittal", @"transversal", @"dorsal"])
            if( [[je objectForKey: n] containsObject: e]) [eb addObject: en && [e isEqualToString: @"transversal"] ? @"transverse" : e];
        if( [eb count] == 0) { [teile addObject: n]; continue; }
        NSString *ebenen = [eb count] > 1 ? [NSString stringWithFormat: @"%@ %@ %@", [[eb subarrayWithRange: NSMakeRange( 0, [eb count] - 1)] componentsJoinedByString: @", "], en ? @"and" : @"und", [eb lastObject]] : [eb firstObject];
        [teile addObject: [NSString stringWithFormat: @"%@ %@", n, ebenen]];
    }
    return [teile componentsJoinedByString: @", "];
}


// ---- Region from the series (SekhVet Paket FD, 13.11.2026);
// expected values in SekhVet/test/sequenzliste-faelle.json ("region").
static NSArray* bfRegionen( void)
{
    static NSArray *liste = nil;
    if( liste == nil) liste = [@[
        @[ @"Ganzkörper", bfRe( @"ganzk(oe|ö)rper|total ?body|whole ?body")],
        @[ @"Kopf", bfRe( @"kopf|\\bcct\\b|gehirn|sch(ae|ä)del|skull|head|brain|cranio|cranium|testa|cervello|nase|nasal|dental|zahn|kiefer|\\bjaw\\b|mandib|maxill|orbit|bulla|inner.?ear|\\bohr\\b|\\btmj\\b")],
        @[ @"Hals", bfRe( @"hals(?!wirbel)|neck|collo|larynx|kehlkopf|pharynx")],
        @[ @"Thorax", bfRe( @"thorax|\\bthx\\b|chest|torace|lunge|\\blung|polmon|heart|\\bherz|cuore|mediast")],
        @[ @"Abdomen", bfRe( @"abdomen|\\babd\\b|addome|bauch|leber|liver")],
        @[ @"Becken", bfRe( @"becken|pelvis|bacino|h(ue|ü)fte|\\bhip\\b")],
        @[ @"HWS", bfRe( @"\\bhws|hws\\b|c-?spine|cervical spine|halswirbel|cervico.?thorac")],
        @[ @"BWS", bfRe( @"\\bbws|bws\\b|t-?spine|thoracic spine|brustwirbel|cervico.?thorac|thoraco.?lumbar")],
        @[ @"LWS", bfRe( @"\\blws|lws\\b|l-?spine|lumbar|lendenwirbel")],
        @[ @"Wirbelsäule", bfRe( @"wirbels(ae|ä)ule|\\bws\\b|\\bspine\\b|colonna|rachide")],
        @[ @"Schultergelenke", bfRe( @"schulter|shoulder|spalla")],
        @[ @"Ellbogengelenke", bfRe( @"ell(en)?bogen|elbow|gomito")],
        @[ @"Karpalgelenke", bfRe( @"karpus|carpus|carpal|karpal")],
        @[ @"Kniegelenke", bfRe( @"knie|knee|stifle|ginocchio")],
        @[ @"Tarsalgelenke", bfRe( @"tarsus|tarsal|sprunggelenk|\\bhock\\b")],
        @[ @"Vorderextremitäten", bfRe( @"vorderextrem|vordergliedm|front ?limb|fore ?limb|obere extremit")],
        @[ @"Hinterextremitäten", bfRe( @"hinterextrem|hintergliedm|hind ?limb|untere extremit")]] retain];
    return liste;
}

/** weight/size classes of the protocols ("Thorax 15 bis 30 kg", "Gehirn klein + KM") only disturb */
static NSString* bfOhneKlassen( NSString *t)
{
    t = bfText( t);
    t = [bfRe( @"\\d+([.,]\\d+)?\\s*(bis|-|<|>)?\\s*(\\d+([.,]\\d+)?)?\\s*kg\\b") stringByReplacingMatchesInString: t options: 0 range: NSMakeRange( 0, [t length]) withTemplate: @" "];
    return [bfRe( @"\\b(klein|mittel|gro(ss|ß)|small|medium|large|katze|hund|cat|dog)\\b") stringByReplacingMatchesInString: t options: 0 range: NSMakeRange( 0, [t length]) withTemplate: @" "];
}

+ (NSString*) regionAusSerien:(NSArray*) alle
{
    NSMutableArray *serien = [NSMutableArray array];
    BOOL ct = NO;
    for( id s in alle) if( [s isKindOfClass: [NSDictionary class]] && bfHilfsserie( s) == NO) { [serien addObject: s]; if( [[bfSerie( s, @"m") uppercaseString] isEqualToString: @"CT"]) ct = YES; }
    // Claris also sends the CBCT raw projections as a DX series "CT" with hundreds of images -- no radiograph
    if( ct)
    {
        NSSet *roentgen = [NSSet setWithObjects: @"CR", @"DX", @"DR", @"RG", nil];
        NSMutableArray *ohne = [NSMutableArray array];
        for( NSDictionary *s in serien)
        {
            NSInteger n = [[s objectForKey: @"n"] respondsToSelector: @selector( integerValue)] ? [[s objectForKey: @"n"] integerValue] : 0;
            if( [roentgen containsObject: [bfSerie( s, @"m") uppercaseString]] && (bfPasst( bfRe( @"\\b(cb)?ct\\b"), bfSerie( s, @"b")) || n > 100)) continue;
            [ohne addObject: s];
        }
        serien = ohne;
    }
    NSMutableSet *gefunden = [NSMutableSet set];
    for( NSDictionary *s in serien)
        for( NSString *text in @[ bfSerie( s, @"b"), bfSerie( s, @"p"), [bfSerie( s, @"t") stringByReplacingOccurrencesOfString: @"_" withString: @" "]])
        {
            NSString *t = bfOhneKlassen( text);
            NSMutableArray *je = [NSMutableArray array];
            for( NSArray *rg in bfRegionen()) if( bfPasst( rg[ 1], t)) [je addObject: rg[ 0]];
            if( [je count]) { [gefunden addObjectsFromArray: je]; break; } // description, else protocol, else body part
        }
    NSMutableArray *r = [NSMutableArray array];
    for( NSArray *rg in bfRegionen()) if( [gefunden containsObject: rg[ 0]]) [r addObject: rg[ 0]];
    NSArray *wirbel = @[ @"HWS", @"BWS", @"LWS"];
    if( [r firstObjectCommonWithArray: wirbel]) [r removeObject: @"Wirbelsäule"];
    if( [r count] > 1) [r removeObject: @"Ganzkörper"]; // "Abdomen Ganzkörper" is only the Siemens protocol name
    if( [r count] <= 1) return [r count] ? r[ 0] : @"";
    if( [r count] == 2 && [wirbel containsObject: r[ 0]] && [wirbel containsObject: r[ 1]]) return [NSString stringWithFormat: @"%@-%@", r[ 0], r[ 1]]; // HWS-BWS, BWS-LWS
    if( [r count] == 2) return [NSString stringWithFormat: @"%@ und %@", r[ 0], r[ 1]];
    return [r componentsJoinedByString: @"-"];
}

+ (NSString*) sequenzTextAusSerien:(NSArray*) serien englisch:(BOOL) en
{
    NSMutableArray *mr = [NSMutableArray array], *nativ = [NSMutableArray array], *km = [NSMutableArray array];
    for( id s in serien) if( [s isKindOfClass: [NSDictionary class]] && [[bfSerie( s, @"m") uppercaseString] isEqualToString: @"MR"]) [mr addObject: s];
    for( NSDictionary *s in mr)
    {
        NSDictionary *q = bfSequenz( s);
        if( q) [([q[ @"km"] boolValue] ? km : nativ) addObject: q];
    }
    if( [nativ count] == 0 && [km count] == 0) return @"";
    if( [nativ count] && [km count])
        return [NSString stringWithFormat: en ? @"Native and contrast-enhanced sequences: %@; contrast-enhanced sequences: %@" : @"Nativ- und Kontrastsequenzen: %@; Kontrastsequenzen: %@",
                bfSequenzListe( nativ, en), bfSequenzListe( km, en)];
    if( [km count]) return [NSString stringWithFormat: en ? @"Contrast-enhanced sequences: %@" : @"Kontrastsequenzen: %@", bfSequenzListe( km, en)];
    BOOL kopf = NO; // without a read header nothing is claimed about "native"
    for( NSDictionary *s in mr) if( [bfSerie( s, @"h") length] || [bfSerie( s, @"g") length]) kopf = YES;
    return [NSString stringWithFormat: @"%@: %@", kopf ? (en ? @"Native sequences" : @"Nativsequenzen") : (en ? @"Sequences" : @"Sequenzen"), bfSequenzListe( nativ, en)];
}


+ (NSDictionary*) besitzerUndTierAus:(NSString*) patientName
{
    NSMutableDictionary *r = [NSMutableDictionary dictionaryWithDictionary: @{ @"besitzer": @"", @"tier": @"", @"rasse": @"", @"art": @"" }];
    NSString *n = bfTrim( patientName);
    if( [n length] == 0) return r;
    if( [n rangeOfString: @"^"].location == NSNotFound)
    {
        NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern: @"^(.+?),\\s*([cg])\\s+(.+)$" options: NSRegularExpressionCaseInsensitive error: nil];
        NSTextCheckingResult *m = [re firstMatchInString: n options: 0 range: NSMakeRange( 0, [n length])];
        if( m)
        {
            [r setObject: bfNachname( [[n substringWithRange: [m rangeAtIndex: 1]] stringByReplacingOccurrencesOfString: @"," withString: @" "]) forKey: @"besitzer"];
            [r setObject: bfOhneAnfuehrung( [n substringWithRange: [m rangeAtIndex: 3]]) forKey: @"tier"];
            [r setObject: [bfArten() objectForKey: [[n substringWithRange: [m rangeAtIndex: 2]] lowercaseString]] forKey: @"art"];
            return r;
        }
        [r setObject: bfOhneAnfuehrung( n) forKey: @"besitzer"];
        return r;
    }
    NSMutableArray *teile = [NSMutableArray array];
    NSArray *alle = [n componentsSeparatedByString: @"^"];
    for( NSUInteger i = 1; i < [alle count]; i++) { NSString *t = bfTrim( [alle objectAtIndex: i]); if( [t length]) [teile addObject: t]; }
    [r setObject: bfNachname( bfTrim( [alle firstObject])) forKey: @"besitzer"];
    NSString *tierRoh = [teile count] ? [teile firstObject] : @"";
    NSRegularExpression *zit = [NSRegularExpression regularExpressionWithPattern: @"[\"«„“]([^\"»“”]+)[\"»“”]" options: 0 error: nil];
    NSTextCheckingResult *m = [zit firstMatchInString: tierRoh options: 0 range: NSMakeRange( 0, [tierRoh length])];
    [r setObject: bfOhneAnfuehrung( m ? [tierRoh substringWithRange: [m rangeAtIndex: 1]] : tierRoh) forKey: @"tier"];
    for( NSUInteger i = 1; i < [teile count]; i++)
    {
        NSString *z = bfOhneAnfuehrung( [teile objectAtIndex: i]);
        if( [z length] == 0) continue;
        NSString *art = [bfArten() objectForKey: [z lowercaseString]];
        if( art && [[r objectForKey: @"art"] length] == 0) [r setObject: art forKey: @"art"];
        else if( [[r objectForKey: @"rasse"] length] == 0) [r setObject: z forKey: @"rasse"];
    }
    return r;
}

+ (NSString*) alterAusGeburt:(NSString*) geburt stichtag:(NSString*) stichtag dicomAlter:(NSString*) dicomAlter
{
    NSString *g = bfTrim( geburt), *s = bfTrim( stichtag);
    NSCharacterSet *nichtZiffer = [[NSCharacterSet decimalDigitCharacterSet] invertedSet];
    if( [g length] == 8 && [s length] == 8 && [g rangeOfCharacterFromSet: nichtZiffer].location == NSNotFound && [s rangeOfCharacterFromSet: nichtZiffer].location == NSNotFound)
    {
        int gy = [[g substringToIndex: 4] intValue], gm = [[g substringWithRange: NSMakeRange( 4, 2)] intValue], gd = [[g substringFromIndex: 6] intValue];
        int sy = [[s substringToIndex: 4] intValue], sm = [[s substringWithRange: NSMakeRange( 4, 2)] intValue], sd = [[s substringFromIndex: 6] intValue];
        int monate = (sy - gy) * 12 + (sm - gm);
        if( sd < gd) monate--;
        if( monate >= 0 && monate <= 50 * 12) return monate < 24 ? [NSString stringWithFormat: @"%dM", monate] : [NSString stringWithFormat: @"%dJ", monate / 12];
        return @"";
    }
    NSString *a = [bfTrim( dicomAlter) uppercaseString];
    if( [a length] >= 2)
    {
        int zahl = [[a substringToIndex: [a length] - 1] intValue];
        unichar e = [a characterAtIndex: [a length] - 1];
        if( zahl <= 0 && e != 'D') return @"";
        if( e == 'Y') return zahl < 2 ? [NSString stringWithFormat: @"%dM", zahl * 12] : [NSString stringWithFormat: @"%dJ", zahl];
        if( e == 'M') return zahl < 24 ? [NSString stringWithFormat: @"%dM", zahl] : [NSString stringWithFormat: @"%dJ", zahl / 12];
        if( e == 'W') return [NSString stringWithFormat: @"%dW", zahl];
        if( e == 'D') return [NSString stringWithFormat: @"%dT", zahl];
    }
    return @"";
}

+ (NSString*) geschlechtKurz:(NSString*) geschlecht kastriert:(NSString*) neutered
{
    NSString *g = [bfTrim( geschlecht) uppercaseString];
    BOOL k = [[bfTrim( neutered) uppercaseString] isEqualToString: @"ALTERED"];
    if( [g isEqualToString: @"M"]) return k ? @"mk." : @"m.";
    if( [g isEqualToString: @"F"]) return k ? @"wk." : @"w.";
    return @"";
}

+ (NSString*) gewichtText:(NSString*) gewicht
{
    NSString *g = bfTrim( gewicht);
    if( [g length] == 0) return @"";
    double v = [[g stringByReplacingOccurrencesOfString: @"," withString: @"."] doubleValue];
    if( v <= 0) return @"";
    NSString *t = [NSString stringWithFormat: @"%.2f", v];
    while( [t hasSuffix: @"0"]) t = [t substringToIndex: [t length] - 1];
    if( [t hasSuffix: @"."]) t = [t substringToIndex: [t length] - 1];
    return [[t stringByReplacingOccurrencesOfString: @"." withString: @","] stringByAppendingString: @" kg"];
}

+ (NSString*) patientZeile:(NSDictionary*) k
{
    NSString *b = bfTrim( [k objectForKey: @"besitzer"]), *t = bfTrim( [k objectForKey: @"tier"]);
    NSMutableArray *name = [NSMutableArray array];
    if( [b length]) [name addObject: b];
    if( [t length]) [name addObject: [NSString stringWithFormat: @"«%@»", t]];
    NSMutableArray *teile = [NSMutableArray array];
    for( NSString *x in @[ [name componentsJoinedByString: @" "], bfTrim( [k objectForKey: @"rasse"]), bfTrim( [k objectForKey: @"geschlecht"]),
                           bfTrim( [k objectForKey: @"alter"]), bfTrim( [k objectForKey: @"gewicht"])])
        if( [x length]) [teile addObject: x];
    return [teile componentsJoinedByString: @", "];
}

+ (NSString*) personName:(NSString*) pn
{
    NSString *p = bfTrim( pn);
    if( [p rangeOfString: @"^"].location == NSNotFound) return p;
    NSArray *t = [p componentsSeparatedByString: @"^"];
    NSString *(^teil)(NSUInteger) = ^NSString*( NSUInteger i) { return i < [t count] ? bfTrim( [t objectAtIndex: i]) : @""; };
    NSMutableArray *r = [NSMutableArray array];
    for( NSString *x in @[ teil( 3), teil( 1), teil( 2), teil( 0), teil( 4)]) if( [x length]) [r addObject: x];
    return [r componentsJoinedByString: @" "];
}

+ (NSString*) modalitaetText:(NSString*) modalitaeten
{
    NSDictionary *namen = @{ @"US": @"Ultraschall", @"CT": @"CT", @"MR": @"MRT", @"CR": @"Röntgen", @"DX": @"Röntgen", @"DR": @"Röntgen",
                             @"RG": @"Röntgen", @"XA": @"Angiographie", @"RF": @"Durchleuchtung", @"NM": @"Szintigraphie", @"PT": @"PET",
                             @"MG": @"Mammographie", @"IO": @"Dentalröntgen", @"PX": @"Dentalröntgen", @"ES": @"Endoskopie", @"XC": @"Foto" };
    NSSet *weg = [NSSet setWithObjects: @"SR", @"PR", @"KO", @"OT", @"SEG", @"REG", @"DOC", @"SC", nil];
    NSMutableArray *r = [NSMutableArray array];
    for( NSString *m in [bfText( modalitaeten) componentsSeparatedByCharactersInSet: [NSCharacterSet characterSetWithCharactersInString: @"\\ ,/"]])
    {
        NSString *c = [bfTrim( m) uppercaseString];
        if( [c length] == 0 || [weg containsObject: c]) continue;
        NSString *n = [namen objectForKey: c] ? : c;
        if( [r containsObject: n] == NO) [r addObject: n];
    }
    return [r componentsJoinedByString: @", "];
}

+ (NSString*) datumDeutsch:(NSString*) d
{
    NSString *t = bfTrim( d);
    if( [t length] != 8 || [t rangeOfCharacterFromSet: [[NSCharacterSet decimalDigitCharacterSet] invertedSet]].location != NSNotFound) return @"";
    return [NSString stringWithFormat: @"%@.%@.%@", [t substringFromIndex: 6], [t substringWithRange: NSMakeRange( 4, 2)], [t substringToIndex: 4]];
}

+ (NSArray*) benoetigteTags
{
    return @[ @"0010,0010", @"0010,0020", @"0010,0030", @"0010,0040", @"0010,1010", @"0010,1030", @"0010,2201", @"0010,2203",
              @"0010,2292", @"0010,2297", @"0010,21B0", @"0008,0020", @"0008,0060", @"0008,0061", @"0008,0080", @"0008,0090",
              @"0008,1030", @"0008,0050"];
}

+ (NSDictionary*) platzhalterAusDicom:(NSDictionary*) tags
{
    NSString *(^tag)(NSString*) = ^NSString*( NSString *k) { return bfTrim( [tags objectForKey: k]); };
    NSMutableDictionary *bt = [NSMutableDictionary dictionaryWithDictionary: [self besitzerUndTierAus: tag( @"0010,0010")]];
    NSString *verantwortlich = tag( @"0010,2297");
    if( [verantwortlich length])
    {
        // the patient name without ^ is then the animal; the owner comes from Responsible Person
        if( [tag( @"0010,0010") rangeOfString: @"^"].location == NSNotFound)
        {
            [bt setObject: bfOhneAnfuehrung( tag( @"0010,0010")) forKey: @"tier"];
            [bt setObject: @"" forKey: @"besitzer"];
        }
        if( [[bt objectForKey: @"besitzer"] length] == 0)
            [bt setObject: bfNachname( [verantwortlich rangeOfString: @"^"].location != NSNotFound ? [[verantwortlich componentsSeparatedByString: @"^"] firstObject] : verantwortlich) forKey: @"besitzer"];
    }
    if( [tag( @"0010,2292") length]) [bt setObject: tag( @"0010,2292") forKey: @"rasse"];
    NSString *art = tag( @"0010,2201");
    if( [art length]) [bt setObject: [bfArten() objectForKey: [art lowercaseString]] ? : art forKey: @"art"];
    NSString *geschlecht = [self geschlechtKurz: tag( @"0010,0040") kastriert: tag( @"0010,2203")];
    NSString *stichtag = [tag( @"0008,0020") length] ? tag( @"0008,0020") : tag( @"today");
    NSString *alter = [self alterAusGeburt: tag( @"0010,0030") stichtag: stichtag dicomAlter: tag( @"0010,1010")];
    NSString *gewicht = [self gewichtText: tag( @"0010,1030")];
    NSString *zeile = [self patientZeile: @{ @"besitzer": [bt objectForKey: @"besitzer"], @"tier": [bt objectForKey: @"tier"], @"rasse": [bt objectForKey: @"rasse"],
                                              @"geschlecht": geschlecht, @"alter": alter, @"gewicht": gewicht }];
    NSString *modalitaet = [self modalitaetText: [tag( @"0008,0061") length] ? tag( @"0008,0061") : tag( @"0008,0060")];
    NSArray *serien = [[tags objectForKey: @"serien"] isKindOfClass: [NSArray class]] ? [tags objectForKey: @"serien"] : nil;
    NSString *region = tag( @"0008,1030");
    // SekhVet Paket FD: "Unnamed" is the Horos name of a study without description -- never in a report; then the region of the
    // series (when the caller collected them), else none
    if( [[region lowercaseString] isEqualToString: @"unnamed"]) region = @"";
    if( [region length] == 0 && serien) region = [self regionAusSerien: serien];
    NSString *untersuchung = [modalitaet length] && [region length] ? [NSString stringWithFormat: @"%@. %@", modalitaet, region] : ([modalitaet length] ? modalitaet : region);
    NSString *datum = [self datumDeutsch: tag( @"0008,0020")];
    NSString *praxis = tag( @"0008,0080");
    NSString *zeitpunkt = [datum length] && [praxis length] ? [NSString stringWithFormat: @"%@ (%@)", datum, praxis] : datum;
    NSDictionary *paare = @{
        @"Patient": zeile, @"PatientLine": zeile,
        @"Besitzer": [bt objectForKey: @"besitzer"], @"Owner": [bt objectForKey: @"besitzer"],
        @"Tier": [bt objectForKey: @"tier"], @"Animal": [bt objectForKey: @"tier"],
        @"Rasse": [bt objectForKey: @"rasse"], @"Breed": [bt objectForKey: @"rasse"],
        @"Tierart": [bt objectForKey: @"art"], @"Species": [bt objectForKey: @"art"],
        @"Geschlecht": geschlecht, @"Sex": geschlecht,
        @"Alter": alter, @"Age": alter,
        @"Gewicht": gewicht, @"Weight": gewicht,
        @"Geburtsdatum": [self datumDeutsch: tag( @"0010,0030")], @"BirthDate": [self datumDeutsch: tag( @"0010,0030")],
        @"Untersuchungsdatum": datum, @"StudyDate": datum,
        @"Untersuchungszeitpunkt": zeitpunkt, @"StudyDateAndPlace": zeitpunkt,
        @"Modalität": modalitaet, @"Modality": modalitaet,
        @"Region": region, @"StudyDescription": region,
        @"Untersuchung": untersuchung, @"Examination": untersuchung,
        @"Praxis": praxis, @"Institution": praxis,
        @"Zuweiser": [self personName: tag( @"0008,0090")], @"ReferringPhysician": [self personName: tag( @"0008,0090")],
        @"Anamnese": tag( @"0010,21B0"), @"History": tag( @"0010,21B0"),
        @"PatientID": tag( @"0010,0020"), @"Accession": tag( @"0008,0050"),
        @"Heute": [self datumDeutsch: tag( @"today")], @"Today": [self datumDeutsch: tag( @"today")] };
    // SekhVet Paket FC: «Sequenzen» / «Sequences» only when the caller collected the series (costs one header per series)
    if( serien)
    {
        NSMutableDictionary *mit = [NSMutableDictionary dictionaryWithDictionary: paare];
        [mit setObject: [self sequenzTextAusSerien: serien englisch: NO] forKey: @"Sequenzen"];
        [mit setObject: [self sequenzTextAusSerien: serien englisch: YES] forKey: @"Sequences"];
        return mit;
    }
    return paare;
}

+ (NSArray*) platzhalterIn:(NSString*) text
{
    NSMutableArray *r = [NSMutableArray array];
    NSString *t = bfText( text);
    NSUInteger pos = 0;
    while( pos < [t length])
    {
        NSRange auf = [t rangeOfString: @"«" options: 0 range: NSMakeRange( pos, [t length] - pos)];
        if( auf.location == NSNotFound) break;
        NSRange zu = [t rangeOfString: @"»" options: 0 range: NSMakeRange( NSMaxRange( auf), [t length] - NSMaxRange( auf))];
        if( zu.location == NSNotFound) break;
        NSString *k = [t substringWithRange: NSMakeRange( NSMaxRange( auf), zu.location - NSMaxRange( auf))];
        if( [k rangeOfString: @"«"].location != NSNotFound) { pos = NSMaxRange( auf); continue; }   // «« or text with a stray «
        if( [k length] && [k length] <= 80 && [r containsObject: k] == NO) [r addObject: k];
        pos = NSMaxRange( zu);
    }
    return r;
}

+ (NSString*) wertFuer:(NSString*) name in:(NSDictionary*) werte
{
    id w = [werte objectForKey: name];
    if( w == nil)
        for( NSString *k in werte) if( [k caseInsensitiveCompare: name] == NSOrderedSame) { w = [werte objectForKey: k]; break; }
    return [w isKindOfClass: [NSString class]] ? w : (w ? [w description] : nil);
}

@end
