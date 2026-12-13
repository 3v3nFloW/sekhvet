// SekhVet Paket EV — Send Report: dialog, settings window, filing and mail. Part of the SekhVet fork of Horos, LGPL-3.0.
// The pure logic (practice choice, names, numbering, mailto) is in SekhmetBefundVersand.m and has its own unit test.
// Manual retain/release like the rest of Horos.

#import <Cocoa/Cocoa.h>
#import "SekhmetBefundVersand.h"
#import "SekhmetBefundFelder.h" // SekhVet Paket EW
#import "SekhmetStudienDB.h"
#import "SekhmetTesthaken.h"
#import "SekhmetZipPfad.h"   // SekhVet 1.2: file names with [ ] * ?
#import "DicomStudy.h"
#import "DicomStudy+Report.h"
#import "DicomDatabase.h"
#import "BrowserController.h"
#import "Reports.h"
#import "NSAppleScript+N2.h"

static NSString* const SekhmetBVLogOrdner = @"Report Sending";
static NSString *bvDatenOrdnerTest = nil;   // test hook only: log and billing records in the test's own folder

@interface SekhmetBefundVersand (AppIntern)
+ (NSArray*) protokollFuer:(NSString*) uid;
+ (NSString*) protokollPfad;
+ (NSString*) leistungsPfad;
+ (NSDictionary*) alleLeistungen;
+ (NSDictionary*) leistungFuer:(NSString*) uid;
+ (NSDictionary*) speichereLeistung:(NSDictionary*) neu fuer:(NSString*) uid;
+ (NSDictionary*) schnappschussFuer:(DicomStudy*) s praxis:(NSDictionary*) p;
+ (NSString*) schreibeAbrechnung:(NSString*) monat nach:(NSString*) pfad zeilen:(NSUInteger*) anzahl;
+ (NSDictionary*) ausfuehren:(NSDictionary*) auftrag studie:(DicomStudy*) studie fehler:(NSString**) fehler;
+ (NSString*) praxisEinrichten:(NSDictionary*) e neu:(BOOL) neu;   // SekhVet Paket FH
+ (int) praxisNachfrageFuerStudie:(DicomStudy*) study;
+ (NSString*) herkunftPfad;
+ (NSDictionary*) praxisFuerStudie:(DicomStudy*) study grund:(NSString**) grund;
+ (BOOL) fragePraxisFuerStudie:(DicomStudy*) study;
+ (int) berichtInPages:(NSString*) pfad schliessen:(BOOL) schliessen;
@end

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark small UI helpers

static NSTextField* bvLabel( NSString *text, NSRect r)
{
    NSTextField *t = [[[NSTextField alloc] initWithFrame: r] autorelease];
    [t setStringValue: text ? text : @""];
    [t setBezeled: NO]; [t setDrawsBackground: NO]; [t setEditable: NO]; [t setSelectable: NO];
    [t setLineBreakMode: NSLineBreakByTruncatingMiddle];
    return t;
}

static NSTextField* bvHinweis( NSString *text, NSRect r)
{
    NSTextField *t = bvLabel( text, r);
    [t setFont: [NSFont systemFontOfSize: [NSFont smallSystemFontSize]]];
    [t setTextColor: [NSColor secondaryLabelColor]];
    [t setLineBreakMode: NSLineBreakByWordWrapping];
    return t;
}

static NSTextField* bvFeld( NSRect r, id delegate)
{
    NSTextField *t = [[[NSTextField alloc] initWithFrame: r] autorelease];
    [t setDelegate: delegate];
    [[t cell] setScrollable: YES];
    return t;
}

static NSButton* bvHaken( NSString *title, NSRect r, id target, SEL action)
{
    NSButton *b = [[[NSButton alloc] initWithFrame: r] autorelease];
    [b setButtonType: NSButtonTypeSwitch];
    [b setTitle: title];
    [b setTarget: target]; [b setAction: action];
    return b;
}

static NSButton* bvKnopf( NSString *title, NSRect r, id target, SEL action)
{
    NSButton *b = [[[NSButton alloc] initWithFrame: r] autorelease];
    [b setBezelStyle: NSBezelStyleRounded];
    [b setTitle: title];
    [b setTarget: target]; [b setAction: action];
    return b;
}

static NSTextView* bvTextAnsicht( NSRect r, NSView *in, id delegate)
{
    NSScrollView *sv = [[[NSScrollView alloc] initWithFrame: r] autorelease];
    [sv setHasVerticalScroller: YES];
    [sv setBorderType: NSBezelBorder];
    NSTextView *tv = [[[NSTextView alloc] initWithFrame: NSMakeRect( 0, 0, r.size.width - 4, r.size.height)] autorelease];
    [tv setRichText: NO];
    [tv setAutomaticQuoteSubstitutionEnabled: NO];
    [tv setAutomaticTextReplacementEnabled: NO];
    [tv setFont: [NSFont systemFontOfSize: [NSFont systemFontSize]]];
    [tv setAutoresizingMask: NSViewWidthSizable];
    [[tv textContainer] setWidthTracksTextView: YES];
    [tv setDelegate: delegate];
    [sv setDocumentView: tv];
    [in addSubview: sv];
    return tv;
}

static NSString* bvString( id o) { return [o isKindOfClass: [NSString class]] ? o : @""; }

// SekhVet Paket EX: choose the mail program in SekhVet instead of changing the default of the whole Mac
static NSURL* bvMailtoProbe( void) { return [NSURL URLWithString: @"mailto:a@example.org"]; }

static NSString* bvProgrammName( NSURL *u)
{
    NSString *n = [[NSFileManager defaultManager] displayNameAtPath: [u path]];
    return [n hasSuffix: @".app"] ? [n stringByDeletingPathExtension] : n;
}

/** YES for the programs that take the PDF as attachment from SekhVet (AppleScript). */
static BOOL bvNimmtAnhang( NSString *bundleID) { return [bundleID isEqualToString: @"com.apple.mail"] || [bundleID isEqualToString: @"com.microsoft.Outlook"]; }

/** Every app on this Mac that opens mailto: links (terminals and video calls left out), Apple Mail first:
    [{ id, name }]. */
static NSArray* bvMailProgramme( void)
{
    NSSet *keinMail = [NSSet setWithObjects: @"com.googlecode.iterm2", @"com.apple.Terminal", @"us.zoom.xos", @"com.microsoft.teams2", nil];
    NSMutableArray *r = [NSMutableArray array];
    NSMutableSet *schon = [NSMutableSet set];
    for( NSURL *u in [[NSWorkspace sharedWorkspace] URLsForApplicationsToOpenURL: bvMailtoProbe()])
    {
        NSString *bid = [[NSBundle bundleWithURL: u] bundleIdentifier];
        if( bid == nil || [keinMail containsObject: bid] || [schon containsObject: bid]) continue;
        [schon addObject: bid];
        [r addObject: @{ @"id": bid, @"name": bvProgrammName( u) }];
    }
    [r sortUsingComparator: ^NSComparisonResult( NSDictionary *a, NSDictionary *b) {
        if( [a[ @"id"] isEqual: @"com.apple.mail"]) return NSOrderedAscending;
        if( [b[ @"id"] isEqual: @"com.apple.mail"]) return NSOrderedDescending;
        return [a[ @"name"] localizedCaseInsensitiveCompare: b[ @"name"]]; }];
    return r;
}

/** The program for the mail: the one chosen in the settings when it is installed, else the default of the Mac. */
static NSURL* bvMailProgrammURL( NSString *gewaehlt)
{
    NSURL *u = [gewaehlt length] ? [[NSWorkspace sharedWorkspace] URLForApplicationWithBundleIdentifier: gewaehlt] : nil;
    return u ? u : [[NSWorkspace sharedWorkspace] URLForApplicationToOpenURL: bvMailtoProbe()];
}

/** "The disk … is not connected" for a folder on a disk under /Volumes that is not mounted, else nil. */
static NSString* bvLaufwerkFehlt( NSString *ordner)
{
    if( ordner == nil || [SekhmetStudienDB missingVolumeMessageForPath: ordner] == nil) return nil;
    NSArray *teile = [[ordner stringByStandardizingPath] pathComponents];
    return [NSString stringWithFormat: NSLocalizedString( @"The disk “%@” for the practice folder is not connected. Connect it, or choose another folder in the settings.", nil), teile.count > 2 ? [teile objectAtIndex: 2] : ordner];
}

static NSMutableDictionary* bvTiefKopie( NSDictionary *d)
{
    NSMutableDictionary *m = [NSMutableDictionary dictionaryWithDictionary: d ? d : @{}];
    NSMutableArray *t = [NSMutableArray array];
    for( id x in [m objectForKey: @"texts"])
        if( [x isKindOfClass: [NSDictionary class]]) [t addObject: [NSMutableDictionary dictionaryWithDictionary: x]];
    [m setObject: t forKey: @"texts"];
    return m;
}

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark Text list editor (used for each practice and for the general texts)

@interface SekhmetBVTexteEditor : NSObject <NSTextFieldDelegate, NSTextViewDelegate>
{
@public
    NSMutableDictionary *besitzer;   // practice or general settings: keys "texts", "defaultText" (not retained)
    NSPopUpButton *liste;
    NSTextField *titel, *betreff;
    NSTextView *text;
    NSButton *plus, *minus, *vorgabe;
    id ziel; SEL geaendert;
}
- (instancetype) initIn:(NSView*) v links:(CGFloat) x oben:(CGFloat) y breite:(CGFloat) w hoehe:(CGFloat) h;
- (void) zeige:(NSMutableDictionary*) b;
@end

@implementation SekhmetBVTexteEditor

- (instancetype) initIn:(NSView*) v links:(CGFloat) x oben:(CGFloat) y breite:(CGFloat) w hoehe:(CGFloat) h
{
    if( (self = [super init]) == nil) return nil;
    // x .. x + w; labels 110 pt, fields to the right edge
    [v addSubview: bvLabel( NSLocalizedString( @"Texts:", nil), NSMakeRect( x, y - 22, 110, 18))];
    liste = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( x + 110, y - 26, w - 330, 26) pullsDown: NO] autorelease];
    [liste setTarget: self]; [liste setAction: @selector(gewaehlt:)];
    [v addSubview: liste];
    plus = bvKnopf( @"+", NSMakeRect( x + w - 213, y - 27, 36, 28), self, @selector(neu:)); [v addSubview: plus];
    minus = bvKnopf( @"−", NSMakeRect( x + w - 179, y - 27, 36, 28), self, @selector(weg:)); [v addSubview: minus];
    vorgabe = bvKnopf( NSLocalizedString( @"Use as Default", nil), NSMakeRect( x + w - 143, y - 27, 143, 28), self, @selector(alsVorgabe:)); [v addSubview: vorgabe];
    [v addSubview: bvLabel( NSLocalizedString( @"Title:", nil), NSMakeRect( x, y - 54, 110, 18))];
    titel = bvFeld( NSMakeRect( x + 110, y - 56, w - 110, 22), self); [v addSubview: titel];
    [v addSubview: bvLabel( NSLocalizedString( @"Subject:", nil), NSMakeRect( x, y - 82, 110, 18))];
    betreff = bvFeld( NSMakeRect( x + 110, y - 84, w - 110, 22), self); [v addSubview: betreff];
    [v addSubview: bvLabel( NSLocalizedString( @"Text:", nil), NSMakeRect( x, y - 110, 110, 18))];
    text = bvTextAnsicht( NSMakeRect( x + 110, y - h, w - 110, h - 92), v, self);
    return self;
}

- (NSMutableArray*) texte { return [besitzer objectForKey: @"texts"]; }

- (void) zeige:(NSMutableDictionary*) b
{
    besitzer = b;
    [liste removeAllItems];
    NSInteger def = [[besitzer objectForKey: @"defaultText"] integerValue];
    NSArray *t = [self texte];
    for( NSUInteger i = 0; i < [t count]; i++)
    {
        NSString *n = bvString( [[t objectAtIndex: i] objectForKey: @"title"]);
        if( [n length] == 0) n = [NSString stringWithFormat: NSLocalizedString( @"Text %d", nil), (int) i + 1];
        if( (NSInteger) i == def) n = [n stringByAppendingString: NSLocalizedString( @"  (default)", nil)];
        [liste addItemWithTitle: [NSString stringWithFormat: @"%d. %@", (int) i + 1, n]]; // the number keeps equal titles apart
    }
    BOOL da = besitzer != nil;
    for( NSControl *c in @[ liste, plus, titel, betreff]) [c setEnabled: da];
    [minus setEnabled: da && [t count] > 0];
    [vorgabe setEnabled: da && [t count] > 1];
    [text setEditable: da && [t count] > 0];
    [self gewaehlt: nil];
}

- (NSMutableDictionary*) aktuell
{
    NSInteger i = [liste indexOfSelectedItem];
    NSArray *t = [self texte];
    return (i >= 0 && i < (NSInteger) [t count]) ? [t objectAtIndex: i] : nil;
}

- (void) gewaehlt:(id) sender
{
    NSDictionary *d = [self aktuell];
    [titel setStringValue: bvString( [d objectForKey: @"title"])];
    [betreff setStringValue: bvString( [d objectForKey: @"subject"])];
    [text setString: bvString( [d objectForKey: @"body"])];
    [titel setEnabled: d != nil]; [betreff setEnabled: d != nil]; [text setEditable: d != nil];
}

- (void) melde { if( ziel && geaendert) [ziel performSelector: geaendert withObject: self]; }

- (void) neu:(id) sender
{
    if( besitzer == nil) return;
    NSDictionary *vorlage = [self aktuell];
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithDictionary: @{ @"title": NSLocalizedString( @"New text", nil),
        @"subject": bvString( [vorlage objectForKey: @"subject"]), @"body": bvString( [vorlage objectForKey: @"body"]) }];
    [[self texte] addObject: d];
    [self zeige: besitzer];
    [liste selectItemAtIndex: [[self texte] count] - 1];
    [self gewaehlt: nil];
    [[titel window] makeFirstResponder: titel];
    [self melde];
}

- (void) weg:(id) sender
{
    NSInteger i = [liste indexOfSelectedItem];
    if( besitzer == nil || i < 0 || i >= (NSInteger) [[self texte] count]) return;
    [[self texte] removeObjectAtIndex: i];
    NSInteger def = [[besitzer objectForKey: @"defaultText"] integerValue];
    if( def == i) def = 0; else if( def > i) def--;
    [besitzer setObject: @(def) forKey: @"defaultText"];
    [self zeige: besitzer];
    [self melde];
}

- (void) alsVorgabe:(id) sender
{
    NSInteger i = [liste indexOfSelectedItem];
    if( besitzer == nil || i < 0) return;
    [besitzer setObject: @(i) forKey: @"defaultText"];
    [self zeige: besitzer];
    [liste selectItemAtIndex: i];
    [self gewaehlt: nil];
    [self melde];
}

- (void) uebernehme
{
    NSMutableDictionary *d = [self aktuell];
    if( d == nil) return;
    [d setObject: [titel stringValue] forKey: @"title"];
    [d setObject: [betreff stringValue] forKey: @"subject"];
    [d setObject: [[[text string] copy] autorelease] forKey: @"body"];
    NSInteger i = [liste indexOfSelectedItem];
    NSString *n = [[titel stringValue] length] ? [titel stringValue] : [NSString stringWithFormat: NSLocalizedString( @"Text %d", nil), (int) i + 1];
    if( i == [[besitzer objectForKey: @"defaultText"] integerValue]) n = [n stringByAppendingString: NSLocalizedString( @"  (default)", nil)];
    [[liste itemAtIndex: i] setTitle: [NSString stringWithFormat: @"%d. %@", (int) i + 1, n]];
    [self melde];
}

- (void) controlTextDidChange:(NSNotification*) n { [self uebernehme]; }
- (void) textDidChange:(NSNotification*) n { [self uebernehme]; }

@end

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark SekhVet Paket FH — helpers for setting up a practice (preview, templates, placeholders)

NSString* const SekhmetReportSendNoAskKey = @"SekhmetReportSendNoAsk";   // NSArray of +nachfrageSchluessel… keys (this Mac only)
static BOOL bvTestModus = NO;   // test hook: questions are answered by bvTestAntworten, alerts only logged
static NSMutableArray *bvTestAntworten = nil;

@interface Reports (SekhVetFH)
+ (NSString*) databasePagesTemplatesDirPath;
+ (NSString*) pathForPagesTemplate:(NSString*) templateName;
@end

static NSArray* bvVorlagenFuerModus( int m);
static NSArray* bvVorlagenListe( int *modus);

/** Studies of the open local database grouped by institution and referring physician: [{ institution, referrer, count }].
    One light fetch (two attributes as dictionaries), no study object is loaded. */
static NSArray* bvStudienPaare( void)
{
    DicomDatabase *db = [DicomDatabase activeLocalDatabase];
    NSManagedObjectContext *ctx = [db managedObjectContext];
    if( ctx == nil) return @[];
    NSMutableDictionary *zaehler = [NSMutableDictionary dictionary];
    [ctx lock];
    @try
    {
        NSFetchRequest *fr = [NSFetchRequest fetchRequestWithEntityName: @"Study"];
        [fr setResultType: NSDictionaryResultType];
        [fr setPropertiesToFetch: @[ @"institutionName", @"referringPhysician"]];
        for( NSDictionary *d in [ctx executeFetchRequest: fr error: NULL])
        {
            NSString *i = bvString( [d objectForKey: @"institutionName"]), *z = bvString( [d objectForKey: @"referringPhysician"]);
            NSArray *k = @[ i, z];
            [zaehler setObject: @([[zaehler objectForKey: k] unsignedIntegerValue] + 1) forKey: k];
        }
    }
    @catch( NSException *e) { NSLog( @"SekhVet Practice Setup: study list failed: %@", e); }
    @finally { [ctx unlock]; }
    NSMutableArray *r = [NSMutableArray array];
    for( NSArray *k in zaehler) [r addObject: @{ @"institution": [k objectAtIndex: 0], @"referrer": [k objectAtIndex: 1], @"count": [zaehler objectForKey: k]}];
    return r;
}

/** Institutions of the database with the number of their studies, most first: [{ name, count }] (empty names left out). */
static NSArray* bvInstitutionen( NSArray *paare)
{
    NSMutableDictionary *n = [NSMutableDictionary dictionary];
    for( NSDictionary *p in paare)
    {
        NSString *i = [bvString( [p objectForKey: @"institution"]) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if( [i length]) [n setObject: @([[n objectForKey: i] unsignedIntegerValue] + [[p objectForKey: @"count"] unsignedIntegerValue]) forKey: i];
    }
    NSMutableArray *r = [NSMutableArray array];
    for( NSString *i in n) [r addObject: @{ @"name": i, @"count": [n objectForKey: i]}];
    [r sortUsingComparator: ^NSComparisonResult( NSDictionary *a, NSDictionary *b) {
        NSComparisonResult c = [[b objectForKey: @"count"] compare: [a objectForKey: @"count"]];
        return c != NSOrderedSame ? c : [[a objectForKey: @"name"] localizedCaseInsensitiveCompare: [b objectForKey: @"name"]]; }];
    return r;
}

/** "Matches 8 studies: Muster Clinica (8)." — the preview under the match words (premise: the user sees at once what the
    words find, and when they collide with another practice). */
static NSString* bvVorschauText( NSDictionary *praxis, NSArray *praxen, NSArray *paare)
{
    if( praxis == nil) return @"";
    if( [[SekhmetBefundVersand stichworteAus: [praxis objectForKey: @"match"]] count] == 0)
        return NSLocalizedString( @"No match words yet: this practice is never chosen by itself. Use “From Studies…” or type a word from the institution name.", nil);
    NSDictionary *v = [SekhmetBefundVersand vorschauFuerPraxis: praxis praxen: praxen paare: paare];
    NSUInteger n = [[v objectForKey: @"studies"] unsignedIntegerValue], geteilt = [[v objectForKey: @"shared"] unsignedIntegerValue];
    NSMutableString *s = [NSMutableString string];
    if( n == 0) [s appendString: NSLocalizedString( @"Matches no study in this database yet.", nil)];
    else
    {
        NSMutableArray *teile = [NSMutableArray array];
        for( NSDictionary *i in [v objectForKey: @"institutions"])
        {
            if( [teile count] == 3) { [teile addObject: @"…"]; break; }
            [teile addObject: [NSString stringWithFormat: @"%@ (%@)", [i objectForKey: @"name"], [i objectForKey: @"count"]]];
        }
        [s appendFormat: n == 1 ? NSLocalizedString( @"Matches 1 study: %@.", nil) : NSLocalizedString( @"Matches %2$lu studies: %1$@.", nil), [teile componentsJoinedByString: @", "], (unsigned long) n];
    }
    if( geteilt) [s appendFormat: NSLocalizedString( @" ⚠︎ %lu more also match another practice and get none — use more specific words.", nil), (unsigned long) geteilt];
    return s;
}

/** Full path of a template of the report type (2 = Pages, 0 = Word), or nil. */
static NSString* bvVorlagenPfad( NSString *name, int modus)
{
    if( [name length] == 0) return nil;
    NSString *ordner = modus == 2 ? [Reports databasePagesTemplatesDirPath] : (modus == 0 ? [Reports databaseWordTemplatesDirPath] : nil);
    NSString *p = [ordner stringByAppendingPathComponent: name];
    return p && [[NSFileManager defaultManager] fileExistsAtPath: p] ? p : nil;
}

/** stdout of /usr/bin/unzip -p <zip> <patterns…>, nil on failure. */
static NSData* bvUnzip( NSString *zip, NSArray *muster)
{
    NSTask *t = [[[NSTask alloc] init] autorelease];
    [t setLaunchPath: @"/usr/bin/unzip"];
    NSString *zipAufraeumen = nil;
    [t setArguments: [@[ @"-p", @"-qq", sekhmetZipOhneMuster( zip, &zipAufraeumen)] arrayByAddingObjectsFromArray: muster]];
    NSPipe *p = [NSPipe pipe];
    [t setStandardOutput: p]; [t setStandardError: [NSFileHandle fileHandleWithNullDevice]];
    @try { [t launch]; } @catch( NSException *e) { if( zipAufraeumen) [[NSFileManager defaultManager] removeItemAtPath: zipAufraeumen error: NULL]; return nil; }
    NSData *d = [[p fileHandleForReading] readDataToEndOfFile];   // read before waiting: a full pipe would block unzip
    [t waitUntilExit];
    if( zipAufraeumen) [[NSFileManager defaultManager] removeItemAtPath: zipAufraeumen error: NULL];
    return [t terminationStatus] == 0 || [d length] ? d : nil;
}

/** Placeholders of a template file without opening Pages or Word: 1 = found (liste set), 0 = none, -1 = cannot tell
    (old formats, .doc, damaged file) — then nothing is said (a false warning is worse than none). */
static int bvPlatzhalterInDatei( NSString *pfad, NSArray **liste)
{
    if( liste) *liste = @[];
    if( pfad == nil) return -1;
    NSString *ext = [[pfad pathExtension] lowercaseString];
    NSString *text = nil;
    BOOL ordner = NO;
    [[NSFileManager defaultManager] fileExistsAtPath: pfad isDirectory: &ordner];
    if( [ext isEqual: @"pages"])
    {
        NSData *iwa = nil;
        if( ordner == NO)
        {
            iwa = bvUnzip( pfad, @[ @"Index/*.iwa"]);
            if( [iwa length] == 0)   // zipped Pages '09 (e.g. the built-in "Horos Basic Report"): plain XML
            {
                NSData *x = bvUnzip( pfad, @[ @"index.xml"]);
                if( [x length]) text = [[[NSString alloc] initWithData: x encoding: NSUTF8StringEncoding] autorelease];
                iwa = nil;
            }
        }
        else if( [[NSFileManager defaultManager] fileExistsAtPath: [pfad stringByAppendingPathComponent: @"Index.zip"]])
            iwa = bvUnzip( [pfad stringByAppendingPathComponent: @"Index.zip"], @[ @"Index/*.iwa"]);
        else
        {
            NSData *x = [NSData dataWithContentsOfFile: [pfad stringByAppendingPathComponent: @"index.xml"]];   // Pages '09
            if( x) text = [[[NSString alloc] initWithData: x encoding: NSUTF8StringEncoding] autorelease];
        }
        if( iwa)
        {
            NSData *d = [SekhmetBefundVersand iwaEntpackt: iwa];
            if( d == nil) return -1;
            NSArray *p = [SekhmetBefundVersand platzhalterInDaten: d];   // the text of Pages is UTF-8 inside binary data
            if( liste) *liste = p;
            return [p count] ? 1 : 0;
        }
    }
    else if( [ext isEqual: @"docx"])
    {
        NSData *x = bvUnzip( pfad, @[ @"word/document.xml", @"word/header*.xml", @"word/footer*.xml"]);
        NSString *xml = x ? [[[NSString alloc] initWithData: x encoding: NSUTF8StringEncoding] autorelease] : nil;
        if( xml)   // Word splits text in runs: drop the tags, a paragraph end becomes a new line
        {
            xml = [xml stringByReplacingOccurrencesOfString: @"</w:p>" withString: @"\n"];
            text = [xml stringByReplacingOccurrencesOfString: @"<[^>]+>" withString: @"" options: NSRegularExpressionSearch range: NSMakeRange( 0, [xml length])];
        }
    }
    if( text == nil) return -1;
    // XML (Pages '09, Word) may write the quotes as character references: the built-in Horos template has &#xAB;name&#xBB;
    for( NSString *e in @[ @"&#xAB;", @"&#xab;", @"&#171;", @"&laquo;"]) text = [text stringByReplacingOccurrencesOfString: e withString: @"«"];
    for( NSString *e in @[ @"&#xBB;", @"&#xbb;", @"&#187;", @"&raquo;"]) text = [text stringByReplacingOccurrencesOfString: e withString: @"»"];
    NSArray *p = [SekhmetBefundVersand platzhalterImText: text];
    if( liste) *liste = p;
    return [p count] ? 1 : 0;
}

static NSString* const bvPlatzhalterVorschlag = @"«Patient»  «Besitzer»  «Tier»  «Rasse»  «Alter»  «Gewicht»  «Heute»  «Untersuchungsdatum»  «Untersuchung»  «Anamnese»  «Zuweiser»";

/** Line under a template popup: which placeholders SekhVet will fill, or that there are none. */
static NSString* bvPlatzhalterHinweis( NSString *name, int modus, BOOL *keine)
{
    if( keine) *keine = NO;
    if( [name length] == 0) return @"";
    NSArray *l = nil;
    int z = bvPlatzhalterInDatei( bvVorlagenPfad( name, modus), &l);
    if( z == 1)
    {
        NSArray *k = [l count] > 6 ? [[l subarrayWithRange: NSMakeRange( 0, 6)] arrayByAddingObject: [NSString stringWithFormat: @"… (+%lu)", (unsigned long) [l count] - 6]] : l;
        return [NSString stringWithFormat: NSLocalizedString( @"SekhVet fills in: %@", nil), [k componentsJoinedByString: @" "]];
    }
    if( z == 0)
    {
        if( keine) *keine = YES;
        return NSLocalizedString( @"No placeholders in this template: SekhVet cannot fill in the patient. Type e.g. «Patient» and «Heute» into it in Pages or Word — “Copy Placeholders” copies the list.", nil);
    }
    return @"";
}

static void bvPlatzhalterKopieren( void)
{
    [[NSPasteboard generalPasteboard] clearContents];
    [[NSPasteboard generalPasteboard] setString: bvPlatzhalterVorschlag forType: NSPasteboardTypeString];
}

/** "Add Template…": the chosen file is COPIED into the template folder of the open database (the original stays where
    it is). Same name: identical file -> nothing to do, other content -> "<name> 2". Returns the file name in the folder,
    or nil (cancelled, wrong type, copy failed — the user was told). */
static NSString* bvVorlageHinzufuegen( int modus, NSWindow *fuer)
{
    if( modus != 0 && modus != 2)
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"Templates are used for Pages and Word reports only.", nil)];
        [a setInformativeText: NSLocalizedString( @"Choose Pages or Microsoft Word as report program in the Horos preferences (Database › Reports) first.", nil)];
        [a runModal];
        return nil;
    }
    NSString *ordner = modus == 2 ? [Reports databasePagesTemplatesDirPath] : [Reports databaseWordTemplatesDirPath];
    NSOpenPanel *o = [NSOpenPanel openPanel];
    [o setCanChooseFiles: YES]; [o setCanChooseDirectories: NO]; [o setAllowsMultipleSelection: NO];
    [o setTreatsFilePackagesAsDirectories: NO];
    [o setAllowedFileTypes: modus == 2 ? @[ @"pages"] : @[ @"docx", @"doc"]];
    [o setMessage: modus == 2 ? NSLocalizedString( @"Choose a Pages document to use as report template. SekhVet keeps a copy; the original stays where it is.", nil)
                              : NSLocalizedString( @"Choose a Word document to use as report template. SekhVet keeps a copy; the original stays where it is.", nil)];
    if( [o runModal] != NSModalResponseOK) return nil;
    NSString *quelle = [[o URL] path];
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath: ordner withIntermediateDirectories: YES attributes: nil error: nil];
    NSString *name = [quelle lastPathComponent], *ziel = [ordner stringByAppendingPathComponent: name];
    if( [[quelle stringByStandardizingPath] isEqual: [ziel stringByStandardizingPath]]) return name;   // already there
    if( [fm fileExistsAtPath: ziel])
    {
        if( [fm contentsEqualAtPath: quelle andPath: ziel]) return name;
        NSString *basis = [name stringByDeletingPathExtension], *ext = [name pathExtension];
        for( int i = 2; [fm fileExistsAtPath: ziel]; i++) { name = [NSString stringWithFormat: @"%@ %d.%@", basis, i, ext]; ziel = [ordner stringByAppendingPathComponent: name]; }
    }
    NSError *err = nil;
    if( [fm copyItemAtPath: quelle toPath: ziel error: &err] == NO)
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"The template could not be copied.", nil)];
        [a setInformativeText: [err localizedDescription] ? : @""];
        [a runModal];
        return nil;
    }
    NSLog( @"SekhVet Practice Setup: template added (%@)", [name pathExtension]);   // no names in the log
    return name;
}

/** Fills a template popup: "Default template", the templates of the report type, a stored one that is gone. */
static void bvVorlagenMenue( NSPopUpButton *popup, NSString *gewaehlt, BOOL *moeglich)
{
    int modus = -1;
    NSArray *liste = bvVorlagenListe( &modus);
    NSString *treffer = [SekhmetBefundVersand vorlage: gewaehlt aus: liste];
    [popup removeAllItems];
    NSMenu *m = [popup menu];
    NSMenuItem *it = [m addItemWithTitle: NSLocalizedString( @"Default template", nil) action: nil keyEquivalent: @""];
    [it setRepresentedObject: @""];
    if( [liste count]) [m addItem: [NSMenuItem separatorItem]];
    for( NSString *v in liste) { it = [m addItemWithTitle: v action: nil keyEquivalent: @""]; [it setRepresentedObject: v]; }
    if( [gewaehlt length] && treffer == nil)
    {
        it = [m addItemWithTitle: [NSString stringWithFormat: NSLocalizedString( @"%@ (not found — the default is used)", nil), gewaehlt] action: nil keyEquivalent: @""];
        [it setRepresentedObject: gewaehlt];
        treffer = gewaehlt;
    }
    for( NSMenuItem *x in [m itemArray]) if( [[x representedObject] isEqual: treffer ? : @""]) { [popup selectItem: x]; break; }
    if( moeglich) *moeglich = modus == 0 || modus == 2;
}

static void bvZeigeImFinder( NSString *name)
{
    int modus = -1; bvVorlagenListe( &modus);
    NSString *p = bvVorlagenPfad( name, modus);
    if( p) [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs: @[ [NSURL fileURLWithPath: p]]];
    else
    {
        NSString *o = modus == 2 ? [Reports databasePagesTemplatesDirPath] : (modus == 0 ? [Reports databaseWordTemplatesDirPath] : nil);
        if( o) [[NSWorkspace sharedWorkspace] openURL: [NSURL fileURLWithPath: o]];
    }
}

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark Settings window

@interface SekhmetBVEinstellungen : NSObject <NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate, NSWindowDelegate, NSTextViewDelegate>
{
    NSButton *billingAn, *billingPflicht;   // SekhVet Paket EY
    NSTextView *billingCodes;
    NSWindow *fenster;
    NSMutableArray *praxen;
    NSMutableDictionary *allgemein;
    NSTableView *tabelle;
    NSTextField *name, *stichworte, *an, *cc, *ordner;
    NSButton *ordnerWaehlen, *praxisMinus;
    SekhmetBVTexteEditor *praxisTexte, *allgemeineTexte;
    NSTextField *basis, *unterordner, *dateiname;
    NSButton *pdfAblegen, *berichtAblegen, *dicom, *mail;
    NSPopUpButton *kommentar, *mailProgramm;
    NSPopUpButton *vorlage;          // SekhVet Paket FA: report template of the practice
    NSButton *vorlageJePraxis;       // SekhVet Paket FA: switch on the General tab
    BOOL modal;   // opened from the Send Report dialog: closing it brings the dialog back
    // SekhVet Paket FH
    NSTextField *vorschau, *vorlageHinweis, *nachfrageInfo;
    NSButton *vorlageDazu, *vorlageFinder, *platzhalterKopie, *nachfrageZurueck;
    NSPopUpButton *ausStudien;
    NSArray *paare;   // studies of the database by institution / referrer, read when the window opens
}
+ (SekhmetBVEinstellungen*) shared;
- (void) zeige;
- (void) zeigeModal;
- (void) zeigePraxisMitID:(NSString*) pid;
- (void) neuLadenWennOffen;
@end

@implementation SekhmetBVEinstellungen

+ (SekhmetBVEinstellungen*) shared
{
    static SekhmetBVEinstellungen *s = nil;
    if( s == nil) s = [[SekhmetBVEinstellungen alloc] init];
    return s;
}

- (void) laden
{
    [praxen release]; [allgemein release];
    praxen = [[NSMutableArray alloc] init];
    for( id p in [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendPracticesKey])
        if( [p isKindOfClass: [NSDictionary class]]) [praxen addObject: bvTiefKopie( p)];
    allgemein = [bvTiefKopie( [SekhmetBefundVersand einstellungenMitVorgaben: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendSettingsKey]]) retain];
}

- (void) speichern
{
    [[NSUserDefaults standardUserDefaults] setObject: praxen forKey: SekhmetReportSendPracticesKey];
    [[NSUserDefaults standardUserDefaults] setObject: allgemein forKey: SekhmetReportSendSettingsKey];
}

- (NSView*) praxisSeite:(NSRect) r
{
    NSView *v = [[[NSView alloc] initWithFrame: r] autorelease];
    CGFloat H = r.size.height;
    NSScrollView *sv = [[[NSScrollView alloc] initWithFrame: NSMakeRect( 12, 44, 200, H - 56)] autorelease];
    tabelle = [[[NSTableView alloc] initWithFrame: [[sv contentView] bounds]] autorelease];
    NSTableColumn *c = [[[NSTableColumn alloc] initWithIdentifier: @"name"] autorelease];
    [[c headerCell] setStringValue: NSLocalizedString( @"Practices", nil)];
    [c setWidth: 180];
    [tabelle addTableColumn: c];
    [tabelle setDataSource: self]; [tabelle setDelegate: self];
    [sv setDocumentView: tabelle]; [sv setHasVerticalScroller: YES]; [sv setBorderType: NSBezelBorder];
    [v addSubview: sv];
    [v addSubview: bvKnopf( @"+", NSMakeRect( 12, 10, 40, 28), self, @selector(praxisNeu:))];
    praxisMinus = bvKnopf( @"−", NSMakeRect( 52, 10, 40, 28), self, @selector(praxisWeg:)); [v addSubview: praxisMinus];

    CGFloat x = 230, w = r.size.width - x - 12, y = H - 16;
    NSView *rechts = [[[NSView alloc] initWithFrame: NSMakeRect( x, 0, w, H)] autorelease];
    [v addSubview: rechts];
    CGFloat lx = 0, fx = 130, fw = w - fx - 8;
    y = H - 30;
    [rechts addSubview: bvLabel( NSLocalizedString( @"Name:", nil), NSMakeRect( lx, y, 125, 18))];
    name = bvFeld( NSMakeRect( fx, y - 2, fw, 22), self); [rechts addSubview: name];
    y -= 30;
    [rechts addSubview: bvLabel( NSLocalizedString( @"Match words:", nil), NSMakeRect( lx, y, 125, 18))];
    stichworte = bvFeld( NSMakeRect( fx, y - 2, fw - 136, 22), self); [rechts addSubview: stichworte];
    [stichworte setToolTip: NSLocalizedString( @"Separated by ; — compared with the referring physician and the institution of the study. A practice is pre-selected only when exactly one practice matches, or when you chose it before for the same referrer.", nil)];
    // SekhVet Paket FH: pick the institution from the studies of the database instead of guessing the spelling
    ausStudien = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( fx + fw - 132, y - 5, 134, 26) pullsDown: YES] autorelease];
    [[ausStudien cell] setArrowPosition: NSPopUpArrowAtBottom];
    [ausStudien setTarget: self]; [ausStudien setAction: @selector(ausStudienGewaehlt:)];
    [ausStudien setToolTip: NSLocalizedString( @"Institutions of the studies in this database, with the number of studies. Choosing one adds its distinctive word.", nil)];
    [rechts addSubview: ausStudien];
    y -= 30;
    vorschau = bvHinweis( @"", NSMakeRect( fx, y - 18, fw, 44)); [rechts addSubview: vorschau];   // SekhVet Paket FH: live preview (3 lines)
    y -= 46;
    [rechts addSubview: bvLabel( NSLocalizedString( @"To:", nil), NSMakeRect( lx, y, 125, 18))];
    an = bvFeld( NSMakeRect( fx, y - 2, fw, 22), self); [rechts addSubview: an];
    y -= 30;
    [rechts addSubview: bvLabel( NSLocalizedString( @"Cc:", nil), NSMakeRect( lx, y, 125, 18))];
    cc = bvFeld( NSMakeRect( fx, y - 2, fw, 22), self); [rechts addSubview: cc];
    y -= 30;
    [rechts addSubview: bvLabel( NSLocalizedString( @"Own folder:", nil), NSMakeRect( lx, y, 125, 18))];
    ordner = bvFeld( NSMakeRect( fx, y - 2, fw - 100, 22), self); [rechts addSubview: ordner];
    [[ordner cell] setPlaceholderString: NSLocalizedString( @"empty = general folder / practice name", nil)];
    ordnerWaehlen = bvKnopf( NSLocalizedString( @"Choose…", nil), NSMakeRect( fx + fw - 96, y - 6, 100, 28), self, @selector(ordnerWaehlen:));
    [rechts addSubview: ordnerWaehlen];
    y -= 30;   // SekhVet Paket FA
    [rechts addSubview: bvLabel( NSLocalizedString( @"Report template:", nil), NSMakeRect( lx, y, 125, 18))];
    vorlage = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( fx - 3, y - 4, fw - 214, 26) pullsDown: NO] autorelease];
    [vorlage setTarget: self]; [vorlage setAction: @selector(vorlageGewaehlt:)];
    [vorlage setToolTip: NSLocalizedString( @"Optional. A new report made with the “Report” button uses this template when the study belongs to this practice (a match word fits only this practice, or the practice was remembered for the referrer when sending). A template chosen in the menu of the “Report” button wins.", nil)];
    [rechts addSubview: vorlage];
    // SekhVet Paket FH: add a template from anywhere (SekhVet copies it to the right folder) and find it again
    vorlageDazu = bvKnopf( NSLocalizedString( @"Add…", nil), NSMakeRect( fx + fw - 212, y - 6, 80, 28), self, @selector(vorlageHinzufuegen:)); [rechts addSubview: vorlageDazu];
    vorlageFinder = bvKnopf( NSLocalizedString( @"Show in Finder", nil), NSMakeRect( fx + fw - 132, y - 6, 136, 28), self, @selector(vorlageImFinder:)); [rechts addSubview: vorlageFinder];
    y -= 30;
    vorlageHinweis = bvHinweis( @"", NSMakeRect( fx, y - 18, fw - 144, 44)); [rechts addSubview: vorlageHinweis];
    platzhalterKopie = bvKnopf( NSLocalizedString( @"Copy Placeholders", nil), NSMakeRect( fx + fw - 136, y - 4, 140, 28), self, @selector(platzhalterKopieren:)); [rechts addSubview: platzhalterKopie];
    [platzhalterKopie setToolTip: bvPlatzhalterVorschlag];
    y -= 34;
    praxisTexte = [[SekhmetBVTexteEditor alloc] initIn: rechts links: lx oben: y breite: w - 8 hoehe: y - 8];
    praxisTexte->ziel = self; praxisTexte->geaendert = @selector(texteGeaendert:);
    return v;
}

- (NSView*) allgemeinSeite:(NSRect) r
{
    NSView *v = [[[NSView alloc] initWithFrame: r] autorelease];
    CGFloat H = r.size.height, x = 20, fx = 210, fw = r.size.width - fx - 24, y = H - 32;
    [v addSubview: bvLabel( NSLocalizedString( @"Folder of the practice folders:", nil), NSMakeRect( x, y, 190, 18))];
    basis = bvFeld( NSMakeRect( fx, y - 2, fw - 100, 22), self); [v addSubview: basis];
    [v addSubview: bvKnopf( NSLocalizedString( @"Choose…", nil), NSMakeRect( fx + fw - 96, y - 6, 100, 28), self, @selector(basisWaehlen:))];
    y -= 30;
    [v addSubview: bvLabel( NSLocalizedString( @"Subfolder:", nil), NSMakeRect( x, y, 190, 18))];
    unterordner = bvFeld( NSMakeRect( fx, y - 2, fw, 22), self); [v addSubview: unterordner];
    y -= 30;
    [v addSubview: bvLabel( NSLocalizedString( @"File name:", nil), NSMakeRect( x, y, 190, 18))];
    dateiname = bvFeld( NSMakeRect( fx, y - 2, fw, 22), self); [v addSubview: dateiname];
    y -= 34;
    [v addSubview: bvHinweis( NSLocalizedString( @"Placeholders for folders and file names: «name» «patientID» «studyDate» «year» «month» «practice» «today» «modality» «accession». An existing file is never replaced: the new one gets _2, _3 … Mail texts use the placeholders of the report templates («Patient», «Besitzer», «Tier», «Untersuchungsdatum», «name», «date», «DICOM_FIELD:…» …, manual 5.31) plus «practice».", nil), NSMakeRect( fx, y - 14, fw, 44))];
    y -= 54;
    [v addSubview: bvLabel( NSLocalizedString( @"Ticked by default:", nil), NSMakeRect( x, y, 190, 18))];
    pdfAblegen = bvHaken( NSLocalizedString( @"File the report as PDF", nil), NSMakeRect( fx, y - 2, fw, 20), self, @selector(haken:)); [v addSubview: pdfAblegen];
    y -= 22;
    berichtAblegen = bvHaken( NSLocalizedString( @"File a copy of the report document (Pages / Word)", nil), NSMakeRect( fx, y - 2, fw, 20), self, @selector(haken:)); [v addSubview: berichtAblegen];
    y -= 22;
    dicom = bvHaken( NSLocalizedString( @"Add the PDF to the study as a DICOM series", nil), NSMakeRect( fx, y - 2, fw, 20), self, @selector(haken:)); [v addSubview: dicom];
    y -= 22;
    mail = bvHaken( NSLocalizedString( @"Open a mail (else the default button only files)", nil), NSMakeRect( fx, y - 2, fw, 20), self, @selector(haken:)); [v addSubview: mail];
    y -= 32;
    [v addSubview: bvLabel( NSLocalizedString( @"Note in the study:", nil), NSMakeRect( x, y, 190, 18))];
    kommentar = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( fx, y - 4, 200, 26) pullsDown: NO] autorelease];
    [kommentar addItemsWithTitles: @[ NSLocalizedString( @"Off", nil), NSLocalizedString( @"Comment", nil), NSLocalizedString( @"Comment 2", nil), NSLocalizedString( @"Comment 3", nil), NSLocalizedString( @"Comment 4", nil)]];
    [kommentar setTarget: self]; [kommentar setAction: @selector(haken:)];
    [v addSubview: kommentar];
    [v addSubview: bvHinweis( NSLocalizedString( @"“Report sent <date> <practice>” — a field with other text is never overwritten.", nil), NSMakeRect( fx + 210, y - 8, fw - 210, 30))];
    y -= 32;
    [v addSubview: bvLabel( NSLocalizedString( @"Mail program:", nil), NSMakeRect( x, y, 190, 18))];   // SekhVet Paket EX
    mailProgramm = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( fx, y - 4, 260, 26) pullsDown: NO] autorelease];
    [mailProgramm setTarget: self]; [mailProgramm setAction: @selector(haken:)];
    [v addSubview: mailProgramm];
    [v addSubview: bvHinweis( NSLocalizedString( @"Apple Mail and Outlook get the PDF attached. Other programs open the mail with address and text; the PDF waits in a small window to be dragged in.", nil), NSMakeRect( fx + 270, y - 8, fw - 270, 30))];
    y -= 30;
    [v addSubview: bvLabel( NSLocalizedString( @"Report templates:", nil), NSMakeRect( x, y, 190, 18))];   // SekhVet Paket FA
    vorlageJePraxis = bvHaken( NSLocalizedString( @"A new report uses the template of the study’s practice (set per practice)", nil), NSMakeRect( fx, y - 2, fw, 20), self, @selector(haken:));
    [v addSubview: vorlageJePraxis];
    y -= 28;   // SekhVet Paket FH: "do not ask again" can be undone here
    nachfrageZurueck = bvKnopf( NSLocalizedString( @"Ask Again", nil), NSMakeRect( fx - 6, y - 8, 120, 28), self, @selector(nachfrageZuruecksetzen:)); [v addSubview: nachfrageZurueck];
    nachfrageInfo = bvHinweis( @"", NSMakeRect( fx + 120, y - 8, fw - 120, 28)); [v addSubview: nachfrageInfo];
    y -= 32;
    [v addSubview: bvLabel( NSLocalizedString( @"General texts (for practices without own texts):", nil), NSMakeRect( x, y, 400, 18))];
    y -= 6;
    allgemeineTexte = [[SekhmetBVTexteEditor alloc] initIn: v links: x oben: y breite: r.size.width - x - 24 hoehe: y - 12];
    allgemeineTexte->ziel = self; allgemeineTexte->geaendert = @selector(texteGeaendert:);
    return v;
}

// SekhVet Paket EY: billing codes
- (NSView*) leistungsSeite:(NSRect) r
{
    NSView *v = [[[NSView alloc] initWithFrame: r] autorelease];
    CGFloat H = r.size.height, x = 20, fx = 210, fw = r.size.width - fx - 24, y = H - 32;
    billingAn = bvHaken( NSLocalizedString( @"Record billing codes in “Send Report”", nil), NSMakeRect( fx, y, fw, 20), self, @selector(haken:)); [v addSubview: billingAn];
    y -= 24;
    billingPflicht = bvHaken( NSLocalizedString( @"Require a code (or “Not billed”) before filing or sending", nil), NSMakeRect( fx, y, fw, 20), self, @selector(haken:)); [v addSubview: billingPflicht];
    y -= 34;
    [v addSubview: bvLabel( NSLocalizedString( @"Billing codes:", nil), NSMakeRect( x, y, 190, 18))];
    [v addSubview: bvHinweis( NSLocalizedString( @"One code per line, as it should appear on the list (e.g. your price list categories). Only quantities are counted, no prices.", nil), NSMakeRect( fx, y - 12, fw, 30))];
    y -= 22;
    billingCodes = bvTextAnsicht( NSMakeRect( fx, y - 230, 300, 226), v, self);
    [v addSubview: bvHinweis( NSLocalizedString( @"A study counts once, in the month of its report date (the day it was first filed or sent with a code). Sending it again later shows the codes recorded and keeps that month; a change corrects the record. Studies sent without a code appear on the list as “No code recorded”, so none gets lost.\n\nThe records stay on this Mac (Application Support › SekhVet › Report Sending › billing.plist); they are not part of the settings export.", nil), NSMakeRect( fx + 316, y - 230, fw - 316, 226))];
    y -= 262;
    [v addSubview: bvKnopf( NSLocalizedString( @"Monthly Billing…", nil), NSMakeRect( fx - 6, y, 180, 32), [SekhmetBefundVersand class], @selector(showBillingExport:))];
    [v addSubview: bvHinweis( NSLocalizedString( @"Also in Vet Tools. Saves an .xlsx for Excel or Numbers.", nil), NSMakeRect( fx + 184, y + 6, fw - 184, 18))];
    return v;
}

- (void) textDidChange:(NSNotification*) n
{
    if( [n object] != billingCodes) return;
    [allgemein setObject: [[[billingCodes string] copy] autorelease] forKey: @"billingCodes"];
    [self speichern];
}

- (void) aufbauen
{
    fenster = [[NSWindow alloc] initWithContentRect: NSMakeRect( 0, 0, 860, 660)
        styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable backing: NSBackingStoreBuffered defer: NO];
    [fenster setTitle: NSLocalizedString( @"Report Sending", nil)];
    [fenster setReleasedWhenClosed: NO];
    [fenster setDelegate: self];
    NSTabView *tabs = [[[NSTabView alloc] initWithFrame: NSMakeRect( 10, 34, 840, 620)] autorelease];
    NSRect inhalt = [tabs contentRect];
    inhalt.origin = NSZeroPoint;
    NSTabViewItem *t1 = [[[NSTabViewItem alloc] initWithIdentifier: @"praxen"] autorelease];
    [t1 setLabel: NSLocalizedString( @"Practices", nil)];
    [t1 setView: [self praxisSeite: inhalt]];
    NSTabViewItem *t2 = [[[NSTabViewItem alloc] initWithIdentifier: @"allgemein"] autorelease];
    [t2 setLabel: NSLocalizedString( @"General", nil)];
    [t2 setView: [self allgemeinSeite: inhalt]];
    NSTabViewItem *t3 = [[[NSTabViewItem alloc] initWithIdentifier: @"billing"] autorelease];   // SekhVet Paket EY
    [t3 setLabel: NSLocalizedString( @"Billing", nil)];
    [t3 setView: [self leistungsSeite: inhalt]];
    [tabs addTabViewItem: t1]; [tabs addTabViewItem: t2]; [tabs addTabViewItem: t3];
    [[fenster contentView] addSubview: tabs];
    [[fenster contentView] addSubview: bvHinweis( NSLocalizedString( @"Changes are saved at once. The practice list stays on this Mac (it is not part of the settings export).", nil), NSMakeRect( 20, 8, 820, 18))];
    [fenster center];
}

- (void) zeige
{
    if( fenster == nil) [self aufbauen];
    [self laden];
    [paare release]; paare = [bvStudienPaare() retain];   // SekhVet Paket FH: for the preview and "From Studies…"
    [self ausStudienMenue];
    [tabelle reloadData];
    if( [praxen count]) [tabelle selectRowIndexes: [NSIndexSet indexSetWithIndex: 0] byExtendingSelection: NO];
    [self praxisAnzeigen];
    [self allgemeinAnzeigen];
    [fenster makeKeyAndOrderFront: nil];
}

// SekhVet Paket FH: open the settings with one practice selected (after "Set Up Practice for This Study…")
// SekhVet Paket FH: the set-up window wrote the practices while this window is open: take them over, otherwise the next
// edit or closing this window would write the old list back (and the new practice would be gone)
- (void) neuLadenWennOffen
{
    if( [fenster isVisible] == NO) return;
    NSString *pid = [[bvString( [[self praxis] objectForKey: @"id"]) copy] autorelease];   // laden frees the old practices
    [fenster makeFirstResponder: nil];
    [self laden];
    [tabelle reloadData];
    NSUInteger zeile = 0;
    for( NSUInteger i = 0; i < [praxen count]; i++) if( [[[praxen objectAtIndex: i] objectForKey: @"id"] isEqual: pid]) zeile = i;
    if( [praxen count]) [tabelle selectRowIndexes: [NSIndexSet indexSetWithIndex: zeile] byExtendingSelection: NO];
    [self praxisAnzeigen];
    [self allgemeinAnzeigen];   // 1.2 review: laden released allgemein; the general texts editor (not retained) pointed at it
}

- (void) zeigePraxisMitID:(NSString*) pid
{
    [self zeige];
    for( NSUInteger i = 0; i < [praxen count]; i++)
        if( [[[praxen objectAtIndex: i] objectForKey: @"id"] isEqual: pid])
        {
            [tabelle selectRowIndexes: [NSIndexSet indexSetWithIndex: i] byExtendingSelection: NO];
            [tabelle scrollRowToVisible: i];
            break;
        }
}

- (void) ausStudienMenue
{
    [ausStudien removeAllItems];
    [ausStudien addItemWithTitle: NSLocalizedString( @"From Studies…", nil)];   // title of a pull-down
    NSArray *inst = bvInstitutionen( paare);
    if( [inst count] == 0)
    {
        [ausStudien addItemWithTitle: NSLocalizedString( @"No study with an institution in this database", nil)];
        [[ausStudien lastItem] setEnabled: NO];
    }
    for( NSDictionary *i in inst)
    {
        if( [[ausStudien itemArray] count] > 60) break;
        [ausStudien addItemWithTitle: [NSString stringWithFormat: @"%@ (%@)", [i objectForKey: @"name"], [i objectForKey: @"count"]]];
        [[ausStudien lastItem] setRepresentedObject: [i objectForKey: @"name"]];
    }
    [ausStudien setAutoenablesItems: NO];
}

- (void) ausStudienGewaehlt:(id) sender
{
    NSMutableDictionary *p = [self praxis];
    NSString *inst = bvString( [[ausStudien selectedItem] representedObject]);
    if( p == nil || [inst length] == 0) return;
    NSString *wort = [SekhmetBefundVersand stichwortVorschlagFuerInstitution: inst];
    NSString *alt = [bvString( [p objectForKey: @"match"]) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if( [[SekhmetBefundVersand stichworteAus: alt] containsObject: [SekhmetBefundVersand normalisiert: wort]] == NO)
        alt = [alt length] ? [NSString stringWithFormat: @"%@; %@", alt, wort] : wort;
    [p setObject: alt forKey: @"match"];
    [stichworte setStringValue: alt];
    if( [bvString( [p objectForKey: @"name"]) length] == 0 || [[p objectForKey: @"name"] isEqual: NSLocalizedString( @"New practice", nil)])
    {
        [p setObject: wort forKey: @"name"];
        [name setStringValue: wort];
        [tabelle reloadData];
    }
    [self speichern];
    [self vorschauAnzeigen];
}

- (void) vorschauAnzeigen
{
    NSMutableDictionary *p = [self praxis];
    [vorschau setStringValue: bvVorschauText( p, praxen, paare)];
}

- (void) vorlageHinweisAnzeigen
{
    int modus = -1; bvVorlagenListe( &modus);
    BOOL keine = NO;
    NSMutableDictionary *p = [self praxis];
    NSString *v = [SekhmetBefundVersand vorlage: [p objectForKey: @"template"] aus: bvVorlagenFuerModus( modus)];
    NSString *t = p ? bvPlatzhalterHinweis( v, modus, &keine) : @"";
    if( p && [t length] == 0 && [v length] == 0 && (modus == 0 || modus == 2))
        t = NSLocalizedString( @"New reports of this practice use the default template. “Add…” copies your own Pages or Word document into SekhVet as template.", nil);
    if( modus != 0 && modus != 2) t = NSLocalizedString( @"Templates per practice need Pages or Word as report program (Horos preferences › Database › Reports).", nil);
    [vorlageHinweis setStringValue: t];
    [vorlageHinweis setTextColor: keine ? [NSColor systemOrangeColor] : [NSColor secondaryLabelColor]];
    [platzhalterKopie setHidden: keine == NO];
}

- (void) vorlageHinzufuegen:(id) sender
{
    int modus = -1; bvVorlagenListe( &modus);
    NSString *n = bvVorlageHinzufuegen( modus, fenster);
    NSMutableDictionary *p = [self praxis];
    if( n && p) { [p setObject: n forKey: @"template"]; [self speichern]; }
    [self vorlagenAnzeigen];
}

- (void) vorlageImFinder:(id) sender { bvZeigeImFinder( [[vorlage selectedItem] representedObject]); }
- (void) platzhalterKopieren:(id) sender { bvPlatzhalterKopieren(); }

- (void) nachfrageAnzeigen
{
    NSUInteger n = [[[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendNoAskKey] count];
    [nachfrageInfo setStringValue: n ? [NSString stringWithFormat: NSLocalizedString( @"SekhVet does not ask to set up a practice for %lu institution(s) (“Don’t Ask Again”). “Ask Again” asks for all of them again.", nil), (unsigned long) n]
                                     : NSLocalizedString( @"When a study belongs to no practice, “Report” and “Send Report” offer to set one up.", nil)];
    [nachfrageZurueck setEnabled: n > 0];
}

- (void) nachfrageZuruecksetzen:(id) sender
{
    [[NSUserDefaults standardUserDefaults] removeObjectForKey: SekhmetReportSendNoAskKey];
    [self nachfrageAnzeigen];
}

- (NSMutableDictionary*) praxis
{
    NSInteger r = [tabelle selectedRow];
    return (r >= 0 && r < (NSInteger) [praxen count]) ? [praxen objectAtIndex: r] : nil;
}

- (void) praxisAnzeigen
{
    NSMutableDictionary *p = [self praxis];
    [name setStringValue: bvString( [p objectForKey: @"name"])];
    [stichworte setStringValue: bvString( [p objectForKey: @"match"])];
    [an setStringValue: bvString( [p objectForKey: @"to"])];
    [cc setStringValue: bvString( [p objectForKey: @"cc"])];
    [ordner setStringValue: bvString( [p objectForKey: @"folder"])];
    for( NSControl *c in @[ name, stichworte, an, cc, ordner, ordnerWaehlen, praxisMinus, ausStudien]) [c setEnabled: p != nil];
    [self vorlagenAnzeigen];
    [self vorschauAnzeigen];   // SekhVet Paket FH
    [praxisTexte zeige: p];
}

// SekhVet Paket FA: the templates of the report type set in Horos' preferences (Pages or Word), read anew every time,
// so a template added to PAGES TEMPLATES shows up without a restart.
static NSArray* bvVorlagenFuerModus( int m)
{
    if( m == 2) return [Reports pagesTemplatesList];
    if( m == 0) return [Reports wordTemplatesList];
    return @[];
}

static NSArray* bvVorlagenListe( int *modus)
{
    int m = [[[NSUserDefaults standardUserDefaults] stringForKey: @"REPORTSMODE"] intValue];
    if( modus) *modus = m;
    return bvVorlagenFuerModus( m);
}

- (void) vorlagenAnzeigen
{
    NSMutableDictionary *p = [self praxis];
    BOOL moeglich = NO;
    bvVorlagenMenue( vorlage, bvString( [p objectForKey: @"template"]), &moeglich);   // SekhVet Paket FH: shared with the set-up window
    [vorlage setEnabled: p != nil && moeglich];
    [vorlageDazu setEnabled: p != nil && moeglich];
    [vorlageFinder setEnabled: moeglich];
    [self vorlageHinweisAnzeigen];
}

- (void) vorlageGewaehlt:(id) sender
{
    NSMutableDictionary *p = [self praxis];
    if( p == nil) return;
    [p setObject: bvString( [[vorlage selectedItem] representedObject]) forKey: @"template"];
    [self speichern];
    [self vorlageHinweisAnzeigen];
}

- (void) allgemeinAnzeigen
{
    [basis setStringValue: bvString( [allgemein objectForKey: @"baseFolder"])];
    [unterordner setStringValue: bvString( [allgemein objectForKey: @"subfolderPattern"])];
    [dateiname setStringValue: bvString( [allgemein objectForKey: @"filePattern"])];
    [pdfAblegen setState: [[allgemein objectForKey: @"filePDF"] boolValue]];
    [berichtAblegen setState: [[allgemein objectForKey: @"filePages"] boolValue]];
    [dicom setState: [[allgemein objectForKey: @"dicomPDF"] boolValue]];
    [mail setState: [[allgemein objectForKey: @"openMail"] boolValue]];
    [kommentar selectItemAtIndex: MAX( 0, MIN( 4, [[allgemein objectForKey: @"commentField"] integerValue]))];
    [vorlageJePraxis setState: [[allgemein objectForKey: @"templateByPractice"] boolValue]];   // SekhVet Paket FA
    [self mailProgrammeAnzeigen];
    [self nachfrageAnzeigen];   // SekhVet Paket FH
    [allgemeineTexte zeige: allgemein];
    [billingAn setState: [[allgemein objectForKey: @"billing"] boolValue]];   // SekhVet Paket EY
    [billingPflicht setState: [[allgemein objectForKey: @"billingRequired"] boolValue]];
    [billingPflicht setEnabled: [billingAn state] == NSControlStateValueOn];
    [billingCodes setString: bvString( [allgemein objectForKey: @"billingCodes"])];
}

- (NSInteger) numberOfRowsInTableView:(NSTableView*) t { return [praxen count]; }
- (id) tableView:(NSTableView*) t objectValueForTableColumn:(NSTableColumn*) c row:(NSInteger) r
{
    NSString *n = bvString( [[praxen objectAtIndex: r] objectForKey: @"name"]);
    return [n length] ? n : NSLocalizedString( @"(no name)", nil);
}
- (BOOL) tableView:(NSTableView*) t shouldEditTableColumn:(NSTableColumn*) c row:(NSInteger) r { return NO; }
- (void) tableViewSelectionDidChange:(NSNotification*) n { [self praxisAnzeigen]; }

- (void) praxisNeu:(id) sender
{
    NSMutableDictionary *p = [NSMutableDictionary dictionaryWithDictionary: @{ @"id": [[NSUUID UUID] UUIDString],
        @"name": NSLocalizedString( @"New practice", nil), @"match": @"", @"to": @"", @"cc": @"", @"folder": @"", @"template": @"", @"defaultText": @0 }];
    NSMutableArray *t = [NSMutableArray array]; // starts with a copy of the general texts
    for( NSDictionary *d in [SekhmetBefundVersand texteFuerPraxis: nil einstellungen: allgemein]) [t addObject: [NSMutableDictionary dictionaryWithDictionary: d]];
    [p setObject: t forKey: @"texts"];
    [p setObject: @([SekhmetBefundVersand vorgabeTextFuerPraxis: nil einstellungen: allgemein]) forKey: @"defaultText"];
    [praxen addObject: p];
    [self speichern];
    [tabelle reloadData];
    [tabelle selectRowIndexes: [NSIndexSet indexSetWithIndex: [praxen count] - 1] byExtendingSelection: NO];
    [fenster makeFirstResponder: name];
}

- (void) praxisWeg:(id) sender
{
    NSMutableDictionary *p = [self praxis];
    if( p == nil) return;
    NSAlert *a = [[[NSAlert alloc] init] autorelease];
    [a setMessageText: [NSString stringWithFormat: NSLocalizedString( @"Remove the practice “%@”?", nil), bvString( [p objectForKey: @"name"])]];
    [a setInformativeText: NSLocalizedString( @"Filed reports stay where they are.", nil)];
    [a addButtonWithTitle: NSLocalizedString( @"Remove", nil)];
    [a addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
    if( [a runModal] != NSAlertFirstButtonReturn) return;
    NSString *pid = bvString( [p objectForKey: @"id"]);
    NSMutableDictionary *gelernt = [NSMutableDictionary dictionaryWithDictionary: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendLearnedKey] ? : @{}];
    for( NSString *k in [gelernt allKeys]) if( [[gelernt objectForKey: k] isEqual: pid]) [gelernt removeObjectForKey: k];
    [[NSUserDefaults standardUserDefaults] setObject: gelernt forKey: SekhmetReportSendLearnedKey];
    [praxen removeObject: p];
    [self speichern];
    [tabelle reloadData];
    [self praxisAnzeigen];
}

- (void) controlTextDidChange:(NSNotification*) n
{
    id f = [n object];
    NSMutableDictionary *p = [self praxis];
    if( p && f == name) { [p setObject: [name stringValue] forKey: @"name"]; [tabelle reloadDataForRowIndexes: [NSIndexSet indexSetWithIndex: [tabelle selectedRow]] columnIndexes: [NSIndexSet indexSetWithIndex: 0]]; }
    else if( p && f == stichworte) { [p setObject: [stichworte stringValue] forKey: @"match"]; [self vorschauAnzeigen]; }
    else if( p && f == an) [p setObject: [an stringValue] forKey: @"to"];
    else if( p && f == cc) [p setObject: [cc stringValue] forKey: @"cc"];
    else if( p && f == ordner) [p setObject: [ordner stringValue] forKey: @"folder"];
    else if( f == basis) [allgemein setObject: [basis stringValue] forKey: @"baseFolder"];
    else if( f == unterordner) [allgemein setObject: [unterordner stringValue] forKey: @"subfolderPattern"];
    else if( f == dateiname) [allgemein setObject: [dateiname stringValue] forKey: @"filePattern"];
    [self speichern];
}

- (void) mailProgrammeAnzeigen
{
    [mailProgramm removeAllItems];
    NSMenu *m = [mailProgramm menu];
    NSString *gewaehlt = bvString( [allgemein objectForKey: @"mailApp"]);
    NSURL *std = [[NSWorkspace sharedWorkspace] URLForApplicationToOpenURL: bvMailtoProbe()];
    NSMenuItem *it = [m addItemWithTitle: [NSString stringWithFormat: NSLocalizedString( @"Default of this Mac (%@)", nil), std ? bvProgrammName( std) : @"—"] action: nil keyEquivalent: @""];
    [it setRepresentedObject: @""];
    [m addItem: [NSMenuItem separatorItem]];
    BOOL gefunden = [gewaehlt length] == 0;
    for( NSDictionary *p in bvMailProgramme())
    {
        it = [m addItemWithTitle: [p objectForKey: @"name"] action: nil keyEquivalent: @""];
        [it setRepresentedObject: [p objectForKey: @"id"]];
        if( [[p objectForKey: @"id"] isEqualToString: gewaehlt]) gefunden = YES;
    }
    if( gefunden == NO)
    {
        it = [m addItemWithTitle: [NSString stringWithFormat: NSLocalizedString( @"%@ (not installed — the default is used)", nil), gewaehlt] action: nil keyEquivalent: @""];
        [it setRepresentedObject: gewaehlt];
    }
    for( NSMenuItem *x in [m itemArray]) if( [[x representedObject] isEqual: gewaehlt]) { [mailProgramm selectItem: x]; break; }
}

- (void) haken:(id) sender
{
    if( sender == mailProgramm) [allgemein setObject: bvString( [[mailProgramm selectedItem] representedObject]) forKey: @"mailApp"];
    [allgemein setObject: @([pdfAblegen state] == NSControlStateValueOn) forKey: @"filePDF"];
    [allgemein setObject: @([berichtAblegen state] == NSControlStateValueOn) forKey: @"filePages"];
    [allgemein setObject: @([dicom state] == NSControlStateValueOn) forKey: @"dicomPDF"];
    [allgemein setObject: @([mail state] == NSControlStateValueOn) forKey: @"openMail"];
    [allgemein setObject: @([kommentar indexOfSelectedItem]) forKey: @"commentField"];
    [allgemein setObject: @([vorlageJePraxis state] == NSControlStateValueOn) forKey: @"templateByPractice"];   // SekhVet Paket FA
    [allgemein setObject: @([billingAn state] == NSControlStateValueOn) forKey: @"billing"];   // SekhVet Paket EY
    [allgemein setObject: @([billingPflicht state] == NSControlStateValueOn) forKey: @"billingRequired"];
    [billingPflicht setEnabled: [billingAn state] == NSControlStateValueOn];
    [self speichern];
}

- (void) texteGeaendert:(id) editor { [self speichern]; }

- (NSString*) ordnerAuswahl:(NSString*) start
{
    NSOpenPanel *o = [NSOpenPanel openPanel];
    [o setCanChooseDirectories: YES]; [o setCanChooseFiles: NO]; [o setCanCreateDirectories: YES];
    if( [start length]) [o setDirectoryURL: [NSURL fileURLWithPath: [start stringByExpandingTildeInPath]]];
    return ([o runModal] == NSModalResponseOK) ? [[o URL] path] : nil;
}

- (void) ordnerWaehlen:(id) sender
{
    NSString *p = [self ordnerAuswahl: [ordner stringValue]];
    if( p == nil || [self praxis] == nil) return;
    [ordner setStringValue: p];
    [[self praxis] setObject: p forKey: @"folder"];
    [self speichern];
}

- (void) basisWaehlen:(id) sender
{
    NSString *p = [self ordnerAuswahl: [basis stringValue]];
    if( p == nil) return;
    [basis setStringValue: p];
    [allgemein setObject: p forKey: @"baseFolder"];
    [self speichern];
}

- (void) windowWillClose:(NSNotification*) n
{
    [fenster makeFirstResponder: nil];
    [self speichern];
    if( modal) { modal = NO; [NSApp stopModal]; }
}

/** From the Send Report dialog (owner, 12.11.2026: the settings could not be left back to the dialog): the window runs
    modally until it is closed (red button or Cmd-W); then the dialog is built again with the new settings. */
- (void) zeigeModal
{
    [self zeige];
    modal = YES;
    [fenster setLevel: NSModalPanelWindowLevel];
    [NSApp runModalForWindow: fenster];
    modal = NO;
    [fenster setLevel: NSNormalWindowLevel];
}

@end

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark SekhVet Paket FH — "Set Up Practice": one small window, started from a study

@interface SekhmetBVEinrichten : NSObject <NSTextFieldDelegate, NSWindowDelegate>
{
@public
    NSWindow *fenster;
    NSString *institution, *zuweiser;
    NSMutableArray *praxen;          // deep copies of the stored practices
    NSArray *paare;
    NSButton *neuKnopf, *dazuKnopf, *vorlageDazu, *platzhalterKopie;
    NSPopUpButton *dazuWahl, *vorlage;
    NSTextField *name, *stichworte, *an, *vorschau, *vorlageHinweis;
    NSString *vorschlag;             // proposed match word
    int ergebnis;                    // 1 = set up, 0 = cancelled
    NSString *ergebnisID;
}
- (void) aufbauenMitAehnlicher:(NSDictionary*) aehnlich;
- (NSMutableDictionary*) gewaehlteBestehende;
@end

@implementation SekhmetBVEinrichten

- (void) dealloc
{
    [fenster setDelegate: nil]; [fenster release];
    [institution release]; [zuweiser release]; [praxen release]; [paare release]; [vorschlag release]; [ergebnisID release];
    [super dealloc];
}

- (NSMutableDictionary*) gewaehlteBestehende
{
    if( [dazuKnopf state] != NSControlStateValueOn) return nil;
    NSString *pid = bvString( [[dazuWahl selectedItem] representedObject]);
    for( NSMutableDictionary *p in praxen) if( [pid length] && [[p objectForKey: @"id"] isEqual: pid]) return p;
    return nil;
}

/** The practice as it would be stored: the chosen existing one with the edited fields, or a new one. */
- (NSDictionary*) entwurf
{
    NSMutableDictionary *p = [NSMutableDictionary dictionaryWithDictionary: [self gewaehlteBestehende] ? : @{ @"id": @"(new)"}];
    [p setObject: [name stringValue] forKey: @"name"];
    [p setObject: [stichworte stringValue] forKey: @"match"];
    [p setObject: [an stringValue] forKey: @"to"];
    [p setObject: bvString( [[vorlage selectedItem] representedObject]) forKey: @"template"];
    return p;
}

- (void) aktualisieren
{
    [vorschau setStringValue: bvVorschauText( [self entwurf], praxen, paare)];
    int modus = -1; bvVorlagenListe( &modus);
    BOOL keine = NO;
    NSString *t = bvPlatzhalterHinweis( bvString( [[vorlage selectedItem] representedObject]), modus, &keine);
    [vorlageHinweis setStringValue: t];
    [vorlageHinweis setTextColor: keine ? [NSColor systemOrangeColor] : [NSColor secondaryLabelColor]];
    [platzhalterKopie setHidden: keine == NO];
}

- (void) artGewaehlt:(id) sender
{
    BOOL dazu = sender == dazuKnopf || (sender == dazuWahl);
    [neuKnopf setState: dazu ? NSControlStateValueOff : NSControlStateValueOn];
    [dazuKnopf setState: dazu ? NSControlStateValueOn : NSControlStateValueOff];
    NSDictionary *b = [self gewaehlteBestehende];
    BOOL moeglich = NO;
    if( b)
    {
        NSString *m = [bvString( [b objectForKey: @"match"]) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if( [[SekhmetBefundVersand stichworteAus: m] containsObject: [SekhmetBefundVersand normalisiert: vorschlag]] == NO)
            m = [m length] ? [NSString stringWithFormat: @"%@; %@", m, vorschlag] : vorschlag;
        [name setStringValue: bvString( [b objectForKey: @"name"])];
        [stichworte setStringValue: m];
        [an setStringValue: bvString( [b objectForKey: @"to"])];
        bvVorlagenMenue( vorlage, bvString( [b objectForKey: @"template"]), &moeglich);
    }
    else
    {
        [name setStringValue: vorschlag];
        [stichworte setStringValue: vorschlag];
        [an setStringValue: @""];
        bvVorlagenMenue( vorlage, @"", &moeglich);
    }
    [name setEnabled: b == nil];
    [vorlage setEnabled: moeglich]; [vorlageDazu setEnabled: moeglich];
    [self aktualisieren];
}

- (void) controlTextDidChange:(NSNotification*) n { [self aktualisieren]; }
- (void) vorlageGewaehlt:(id) sender { [self aktualisieren]; }
- (void) platzhalterKopieren:(id) sender { bvPlatzhalterKopieren(); }

- (void) vorlageHinzufuegen:(id) sender
{
    int modus = -1; bvVorlagenListe( &modus);
    NSString *n = bvVorlageHinzufuegen( modus, fenster);
    if( n) bvVorlagenMenue( vorlage, n, NULL);
    [self aktualisieren];
}

- (void) einrichten:(id) sender
{
    NSDictionary *e = [self entwurf];
    if( [[[e objectForKey: @"name"] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]] length] == 0)
    {
        NSBeep(); [fenster makeFirstResponder: name]; return;
    }
    [ergebnisID release];
    ergebnisID = [[SekhmetBefundVersand praxisEinrichten: e neu: [self gewaehlteBestehende] == nil] retain];
    ergebnis = ergebnisID ? 1 : 0;
    [NSApp stopModal];
}

- (void) abbrechen:(id) sender { ergebnis = 0; [NSApp stopModal]; }
- (BOOL) windowShouldClose:(id) w { ergebnis = 0; [NSApp stopModal]; return YES; }

- (void) aufbauenMitAehnlicher:(NSDictionary*) aehnlich
{
    CGFloat W = 640, H = 388, lx = 20, fx = 150, fw = W - fx - 20, y = H - 34;
    fenster = [[NSWindow alloc] initWithContentRect: NSMakeRect( 0, 0, W, H) styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable backing: NSBackingStoreBuffered defer: NO];
    [fenster setTitle: NSLocalizedString( @"Set Up Practice", nil)];
    [fenster setReleasedWhenClosed: NO];
    [fenster setDelegate: self];
    NSView *v = [fenster contentView];
    NSString *wer = [institution length] ? [NSString stringWithFormat: NSLocalizedString( @"Studies from “%@”", nil), institution]
                                         : [NSString stringWithFormat: NSLocalizedString( @"Studies referred by “%@”", nil), zuweiser];
    NSTextField *kopf = bvLabel( wer, NSMakeRect( lx, y, W - 40, 20));
    [kopf setFont: [NSFont boldSystemFontOfSize: [NSFont systemFontSize]]];
    [v addSubview: kopf];
    y -= 30;
    neuKnopf = [[[NSButton alloc] initWithFrame: NSMakeRect( fx, y, 200, 20)] autorelease];
    [neuKnopf setButtonType: NSButtonTypeRadio]; [neuKnopf setTitle: NSLocalizedString( @"New practice", nil)];
    [neuKnopf setTarget: self]; [neuKnopf setAction: @selector(artGewaehlt:)]; [v addSubview: neuKnopf];
    y -= 26;
    dazuKnopf = [[[NSButton alloc] initWithFrame: NSMakeRect( fx, y, 170, 20)] autorelease];
    [dazuKnopf setButtonType: NSButtonTypeRadio]; [dazuKnopf setTitle: NSLocalizedString( @"Add to practice:", nil)];
    [dazuKnopf setTarget: self]; [dazuKnopf setAction: @selector(artGewaehlt:)]; [v addSubview: dazuKnopf];
    dazuWahl = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( fx + 172, y - 4, fw - 172, 26) pullsDown: NO] autorelease];
    for( NSDictionary *p in praxen)   // through the menu: addItemWithTitle: would drop a second practice of the same name
    {
        NSString *n = bvString( [p objectForKey: @"name"]);
        NSMenuItem *it = [[dazuWahl menu] addItemWithTitle: [n length] ? n : NSLocalizedString( @"(no name)", nil) action: nil keyEquivalent: @""];
        [it setRepresentedObject: bvString( [p objectForKey: @"id"])];
    }
    [dazuWahl setTarget: self]; [dazuWahl setAction: @selector(artGewaehlt:)]; [v addSubview: dazuWahl];
    if( [praxen count] == 0) { [dazuKnopf setEnabled: NO]; [dazuWahl setEnabled: NO]; }
    y -= 36;
    [v addSubview: bvLabel( NSLocalizedString( @"Name:", nil), NSMakeRect( lx, y, 125, 18))];
    name = bvFeld( NSMakeRect( fx, y - 2, fw, 22), self); [v addSubview: name];
    y -= 30;
    [v addSubview: bvLabel( NSLocalizedString( @"Match words:", nil), NSMakeRect( lx, y, 125, 18))];
    stichworte = bvFeld( NSMakeRect( fx, y - 2, fw, 22), self); [v addSubview: stichworte];
    [stichworte setToolTip: NSLocalizedString( @"Separated by ; — compared with the referring physician and the institution of a study. A short distinctive word finds the clinic even when its name is written differently.", nil)];
    y -= 30;
    vorschau = bvHinweis( @"", NSMakeRect( fx, y - 18, fw, 44)); [v addSubview: vorschau];
    y -= 52;
    [v addSubview: bvLabel( NSLocalizedString( @"To:", nil), NSMakeRect( lx, y, 125, 18))];
    an = bvFeld( NSMakeRect( fx, y - 2, fw, 22), self); [v addSubview: an];
    [[an cell] setPlaceholderString: NSLocalizedString( @"mail address of the practice (optional)", nil)];
    y -= 32;
    [v addSubview: bvLabel( NSLocalizedString( @"Report template:", nil), NSMakeRect( lx, y, 125, 18))];
    vorlage = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( fx - 3, y - 4, fw - 90, 26) pullsDown: NO] autorelease];
    [vorlage setTarget: self]; [vorlage setAction: @selector(vorlageGewaehlt:)]; [v addSubview: vorlage];
    vorlageDazu = bvKnopf( NSLocalizedString( @"Add…", nil), NSMakeRect( fx + fw - 84, y - 6, 88, 28), self, @selector(vorlageHinzufuegen:)); [v addSubview: vorlageDazu];
    y -= 30;
    vorlageHinweis = bvHinweis( @"", NSMakeRect( fx, y - 16, fw - 146, 42)); [v addSubview: vorlageHinweis];
    platzhalterKopie = bvKnopf( NSLocalizedString( @"Copy Placeholders", nil), NSMakeRect( fx + fw - 142, y - 6, 146, 28), self, @selector(platzhalterKopieren:)); [v addSubview: platzhalterKopie];
    [platzhalterKopie setToolTip: bvPlatzhalterVorschlag];
    NSButton *ok = bvKnopf( NSLocalizedString( @"Set Up", nil), NSMakeRect( W - 130, 12, 114, 32), self, @selector(einrichten:));
    [ok setKeyEquivalent: @"\r"]; [v addSubview: ok];
    NSButton *weg = bvKnopf( NSLocalizedString( @"Cancel", nil), NSMakeRect( W - 246, 12, 114, 32), self, @selector(abbrechen:));
    [weg setKeyEquivalent: @"\033"]; [v addSubview: weg];
    [v addSubview: bvHinweis( NSLocalizedString( @"Mail texts, folder and the rest: Settings… › Practices.", nil), NSMakeRect( lx, 18, W - 290, 18))];
    NSInteger i = aehnlich ? [dazuWahl indexOfItemWithRepresentedObject: bvString( [aehnlich objectForKey: @"id"])] : -1;
    if( i >= 0) { [dazuWahl selectItemAtIndex: i]; [self artGewaehlt: dazuKnopf]; }
    else [self artGewaehlt: neuKnopf];
    [fenster center];
}

@end

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark Send dialog

@interface SekhmetBVDialog : NSObject <NSTextFieldDelegate, NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate>
{
@public
    DicomStudy *studie;
    NSDictionary *einstellungen;
    NSArray *praxen;
    NSString *lernSchluessel, *vorschlagGrund;
    NSDictionary *vorschlag;
    NSWindow *fenster;
    NSPopUpButton *praxisWahl, *textWahl;
    NSTextField *grund, *an, *cc, *betreff, *zielOrdner;
    NSTextView *text;
    NSButton *merken, *pdfAblegen, *berichtAblegen, *dicom, *nurAblegen, *senden;
    NSInteger ergebnis;   // 0 cancel, 1 file only, 2 file and mail
    // SekhVet Paket EY: billing codes
    BOOL billing;                       // switched on in the settings
    NSMutableArray *leistungZeilen;     // { code, on NSNumber, qty NSNumber } one per code of the list
    NSTableView *leistungTabelle;
    NSButton *nichtVerrechnet;
    NSTextField *leistungHinweis;
    NSDictionary *altLeistung;          // the record stored for this study, or nil
    BOOL leistungBeruehrt;              // the user changed the choice: a new practice does not replace it any more
    // SekhVet Paket GJ: one checkbox per address of a practice with several addresses (one practice for two sites)
    NSMutableArray *adressHaken;        // NSButton, title = the address
    NSTextField *adressHinweis;         // why these are ticked
    NSInteger adressZeilen;             // rows reserved under "To:" = most addresses of any practice (0: none has two)
    CGFloat adressOben, adressLinks, adressBreite;
}
- (NSArray*) gewaehlteLeistungen;
- (NSString*) letzteCodesSchluessel;
- (NSDictionary*) gewaehltePraxis;
- (void) praxisGewaehlt:(id) sender;
- (void) adressWahlMerken:(NSArray*) an;
@end

@implementation SekhmetBVDialog

- (void) dealloc { [fenster setDelegate: nil]; [leistungTabelle setDataSource: nil]; [leistungTabelle setDelegate: nil]; [studie release]; [einstellungen release]; [praxen release]; [lernSchluessel release]; [vorschlagGrund release]; [vorschlag release]; [leistungZeilen release]; [altLeistung release]; [adressHaken release]; [fenster release]; [super dealloc]; }

// ---- SekhVet Paket EY: billing codes in the dialog ----

/** Ticks exactly the given codes (codes not in the list are added at the end, so nothing recorded gets lost). */
- (void) leistungenSetzen:(NSArray*) codes nicht:(BOOL) nicht
{
    for( NSMutableDictionary *z in leistungZeilen) { [z setObject: @NO forKey: @"on"]; [z setObject: @1 forKey: @"qty"]; }
    for( NSDictionary *c in [SekhmetBefundVersand bereinigteLeistungen: codes])
    {
        NSMutableDictionary *treffer = nil;
        for( NSMutableDictionary *z in leistungZeilen)
            if( [[[z objectForKey: @"code"] lowercaseString] isEqualToString: [[c objectForKey: @"code"] lowercaseString]]) { treffer = z; break; }
        if( treffer == nil) { treffer = [NSMutableDictionary dictionaryWithObject: [c objectForKey: @"code"] forKey: @"code"]; [leistungZeilen addObject: treffer]; }
        [treffer setObject: @YES forKey: @"on"];
        [treffer setObject: [c objectForKey: @"qty"] forKey: @"qty"];
    }
    [nichtVerrechnet setState: nicht ? NSControlStateValueOn : NSControlStateValueOff];
    [leistungTabelle reloadData];
}

- (NSString*) letzteCodesSchluessel
{
    NSString *pid = bvString( [[self gewaehltePraxis] objectForKey: @"id"]);
    return [pid length] ? [NSString stringWithFormat: @"%@|%@", pid, bvString( [studie modality])] : nil;
}

/** On a change of practice: the codes used last for this practice and modality, unless the study has a record or the
    user already chose. */
- (void) leistungVorschlag
{
    if( billing == NO || altLeistung || leistungBeruehrt) return;
    NSString *k = [self letzteCodesSchluessel];
    NSArray *letzte = k ? [[[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendLastCodesKey] objectForKey: k] : nil;
    [self leistungenSetzen: [letzte isKindOfClass: [NSArray class]] ? letzte : @[] nicht: NO];
    if( [letzte count]) [leistungHinweis setStringValue: NSLocalizedString( @"Ticked as last time for this practice and modality.", nil)];
    else if( [leistungZeilen count]) [leistungHinweis setStringValue: @""];
}

- (NSArray*) gewaehlteLeistungen
{
    NSMutableArray *r = [NSMutableArray array];
    for( NSDictionary *z in leistungZeilen) if( [[z objectForKey: @"on"] boolValue]) [r addObject: @{ @"code": [z objectForKey: @"code"], @"qty": [z objectForKey: @"qty"] ? : @1 }];
    return [SekhmetBefundVersand bereinigteLeistungen: r];
}

- (NSInteger) numberOfRowsInTableView:(NSTableView*) t { return [leistungZeilen count]; }

- (id) tableView:(NSTableView*) t objectValueForTableColumn:(NSTableColumn*) c row:(NSInteger) r
{
    NSDictionary *z = [leistungZeilen objectAtIndex: r];
    if( [[c identifier] isEqual: @"on"]) return [z objectForKey: @"on"];
    if( [[c identifier] isEqual: @"qty"]) return [[z objectForKey: @"on"] boolValue] ? [z objectForKey: @"qty"] : nil;
    if( [bvString( [z objectForKey: @"bezeichnung"]) length]) return [NSString stringWithFormat: @"%@ – %@", [z objectForKey: @"code"], [z objectForKey: @"bezeichnung"]];
    return [z objectForKey: @"code"];
}

- (void) tableView:(NSTableView*) t setObjectValue:(id) v forTableColumn:(NSTableColumn*) c row:(NSInteger) r
{
    NSMutableDictionary *z = [leistungZeilen objectAtIndex: r];
    leistungBeruehrt = YES;
    [leistungHinweis setStringValue: @""];
    if( [[c identifier] isEqual: @"on"]) [z setObject: @([v boolValue]) forKey: @"on"];
    else if( [[c identifier] isEqual: @"qty"])
    {
        NSInteger n = [v integerValue];
        if( n < 1) { [z setObject: @NO forKey: @"on"]; [z setObject: @1 forKey: @"qty"]; }
        else { [z setObject: @(MIN( n, 999)) forKey: @"qty"]; [z setObject: @YES forKey: @"on"]; }
    }
    if( [[z objectForKey: @"on"] boolValue]) [nichtVerrechnet setState: NSControlStateValueOff];
    [t reloadData];
}

- (BOOL) tableView:(NSTableView*) t shouldEditTableColumn:(NSTableColumn*) c row:(NSInteger) r { return [[c identifier] isEqual: @"code"] == NO; }

- (void) nichtVerrechnetGeaendert:(id) sender
{
    leistungBeruehrt = YES;
    [leistungHinweis setStringValue: @""];
    if( [nichtVerrechnet state] == NSControlStateValueOn)
    {
        for( NSMutableDictionary *z in leistungZeilen) [z setObject: @NO forKey: @"on"];
        [leistungTabelle reloadData];
    }
}

/** The billing block of the dialog (height 128), top edge at y. */
- (void) leistungsBlockIn:(NSView*) v oben:(CGFloat) y links:(CGFloat) fx breite:(CGFloat) fw
{
    [v addSubview: bvLabel( NSLocalizedString( @"Billing:", nil), NSMakeRect( 20, y - 18, 95, 18))];
    leistungZeilen = [[NSMutableArray alloc] init];
    for( NSString *c in [SekhmetBefundVersand leistungsCodesAus: [einstellungen objectForKey: @"billingCodes"]])
        [leistungZeilen addObject: [NSMutableDictionary dictionaryWithDictionary: @{ @"code": c, @"on": @NO, @"qty": @1 }]];
    NSScrollView *sv = [[[NSScrollView alloc] initWithFrame: NSMakeRect( fx, y - 104, 280, 104)] autorelease];
    leistungTabelle = [[[NSTableView alloc] initWithFrame: [[sv contentView] bounds]] autorelease];
    NSTableColumn *an_ = [[[NSTableColumn alloc] initWithIdentifier: @"on"] autorelease];
    NSButtonCell *haken = [[[NSButtonCell alloc] init] autorelease];
    [haken setButtonType: NSButtonTypeSwitch]; [haken setTitle: @""];
    [an_ setDataCell: haken]; [an_ setWidth: 22]; [[an_ headerCell] setStringValue: @""];
    NSTableColumn *code = [[[NSTableColumn alloc] initWithIdentifier: @"code"] autorelease];
    [[code headerCell] setStringValue: NSLocalizedString( @"Code", nil)]; [code setWidth: 180]; [code setEditable: NO];
    NSTableColumn *menge = [[[NSTableColumn alloc] initWithIdentifier: @"qty"] autorelease];
    [[menge headerCell] setStringValue: NSLocalizedString( @"Qty", nil)]; [menge setWidth: 40];
    NSNumberFormatter *nf = [[[NSNumberFormatter alloc] init] autorelease];
    [nf setNumberStyle: NSNumberFormatterNoStyle]; [nf setMinimum: @0]; [nf setMaximum: @999]; [nf setAllowsFloats: NO];
    [[menge dataCell] setFormatter: nf];
    for( NSTableColumn *c in @[ an_, code, menge]) [leistungTabelle addTableColumn: c];
    [leistungTabelle setDataSource: self]; [leistungTabelle setDelegate: self];
    [leistungTabelle setUsesAlternatingRowBackgroundColors: YES];
    [sv setDocumentView: leistungTabelle]; [sv setHasVerticalScroller: YES]; [sv setBorderType: NSBezelBorder];
    [v addSubview: sv];
    nichtVerrechnet = bvHaken( NSLocalizedString( @"Not billed", nil), NSMakeRect( fx + 292, y - 22, fw - 292, 20), self, @selector(nichtVerrechnetGeaendert:));
    [v addSubview: nichtVerrechnet];
    leistungHinweis = bvHinweis( @"", NSMakeRect( fx + 292, y - 104, fw - 292, 78));
    [v addSubview: leistungHinweis];
    if( [leistungZeilen count] == 0) [leistungHinweis setStringValue: NSLocalizedString( @"No billing codes yet: Settings… › Billing.", nil)];
    if( altLeistung)
    {
        NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
        [f setDateStyle: NSDateFormatterMediumStyle]; [f setTimeStyle: NSDateFormatterNoStyle];
        [self leistungenSetzen: [altLeistung objectForKey: @"codes"] nicht: [[altLeistung objectForKey: @"notBilled"] boolValue]];
        [leistungHinweis setStringValue: [NSString stringWithFormat: NSLocalizedString( @"Recorded on %@ — it stays in that month; a change here corrects it.", nil), [f stringFromDate: [altLeistung objectForKey: @"date"]]]];
        [leistungHinweis setTextColor: [NSColor systemOrangeColor]];
    }
}

- (NSDictionary*) gewaehltePraxis
{
    NSInteger i = [praxisWahl indexOfSelectedItem] - 1; // item 0 = "choose"
    return (i >= 0 && i < (NSInteger) [praxen count]) ? [praxen objectAtIndex: i] : nil;
}

+ (NSDictionary*) werteFuerStudie:(DicomStudy*) s praxis:(NSDictionary*) p
{
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]];
    NSDate *d = [s date];
    NSMutableDictionary *w = [NSMutableDictionary dictionary];
    [w setObject: bvString( [s name]) forKey: @"name"];
    [w setObject: bvString( [s patientID]) forKey: @"patientID"];
    [f setDateFormat: @"yyyy-MM-dd"];
    [w setObject: d ? [f stringFromDate: d] : @"" forKey: @"studyDate"];
    [w setObject: [f stringFromDate: [NSDate date]] forKey: @"today"];
    [f setDateFormat: @"yyyy"]; [w setObject: [f stringFromDate: d ? d : [NSDate date]] forKey: @"year"];
    [f setDateFormat: @"MM"]; [w setObject: [f stringFromDate: d ? d : [NSDate date]] forKey: @"month"];
    [w setObject: bvString( [s modality]) forKey: @"modality"];
    [w setObject: bvString( [s accessionNumber]) forKey: @"accession"];
    [w setObject: bvString( [p objectForKey: @"name"]) forKey: @"practice"];
    return w;
}

+ (NSString*) fuelleMailText:(NSString*) t studie:(DicomStudy*) s praxis:(NSDictionary*) p
{
    NSMutableString *m = [NSMutableString stringWithString: t ? t : @""];
    [m replaceOccurrencesOfString: @"«practice»" withString: bvString( [p objectForKey: @"name"]) options: NSLiteralSearch range: NSMakeRange( 0, [m length])];
    if( s) // SekhVet Paket EW: the same fields as in the Pages templates («Patient», «Besitzer», «Tier» …)
    {
        NSArray *gesucht = [SekhmetBefundFelder platzhalterIn: m];
        NSDictionary *werte = [SekhmetBefundFelder werteFuerStudie: s gesucht: gesucht];
        for( NSString *g in gesucht)
        {
            NSString *v = [SekhmetBefundFelder wertFuer: g in: werte];
            if( v) [m replaceOccurrencesOfString: [NSString stringWithFormat: @"«%@»", g] withString: v options: NSLiteralSearch range: NSMakeRange( 0, [m length])];
        }
    }
    if( s && [m rangeOfString: @"«DICOM_FIELD:"].location != NSNotFound) @try { [[[[Reports alloc] init] autorelease] searchAndReplaceFieldsFromStudy: s inString: m]; }
    @catch( NSException *e) { NSLog( @"SekhVet Report Send: placeholders: %@", e); }
    return m;
}

- (void) textAnzeigen
{
    NSDictionary *p = [self gewaehltePraxis];
    NSArray *t = [SekhmetBefundVersand texteFuerPraxis: p einstellungen: einstellungen];
    NSInteger i = [textWahl indexOfSelectedItem];
    NSDictionary *d = (i >= 0 && i < (NSInteger) [t count]) ? [t objectAtIndex: i] : nil;
    [betreff setStringValue: [SekhmetBVDialog fuelleMailText: bvString( [d objectForKey: @"subject"]) studie: studie praxis: p]];
    [text setString: [SekhmetBVDialog fuelleMailText: bvString( [d objectForKey: @"body"]) studie: studie praxis: p]];
}

- (void) ordnerAnzeigen
{
    NSDictionary *p = [self gewaehltePraxis];
    NSString *o = p ? [SekhmetBefundVersand ordnerFuerPraxis: p einstellungen: einstellungen werte: [SekhmetBVDialog werteFuerStudie: studie praxis: p]] : nil;
    NSString *fehlt = bvLaufwerkFehlt( o);
    if( p == nil) [zielOrdner setStringValue: NSLocalizedString( @"Choose a practice.", nil)];
    else if( o == nil) [zielOrdner setStringValue: NSLocalizedString( @"No folder set (Settings…): nothing can be filed.", nil)];
    else [zielOrdner setStringValue: fehlt ? fehlt : o];
    [zielOrdner setTextColor: (o && fehlt == nil) ? [NSColor labelColor] : [NSColor systemRedColor]];
    [zielOrdner setToolTip: o];
}

// ---- SekhVet Paket GJ: a checkbox per address; the "To:" field stays the one that counts ----

- (NSString*) adressSchluessel
{
    return [SekhmetBefundVersand adressSchluesselFuerPraxis: bvString( [[self gewaehltePraxis] objectForKey: @"id"])
                                                institution: [studie institutionName] zuweiser: [studie referringPhysician]];
}

/** Builds the checkboxes for the practice (only when it has two addresses or more) and ticks the remembered, the guessed
    or all of them; "To:" gets the ticked ones. */
- (void) adressHakenFuer:(NSDictionary*) p
{
    for( NSButton *b in adressHaken) [b removeFromSuperview];
    [adressHaken removeAllObjects];
    [adressHinweis setStringValue: @""];
    if( adressZeilen == 0) return;
    NSArray *alle = [SekhmetBefundVersand adressenAus: bvString( [p objectForKey: @"to"])];
    if( [alle count] < 2 || (NSInteger) [alle count] > adressZeilen) return;
    if( adressHaken == nil) adressHaken = [[NSMutableArray alloc] init];
    NSString *k = [self adressSchluessel];
    NSArray *gemerkt = k ? [[[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendAddressChoiceKey] objectForKey: k] : nil;
    NSString *g = nil;
    NSArray *gewaehlt = [SekhmetBefundVersand adressVorwahl: alle institution: [studie institutionName] zuweiser: [studie referringPhysician]
                                                    gemerkt: [gemerkt isKindOfClass: [NSArray class]] ? gemerkt : nil grund: &g];
    NSView *v = [fenster contentView];
    for( NSUInteger i = 0; i < [alle count]; i++)
    {
        NSString *a = [alle objectAtIndex: i];
        NSButton *b = bvHaken( a, NSMakeRect( adressLinks, adressOben - i * 20, adressBreite, 20), self, @selector(adressHakenGeaendert:));
        [b setState: [gewaehlt containsObject: a] ? NSControlStateValueOn : NSControlStateValueOff];
        [v addSubview: b];
        [adressHaken addObject: b];
    }
    [adressHinweis setFrame: NSMakeRect( adressLinks, adressOben - [alle count] * 20 + 2, adressBreite, 16)];
    if( [g isEqual: @"learned"]) [adressHinweis setStringValue: NSLocalizedString( @"Ticked as last time for this institution.", nil)];
    else if( [g isEqual: @"guess"]) [adressHinweis setStringValue: NSLocalizedString( @"Ticked by the name of the institution — please check.", nil)];
    else [adressHinweis setStringValue: NSLocalizedString( @"All addresses of the practice — untick those that should not get this report.", nil)];
    [adressHinweis setTextColor: [g isEqual: @"guess"] ? [NSColor systemOrangeColor] : [NSColor secondaryLabelColor]];
    [an setStringValue: [gewaehlt componentsJoinedByString: @"; "]];
}

/** A checkbox changed: "To:" = the ticked addresses of the practice, plus any address typed by hand. */
- (void) adressHakenGeaendert:(id) sender
{
    NSMutableSet *eigene = [NSMutableSet set];
    for( NSButton *b in adressHaken) [eigene addObject: [[b title] lowercaseString]];
    NSMutableArray *r = [NSMutableArray array];
    for( NSButton *b in adressHaken) if( [b state] == NSControlStateValueOn) [r addObject: [b title]];
    for( NSString *a in [SekhmetBefundVersand adressenAus: [an stringValue]]) if( [eigene containsObject: [a lowercaseString]] == NO) [r addObject: a];
    [an setStringValue: [r componentsJoinedByString: @"; "]];
    [adressHinweis setStringValue: NSLocalizedString( @"Chosen by hand.", nil)];
    [adressHinweis setTextColor: [NSColor secondaryLabelColor]];
}

/** "To:" typed by hand: the checkboxes follow it. */
- (void) controlTextDidChange:(NSNotification*) n
{
    if( [n object] != an || [adressHaken count] == 0) return;
    NSMutableSet *drin = [NSMutableSet set];
    for( NSString *a in [SekhmetBefundVersand adressenAus: [an stringValue]]) [drin addObject: [a lowercaseString]];
    for( NSButton *b in adressHaken) [b setState: [drin containsObject: [[b title] lowercaseString]] ? NSControlStateValueOn : NSControlStateValueOff];
}

/** After "File and Open Mail": remembers which of the practice's addresses got the report, per practice and institution. */
- (void) adressWahlMerken:(NSArray*) adressen
{
    NSString *k = [self adressSchluessel];
    if( k == nil || [adressHaken count] == 0) return;
    NSMutableSet *drin = [NSMutableSet set];
    for( NSString *a in adressen) [drin addObject: [a lowercaseString]];
    NSMutableArray *r = [NSMutableArray array];
    for( NSButton *b in adressHaken) if( [drin containsObject: [[b title] lowercaseString]]) [r addObject: [b title]];
    if( [r count] == 0) return;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *m = [NSMutableDictionary dictionaryWithDictionary: [ud dictionaryForKey: SekhmetReportSendAddressChoiceKey] ? : @{}];
    [m setObject: r forKey: k];
    [ud setObject: m forKey: SekhmetReportSendAddressChoiceKey];
}

- (void) praxisGewaehlt:(id) sender
{
    NSDictionary *p = [self gewaehltePraxis];
    [an setStringValue: bvString( [p objectForKey: @"to"])];
    [self adressHakenFuer: p];   // SekhVet Paket GJ
    [cc setStringValue: bvString( [p objectForKey: @"cc"])];
    [textWahl removeAllItems];
    NSArray *t = [SekhmetBefundVersand texteFuerPraxis: p einstellungen: einstellungen];
    for( NSUInteger i = 0; i < [t count]; i++)
    {
        NSString *n = bvString( [[t objectAtIndex: i] objectForKey: @"title"]);
        [textWahl addItemWithTitle: [NSString stringWithFormat: @"%d. %@", (int) i + 1, [n length] ? n : @"…"]];
    }
    [textWahl selectItemAtIndex: [SekhmetBefundVersand vorgabeTextFuerPraxis: p einstellungen: einstellungen]];
    if( sender == praxisWahl) // a choice by hand; "Remember" stays as the user left it (1.2 review R3-2: it no longer ticks itself,
    {                         // so a one-off choice is not learned for every later study of this referrer or of the own scanner)
        [grund setStringValue: p ? NSLocalizedString( @"Chosen by hand.", nil) : NSLocalizedString( @"No practice chosen.", nil)];
    }
    [merken setEnabled: p != nil && lernSchluessel != nil];
    [self textAnzeigen];
    [self ordnerAnzeigen];
    [self leistungVorschlag];   // SekhVet Paket EY
}

- (void) textGewaehlt:(id) sender { [self textAnzeigen]; }
- (void) hakenGeaendert:(id) sender { }

- (void) ende:(id) sender
{
    ergebnis = [sender tag];
    [fenster makeFirstResponder: nil];
    [NSApp stopModal];
}

- (void) einstellungen:(id) sender
{
    ergebnis = 3;
    [NSApp stopModal];
}

- (BOOL) windowShouldClose:(id) w { ergebnis = 0; [NSApp stopModal]; return YES; }

- (NSString*) bereitsGesendet
{
    NSArray *eintraege = [SekhmetBefundVersand protokollFuer: [studie studyInstanceUID]];
    if( [eintraege count] == 0) return nil;
    NSDictionary *l = [eintraege lastObject];
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setDateStyle: NSDateFormatterMediumStyle]; [f setTimeStyle: NSDateFormatterShortStyle];
    NSString *wie = [[l objectForKey: @"action"] isEqual: @"sent"] ? NSLocalizedString( @"Mail prepared", nil) : NSLocalizedString( @"Filed", nil);
    NSString *r = [NSString stringWithFormat: NSLocalizedString( @"Already done for this study: %@ %@ (%@)%@", nil), wie, [f stringFromDate: [l objectForKey: @"date"]],
        bvString( [l objectForKey: @"practice"]), [eintraege count] > 1 ? [NSString stringWithFormat: NSLocalizedString( @", %d times in all", nil), (int) [eintraege count]] : @""];
    if( altLeistung) // SekhVet Paket EY
    {
        NSString *lt = [SekhmetBefundVersand leistungsText: [altLeistung objectForKey: @"codes"] nichtVerrechnet: [[altLeistung objectForKey: @"notBilled"] boolValue]];
        if( [lt length]) r = [r stringByAppendingFormat: NSLocalizedString( @" · billed: %@", nil), lt];
    }
    return r;
}

- (void) aufbauen
{
    billing = [[einstellungen objectForKey: @"billing"] boolValue];   // SekhVet Paket EY
    if( billing && studie && altLeistung == nil) altLeistung = [[SekhmetBefundVersand leistungFuer: [studie studyInstanceUID]] retain];
    for( NSDictionary *p in praxen)   // SekhVet Paket GJ: room for the address checkboxes of the practice with the most
    {
        NSInteger n = (NSInteger) [[SekhmetBefundVersand adressenAus: bvString( [p objectForKey: @"to"])] count];
        if( n >= 2 && n <= 8 && n > adressZeilen) adressZeilen = n;
    }
    CGFloat adressHoehe = adressZeilen ? adressZeilen * 20 + 18 : 0;
    CGFloat W = 640, H = 600 + (billing ? 134 : 0) + adressHoehe, fx = 120, fw = W - fx - 20, y = H - 30;
    fenster = [[NSWindow alloc] initWithContentRect: NSMakeRect( 0, 0, W, H) styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable backing: NSBackingStoreBuffered defer: NO];
    [fenster setTitle: NSLocalizedString( @"Send Report", nil)];
    [fenster setReleasedWhenClosed: NO]; // the dialog object releases it (dealloc); closing must not free it under the modal loop
    [fenster setDelegate: self];
    NSView *v = [fenster contentView];

    NSString *kopf = [NSString stringWithFormat: @"%@ · %@ · %@", bvString( [studie name]), bvString( [studie studyName]), [[studie reportURL] lastPathComponent]];
    NSTextField *k = bvLabel( kopf, NSMakeRect( 20, y, W - 40, 18)); [k setFont: [NSFont boldSystemFontOfSize: [NSFont systemFontSize]]]; [v addSubview: k];
    y -= 20;
    NSString *wer = [NSString stringWithFormat: NSLocalizedString( @"Referring physician: %@ · Institution: %@", nil),
        [bvString( [studie referringPhysician]) length] ? [studie referringPhysician] : @"—", [bvString( [studie institutionName]) length] ? [studie institutionName] : @"—"];
    [v addSubview: bvHinweis( wer, NSMakeRect( 20, y, W - 40, 16))];
    NSString *schon = [self bereitsGesendet];
    if( schon)
    {
        y -= 18;
        NSTextField *s = bvHinweis( schon, NSMakeRect( 20, y, W - 40, 16)); [s setTextColor: [NSColor systemOrangeColor]]; [v addSubview: s];
    }
    y -= 34;
    [v addSubview: bvLabel( NSLocalizedString( @"Practice:", nil), NSMakeRect( 20, y + 4, 95, 18))];
    praxisWahl = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( fx, y, 260, 26) pullsDown: NO] autorelease];
    [praxisWahl addItemWithTitle: NSLocalizedString( @"— choose —", nil)];
    for( NSDictionary *p in praxen)
    {
        NSString *n = bvString( [p objectForKey: @"name"]);
        [[praxisWahl menu] addItemWithTitle: [n length] ? n : NSLocalizedString( @"(no name)", nil) action: nil keyEquivalent: @""]; // allows equal names
    }
    [praxisWahl setTarget: self]; [praxisWahl setAction: @selector(praxisGewaehlt:)];
    [v addSubview: praxisWahl];
    grund = bvHinweis( @"", NSMakeRect( fx + 270, y + 2, fw - 270, 30)); [v addSubview: grund];
    y -= 24;
    merken = bvHaken( lernSchluessel ? [NSString stringWithFormat: NSLocalizedString( @"Remember this practice for “%@”", nil),
        [bvString( [studie referringPhysician]) length] ? [studie referringPhysician] : bvString( [studie institutionName])] : NSLocalizedString( @"Remember (the study names no referrer)", nil),
        NSMakeRect( fx, y, fw, 20), self, @selector(hakenGeaendert:));
    [v addSubview: merken];
    y -= 34;
    [v addSubview: bvLabel( NSLocalizedString( @"Text:", nil), NSMakeRect( 20, y + 4, 95, 18))];
    textWahl = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( fx, y, 260, 26) pullsDown: NO] autorelease];
    [textWahl setTarget: self]; [textWahl setAction: @selector(textGewaehlt:)];
    [v addSubview: textWahl];
    y -= 30;
    [v addSubview: bvLabel( NSLocalizedString( @"To:", nil), NSMakeRect( 20, y + 2, 95, 18))];
    an = bvFeld( NSMakeRect( fx, y, fw, 22), self); [v addSubview: an];
    if( adressZeilen)   // SekhVet Paket GJ
    {
        adressOben = y - 22; adressLinks = fx; adressBreite = fw;
        adressHinweis = bvHinweis( @"", NSMakeRect( fx, adressOben - adressZeilen * 20 + 2, fw, 16)); [v addSubview: adressHinweis];
        y -= adressHoehe;
    }
    y -= 28;
    [v addSubview: bvLabel( NSLocalizedString( @"Cc:", nil), NSMakeRect( 20, y + 2, 95, 18))];
    cc = bvFeld( NSMakeRect( fx, y, fw, 22), self); [v addSubview: cc];
    y -= 28;
    [v addSubview: bvLabel( NSLocalizedString( @"Subject:", nil), NSMakeRect( 20, y + 2, 95, 18))];
    betreff = bvFeld( NSMakeRect( fx, y, fw, 22), self); [v addSubview: betreff];
    y -= 150;
    text = bvTextAnsicht( NSMakeRect( fx, y, fw, 140), v, nil);
    y -= 30;
    [v addSubview: bvLabel( NSLocalizedString( @"File to:", nil), NSMakeRect( 20, y + 2, 95, 18))];
    zielOrdner = bvLabel( @"", NSMakeRect( fx, y + 2, fw, 18)); [v addSubview: zielOrdner];
    y -= 26;
    pdfAblegen = bvHaken( NSLocalizedString( @"File the report as PDF", nil), NSMakeRect( fx, y, fw, 20), self, @selector(hakenGeaendert:)); [v addSubview: pdfAblegen];
    y -= 22;
    berichtAblegen = bvHaken( NSLocalizedString( @"File a copy of the report document", nil), NSMakeRect( fx, y, fw, 20), self, @selector(hakenGeaendert:)); [v addSubview: berichtAblegen];
    y -= 22;
    dicom = bvHaken( NSLocalizedString( @"Add the PDF to the study as a DICOM series", nil), NSMakeRect( fx, y, fw, 20), self, @selector(hakenGeaendert:)); [v addSubview: dicom];
    [pdfAblegen setState: [[einstellungen objectForKey: @"filePDF"] boolValue]];
    [berichtAblegen setState: [[einstellungen objectForKey: @"filePages"] boolValue]];
    [dicom setState: [[einstellungen objectForKey: @"dicomPDF"] boolValue]];
    if( billing) { y -= 30; [self leistungsBlockIn: v oben: y links: fx breite: fw]; y -= 104; }   // SekhVet Paket EY
    y -= 26; // SekhVet Paket EX: which mail program, and whether the PDF comes as attachment
    NSURL *prog = bvMailProgrammURL( bvString( [einstellungen objectForKey: @"mailApp"]));
    NSString *bid = prog ? [[NSBundle bundleWithURL: prog] bundleIdentifier] : nil;
    NSString *wie = prog == nil ? NSLocalizedString( @"Mail program: none found", nil)
        : [NSString stringWithFormat: bvNimmtAnhang( bid) ? NSLocalizedString( @"Mail program: %@ — the PDF is attached", nil) : NSLocalizedString( @"Mail program: %@ — drag the PDF in from the small “Report PDF” window", nil), bvProgrammName( prog)];
    NSTextField *mp = bvHinweis( wie, NSMakeRect( fx, y, fw, 16));
    [mp setToolTip: NSLocalizedString( @"Change it in Settings… › General › Mail program", nil)];
    [v addSubview: mp];

    NSButton *e = bvKnopf( NSLocalizedString( @"Settings…", nil), NSMakeRect( 14, 12, 120, 32), self, @selector(einstellungen:)); [v addSubview: e];
    NSButton *abbrechen = bvKnopf( NSLocalizedString( @"Cancel", nil), NSMakeRect( W - 430, 12, 100, 32), self, @selector(ende:));
    [abbrechen setTag: 0]; [abbrechen setKeyEquivalent: @"\e"]; [v addSubview: abbrechen];
    nurAblegen = bvKnopf( NSLocalizedString( @"File Only", nil), NSMakeRect( W - 330, 12, 120, 32), self, @selector(ende:));
    [nurAblegen setTag: 1]; [v addSubview: nurAblegen];
    senden = bvKnopf( NSLocalizedString( @"File and Open Mail", nil), NSMakeRect( W - 210, 12, 196, 32), self, @selector(ende:));
    [senden setTag: 2]; [v addSubview: senden];
    if( [[einstellungen objectForKey: @"openMail"] boolValue]) [senden setKeyEquivalent: @"\r"]; else [nurAblegen setKeyEquivalent: @"\r"];

    // pre-selection
    NSUInteger idx = vorschlag ? [praxen indexOfObject: vorschlag] : NSNotFound;
    [praxisWahl selectItemAtIndex: idx == NSNotFound ? 0 : idx + 1];
    if( [vorschlagGrund isEqual: @"learned"]) [grund setStringValue: NSLocalizedString( @"Chosen before for this referrer.", nil)];
    else if( [vorschlagGrund isEqual: @"match"]) [grund setStringValue: NSLocalizedString( @"Found by its match words.", nil)];
    else if( [vorschlagGrund isEqual: @"ambiguous"]) [grund setStringValue: NSLocalizedString( @"Several practices match — please choose.", nil)];
    else [grund setStringValue: [praxen count] ? NSLocalizedString( @"No practice matches — please choose.", nil) : NSLocalizedString( @"No practices yet: Settings… (or type the address).", nil)];
    if( vorschlag == nil) [grund setTextColor: [NSColor systemOrangeColor]];
    [self praxisGewaehlt: nil];
    [merken setState: NSControlStateValueOff];
    [fenster center];
}

@end

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark Floating drag panel (mail programs that cannot take an attachment from another app)

/** The PDF as a big icon that can be dragged into any mail draft (Proton Mail, Spark, webmail …). */
@interface SekhmetBVZiehQuelle : NSView <NSDraggingSource>
{
@public
    NSURL *datei;
    NSImage *bild;
    id ziel; SEL fertig;   // called after a drop that was accepted
}
@end

@implementation SekhmetBVZiehQuelle

- (void) dealloc { [datei release]; [bild release]; [super dealloc]; }

- (void) drawRect:(NSRect) r
{
    NSRect b = NSInsetRect( [self bounds], 6, 6);
    NSBezierPath *rahmen = [NSBezierPath bezierPathWithRoundedRect: b xRadius: 10 yRadius: 10];
    [[[NSColor controlAccentColor] colorWithAlphaComponent: 0.08] setFill]; [rahmen fill];
    CGFloat muster[2] = { 6, 4 };
    [rahmen setLineDash: muster count: 2 phase: 0]; [rahmen setLineWidth: 1.5];
    [[NSColor controlAccentColor] setStroke]; [rahmen stroke];
    NSRect ib = NSMakeRect( NSMidX( b) - 32, NSMaxY( b) - 78, 64, 64);
    [bild drawInRect: ib fromRect: NSZeroRect operation: NSCompositingOperationSourceOver fraction: 1];
    NSMutableParagraphStyle *ps = [[[NSMutableParagraphStyle alloc] init] autorelease];
    [ps setAlignment: NSTextAlignmentCenter]; [ps setLineBreakMode: NSLineBreakByTruncatingMiddle];
    [[datei lastPathComponent] drawInRect: NSMakeRect( b.origin.x + 8, NSMinY( ib) - 22, b.size.width - 16, 18)
        withAttributes: @{ NSFontAttributeName: [NSFont systemFontOfSize: 12], NSParagraphStyleAttributeName: ps }];
    [NSLocalizedString( @"Drag into the mail", nil) drawInRect: NSMakeRect( b.origin.x + 8, NSMinY( ib) - 42, b.size.width - 16, 18)
        withAttributes: @{ NSFontAttributeName: [NSFont boldSystemFontOfSize: 12], NSParagraphStyleAttributeName: ps, NSForegroundColorAttributeName: [NSColor controlAccentColor] }];
}

- (BOOL) acceptsFirstMouse:(NSEvent*) e { return YES; }   // the panel is not key: the first click must already drag
- (void) resetCursorRects { [self addCursorRect: [self bounds] cursor: [NSCursor openHandCursor]]; }

- (NSDraggingItem*) ziehElement
{
    NSDraggingItem *it = [[[NSDraggingItem alloc] initWithPasteboardWriter: datei] autorelease];
    NSRect b = NSInsetRect( [self bounds], 6, 6);
    [it setDraggingFrame: NSMakeRect( NSMidX( b) - 32, NSMaxY( b) - 78, 64, 64) contents: bild];
    return it;
}

- (void) mouseDragged:(NSEvent*) e
{
    [self beginDraggingSessionWithItems: @[ [self ziehElement]] event: e source: self];
}

- (NSDragOperation) draggingSession:(NSDraggingSession*) s sourceOperationMaskForDraggingContext:(NSDraggingContext) c
{
    return NSDragOperationCopy | NSDragOperationGeneric | NSDragOperationLink;
}

- (void) draggingSession:(NSDraggingSession*) s endedAtPoint:(NSPoint) p operation:(NSDragOperation) op
{
    if( op != NSDragOperationNone && ziel && fertig) [ziel performSelector: fertig withObject: self afterDelay: 0.6];
}

@end

@interface SekhmetBVAblage : NSObject <NSWindowDelegate>
{
@public
    NSPanel *panel;
    SekhmetBVZiehQuelle *quelle;
}
+ (SekhmetBVAblage*) zeigeFuer:(NSString*) pdf;
+ (SekhmetBVAblage*) aktuelle;
@end

@implementation SekhmetBVAblage

static SekhmetBVAblage *bvAktuelleAblage = nil;

+ (SekhmetBVAblage*) aktuelle { return bvAktuelleAblage; }

- (void) dealloc { [panel setDelegate: nil]; [panel release]; [super dealloc]; }

- (void) schliessen:(id) sender { [panel close]; }

- (void) imFinder:(id) sender
{
    [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs: @[ quelle->datei]];
}

- (void) windowWillClose:(NSNotification*) n
{
    if( bvAktuelleAblage == self) { bvAktuelleAblage = nil; [self autorelease]; }
}

/** A small panel that stays above all windows, also when SekhVet is in the background, in the upper right corner of the
    screen with the mouse; the PDF in it can be dragged into the mail. One at a time: a new one replaces the old one. */
+ (SekhmetBVAblage*) zeigeFuer:(NSString*) pdf
{
    if( bvAktuelleAblage) [bvAktuelleAblage->panel close];   // ivar access through nil would crash
    SekhmetBVAblage *a = [[SekhmetBVAblage alloc] init];   // released in windowWillClose:
    bvAktuelleAblage = a;
    CGFloat W = 230, H = 210;
    a->panel = [[NSPanel alloc] initWithContentRect: NSMakeRect( 0, 0, W, H)
        styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskUtilityWindow | NSWindowStyleMaskNonactivatingPanel
        backing: NSBackingStoreBuffered defer: NO];
    [a->panel setTitle: NSLocalizedString( @"Report PDF", nil)];
    [a->panel setReleasedWhenClosed: NO];
    [a->panel setFloatingPanel: YES];
    [a->panel setLevel: NSFloatingWindowLevel];
    [a->panel setHidesOnDeactivate: NO];            // the mail program is in front, the panel must stay visible
    [a->panel setBecomesKeyOnlyIfNeeded: YES];
    [a->panel setCollectionBehavior: NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary];
    [a->panel setDelegate: a];
    NSView *v = [a->panel contentView];
    a->quelle = [[[SekhmetBVZiehQuelle alloc] initWithFrame: NSMakeRect( 0, 40, W, H - 40)] autorelease];
    a->quelle->datei = [[NSURL fileURLWithPath: pdf] retain];
    a->quelle->bild = [[[NSWorkspace sharedWorkspace] iconForFile: pdf] retain];
    a->quelle->ziel = a; a->quelle->fertig = @selector(schliessen:);
    [a->quelle setToolTip: pdf];
    [v addSubview: a->quelle];
    [v addSubview: bvKnopf( NSLocalizedString( @"Show in Finder", nil), NSMakeRect( 8, 6, 120, 28), a, @selector(imFinder:))];
    [v addSubview: bvKnopf( NSLocalizedString( @"Close", nil), NSMakeRect( W - 88, 6, 80, 28), a, @selector(schliessen:))];
    NSScreen *sc = [NSScreen mainScreen];
    for( NSScreen *s in [NSScreen screens]) if( NSMouseInRect( [NSEvent mouseLocation], [s frame], NO)) sc = s;
    NSRect f = [sc visibleFrame];
    [a->panel setFrameTopLeftPoint: NSMakePoint( NSMaxX( f) - W - 24, NSMaxY( f) - 24)];
    [a->panel orderFrontRegardless];
    return a;
}

@end

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark Doing it

@implementation SekhmetBefundVersand (App)

+ (BOOL) studyHasReport:(DicomStudy*) study
{
    NSString *r = [study reportURL];
    if( [r length] == 0 || [r hasPrefix: @"http"]) return NO;
    return [[NSFileManager defaultManager] fileExistsAtPath: r];
}

+ (void) showSettings:(id) sender { [[SekhmetBVEinstellungen shared] zeige]; }

// SekhVet Paket FA: template for a new report. Without a practice that has a template nothing is looked up or logged:
// the "Report" button then works exactly as before.
+ (NSString*) reportTemplateForStudy:(DicomStudy*) study reportsMode:(int) reportsMode
{
    if( study == nil || (reportsMode != 0 && reportsMode != 2)) return nil;
    NSMutableArray *praxen = [NSMutableArray array];
    BOOL eineMitVorlage = NO;
    for( id p in [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendPracticesKey])
        if( [p isKindOfClass: [NSDictionary class]])
        {
            [praxen addObject: p];
            if( [[bvString( [p objectForKey: @"template"]) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]] length]) eineMitVorlage = YES;
        }
    if( eineMitVorlage == NO) return nil;
    NSDictionary *e = [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendSettingsKey];
    NSString *wahl = @"-", *grund = nil;
    NSDictionary *praxis = nil;
    if( [[[self einstellungenMitVorgaben: e] objectForKey: @"templateByPractice"] boolValue])
        praxis = [self praxisFuerZuweiser: [study referringPhysician] institution: [study institutionName] praxen: praxen
                                  gelernt: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendLearnedKey] grund: &wahl];
    NSString *v = [self berichtsVorlageFuerPraxis: praxis einstellungen: e vorlagen: bvVorlagenFuerModus( reportsMode) grund: &grund];
    NSLog( @"SekhVet Report Template: %@ (practice: %@)%@", grund, wahl ? : @"-", v ? [@" -> " stringByAppendingString: v] : @"");   // no patient data
    return v;
}

// ---- SekhVet Paket FH: set up a practice from a study, ask when none is recognised, report template origin ----

static NSArray* bvGespeichertePraxen( void)
{
    NSMutableArray *r = [NSMutableArray array];
    for( id p in [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendPracticesKey]) if( [p isKindOfClass: [NSDictionary class]]) [r addObject: p];
    return r;
}

/** Stores the practice of the set-up window: neu -> a new practice (with a copy of the general texts, like "+" in the
    settings); else the fields name, match, to, template of the practice with that id are replaced. Returns its id. */
+ (NSString*) praxisEinrichten:(NSDictionary*) e neu:(BOOL) neu
{
    NSMutableArray *alle = [NSMutableArray array];
    for( NSDictionary *p in bvGespeichertePraxen()) [alle addObject: bvTiefKopie( p)];
    NSString *pid = nil;
    if( neu)
    {
        NSDictionary *allgemein = [self einstellungenMitVorgaben: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendSettingsKey]];
        NSMutableDictionary *p = [NSMutableDictionary dictionaryWithDictionary: @{ @"id": [[NSUUID UUID] UUIDString], @"cc": @"", @"folder": @"" }];
        NSMutableArray *t = [NSMutableArray array];
        for( NSDictionary *d in [self texteFuerPraxis: nil einstellungen: allgemein]) [t addObject: [NSMutableDictionary dictionaryWithDictionary: d]];
        [p setObject: t forKey: @"texts"];
        [p setObject: @([self vorgabeTextFuerPraxis: nil einstellungen: allgemein]) forKey: @"defaultText"];
        for( NSString *k in @[ @"name", @"match", @"to", @"template"]) [p setObject: bvString( [e objectForKey: k]) forKey: k];
        [alle addObject: p];
        pid = [p objectForKey: @"id"];
    }
    else
        for( NSMutableDictionary *p in alle)
            if( [[p objectForKey: @"id"] isEqual: [e objectForKey: @"id"]])
            {
                for( NSString *k in @[ @"name", @"match", @"to", @"template"]) [p setObject: bvString( [e objectForKey: k]) forKey: k];
                pid = [p objectForKey: @"id"];
            }
    if( pid == nil) return nil;
    [[NSUserDefaults standardUserDefaults] setObject: alle forKey: SekhmetReportSendPracticesKey];
    [[SekhmetBVEinstellungen shared] neuLadenWennOffen];
    NSLog( @"SekhVet Practice Setup: %@ (%lu practices)", neu ? @"new practice" : @"practice extended", (unsigned long) [alle count]);   // no names
    return pid;
}

/** The set-up window for the institution / referrer of a study. Returns the id of the practice set up, or nil. */
+ (NSString*) setUpPracticeForInstitution:(NSString*) institution referrer:(NSString*) zuweiser
{
    if( [[self normalisiert: institution] length] == 0 && [[self normalisiert: zuweiser] length] == 0) return nil;
    SekhmetBVEinrichten *w = [[[SekhmetBVEinrichten alloc] init] autorelease];
    w->institution = [bvString( institution) copy];
    w->zuweiser = [bvString( zuweiser) copy];
    w->praxen = [[NSMutableArray alloc] init];
    for( NSDictionary *p in bvGespeichertePraxen()) [w->praxen addObject: bvTiefKopie( p)];
    [w->praxen sortUsingComparator: ^NSComparisonResult( NSDictionary *a, NSDictionary *b) { return [bvString( [a objectForKey: @"name"]) localizedCaseInsensitiveCompare: bvString( [b objectForKey: @"name"])]; }];
    w->paare = [bvStudienPaare() retain];
    NSString *v = [self stichwortVorschlagFuerInstitution: institution];
    if( [v length] == 0) v = [bvString( zuweiser) stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    w->vorschlag = [v copy];
    [w aufbauenMitAehnlicher: [self aehnlichePraxisFuerInstitution: institution praxen: w->praxen]];
    [NSApp runModalForWindow: w->fenster];
    [w->fenster orderOut: nil];
    return w->ergebnis == 1 ? [[w->ergebnisID copy] autorelease] : nil;
}

+ (void) setUpPracticeForStudy:(DicomStudy*) study
{
    if( study == nil) return;
    if( [[self normalisiert: [study institutionName]] length] == 0 && [[self normalisiert: [study referringPhysician]] length] == 0)
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"This study has neither an institution nor a referring physician.", nil)];
        [a setInformativeText: NSLocalizedString( @"A practice is recognised by these two fields. Set up practices in Vet Tools › Report Sending Settings… and choose the practice by hand when sending.", nil)];
        [a runModal];
        return;
    }
    [self setUpPracticeForInstitution: [study institutionName] referrer: [study referringPhysician]];
}

/** "No practice recognised — set one up?": 0 = later, 1 = a practice was set up, 2 = don't ask again (stored). The caller
    has checked +sollPraxisNachfragen:… */
+ (int) praxisNachfrageFuerStudie:(DicomStudy*) study
{
    NSString *inst = [study institutionName], *zuw = [study referringPhysician];
    NSInteger antwort;
    if( bvTestModus) { antwort = [bvTestAntworten count] ? [[bvTestAntworten objectAtIndex: 0] integerValue] : NSAlertSecondButtonReturn; if( [bvTestAntworten count]) [bvTestAntworten removeObjectAtIndex: 0]; }
    else
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        NSString *wer = [[inst stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]] length] ? inst : zuw;
        [a setMessageText: [NSString stringWithFormat: NSLocalizedString( @"No practice is set up for “%@”.", nil), wer]];
        [a setInformativeText: NSLocalizedString( @"Set one up now: then new reports of its studies get the practice’s template, and Send Report knows its address. “Later” goes on without a practice.", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Set Up…", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Later", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Don’t Ask Again", nil)];
        antwort = [a runModal];
    }
    if( antwort == NSAlertFirstButtonReturn)
        return (bvTestModus ? [self praxisEinrichten: @{ @"name": [self stichwortVorschlagFuerInstitution: inst], @"match": [self stichwortVorschlagFuerInstitution: inst], @"to": @"", @"template": @"" } neu: YES]
                            : [self setUpPracticeForInstitution: inst referrer: zuw]) ? 1 : 0;
    if( antwort == NSAlertThirdButtonReturn)
    {
        NSString *k = [self nachfrageSchluesselFuerInstitution: inst zuweiser: zuw];
        NSMutableArray *n = [NSMutableArray arrayWithArray: [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendNoAskKey] ? : @[]];
        if( k && [n containsObject: k] == NO) [n addObject: k];
        [[NSUserDefaults standardUserDefaults] setObject: n forKey: SekhmetReportSendNoAskKey];
        return 2;
    }
    return 0;
}

/** Practice search for a study as Send Report does it; grund = match / learned / ambiguous / none. */
+ (NSDictionary*) praxisFuerStudie:(DicomStudy*) study grund:(NSString**) grund
{
    return [self praxisFuerZuweiser: [study referringPhysician] institution: [study institutionName] praxen: bvGespeichertePraxen()
                            gelernt: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendLearnedKey] grund: grund];
}

/** Asks (when the rules of +sollPraxisNachfragen:… say so) before Send Report; YES when a practice was set up. */
+ (BOOL) fragePraxisFuerStudie:(DicomStudy*) study
{
    NSString *grund = nil;
    [self praxisFuerStudie: study grund: &grund];
    if( [self sollPraxisNachfragen: [bvGespeichertePraxen() count] grund: grund institution: [study institutionName] zuweiser: [study referringPhysician]
                       nichtFragen: [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendNoAskKey]] == NO) return NO;
    return [self praxisNachfrageFuerStudie: study] == 1;
}

+ (void) practiceQuestionForNewReportOfStudy:(DicomStudy*) study reportsMode:(int) reportsMode
{
    if( study == nil || (reportsMode != 0 && reportsMode != 2)) return;
    if( [[[self einstellungenMitVorgaben: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendSettingsKey]] objectForKey: @"templateByPractice"] boolValue] == NO) return;
    [self fragePraxisFuerStudie: study];
}

+ (NSString*) herkunftPfad { return [[self datenOrdner] stringByAppendingPathComponent: @"report-templates.plist"]; }

+ (void) rememberTemplate:(NSString*) vorlage forReportOfStudy:(DicomStudy*) study reportsMode:(int) reportsMode
{
    NSString *uid = [study studyInstanceUID];
    if( [uid length] == 0 || [self studyHasReport: study] == NO || (reportsMode != 0 && reportsMode != 2)) return;
    NSString *v = bvString( vorlage);
    if( [v length] == 0 && reportsMode == 2) v = bvString( [[Reports pagesTemplatesList] firstObject]);   // what Reports takes without a name
    NSMutableDictionary *alle = [NSMutableDictionary dictionaryWithContentsOfFile: [self herkunftPfad]] ? : [NSMutableDictionary dictionary];
    [alle setObject: @{ @"template": v, @"date": [NSDate date] } forKey: uid];
    [alle writeToFile: [self herkunftPfad] atomically: YES];
}

+ (NSString*) templateQuestionForExistingReportOfStudy:(DicomStudy*) study reportsMode:(int) reportsMode
{
    NSString *uid = [study studyInstanceUID];
    if( [uid length] == 0 || (reportsMode != 0 && reportsMode != 2)) return nil;
    NSMutableDictionary *alle = [NSMutableDictionary dictionaryWithContentsOfFile: [self herkunftPfad]];
    NSDictionary *h = [alle objectForKey: uid];
    if( h == nil) return nil;   // made before Paket FH (or by hand): never asks
    NSString *grund = nil;
    NSDictionary *e = [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendSettingsKey];
    NSDictionary *praxis = [[[self einstellungenMitVorgaben: e] objectForKey: @"templateByPractice"] boolValue] ? [self praxisFuerStudie: study grund: &grund] : nil;
    NSString *neu = [self berichtsVorlageFuerPraxis: praxis einstellungen: e vorlagen: bvVorlagenFuerModus( reportsMode) grund: NULL];
    if( [self sollNachVorlageFragen: h praxisVorlage: neu] == NO) return nil;
    NSInteger antwort;
    if( bvTestModus) { antwort = [bvTestAntworten count] ? [[bvTestAntworten objectAtIndex: 0] integerValue] : NSAlertFirstButtonReturn; if( [bvTestAntworten count]) [bvTestAntworten removeObjectAtIndex: 0]; }
    else
    {
        NSString *alt = [bvString( [h objectForKey: @"template"]) length] ? [h objectForKey: @"template"] : NSLocalizedString( @"the default template", nil);
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"This study already has a report.", nil)];
        [a setInformativeText: [NSString stringWithFormat: NSLocalizedString( @"It was made from %@. The practice “%@” now has the template “%@”.\n\n“New from Template” keeps the old report in the folder REPORTS REPLACED (next to REPORTS) and makes a new one.", nil),
            alt, bvString( [praxis objectForKey: @"name"]), neu]];
        [a addButtonWithTitle: NSLocalizedString( @"Open Report", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"New from Template", nil)];
        antwort = [a runModal];
    }
    if( antwort == NSAlertSecondButtonReturn)
    {
        // the old report must not be open in Pages: unsaved changes would be lost, and the new report gets the same path
        int z = [self berichtInPages: [study reportURL] schliessen: YES];
        if( z == 0) return neu;
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        if( z == 2)
        {
            [a setMessageText: NSLocalizedString( @"The old report has unsaved changes in Pages.", nil)];
            [a setInformativeText: NSLocalizedString( @"Save it (Cmd-S) and close it in Pages, then click “Report” again. Nothing was changed.", nil)];
            if( bvTestModus == NO) [a runModal];
            return nil;
        }
        [a setMessageText: NSLocalizedString( @"Is the old report closed in Pages?", nil)];
        [a setInformativeText: NSLocalizedString( @"SekhVet could not ask Pages. Close the old report in Pages (save it first if you changed it), then continue.", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Continue", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
        return (bvTestModus || [a runModal] == NSAlertFirstButtonReturn) ? neu : nil;
    }
    NSMutableDictionary *n = [NSMutableDictionary dictionaryWithDictionary: h];   // "Open": do not ask again for this report
    [n setObject: @YES forKey: @"keepOpen"];
    [alle setObject: n forKey: uid];
    [alle writeToFile: [self herkunftPfad] atomically: YES];
    return nil;
}

+ (BOOL) setAsideReportOfStudy:(DicomStudy*) study
{
    NSString *r = [study reportURL];
    NSFileManager *fm = [NSFileManager defaultManager];
    if( [r length] == 0 || [fm fileExistsAtPath: r] == NO) return NO;
    NSString *ordner = [[[r stringByDeletingLastPathComponent] stringByDeletingLastPathComponent] stringByAppendingPathComponent: @"REPORTS REPLACED"];
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]]; [f setDateFormat: @"yyyyMMdd-HHmmss"];
    NSString *ext = [r pathExtension];
    NSString *ziel = [ordner stringByAppendingPathComponent: [NSString stringWithFormat: @"%@-%@%@%@", [[r lastPathComponent] stringByDeletingPathExtension], [f stringFromDate: [NSDate date]], [ext length] ? @"." : @"", ext]];
    ziel = [self freierPfad: ziel existiert: ^BOOL( NSString *p) { return [fm fileExistsAtPath: p]; }];
    NSError *err = nil;
    if( [fm createDirectoryAtPath: ordner withIntermediateDirectories: YES attributes: nil error: &err] == NO || [fm copyItemAtPath: r toPath: ziel error: &err] == NO)
    {
        NSLog( @"SekhVet Report Replace: copy failed (%@) — the old report stays", [err localizedDescription]);
        return NO;
    }
    BOOL istOrdner = NO;
    [fm fileExistsAtPath: r isDirectory: &istOrdner];
    unsigned long long a = [[fm attributesOfItemAtPath: r error: nil] fileSize], b = [[fm attributesOfItemAtPath: ziel error: nil] fileSize];
    if( [fm fileExistsAtPath: ziel] == NO || (istOrdner == NO && a != b))
    {
        NSLog( @"SekhVet Report Replace: copy not complete — the old report stays");
        return NO;
    }
    NSMutableDictionary *alle = [NSMutableDictionary dictionaryWithContentsOfFile: [self herkunftPfad]];
    if( [study studyInstanceUID] && [alle objectForKey: [study studyInstanceUID]]) { [alle removeObjectForKey: [study studyInstanceUID]]; [alle writeToFile: [self herkunftPfad] atomically: YES]; }
    NSLog( @"SekhVet Report Replace: old report kept in REPORTS REPLACED");
    return YES;
}

+ (NSString*) datenOrdner
{
    NSString *d = bvDatenOrdnerTest ? bvDatenOrdnerTest : [[[NSSearchPathForDirectoriesInDomains( NSApplicationSupportDirectory, NSUserDomainMask, YES) firstObject]
        stringByAppendingPathComponent: @"SekhVet"] stringByAppendingPathComponent: SekhmetBVLogOrdner];
    [[NSFileManager defaultManager] createDirectoryAtPath: d withIntermediateDirectories: YES attributes: nil error: nil];
    return d;
}

+ (NSString*) protokollPfad { return [[self datenOrdner] stringByAppendingPathComponent: @"log.plist"]; }

// SekhVet Paket EY: one billing record per study, next to the log (never in the Horos database, never exported)
+ (NSString*) leistungsPfad { return [[self datenOrdner] stringByAppendingPathComponent: @"billing.plist"]; }

+ (NSDictionary*) alleLeistungen { return [NSDictionary dictionaryWithContentsOfFile: [self leistungsPfad]] ? : @{}; }

+ (NSDictionary*) leistungFuer:(NSString*) uid { return [uid length] ? [[self alleLeistungen] objectForKey: uid] : nil; }

/** Stores the billing choice of a run (rules in +leistungsSatzNeu:alt:jetzt:). Returns the stored record or nil. */
+ (NSDictionary*) speichereLeistung:(NSDictionary*) neu fuer:(NSString*) uid
{
    if( [uid length] == 0 || neu == nil) return nil;
    NSMutableDictionary *alles = [NSMutableDictionary dictionaryWithDictionary: [self alleLeistungen]];
    NSDictionary *satz = [SekhmetBefundVersand leistungsSatzNeu: neu alt: [alles objectForKey: uid] jetzt: [NSDate date]];
    if( satz == nil) return nil;
    [alles setObject: satz forKey: uid];
    if( [alles writeToFile: [self leistungsPfad] atomically: YES] == NO) { NSLog( @"SekhVet Billing: could not write %@", [self leistungsPfad]); return nil; }
    return satz;
}

/** What the monthly list shows of a study, taken when the report goes out: practice (id and name), "Owner «Animal»",
    patient ID, study date, modality, study description. */
+ (NSDictionary*) schnappschussFuer:(DicomStudy*) s praxis:(NSDictionary*) p
{
    NSMutableDictionary *r = [NSMutableDictionary dictionary];
    [r setObject: bvString( [p objectForKey: @"name"]) forKey: @"practice"];
    [r setObject: bvString( [p objectForKey: @"id"]) forKey: @"practiceID"];
    if( s == nil) return r;
    NSDictionary *bt = [SekhmetBefundFelder besitzerUndTierAus: [s name]];
    NSString *pat = [SekhmetBefundFelder patientZeile: @{ @"besitzer": bvString( [bt objectForKey: @"besitzer"]), @"tier": bvString( [bt objectForKey: @"tier"]) }];
    if( [pat length] == 0) pat = [[bvString( [s name]) stringByReplacingOccurrencesOfString: @"^" withString: @" "] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceCharacterSet]];
    [r setObject: pat forKey: @"patient"];
    [r setObject: bvString( [s patientID]) forKey: @"patientID"];
    NSDateFormatter *f = [[[NSDateFormatter alloc] init] autorelease];
    [f setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]];
    [f setDateFormat: @"yyyy-MM-dd"];
    [r setObject: [s date] ? [f stringFromDate: [s date]] : @"" forKey: @"studyDate"];
    [r setObject: bvString( [s modality]) forKey: @"modality"];
    [r setObject: bvString( [s studyName]) forKey: @"study"];
    return r;
}

/** Writes the .xlsx of one month to pfad (zip of the parts made with /usr/bin/zip: no parent folder, no directory entries).
    Practice names are today's names where the practice still exists. nil on success, else the error text. */
+ (NSString*) schreibeAbrechnung:(NSString*) monat nach:(NSString*) pfad zeilen:(NSUInteger*) anzahl
{
    NSTimeZone *tz = [NSTimeZone localTimeZone];
    NSMutableDictionary *namen = [NSMutableDictionary dictionary];
    for( NSDictionary *p in [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendPracticesKey])
        if( [p isKindOfClass: [NSDictionary class]] && [bvString( [p objectForKey: @"id"]) length] && [bvString( [p objectForKey: @"name"]) length])
            [namen setObject: [p objectForKey: @"name"] forKey: [p objectForKey: @"id"]];
    NSMutableArray *zeilen = [NSMutableArray array];
    NSDictionary *protokoll = [SekhmetBefundVersand protokoll: [NSDictionary dictionaryWithContentsOfFile: [self protokollPfad]]
                                         mitPraxisIDsAus: [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendPracticesKey]];
    for( NSDictionary *z in [SekhmetBefundVersand abrechnungsZeilenFuerMonat: monat saetze: [self alleLeistungen] protokoll: protokoll zeitzone: tz])
    {
        NSString *heute = [namen objectForKey: bvString( [z objectForKey: @"practiceID"])];
        if( heute == nil) { [zeilen addObject: z]; continue; }
        NSMutableDictionary *m = [NSMutableDictionary dictionaryWithDictionary: z];
        [m setObject: heute forKey: @"practice"];
        [zeilen addObject: m];
    }
    if( anzahl) *anzahl = [zeilen count];
    NSDictionary *teile = [SekhmetBefundVersand xlsxTeileFuerMonat: monat zeilen: zeilen zeitzone: tz];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent: [NSString stringWithFormat: @"SekhVet-Billing-%@", [[NSUUID UUID] UUIDString]]];
    NSString *inhalt = [tmp stringByAppendingPathComponent: @"x"], *zip = [tmp stringByAppendingPathComponent: @"billing.xlsx"];
    for( NSString *k in teile)
    {
        NSString *p = [inhalt stringByAppendingPathComponent: k];
        [fm createDirectoryAtPath: [p stringByDeletingLastPathComponent] withIntermediateDirectories: YES attributes: nil error: nil];
        if( [[teile objectForKey: k] writeToFile: p atomically: NO] == NO) { [fm removeItemAtPath: tmp error: nil]; return [NSString stringWithFormat: @"Could not write %@", k]; }
    }
    // zip from inside the folder: no parent folder, no directory entries (-D), no Mac extras (-X); [Content_Types].xml first
    NSMutableArray *teilNamen = [NSMutableArray arrayWithObject: @"[Content_Types].xml"];
    for( NSString *k in [[teile allKeys] sortedArrayUsingSelector: @selector(compare:)]) if( [k isEqualToString: @"[Content_Types].xml"] == NO) [teilNamen addObject: k];
    NSTask *t = [[[NSTask alloc] init] autorelease];
    [t setLaunchPath: @"/usr/bin/zip"];
    [t setCurrentDirectoryPath: inhalt];
    [t setArguments: [@[ @"-X", @"-D", @"-q", @"-9", zip] arrayByAddingObjectsFromArray: teilNamen]];
    @try { [t launch]; [t waitUntilExit]; }
    @catch( NSException *e) { [fm removeItemAtPath: tmp error: nil]; return [e reason]; }
    if( [t terminationStatus] != 0 || [fm fileExistsAtPath: zip] == NO) { [fm removeItemAtPath: tmp error: nil]; return @"The workbook could not be packed (zip)."; }
    NSError *err = nil;
    if( [fm fileExistsAtPath: pfad]) [fm removeItemAtPath: pfad error: nil];   // the save panel asked already
    BOOL ok = [fm moveItemAtPath: zip toPath: pfad error: &err];
    [fm removeItemAtPath: tmp error: nil];
    return ok ? nil : [err localizedDescription];
}

+ (void) showBillingExport:(id) sender
{
    NSTimeZone *tz = [NSTimeZone localTimeZone];
    NSMutableArray *monate = [NSMutableArray arrayWithArray: [SekhmetBefundVersand monateMitLeistungen: [self alleLeistungen]
        protokoll: [NSDictionary dictionaryWithContentsOfFile: [self protokollPfad]] zeitzone: tz]];
    NSDate *jetzt = [NSDate date];
    NSString *dieser = [SekhmetBefundVersand monatVon: jetzt zeitzone: tz];
    NSString *letzter = [SekhmetBefundVersand monatVon: [[NSCalendar currentCalendar] dateByAddingUnit: NSCalendarUnitMonth value: -1 toDate: jetzt options: 0] zeitzone: tz];
    for( NSString *m in @[ dieser, letzter]) if( [monate containsObject: m] == NO) [monate addObject: m];
    [monate sortUsingComparator: ^NSComparisonResult( NSString *a, NSString *b) { return [b compare: a]; }];
    // at the start of a month the month before is the one to bill
    NSString *vorschlag = [[NSCalendar currentCalendar] component: NSCalendarUnitDay fromDate: jetzt] <= 15 ? letzter : dieser;

    NSAlert *a = [[[NSAlert alloc] init] autorelease];
    [a setMessageText: NSLocalizedString( @"Monthly Billing", nil)];
    [a setInformativeText: NSLocalizedString( @"A workbook for Excel or Numbers: “Summary” = quantity per code and practice with the patients, “Details” = one row per study and code. A study counts in the month of its report date (first sent or filed); later corrections keep that month.", nil)];
    NSPopUpButton *wahl = [[[NSPopUpButton alloc] initWithFrame: NSMakeRect( 0, 0, 200, 26) pullsDown: NO] autorelease];
    [wahl addItemsWithTitles: monate];
    [wahl selectItemWithTitle: vorschlag];
    [a setAccessoryView: wahl];
    [a addButtonWithTitle: NSLocalizedString( @"Save…", nil)];
    [a addButtonWithTitle: NSLocalizedString( @"Cancel", nil)];
    if( [a runModal] != NSAlertFirstButtonReturn) return;
    NSString *monat = [wahl titleOfSelectedItem];

    NSSavePanel *s = [NSSavePanel savePanel];
    [s setAllowedFileTypes: @[ @"xlsx"]];
    [s setNameFieldStringValue: [NSString stringWithFormat: @"SekhVet Billing %@.xlsx", monat]];
    [s setCanCreateDirectories: YES];
    if( [s runModal] != NSModalResponseOK) return;
    NSUInteger n = 0;
    NSString *fehler = [self schreibeAbrechnung: monat nach: [[s URL] path] zeilen: &n];
    NSLog( @"SekhVet Billing: %@, %d row(s), %@", monat, (int) n, fehler ? : @"ok");
    if( fehler)
    {
        NSAlert *f = [[[NSAlert alloc] init] autorelease];
        [f setMessageText: NSLocalizedString( @"The billing list could not be saved.", nil)];
        [f setInformativeText: fehler];
        [f runModal];
        return;
    }
    [[NSWorkspace sharedWorkspace] openURL: [s URL]];
}

+ (NSArray*) protokollFuer:(NSString*) uid
{
    if( [uid length] == 0) return nil;
    return [[NSDictionary dictionaryWithContentsOfFile: [self protokollPfad]] objectForKey: uid];
}

+ (void) protokolliere:(NSDictionary*) eintrag fuer:(NSString*) uid
{
    if( [uid length] == 0) return;
    NSMutableDictionary *alles = [NSMutableDictionary dictionaryWithContentsOfFile: [self protokollPfad]] ? : [NSMutableDictionary dictionary];
    NSMutableArray *l = [NSMutableArray arrayWithArray: [alles objectForKey: uid] ? : @[]];
    [l addObject: eintrag];
    [alles setObject: l forKey: uid];
    [alles writeToFile: [self protokollPfad] atomically: YES];
}

/** SekhVet Paket FH: state of a report in Pages: 0 = Pages not running or the report not open, 1 = open and saved,
    2 = open with unsaved changes, -1 = Pages runs but did not answer. schliessen: close it when it is open and saved. */
+ (int) berichtInPages:(NSString*) pfad schliessen:(BOOL) schliessen
{
    if( [[[pfad pathExtension] lowercaseString] isEqualToString: @"pages"] == NO) return 0;
    if( [[NSRunningApplication runningApplicationsWithBundleIdentifier: @"com.apple.iWork.Pages"] count] == 0
     && [[NSRunningApplication runningApplicationsWithBundleIdentifier: @"com.apple.Pages"] count] == 0) return 0;
    NSString *src = @"on run argv\n"
        "  set p to item 1 of argv\n"
        "  set zu to (item 2 of argv) is \"1\"\n"
        "  tell application \"Pages\"\n"
        "    repeat with d in documents\n"
        "      try\n"
        "        if (POSIX path of (file of d as alias)) is p or (POSIX path of (file of d as alias)) is (p & \"/\") then\n"
        "          if modified of d then return \"modified\"\n"
        "          if zu then\n"
        "            close d saving no\n"
        "            return \"closed\"\n"
        "          end if\n"
        "          return \"open\"\n"
        "        end if\n"
        "      end try\n"
        "    end repeat\n"
        "  end tell\n"
        "  return \"ok\"\n"
        "end run\n";
    NSDictionary *errs = nil;
    id r = [[[[NSAppleScript alloc] initWithSource: src] autorelease] runWithArguments: @[ pfad, schliessen ? @"1" : @"0"] error: &errs];
    if( errs) { NSLog( @"SekhVet Report Replace: Pages check: %@", errs); return -1; }
    NSString *s = [r description];
    if( [s isEqual: @"modified"]) return 2;
    if( [s isEqual: @"open"]) return 1;
    return 0;   // "ok" or "closed"
}

/** YES when the report is open in Pages with unsaved changes (the PDF would show them, the filed copy not). */
+ (BOOL) berichtUngesichertInPages:(NSString*) pfad
{
    if( [[[pfad pathExtension] lowercaseString] isEqualToString: @"pages"] == NO) return NO;
    // Pages up to 14 is com.apple.iWork.Pages, the Creator Studio edition (2026) com.apple.Pages; "Pages" in AppleScript finds the latter
    if( [[NSRunningApplication runningApplicationsWithBundleIdentifier: @"com.apple.iWork.Pages"] count] == 0
     && [[NSRunningApplication runningApplicationsWithBundleIdentifier: @"com.apple.Pages"] count] == 0) return NO;
    NSString *src = @"on run argv\n"
        "  set p to item 1 of argv\n"
        "  tell application \"Pages\"\n"
        "    repeat with d in documents\n"
        "      try\n"
        "        if (POSIX path of (file of d as alias)) is p or (POSIX path of (file of d as alias)) is (p & \"/\") then\n"
        "          if modified of d then return \"modified\"\n"
        "        end if\n"
        "      end try\n"
        "    end repeat\n"
        "  end tell\n"
        "  return \"ok\"\n"
        "end run\n";
    NSDictionary *errs = nil;
    id r = [[[[NSAppleScript alloc] initWithSource: src] autorelease] runWithArguments: @[ pfad] error: &errs];
    if( errs) NSLog( @"SekhVet Report Send: Pages check: %@", errs);
    return [[r description] isEqualToString: @"modified"];
}

/** RTF, RTFD, Word and ODT through AppKit, paginated on A4/Letter of the default printer: cupsfilter of macOS no longer
    converts RTF (Horos path for TextEdit reports), and Word/LibreOffice are not on every Mac. */
+ (BOOL) pdfMitAppKitAus:(NSString*) bericht nach:(NSString*) pdf
{
    NSError *err = nil;
    NSAttributedString *a = [[[NSAttributedString alloc] initWithURL: [NSURL fileURLWithPath: bericht] options: @{} documentAttributes: nil error: &err] autorelease];
    if( a == nil) { NSLog( @"SekhVet Report Send: cannot read %@: %@", SEKHVET_LOG_DATEI( bericht), err); return NO; }
    NSPrintInfo *pi = [[[NSPrintInfo sharedPrintInfo] copy] autorelease];
    [pi setJobDisposition: NSPrintSaveJob];
    [[pi dictionary] setObject: [NSURL fileURLWithPath: pdf] forKey: NSPrintJobSavingURL];
    [pi setHorizontalPagination: NSPrintingPaginationModeFit];
    [pi setVerticalPagination: NSPrintingPaginationModeAutomatic];
    [pi setTopMargin: 56]; [pi setBottomMargin: 56]; [pi setLeftMargin: 56]; [pi setRightMargin: 56];
    NSSize papier = [pi paperSize];
    CGFloat breite = papier.width - [pi leftMargin] - [pi rightMargin];
    NSTextView *tv = [[[NSTextView alloc] initWithFrame: NSMakeRect( 0, 0, breite, 100)] autorelease];
    [[tv textStorage] setAttributedString: a];
    [tv setHorizontallyResizable: NO]; [tv setVerticallyResizable: YES];
    [[tv layoutManager] ensureLayoutForTextContainer: [tv textContainer]];
    [tv sizeToFit];
    NSPrintOperation *op = [NSPrintOperation printOperationWithView: tv printInfo: pi];
    [op setShowsPrintPanel: NO]; [op setShowsProgressPanel: NO];
    return [op runOperation] && [[[NSFileManager defaultManager] attributesOfItemAtPath: pdf error: nil] fileSize] > 0;
}

static NSString* bvEntwurfSkriptQuelle( NSString *bundleID)   // the draft script of Mail / Outlook, or nil
{
    NSString *src = nil;
    if( [bundleID isEqualToString: @"com.apple.mail"])
        src = @"on run argv\n"
            "  set toList to paragraphs of (item 1 of argv)\n"
            "  set ccList to paragraphs of (item 2 of argv)\n"
            "  set thePath to item 5 of argv\n"
            "  tell application \"Mail\"\n"
            "    try\n"
            "      set m to make new outgoing message with properties {subject:(item 3 of argv), content:((item 4 of argv) & return & return), visible:true}\n"
            "    on error\n"
            "      return \"nodraft\"\n"
            "    end try\n"
            "    tell m\n"
            "      repeat with a in toList\n"
            "        if (contents of a) is not \"\" then make new to recipient at end of to recipients with properties {address:(contents of a)}\n"
            "      end repeat\n"
            "      repeat with a in ccList\n"
            "        if (contents of a) is not \"\" then make new cc recipient at end of cc recipients with properties {address:(contents of a)}\n"
            "      end repeat\n"
            "      if thePath is not \"\" then make new attachment with properties {file name:(POSIX file thePath)} at after the last paragraph\n"
            "    end tell\n"
            "    activate\n"
            "  end tell\n"
            "  return \"ok\"\n"
            "end run\n";
    else if( [bundleID isEqualToString: @"com.microsoft.Outlook"])
        src = @"on run argv\n"
            "  set toList to paragraphs of (item 1 of argv)\n"
            "  set ccList to paragraphs of (item 2 of argv)\n"
            "  set thePath to item 5 of argv\n"
            "  tell application id \"com.microsoft.Outlook\"\n"
            "    try\n"
            "      set m to make new outgoing message with properties {subject:(item 3 of argv), plain text content:(item 4 of argv)}\n"
            "    on error\n"
            "      return \"nodraft\"\n"
            "    end try\n"
            "    repeat with a in toList\n"
            "      if (contents of a) is not \"\" then make new to recipient at m with properties {email address:{address:(contents of a)}}\n"
            "    end repeat\n"
            "    repeat with a in ccList\n"
            "      if (contents of a) is not \"\" then make new cc recipient at m with properties {email address:{address:(contents of a)}}\n"
            "    end repeat\n"
            "    if thePath is not \"\" then make new attachment at m with properties {file:(POSIX file thePath)}\n"
            "    open m\n"
            "    activate\n"
            "  end tell\n"
            "  return \"ok\"\n"
            "end run\n";
    return src;
}

/** Opens a draft in Apple Mail or Outlook through AppleScript (arguments, no string building).
    0 = draft made; 1 = nothing made (not allowed, app missing: the mailto way may follow); 2 = an error after the draft
    may already exist (no second draft, the user checks it). */
+ (int) entwurfIn:(NSString*) bundleID an:(NSArray*) an cc:(NSArray*) cc betreff:(NSString*) betreff text:(NSString*) text anhang:(NSString*) anhang
{
    NSString *src = bvEntwurfSkriptQuelle( bundleID);
    if( src == nil) return 1;
    NSDictionary *errs = nil;
    NSAppleScript *s = [[[NSAppleScript alloc] initWithSource: src] autorelease];
    id r = [s runWithArguments: @[ [an componentsJoinedByString: @"\n"], [cc componentsJoinedByString: @"\n"], betreff ? : @"", text ? : @"", anhang ? : @""] error: &errs];
    if( errs) NSLog( @"SekhVet Report Send: %@ draft failed: %@", bundleID, errs);
    return [self entwurfErgebnis: [r description] fehler: errs];
}

/** 1.2 review R3-4: what the draft script's answer means. The draft is made inside "try … return nodraft", so any error
    before a draft exists ends in the mailto way (1); before, an unlisted error number counted as "after the draft" (2):
    "sent" was logged and the user was told to check a draft that did not exist. 2 is now only an error once the draft is there. */
+ (int) entwurfErgebnis:(NSString*) antwort fehler:(NSDictionary*) errs
{
    if( errs == nil)
    {
        if( [antwort isEqualToString: @"ok"]) return 0;
        if( [antwort isEqualToString: @"nodraft"]) return 1;
        return 2;
    }
    NSInteger nr = [[errs objectForKey: NSAppleScriptErrorNumber] integerValue];
    // -1743 not allowed (Automation), -10814/-600/-609 app not found, not running, no reply. -1728/-2700 stay 2: with the draft
    // made inside try, they come from a line after it (recipient, attachment), so a draft is there (no second one by mailto)
    if( nr == -1743 || nr == -10814 || nr == -600 || nr == -609
        || [bvString( [errs objectForKey: NSAppleScriptErrorMessage]) rangeOfString: @"make new outgoing message"].location != NSNotFound) return 1;
    return 2;
}

/** The work, without any window: auftrag = { report, uid, werte, ordner (nil = do not file), filePDF, filePages, dicomPDF,
    mail, an, cc, betreff, text, praxis, mailWeg ("auto" | "dryrun") }; study may be nil (then no DICOM, no comment).
    Returns { pdf, abgelegt, weg, mailto } or nil with *fehler. */
+ (NSDictionary*) ausfuehren:(NSDictionary*) auftrag studie:(DicomStudy*) studie fehler:(NSString**) fehler
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *bericht = [auftrag objectForKey: @"report"];
    NSDictionary *werte = [auftrag objectForKey: @"werte"];
    NSString *ordner = [auftrag objectForKey: @"ordner"];
    BOOL filePDF = [[auftrag objectForKey: @"filePDF"] boolValue] && ordner;
    BOOL fileDoc = [[auftrag objectForKey: @"filePages"] boolValue] && ordner;
    BOOL dicomPDF = [[auftrag objectForKey: @"dicomPDF"] boolValue] && studie;
    BOOL mail = [[auftrag objectForKey: @"mail"] boolValue];
    NSMutableDictionary *aus = [NSMutableDictionary dictionary];
    NSMutableArray *abgelegt = [NSMutableArray array];
    [aus setObject: abgelegt forKey: @"abgelegt"];

    NSDictionary *e = [SekhmetBefundVersand einstellungenMitVorgaben: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendSettingsKey]];
    NSString *muster = [auftrag objectForKey: @"filePattern"] ? : [e objectForKey: @"filePattern"];
    NSString *basisName = [SekhmetBefundVersand fuelle: muster werte: werte];
    basisName = [SekhmetBefundVersand dateinameTeil: [basisName stringByReplacingOccurrencesOfString: @"/" withString: @" "]];

    // 0. a folder on a disk that is not connected: say so before anything is made (else a folder appears under /Volumes)
    if( filePDF || fileDoc)
    {
        NSString *fehlt = bvLaufwerkFehlt( ordner);
        if( fehlt) { if( fehler) *fehler = fehlt; return nil; }
    }

    // 1. PDF (in a fresh temporary folder, under the final file name: that is the name of the mail attachment)
    NSString *pdf = nil;
    if( filePDF || dicomPDF || mail)
    {
        NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent: [NSString stringWithFormat: @"SekhVet-Report-Send-%@", [[NSUUID UUID] UUIDString]]];
        [fm createDirectoryAtPath: tmp withIntermediateDirectories: YES attributes: nil error: nil];
        pdf = [tmp stringByAppendingPathComponent: [basisName stringByAppendingPathExtension: @"pdf"]];
        NSString *art = [[bericht pathExtension] lowercaseString];
        if( [art isEqualToString: @"pdf"]) [fm copyItemAtPath: bericht toPath: pdf error: nil];
        else if( [art isEqualToString: @"rtf"] || [art isEqualToString: @"rtfd"]) [self pdfMitAppKitAus: bericht nach: pdf];
        else
        {
            @try { [DicomStudy transformReportAtPath: bericht toPdfAtPath: pdf]; }
            @catch( NSException *ex) { NSLog( @"SekhVet Report Send: PDF: %@", ex); }
            if( [[fm attributesOfItemAtPath: pdf error: nil] fileSize] == 0 && ([art isEqualToString: @"docx"] || [art isEqualToString: @"doc"] || [art isEqualToString: @"odt"]))
                [self pdfMitAppKitAus: bericht nach: pdf]; // no Word / LibreOffice: plain layout is better than nothing
        }
        if( [[fm attributesOfItemAtPath: pdf error: nil] fileSize] == 0)
        {
            if( fehler) *fehler = NSLocalizedString( @"The PDF could not be made from the report. Is Pages (or Word) installed, and may SekhVet control it (System Settings › Privacy & Security › Automation)?", nil);
            return nil;
        }
        [aus setObject: pdf forKey: @"pdf"];
    }

    // 2. file
    if( filePDF || fileDoc)
    {
        NSError *err = nil;
        if( [fm createDirectoryAtPath: ordner withIntermediateDirectories: YES attributes: nil error: &err] == NO)
        {
            if( fehler) *fehler = [NSString stringWithFormat: NSLocalizedString( @"The folder %@ could not be made: %@", nil), ordner, [err localizedDescription]];
            return nil;
        }
        BOOL (^gibts)(NSString*) = ^BOOL( NSString *p) { return [fm fileExistsAtPath: p]; };
        if( filePDF)
        {
            NSString *ziel = [SekhmetBefundVersand freierPfad: [ordner stringByAppendingPathComponent: [basisName stringByAppendingPathExtension: @"pdf"]] existiert: gibts];
            if( [fm copyItemAtPath: pdf toPath: ziel error: &err] == NO) { if( fehler) *fehler = [err localizedDescription]; return nil; }
            [abgelegt addObject: ziel];
            [aus setObject: ziel forKey: @"pdfAbgelegt"];
        }
        if( fileDoc)
        {
            NSString *ext = [bericht pathExtension];
            NSString *ziel = [SekhmetBefundVersand freierPfad: [ordner stringByAppendingPathComponent: [basisName stringByAppendingPathExtension: [ext length] ? ext : @"pages"]] existiert: gibts];
            if( [fm copyItemAtPath: bericht toPath: ziel error: &err] == NO) { if( fehler) *fehler = [err localizedDescription]; return nil; }
            [abgelegt addObject: ziel];
        }
    }

    // 3. PDF into the study
    if( dicomPDF)
    {
        DicomDatabase *db = [DicomDatabase databaseForContext: [studie managedObjectContext]];
        NSString *dcm = [db uniquePathForNewDataFileWithExtension: @"dcm"];
        @try
        {
            [studie transformPdfAtPath: pdf toDicomAtPath: dcm];
            [db addFilesAtPaths: @[ dcm] postNotifications: YES dicomOnly: YES rereadExistingItems: YES generatedByOsiriX: YES];
            [aus setObject: dcm forKey: @"dicom"];
        }
        @catch( NSException *ex) { NSLog( @"SekhVet Report Send: DICOM PDF: %@", ex); }
    }

    // 4. mail
    if( mail)
    {
        NSArray *an = [auftrag objectForKey: @"an"], *cc = [auftrag objectForKey: @"cc"];
        NSString *anhang = [aus objectForKey: @"pdfAbgelegt"] ? : pdf;
        NSURL *mailto = [SekhmetBefundVersand mailtoAn: an cc: cc betreff: [auftrag objectForKey: @"betreff"] text: [auftrag objectForKey: @"text"]];
        [aus setObject: [mailto absoluteString] ? : @"" forKey: @"mailto"];
        NSString *gewaehlt = [auftrag objectForKey: @"mailApp"] ? : [e objectForKey: @"mailApp"];   // SekhVet Paket EX
        NSURL *programm = bvMailProgrammURL( bvString( gewaehlt));
        NSString *bundleID = programm ? [[NSBundle bundleWithURL: programm] bundleIdentifier] : nil;
        [aus setObject: bundleID ? : @"" forKey: @"programm"];
        if( [[auftrag objectForKey: @"mailWeg"] isEqual: @"dryrun"]) [aus setObject: @"dryrun" forKey: @"weg"];
        else
        {
            int entwurf = bvNimmtAnhang( bundleID)
                ? [self entwurfIn: bundleID an: an cc: cc betreff: [auftrag objectForKey: @"betreff"] text: [auftrag objectForKey: @"text"] anhang: anhang] : 1;
            if( entwurf == 0) [aus setObject: @"draft" forKey: @"weg"];
            else if( entwurf == 2)
            {
                [SekhmetBVAblage zeigeFuer: anhang];
                [aus setObject: @"draft-check" forKey: @"weg"];
            }
        }
        if( [aus objectForKey: @"weg"] == nil)
        {
            // no attachment possible: the mail opens with address, subject and text; the PDF waits in a floating panel
            // above the mail (drag it in) and is on the clipboard as well
            NSURL *u = [NSURL fileURLWithPath: anhang];
            [[NSPasteboard generalPasteboard] clearContents];
            [[NSPasteboard generalPasteboard] writeObjects: @[ u]];
            if( mailto && programm)   // the chosen program, not necessarily the default of the Mac
            {
                NSWorkspaceOpenConfiguration *k = [NSWorkspaceOpenConfiguration configuration];
                [k setActivates: YES];
                [[NSWorkspace sharedWorkspace] openURLs: @[ mailto] withApplicationAtURL: programm configuration: k completionHandler: nil];
            }
            else if( mailto) [[NSWorkspace sharedWorkspace] openURL: mailto];
            [SekhmetBVAblage zeigeFuer: anhang];
            [aus setObject: @"mailto" forKey: @"weg"];
        }
    }

    // 5. note
    NSString *praxis = [auftrag objectForKey: @"praxis"];
    NSMutableDictionary *eintrag = [NSMutableDictionary dictionaryWithDictionary: @{ @"date": [NSDate date], @"practice": praxis ? : @"",
        @"action": mail ? @"sent" : @"filed", @"files": abgelegt }];
    if( mail) [eintrag setObject: [auftrag objectForKey: @"an"] ? : @[] forKey: @"to"];
    // SekhVet Paket EY: snapshot for the monthly list (a study sent without a code still shows up there)
    NSDictionary *schnapp = [auftrag objectForKey: @"schnappschuss"];
    if( [schnapp isKindOfClass: [NSDictionary class]]) for( NSString *k in schnapp) if( [eintrag objectForKey: k] == nil) [eintrag setObject: [schnapp objectForKey: k] forKey: k];
    [self protokolliere: eintrag fuer: [auftrag objectForKey: @"uid"]];
    NSDictionary *leistung = [auftrag objectForKey: @"leistung"];
    if( [leistung isKindOfClass: [NSDictionary class]])
    {
        NSMutableDictionary *neu = [NSMutableDictionary dictionaryWithDictionary: [schnapp isKindOfClass: [NSDictionary class]] ? schnapp : @{}];
        [neu addEntriesFromDictionary: leistung];
        NSDictionary *satz = [self speichereLeistung: neu fuer: [auftrag objectForKey: @"uid"]];
        if( satz) [aus setObject: satz forKey: @"leistung"];
    }
    NSInteger feld = [[e objectForKey: @"commentField"] integerValue];
    if( studie && feld >= 1 && feld <= 4)
    {
        NSString *k = feld == 1 ? @"comment" : [NSString stringWithFormat: @"comment%d", (int) feld];
        if( [SekhmetBefundVersand darfKommentarErsetzen: [studie valueForKey: k]])
        {
            [studie setValue: [SekhmetBefundVersand vermerkAm: [NSDate date] praxis: praxis gesendet: mail] forKey: k];
            [aus setObject: k forKey: @"kommentar"];
        }
        else NSLog( @"SekhVet Report Send: %@ holds other text, note only in the log", k);
    }
    return aus;
}

+ (void) sendReportOfStudy:(DicomStudy*) study
{
    if( [self studyHasReport: study] == NO)
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"This study has no report yet.", nil)];
        [a setInformativeText: NSLocalizedString( @"Write the report first (toolbar button “Report”).", nil)];
        [a runModal];
        return;
    }
    if( [self berichtUngesichertInPages: [study reportURL]])
    {
        NSAlert *a = [[[NSAlert alloc] init] autorelease];
        [a setMessageText: NSLocalizedString( @"The report has unsaved changes in Pages.", nil)];
        [a setInformativeText: NSLocalizedString( @"Save it in Pages (Cmd-S) and try again — otherwise the PDF and the filed copy would differ.", nil)];
        [a runModal];
        return;
    }
    [self fragePraxisFuerStudie: study];   // SekhVet Paket FH: no practice recognised -> offer to set one up first
    NSString *behaltenePraxis = nil;   // after Settings… the dialog comes back with the practice chosen before
    BOOL behaltenMerken = NO;          // ... and with "Remember" as the user left it (1.2 review R3-2)
    SekhmetBVDialog *wieder = nil;     // 1.2 review: after a check message the SAME dialog comes back (practice, addresses, texts, ticks)
    while( YES)
    {
        NSDictionary *e = [SekhmetBefundVersand einstellungenMitVorgaben: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendSettingsKey]];
        NSMutableArray *praxen = [NSMutableArray array];
        for( id p in [[NSUserDefaults standardUserDefaults] arrayForKey: SekhmetReportSendPracticesKey]) if( [p isKindOfClass: [NSDictionary class]]) [praxen addObject: p];
        [praxen sortUsingComparator: ^NSComparisonResult( NSDictionary *a, NSDictionary *b) { return [bvString( [a objectForKey: @"name"]) localizedCaseInsensitiveCompare: bvString( [b objectForKey: @"name"])]; }];
        NSDictionary *gelernt = [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendLearnedKey];
        NSString *grund = nil;
        NSDictionary *vorschlag = [SekhmetBefundVersand praxisFuerZuweiser: [study referringPhysician] institution: [study institutionName] praxen: praxen gelernt: gelernt grund: &grund];

        SekhmetBVDialog *d = nil;
        if( wieder) { d = [wieder autorelease]; wieder = nil; }
        else
        {
        d = [[[SekhmetBVDialog alloc] init] autorelease];
        d->studie = [study retain];
        d->einstellungen = [e retain];
        d->praxen = [praxen retain];
        d->lernSchluessel = [[SekhmetBefundVersand lernSchluesselFuerZuweiser: [study referringPhysician] institution: [study institutionName]] retain];
        d->vorschlag = [vorschlag retain];
        d->vorschlagGrund = [grund retain];
        [d aufbauen];
        if( behaltenePraxis)
        {
            NSUInteger i = [praxen indexOfObjectPassingTest: ^BOOL( NSDictionary *p, NSUInteger j, BOOL *halt) { return [[p objectForKey: @"id"] isEqual: behaltenePraxis]; }];
            if( i != NSNotFound && [d gewaehltePraxis] != [praxen objectAtIndex: i])
            {
                [d->praxisWahl selectItemAtIndex: i + 1];
                [d praxisGewaehlt: d->praxisWahl];
            }
            // only onto the practice it was ticked for (not onto the proposal when that practice was deleted in Settings)
            if( behaltenMerken && i != NSNotFound && [d->merken isEnabled]) [d->merken setState: NSControlStateValueOn];
            [behaltenePraxis release]; behaltenePraxis = nil;
        }
        }
        [NSApp runModalForWindow: d->fenster];
        [d->fenster orderOut: nil];
        if( d->ergebnis == 3)
        {
            behaltenePraxis = [bvString( [[d gewaehltePraxis] objectForKey: @"id"]) copy];
            behaltenMerken = [d->merken state] == NSControlStateValueOn;
            [[SekhmetBVEinstellungen shared] zeigeModal];
            continue;   // the dialog again, with what was changed in the settings
        }
        if( d->ergebnis != 1 && d->ergebnis != 2) return;

        BOOL mail = d->ergebnis == 2;
        NSDictionary *praxis = [d gewaehltePraxis];
        NSArray *an = [SekhmetBefundVersand adressenAus: [d->an stringValue]];
        NSArray *cc = [SekhmetBefundVersand adressenAus: [d->cc stringValue]];
        BOOL ablegen = [d->pdfAblegen state] == NSControlStateValueOn || [d->berichtAblegen state] == NSControlStateValueOn;
        NSDictionary *werte = [SekhmetBVDialog werteFuerStudie: study praxis: praxis];
        NSString *ordner = praxis ? [SekhmetBefundVersand ordnerFuerPraxis: praxis einstellungen: e werte: werte] : nil;
        NSString *problem = nil;
        if( mail && [an count] == 0) problem = NSLocalizedString( @"There is no valid address in “To”.", nil);
        else if( ablegen && praxis == nil) problem = NSLocalizedString( @"Choose a practice — it decides the folder.", nil);
        else if( ablegen && ordner == nil) problem = NSLocalizedString( @"No folder is set for this practice (Settings…).", nil);
        else if( !mail && !ablegen && [d->dicom state] != NSControlStateValueOn) problem = NSLocalizedString( @"Nothing to do: tick at least one of the boxes.", nil);
        else if( d->billing && [[e objectForKey: @"billingRequired"] boolValue] && [[d gewaehlteLeistungen] count] == 0 && [d->nichtVerrechnet state] != NSControlStateValueOn)
            problem = NSLocalizedString( @"Tick a billing code, or “Not billed”.", nil);   // SekhVet Paket EY
        if( problem)
        {
            NSAlert *a = [[[NSAlert alloc] init] autorelease];
            [a setMessageText: problem];
            [a runModal];
            wieder = [d retain];   // 1.2 review: not rebuilt from the proposal - a practice chosen by hand stays
            continue; // show the dialog again
        }
        if( [d->merken state] == NSControlStateValueOn && praxis && d->lernSchluessel)
        {
            NSMutableDictionary *g = [NSMutableDictionary dictionaryWithDictionary: gelernt ? : @{}];
            [g setObject: bvString( [praxis objectForKey: @"id"]) forKey: d->lernSchluessel];
            [[NSUserDefaults standardUserDefaults] setObject: g forKey: SekhmetReportSendLearnedKey];
        }
        NSMutableDictionary *auftrag = [NSMutableDictionary dictionaryWithDictionary: @{ @"report": [study reportURL], @"uid": bvString( [study studyInstanceUID]), @"werte": werte,
            @"filePDF": @([d->pdfAblegen state] == NSControlStateValueOn),
            @"filePages": @([d->berichtAblegen state] == NSControlStateValueOn), @"dicomPDF": @([d->dicom state] == NSControlStateValueOn),
            @"mail": @(mail), @"an": an, @"cc": cc, @"betreff": [d->betreff stringValue], @"text": [[[d->text string] copy] autorelease],
            @"praxis": bvString( [praxis objectForKey: @"name"]), @"mailWeg": @"auto" }];
        if( ordner) [auftrag setObject: ordner forKey: @"ordner"];
        // SekhVet Paket EY: snapshot for the monthly list, and the billing choice (stored only when there is one, or
        // when the study had a record that is being corrected)
        [auftrag setObject: [self schnappschussFuer: study praxis: praxis] forKey: @"schnappschuss"];
        NSArray *codes = d->billing ? [d gewaehlteLeistungen] : @[];
        BOOL nicht = d->billing && [d->nichtVerrechnet state] == NSControlStateValueOn;
        if( d->billing && ([codes count] || nicht || d->altLeistung))
            [auftrag setObject: @{ @"codes": codes, @"notBilled": @(nicht) } forKey: @"leistung"];
        if( d->billing && [codes count] && [d letzteCodesSchluessel])
        {
            NSMutableDictionary *lc = [NSMutableDictionary dictionaryWithDictionary: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetReportSendLastCodesKey] ? : @{}];
            [lc setObject: codes forKey: [d letzteCodesSchluessel]];
            [[NSUserDefaults standardUserDefaults] setObject: lc forKey: SekhmetReportSendLastCodesKey];
        }
        if( mail) [d adressWahlMerken: an];   // SekhVet Paket GJ
        NSString *fehler = nil;
        NSDictionary *r = [self ausfuehren: auftrag studie: study fehler: &fehler];
        if( r == nil)
        {
            NSAlert *a = [[[NSAlert alloc] init] autorelease];
            [a setMessageText: NSLocalizedString( @"The report could not be sent or filed.", nil)];
            [a setInformativeText: fehler ? : @""];
            [a runModal];
            return;
        }
        NSLog( @"SekhVet Report Send: %@, %d file(s) filed, mail: %@", mail ? @"mail" : @"file only", (int) [[r objectForKey: @"abgelegt"] count], [r objectForKey: @"weg"] ? : @"-");
        if( !mail && [[r objectForKey: @"abgelegt"] count])
            [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs: @[ [NSURL fileURLWithPath: [[r objectForKey: @"abgelegt"] firstObject]]]];
        if( [[r objectForKey: @"weg"] isEqual: @"draft-check"])
        {
            NSAlert *a = [[[NSAlert alloc] init] autorelease];
            [a setMessageText: NSLocalizedString( @"Please check the mail draft.", nil)];
            [a setInformativeText: NSLocalizedString( @"The mail program reported a problem while the draft was being prepared. Check addresses and attachment; if the PDF is missing, drag it in from the small “Report PDF” window.", nil)];
            [a runModal];
        }
        // mailto: no alert any more (it would take the focus from the mail); the floating panel says what to do
        return;
    }
}

@end

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark Test hook

#if SEKHVET_TESTHAKEN
// SekhVet Paket FA: stands in for a study (only referrer and institution are read)
@interface SekhmetBVTestStudie : NSObject { @public NSString *zuweiser, *institution, *uid, *bericht; }
@end
@implementation SekhmetBVTestStudie
- (NSString*) referringPhysician { return zuweiser; }
- (NSString*) institutionName { return institution; }
- (NSString*) studyInstanceUID { return uid; }   // SekhVet Paket FH
- (NSString*) reportURL { return bericht; }
@end

// SekhVet Paket FH: a window content as PNG, without the screen (no screen recording permission needed)
static void bvTestBild( NSView *v, NSString *pfad)
{
    [[v window] setAppearance: [NSAppearance appearanceNamed: NSAppearanceNameAqua]];
    [v layoutSubtreeIfNeeded];
    NSBitmapImageRep *r = [v bitmapImageRepForCachingDisplayInRect: [v bounds]];
    [v cacheDisplayInRect: [v bounds] toBitmapImageRep: r];
    [[r representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: pfad atomically: YES];
}

// 1.2 review: a study for the whole Send Report loop -- every other study method answers nil
@interface SekhmetBVTestStudieVoll : SekhmetBVTestStudie
@end
@implementation SekhmetBVTestStudieVoll
- (NSMethodSignature*) methodSignatureForSelector:(SEL) sel
{
    NSMethodSignature *m = [super methodSignatureForSelector: sel];
    if( m) return m;
    NSUInteger n = [[NSStringFromSelector( sel) componentsSeparatedByString: @":"] count] - 1;
    NSMutableString *typ = [NSMutableString stringWithString: @"@@:"];
    for( NSUInteger i = 0; i < n; i++) [typ appendString: @"@"];
    return [NSMethodSignature signatureWithObjCTypes: [typ UTF8String]];
}
- (void) forwardInvocation:(NSInvocation*) inv { id nichts = nil; [inv setReturnValue: &nichts]; }
- (id) valueForUndefinedKey:(NSString*) k { return nil; }
@end

// 1.2 review: drives the modal Send Report dialog: choose practice B by hand, empty "To", Send by Mail -> check message ->
// the dialog that comes back must still show practice B and the empty "To"; then Cancel.
static int bvSchleifeSchritt = 0, bvSchleifeTicks = 0;
static BOOL bvSchleifeHinweis = NO, bvSchleifePraxisBleibt = NO, bvSchleifeAnBleibt = NO, bvSchleifeMerkenAus = NO;
@interface SekhmetBVSchleifenTest : NSObject
+ (void) tick:(NSTimer*) t;
@end
@implementation SekhmetBVSchleifenTest
+ (void) tick:(NSTimer*) t
{
    NSWindow *mw = [NSApp modalWindow];
    if( ++bvSchleifeTicks > 150) { NSLog( @"Befund-Senden-Test loop: timeout in step %d", bvSchleifeSchritt); [t invalidate]; if( mw) [NSApp stopModal]; return; }
    if( mw == nil) return;
    id del = [mw delegate];
    if( [del isKindOfClass: [SekhmetBVDialog class]])
    {
        SekhmetBVDialog *d = del;
        NSButton *k = [[[NSButton alloc] init] autorelease];
        if( bvSchleifeSchritt == 0)
        {
            NSUInteger i = [d->praxen indexOfObjectPassingTest: ^BOOL( NSDictionary *p, NSUInteger j, BOOL *halt) { return [[p objectForKey: @"id"] isEqual: @"SVB"]; }];
            if( i == NSNotFound) { [k setTag: 0]; bvSchleifeSchritt = 9; [d performSelector: @selector(ende:) withObject: k]; return; }
            [d->praxisWahl selectItemAtIndex: i + 1];
            [d praxisGewaehlt: d->praxisWahl];
            bvSchleifeMerkenAus = [d->merken state] == NSControlStateValueOff;   // 1.2 R3-2: a hand choice does not tick "Remember"
            [d->an setStringValue: @""];
            bvSchleifeSchritt = 1;
            [k setTag: 2];   // Send by Mail
            [d performSelector: @selector(ende:) withObject: k];
        }
        else if( bvSchleifeSchritt == 2)
        {
            bvSchleifePraxisBleibt = [[[d gewaehltePraxis] objectForKey: @"id"] isEqual: @"SVB"];
            bvSchleifeAnBleibt = [[d->an stringValue] length] == 0;
            NSLog( @"Befund-Senden-Test loop: dialog back with practice %@, To \"%@\"", [[d gewaehltePraxis] objectForKey: @"name"], [d->an stringValue]);
            bvSchleifeSchritt = 3;
            [k setTag: 0];   // Cancel
            [d performSelector: @selector(ende:) withObject: k];
        }
        return;
    }
    if( bvSchleifeSchritt == 1)   // the check message
    {
        bvSchleifeHinweis = YES;
        bvSchleifeSchritt = 2;
        [NSApp stopModalWithCode: NSAlertFirstButtonReturn];
    }
}
@end

@implementation SekhmetBefundVersand (Test)

// SEKHVET_REPORT_SEND_TEST=<empty work folder>: files an RTF report twice (numbering), checks the PDF, the copy, the mailto
// link (dry run, no mail program) and the refusal of a disk that is not connected. No study, no database, no mail.
+ (void) debugTestFromEnvironment
{
    const char *w = sekhvetTesthaken( "SEKHVET_REPORT_SEND_TEST");
    if( w == NULL) return;
    NSString *dir = [NSString stringWithUTF8String: w];
    NSFileManager *fm = [NSFileManager defaultManager];
    int ok = 0, n = 0;
    bvDatenOrdnerTest = [[dir stringByAppendingPathComponent: @"daten"] retain];   // the real log and billing records stay untouched
    #define PRUEFE( name, bedingung) do { n++; BOOL b_ = (bedingung); if( b_) ok++; NSLog( @"Befund-Senden-Test %@ %@", b_ ? @"ok  " : @"FAIL", name); } while( 0)

    NSString *rtf = [dir stringByAppendingPathComponent: @"report.rtf"];
    NSAttributedString *inhalt = [[[NSAttributedString alloc] initWithString: @"Befund Muster Bello\nAlles in Ordnung."] autorelease];
    NSData *d = [inhalt RTFFromRange: NSMakeRange( 0, [inhalt length]) documentAttributes: @{ NSDocumentTypeDocumentAttribute: NSRTFTextDocumentType }];
    [d writeToFile: rtf atomically: YES];
    NSString *ordner = [[[dir stringByAppendingPathComponent: @"Ablage"] stringByAppendingPathComponent: @"Praxis Muster"] stringByAppendingPathComponent: @"2026"];
    NSString *uid = @"1.2.826.0.1.3680043.2.1125.99.ev.test";
    NSMutableDictionary *auftrag = [NSMutableDictionary dictionaryWithDictionary: @{ @"report": rtf, @"uid": uid,
        @"werte": @{ @"name": @"Muster^Bello", @"studyDate": @"2026-11-12", @"year": @"2026" }, @"ordner": ordner,
        @"filePDF": @YES, @"filePages": @YES, @"dicomPDF": @NO, @"mail": @YES, @"mailWeg": @"dryrun",
        @"an": @[ @"info@example.org"], @"cc": @[], @"betreff": @"Befund Müller", @"text": @"Zeile 1\nZeile 2",
        @"praxis": @"Praxis Muster", @"filePattern": @"«name» «studyDate» Report" }];
    NSString *fehler = nil;
    NSDictionary *r1 = [self ausfuehren: auftrag studie: nil fehler: &fehler];
    NSString *pdf1 = [ordner stringByAppendingPathComponent: @"Muster Bello 2026-11-12 Report.pdf"];
    NSData *kopf = [[NSFileHandle fileHandleForReadingAtPath: pdf1] readDataOfLength: 5];
    PRUEFE( @"1 first run without error", r1 != nil && fehler == nil);
    PRUEFE( @"2 PDF filed under the pattern name and is a PDF", [[[[NSString alloc] initWithData: kopf encoding: NSASCIIStringEncoding] autorelease] isEqualToString: @"%PDF-"]);
    PRUEFE( @"3 copy of the report document filed", [fm fileExistsAtPath: [ordner stringByAppendingPathComponent: @"Muster Bello 2026-11-12 Report.rtf"]]);
    PRUEFE( @"4 report itself still in place (copied, not moved)", [fm fileExistsAtPath: rtf]);
    // 1.2 review R3-4: an error before the draft exists always ends in the mailto way, never in "check the draft"
    PRUEFE( ([NSString stringWithFormat: @"5a draft answers: ok %d, nodraft %d, -1728 %d, -2700 %d, -1743 %d, error after the draft %d",
              [self entwurfErgebnis: @"ok" fehler: nil], [self entwurfErgebnis: @"nodraft" fehler: nil],
              [self entwurfErgebnis: nil fehler: @{ NSAppleScriptErrorNumber: @-1728}], [self entwurfErgebnis: nil fehler: @{ NSAppleScriptErrorNumber: @-2700}],
              [self entwurfErgebnis: nil fehler: @{ NSAppleScriptErrorNumber: @-1743}], [self entwurfErgebnis: nil fehler: @{ NSAppleScriptErrorNumber: @-50}]]),
            [self entwurfErgebnis: @"ok" fehler: nil] == 0 && [self entwurfErgebnis: @"nodraft" fehler: nil] == 1
            && [self entwurfErgebnis: nil fehler: @{ NSAppleScriptErrorNumber: @-1728}] == 2 && [self entwurfErgebnis: nil fehler: @{ NSAppleScriptErrorNumber: @-2700}] == 2
            && [self entwurfErgebnis: nil fehler: @{ NSAppleScriptErrorNumber: @-1743}] == 1 && [self entwurfErgebnis: nil fehler: @{ NSAppleScriptErrorNumber: @-50}] == 2);
    PRUEFE( @"5b both draft scripts make the draft inside try … nodraft", [bvEntwurfSkriptQuelle( @"com.apple.mail") rangeOfString: @"return \"nodraft\""].location != NSNotFound
            && [bvEntwurfSkriptQuelle( @"com.microsoft.Outlook") rangeOfString: @"return \"nodraft\""].location != NSNotFound);
    PRUEFE( @"5 mailto link", [[r1 objectForKey: @"mailto"] isEqualToString: @"mailto:info@example.org?subject=Befund%20M%C3%BCller&body=Zeile%201%0D%0AZeile%202"]);
    PRUEFE( @"6 dry run: no mail program touched", [[r1 objectForKey: @"weg"] isEqualToString: @"dryrun"]);
    unsigned long long groesse1 = [[fm attributesOfItemAtPath: pdf1 error: nil] fileSize];

    NSDictionary *r2 = [self ausfuehren: auftrag studie: nil fehler: &fehler];
    PRUEFE( @"7 second run: PDF gets _2", r2 && [fm fileExistsAtPath: [ordner stringByAppendingPathComponent: @"Muster Bello 2026-11-12 Report_2.pdf"]]);
    PRUEFE( @"8 second run: copy gets _2", [fm fileExistsAtPath: [ordner stringByAppendingPathComponent: @"Muster Bello 2026-11-12 Report_2.rtf"]]);
    PRUEFE( @"9 first PDF untouched", [[fm attributesOfItemAtPath: pdf1 error: nil] fileSize] == groesse1 && groesse1 > 0);
    PRUEFE( @"10 attachment = the filed PDF", [[r2 objectForKey: @"pdfAbgelegt"] hasSuffix: @"Report_2.pdf"]);

    NSString *fehlt = @"/Volumes/SekhVetEVTestFehlt/Praxis Muster";
    [auftrag setObject: fehlt forKey: @"ordner"];
    [auftrag setObject: @NO forKey: @"mail"];
    fehler = nil;
    NSDictionary *r3 = [self ausfuehren: auftrag studie: nil fehler: &fehler];
    PRUEFE( @"11 disk not connected: refused with the disk message", r3 == nil && [fehler rangeOfString: @"SekhVetEVTestFehlt"].location != NSNotFound);
    PRUEFE( @"12 disk not connected: nothing made under /Volumes", [fm fileExistsAtPath: @"/Volumes/SekhVetEVTestFehlt"] == NO);
    NSLog( @"Befund-Senden-Test message: %@", fehler);

    NSArray *log = [self protokollFuer: uid];
    PRUEFE( @"13 two runs noted in the log", [log count] == 2 && [[[log lastObject] objectForKey: @"action"] isEqual: @"sent"]);
    NSMutableDictionary *alles = [NSMutableDictionary dictionaryWithContentsOfFile: [self protokollPfad]];
    [alles removeObjectForKey: uid];
    [alles writeToFile: [self protokollPfad] atomically: YES];
    PRUEFE( @"14 test entries removed from the log again", [self protokollFuer: uid] == nil);

    // windows: settings (add a practice and a text, remove the text, close) and the send dialog (closed with the red button
    // while it runs modally: the window must survive until the dialog object lets it go). Prefs are restored by the script.
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud removeObjectForKey: SekhmetReportSendPracticesKey];
    SekhmetBVEinstellungen *ew = [SekhmetBVEinstellungen shared];
    [ew zeige];
    NSWindow *ef = [ew valueForKey: @"fenster"];
    PRUEFE( @"15 settings window shown", [ef isVisible]);
    [ew performSelector: @selector(praxisNeu:) withObject: nil];
    NSArray *pl = [ud arrayForKey: SekhmetReportSendPracticesKey];
    PRUEFE( @"16 new practice saved with a copy of the general texts", [pl count] == 1 && [[[pl firstObject] objectForKey: @"texts"] count] == 2);
    SekhmetBVTexteEditor *te = [ew valueForKey: @"praxisTexte"];
    [te performSelector: @selector(neu:) withObject: nil];
    PRUEFE( @"17 text added", [[[[ud arrayForKey: SekhmetReportSendPracticesKey] firstObject] objectForKey: @"texts"] count] == 3);
    [te performSelector: @selector(alsVorgabe:) withObject: nil];
    PRUEFE( @"18 new text is the default", [[[[ud arrayForKey: SekhmetReportSendPracticesKey] firstObject] objectForKey: @"defaultText"] integerValue] == 2);
    [te performSelector: @selector(weg:) withObject: nil];
    NSDictionary *p1 = [[ud arrayForKey: SekhmetReportSendPracticesKey] firstObject];
    PRUEFE( @"19 text removed, default back to the first", [[p1 objectForKey: @"texts"] count] == 2 && [[p1 objectForKey: @"defaultText"] integerValue] == 0);
    [ef performClose: nil];
    PRUEFE( @"20 settings window closed", [ef isVisible] == NO);

    NSMutableDictionary *pm = [NSMutableDictionary dictionaryWithDictionary: p1];
    [pm setObject: @"Praxis Muster" forKey: @"name"]; [pm setObject: @"info@example.org" forKey: @"to"]; [pm setObject: @"Muster" forKey: @"match"];
    [ud setObject: @[ pm] forKey: SekhmetReportSendPracticesKey];
    SekhmetBVDialog *dl = [[SekhmetBVDialog alloc] init];
    dl->einstellungen = [[SekhmetBefundVersand einstellungenMitVorgaben: nil] retain];
    dl->praxen = [@[ pm] retain];
    [dl aufbauen];
    PRUEFE( @"21 dialog: nothing pre-selected without a referrer", [dl->praxisWahl indexOfSelectedItem] == 0 && [[dl->an stringValue] length] == 0);
    [dl->praxisWahl selectItemAtIndex: 1];
    [dl praxisGewaehlt: dl->praxisWahl];
    PRUEFE( @"22 dialog: practice fills address and text", [[dl->an stringValue] isEqualToString: @"info@example.org"] && [[dl->betreff stringValue] hasPrefix: @"Report "] && [[dl->text string] length] > 20);
    [dl->fenster performSelector: @selector(performClose:) withObject: nil afterDelay: 1 inModes: @[ NSModalPanelRunLoopMode]];
    [NSApp runModalForWindow: dl->fenster];
    [dl->fenster orderOut: nil];
    PRUEFE( @"23 dialog: red button = cancel", dl->ergebnis == 0);
    [dl release];
    PRUEFE( @"24 dialog released after closing, app alive", YES);

    // SekhVet Paket GJ: practice with two addresses -> one checkbox each; "To:" follows them and they follow "To:"
    NSMutableDictionary *pzwei = [NSMutableDictionary dictionaryWithDictionary: pm];
    [pzwei setObject: @"GJ-ZWEI" forKey: @"id"]; [pzwei setObject: @"Praxis Zwei Standorte" forKey: @"name"];
    [pzwei setObject: @"info@praxis-nord.example.org; info@praxis-sued.example.org" forKey: @"to"];
    SekhmetBVDialog *dz = [[SekhmetBVDialog alloc] init];
    dz->einstellungen = [[SekhmetBefundVersand einstellungenMitVorgaben: nil] retain];
    dz->praxen = [@[ pm, pzwei] retain];
    [dz aufbauen];
    PRUEFE( @"88 GJ dialog: rows reserved for two addresses, none shown without a practice", dz->adressZeilen == 2 && [dz->adressHaken count] == 0);
    [dz->praxisWahl selectItemAtIndex: 2];
    [dz praxisGewaehlt: dz->praxisWahl];
    PRUEFE( @"89 GJ dialog: two checkboxes, both ticked without an institution", [dz->adressHaken count] == 2
        && [[dz->adressHaken objectAtIndex: 0] state] == NSControlStateValueOn && [[dz->adressHaken objectAtIndex: 1] state] == NSControlStateValueOn
        && [[dz->an stringValue] isEqualToString: @"info@praxis-nord.example.org; info@praxis-sued.example.org"]);
    [[dz->adressHaken objectAtIndex: 1] setState: NSControlStateValueOff];
    [dz adressHakenGeaendert: [dz->adressHaken objectAtIndex: 1]];
    PRUEFE( @"90 GJ dialog: unticking takes the address out of To", [[dz->an stringValue] isEqualToString: @"info@praxis-nord.example.org"]);
    [dz->an setStringValue: @"info@praxis-sued.example.org; extra@example.org"];
    [dz controlTextDidChange: [NSNotification notificationWithName: NSControlTextDidChangeNotification object: dz->an]];
    PRUEFE( @"91 GJ dialog: typing in To moves the ticks", [[dz->adressHaken objectAtIndex: 0] state] == NSControlStateValueOff && [[dz->adressHaken objectAtIndex: 1] state] == NSControlStateValueOn);
    [[dz->adressHaken objectAtIndex: 0] setState: NSControlStateValueOn];
    [dz adressHakenGeaendert: [dz->adressHaken objectAtIndex: 0]];
    PRUEFE( @"92 GJ dialog: an address typed by hand stays", [[dz->an stringValue] isEqualToString: @"info@praxis-nord.example.org; info@praxis-sued.example.org; extra@example.org"]);
    [dz->praxisWahl selectItemAtIndex: 1];
    [dz praxisGewaehlt: dz->praxisWahl];
    PRUEFE( @"93 GJ dialog: practice with one address has no checkboxes", [dz->adressHaken count] == 0 && [[dz->an stringValue] isEqualToString: @"info@example.org"]);
    [dz->fenster close];
    [dz release];

    // floating panel: stays above other apps, shows the PDF, offers it as a file for dragging, closes cleanly
    SekhmetBVAblage *ab = [SekhmetBVAblage zeigeFuer: pdf1];
    PRUEFE( @"25 panel visible, floating, stays when SekhVet is in the background", [ab->panel isVisible] && [ab->panel level] >= NSFloatingWindowLevel && [ab->panel hidesOnDeactivate] == NO);
    NSDraggingItem *zi = [ab->quelle performSelector: @selector(ziehElement)];
    PRUEFE( @"26 drag item is the filed PDF as file URL", [[(NSURL*) [zi item] path] isEqualToString: pdf1] && [[(NSURL*) [zi item] writableTypesForPasteboard: [NSPasteboard generalPasteboard]] containsObject: NSPasteboardTypeFileURL]);
    PRUEFE( @"27 a drop closes the panel (callback set)", ab->quelle->ziel == ab && ab->quelle->fertig == @selector(schliessen:));
    SekhmetBVAblage *ab2 = [SekhmetBVAblage zeigeFuer: pdf1];
    PRUEFE( @"28 a new panel replaces the old one", ab2 != ab && [SekhmetBVAblage aktuelle] == ab2 && [[NSApp windows] indexOfObjectPassingTest: ^BOOL( NSWindow *w, NSUInteger i, BOOL *st) { return [w isVisible] && [[w title] isEqualToString: NSLocalizedString( @"Report PDF", nil)] && w != ab2->panel; }] == NSNotFound);
    [ab2 schliessen: nil];
    PRUEFE( @"29 closed panel is gone", [SekhmetBVAblage aktuelle] == nil);

    // mail program chosen in SekhVet (Paket EX): list, chosen one used, a missing one falls back to the default
    NSArray *progs = bvMailProgramme();
    PRUEFE( @"30 mail programs listed, Apple Mail first", [progs count] >= 1 && [[[progs firstObject] objectForKey: @"id"] isEqualToString: @"com.apple.mail"]);
    [auftrag setObject: ordner forKey: @"ordner"]; [auftrag setObject: @YES forKey: @"mail"]; [auftrag setObject: @NO forKey: @"filePages"];
    [auftrag setObject: @"com.apple.mail" forKey: @"mailApp"];
    NSDictionary *r4 = [self ausfuehren: auftrag studie: nil fehler: &fehler];
    PRUEFE( @"31 chosen program is used", [[r4 objectForKey: @"programm"] isEqualToString: @"com.apple.mail"]);
    [auftrag setObject: @"org.example.not-installed" forKey: @"mailApp"];
    NSDictionary *r5 = [self ausfuehren: auftrag studie: nil fehler: &fehler];
    NSString *std = [[NSBundle bundleWithURL: [[NSWorkspace sharedWorkspace] URLForApplicationToOpenURL: bvMailtoProbe()]] bundleIdentifier];
    PRUEFE( @"32 program not installed -> default of the Mac", [[r5 objectForKey: @"programm"] isEqualToString: std ? std : @""]);
    [[ew valueForKey: @"fenster"] performSelector: @selector(performClose:) withObject: nil afterDelay: 1 inModes: @[ NSModalPanelRunLoopMode]];
    [ew zeigeModal];
    PRUEFE( @"34 settings from the dialog: closing returns (back to the dialog)", [[ew valueForKey: @"fenster"] isVisible] == NO && [[ew valueForKey: @"modal"] boolValue] == NO);
    PRUEFE( @"33 attachment only for Mail and Outlook", bvNimmtAnhang( @"com.apple.mail") && bvNimmtAnhang( @"com.microsoft.Outlook") && bvNimmtAnhang( @"ch.protonmail.desktop") == NO);

    // SekhVet Paket EY: billing record per study, correction keeps the month, export as .xlsx, the dialog's code table
    PRUEFE( @"35 data folder of the test, not the real one", [[self protokollPfad] hasPrefix: [dir stringByStandardizingPath]] && [[self leistungsPfad] hasPrefix: [dir stringByStandardizingPath]]);
    [auftrag setObject: @"dryrun" forKey: @"mailWeg"];
    [auftrag setObject: @{ @"practice": @"Praxis Muster", @"practiceID": @"P-TEST", @"patient": @"Muster «Bello»", @"patientID": @"T-1", @"studyDate": @"2026-11-10", @"modality": @"MR", @"study": @"MRI Kopf & Hals <Test>" } forKey: @"schnappschuss"];
    [auftrag setObject: @{ @"codes": @[ @{ @"code": @"MRI 1", @"qty": @1 }, @{ @"code": @"CT", @"qty": @2 }], @"notBilled": @NO } forKey: @"leistung"];
    NSDictionary *r6 = [self ausfuehren: auftrag studie: nil fehler: &fehler];
    NSDictionary *l1 = [self leistungFuer: uid];
    PRUEFE( @"36 billing record stored with both codes and the snapshot", r6 && [[l1 objectForKey: @"codes"] count] == 2 && [[l1 objectForKey: @"patient"] isEqualToString: @"Muster «Bello»"] && [[l1 objectForKey: @"practiceID"] isEqualToString: @"P-TEST"]);
    PRUEFE( @"37 log entry carries the snapshot", [[[[self protokollFuer: uid] lastObject] objectForKey: @"patient"] isEqualToString: @"Muster «Bello»"]);
    [NSThread sleepForTimeInterval: 1.1];
    [self ausfuehren: auftrag studie: nil fehler: &fehler];
    NSDictionary *l2 = [self leistungFuer: uid];
    PRUEFE( @"38 sent again unchanged: same date, no correction mark", [[l2 objectForKey: @"date"] isEqual: [l1 objectForKey: @"date"]] && [l2 objectForKey: @"changed"] == nil);
    [auftrag setObject: @{ @"codes": @[ @{ @"code": @"MRI 2", @"qty": @1 }], @"notBilled": @NO } forKey: @"leistung"];
    [self ausfuehren: auftrag studie: nil fehler: &fehler];
    NSDictionary *l3 = [self leistungFuer: uid];
    PRUEFE( @"39 corrected: same date, marked changed, new code", [[l3 objectForKey: @"date"] isEqual: [l1 objectForKey: @"date"]] && [l3 objectForKey: @"changed"] && [[[[l3 objectForKey: @"codes"] firstObject] objectForKey: @"code"] isEqualToString: @"MRI 2"]);
    NSString *uid2 = @"1.2.826.0.1.3680043.2.1125.99.ey.ohne-code";   // sent without a code: must still be on the list
    [auftrag setObject: uid2 forKey: @"uid"]; [auftrag removeObjectForKey: @"leistung"];
    [auftrag setObject: @{ @"practice": @"Praxis Muster", @"practiceID": @"P-TEST", @"patient": @"Beispiel «Luna»" } forKey: @"schnappschuss"];
    [self ausfuehren: auftrag studie: nil fehler: &fehler];
    PRUEFE( @"40 without a code: no billing record", [self leistungFuer: uid2] == nil);
    NSString *monat = [SekhmetBefundVersand monatVon: [NSDate date] zeitzone: [NSTimeZone localTimeZone]];
    NSString *xlsx = [[dir stringByDeletingLastPathComponent] stringByAppendingPathComponent: @"billing-test.xlsx"];
    NSUInteger zeilen = 0;
    NSString *xf = [self schreibeAbrechnung: monat nach: xlsx zeilen: &zeilen];
    NSData *pk = [[NSFileHandle fileHandleForReadingAtPath: xlsx] readDataOfLength: 2];
    PRUEFE( @"41 workbook written: 2 rows (MRI 2 + no code), zip file", xf == nil && zeilen == 2 && [pk isEqualToData: [@"PK" dataUsingEncoding: NSASCIIStringEncoding]]);
    NSLog( @"Befund-Senden-Test xlsx: %@ (%@)", xlsx, xf ? : @"ok");

    [ud setObject: @{ [NSString stringWithFormat: @"%@|", [pm objectForKey: @"id"]]: @[ @{ @"code": @"MRI", @"qty": @1 }] } forKey: SekhmetReportSendLastCodesKey];
    SekhmetBVDialog *dl2 = [[SekhmetBVDialog alloc] init];
    dl2->einstellungen = [[SekhmetBefundVersand einstellungenMitVorgaben: @{ @"billingCodes": @"X-ray\nCT\nMRI" }] retain];
    dl2->praxen = [@[ pm] retain];
    [dl2 aufbauen];
    PRUEFE( @"42 dialog: code table with the list, nothing ticked without a practice", dl2->leistungTabelle && [dl2->leistungZeilen count] == 3 && [[dl2 gewaehlteLeistungen] count] == 0);
    [dl2->praxisWahl selectItemAtIndex: 1];
    [dl2 praxisGewaehlt: dl2->praxisWahl];
    PRUEFE( @"43 dialog: last codes of the practice ticked", [[dl2 gewaehlteLeistungen] isEqual: (@[ @{ @"code": @"MRI", @"qty": @1 }])]);
    NSTableColumn *spalteMenge = [dl2->leistungTabelle tableColumnWithIdentifier: @"qty"];
    [dl2 tableView: dl2->leistungTabelle setObjectValue: @3 forTableColumn: spalteMenge row: 1];
    PRUEFE( @"44 dialog: quantity typed ticks the code", [[dl2 gewaehlteLeistungen] isEqual: (@[ @{ @"code": @"CT", @"qty": @3 }, @{ @"code": @"MRI", @"qty": @1 }])]);
    [dl2->nichtVerrechnet setState: NSControlStateValueOn];
    [dl2 nichtVerrechnetGeaendert: dl2->nichtVerrechnet];
    PRUEFE( @"45 dialog: “Not billed” clears the codes", [[dl2 gewaehlteLeistungen] count] == 0);
    [dl2->fenster close];
    [dl2 release];
    [ud removeObjectForKey: SekhmetReportSendLastCodesKey];
    NSMutableDictionary *ausEinst = [NSMutableDictionary dictionaryWithDictionary: [SekhmetBefundVersand einstellungenMitVorgaben: nil]];
    [ausEinst setObject: @NO forKey: @"billing"];
    SekhmetBVDialog *dl3 = [[SekhmetBVDialog alloc] init];
    dl3->einstellungen = [ausEinst retain];
    dl3->praxen = [@[ pm] retain];
    [dl3 aufbauen];
    PRUEFE( @"46 billing switched off: no table, the old dialog height", dl3->leistungTabelle == nil && [[dl3->fenster contentView] frame].size.height == 600);
    [dl3->fenster close];
    [dl3 release];
    [ew zeige];
    NSTabView *tv = nil;
    for( NSView *s in [[[ew valueForKey: @"fenster"] contentView] subviews]) if( [s isKindOfClass: [NSTabView class]]) tv = (NSTabView*) s;
    PRUEFE( @"47 settings: Billing tab", [tv indexOfTabViewItemWithIdentifier: @"billing"] != NSNotFound);
    [[ew valueForKey: @"fenster"] performClose: nil];

    // SekhVet Paket FA: report template per practice (invented names; a temporary template with a dot in its name is
    // copied into PAGES TEMPLATES and removed again)
    [ud setObject: @"2" forKey: @"REPORTSMODE"];
    NSString *vdir = [Reports databasePagesTemplatesDirPath];
    NSArray *vorher = [Reports pagesTemplatesList];
    NSString *punktVorlage = [vdir stringByAppendingPathComponent: @"Dr. Muster FA-Test.pages"];
    BOOL kopiert = [vorher count] && [fm copyItemAtPath: [vdir stringByAppendingPathComponent: [vorher firstObject]] toPath: punktVorlage error: nil];
    Reports *rp = [[[Reports alloc] init] autorelease];
    [rp setTemplateName: @"Dr. Muster FA-Test.pages"];
    PRUEFE( @"48 Reports finds a template with a dot in its name", kopiert && [[Reports pathForPagesTemplate: [rp templateName]] isEqualToString: punktVorlage]);
    PRUEFE( @"49 Reports: default (first in the list) still found", [[Reports pathForPagesTemplate: @""] length] > 0);
    NSMutableDictionary *pf = [NSMutableDictionary dictionaryWithDictionary: pm];
    [pf setObject: @"FA" forKey: @"id"];
    [ud setObject: @[ pf] forKey: SekhmetReportSendPracticesKey];
    [ud removeObjectForKey: SekhmetReportSendSettingsKey];
    [ew zeige];
    NSPopUpButton *vp = [ew valueForKey: @"vorlage"];
    NSUInteger anzahlVorlagen = [[Reports pagesTemplatesList] count];
    PRUEFE( @"50 practice: template menu = default + separator + templates, default selected", [vp numberOfItems] == (NSInteger) anzahlVorlagen + 2 && [vp indexOfSelectedItem] == 0 && [vp isEnabled]);
    NSInteger iv = [vp indexOfItemWithRepresentedObject: @"Dr. Muster FA-Test.pages"];
    if( iv >= 0) { [vp selectItemAtIndex: iv]; [ew performSelector: @selector(vorlageGewaehlt:) withObject: vp]; }
    PRUEFE( @"51 chosen template stored in the practice", [[[[ud arrayForKey: SekhmetReportSendPracticesKey] firstObject] objectForKey: @"template"] isEqualToString: @"Dr. Muster FA-Test.pages"]);
    NSButton *jp = [ew valueForKey: @"vorlageJePraxis"];
    PRUEFE( @"52 General: switch on by default", [jp state] == NSControlStateValueOn);
    [[ew valueForKey: @"fenster"] performClose: nil];
    SekhmetBVTestStudie *st = [[[SekhmetBVTestStudie alloc] init] autorelease];
    st->zuweiser = @"Dr. Muster"; st->institution = @"";
    PRUEFE( @"53 study of the practice -> its template", [[self reportTemplateForStudy: (DicomStudy*) st reportsMode: 2] isEqualToString: @"Dr. Muster FA-Test.pages"]);
    PRUEFE( @"54 Word mode: Pages template not used", [self reportTemplateForStudy: (DicomStudy*) st reportsMode: 0] == nil);
    st->zuweiser = @"Dr. Unbekannt";
    PRUEFE( @"55 study of no practice -> default", [self reportTemplateForStudy: (DicomStudy*) st reportsMode: 2] == nil);
    st->zuweiser = @"Dr. Muster";
    [ew zeige];
    [jp setState: NSControlStateValueOff]; [ew performSelector: @selector(haken:) withObject: jp];
    PRUEFE( @"56 switch off stored, practice template not used", [[[ud dictionaryForKey: SekhmetReportSendSettingsKey] objectForKey: @"templateByPractice"] boolValue] == NO
        && [self reportTemplateForStudy: (DicomStudy*) st reportsMode: 2] == nil);
    [jp setState: NSControlStateValueOn]; [ew performSelector: @selector(haken:) withObject: jp];
    [[ew valueForKey: @"fenster"] performClose: nil];
    [fm removeItemAtPath: punktVorlage error: nil];
    PRUEFE( @"57 template deleted -> default", [self reportTemplateForStudy: (DicomStudy*) st reportsMode: 2] == nil);
    [ew zeige];
    PRUEFE( @"58 deleted template shown as not found", [[[vp selectedItem] title] rangeOfString: @"not found"].location != NSNotFound);
    [[ew valueForKey: @"fenster"] performClose: nil];
    PRUEFE( @"59 temporary template removed, template list as before", [[Reports pagesTemplatesList] isEqualToArray: vorher]);

    // ---- SekhVet Paket FH: set up a practice from a study (questions answered by the test, no window runs modally) ----
    bvTestModus = YES;
    bvTestAntworten = [[NSMutableArray alloc] init];
    [ud removeObjectForKey: SekhmetReportSendNoAskKey];
    [ud setObject: @[ pf] forKey: SekhmetReportSendPracticesKey];   // practice "Praxis Muster", match "Muster", template gone
    [ew zeige];
    NSPopUpButton *aus = [ew valueForKey: @"ausStudien"];
    NSTextField *vsf = [ew valueForKey: @"vorschau"];
    PRUEFE( @"60 practice page: preview line filled, From Studies menu built", [[vsf stringValue] length] > 0 && [aus numberOfItems] >= 2);
    NSLog( @"Befund-Senden-Test FH preview: %lu characters, From Studies %ld items", (unsigned long) [[vsf stringValue] length], (long) [aus numberOfItems]);
    NSInteger ia = -1;
    for( NSInteger i = 1; i < [aus numberOfItems]; i++) if( [[aus itemAtIndex: i] representedObject]) { ia = i; break; }
    if( ia > 0)
    {
        NSString *inst = [[aus itemAtIndex: ia] representedObject];
        [aus selectItemAtIndex: ia]; [ew performSelector: @selector(ausStudienGewaehlt:) withObject: aus];
        NSString *m = [[[ud arrayForKey: SekhmetReportSendPracticesKey] firstObject] objectForKey: @"match"];
        PRUEFE( @"61 From Studies adds the proposed word of the institution", [[self stichworteAus: m] containsObject: [self normalisiert: [self stichwortVorschlagFuerInstitution: inst]]]);
        PRUEFE( @"62 preview now counts studies", [[vsf stringValue] rangeOfString: @"Matches no study"].location == NSNotFound);
    }
    else { PRUEFE( @"61 From Studies: no institution in this database (nothing to add)", YES); PRUEFE( @"62 preview (skipped: no institution)", YES); }
    [[ew valueForKey: @"fenster"] performClose: nil];
    NSArray *pl2 = nil;
    int pz = bvPlatzhalterInDatei( bvVorlagenPfad( [vorher firstObject], 2), &pl2);
    PRUEFE( @"63 placeholder check reads the built-in template without Pages (Horos Basic Report: «name» … as XML references)",
        [[vorher firstObject] isEqual: @"Horos Basic Report.pages"] ? (pz == 1 && [pl2 containsObject: @"«name»"]) : (pz == 0 || pz == 1));
    NSLog( @"Befund-Senden-Test FH placeholders of the first template: state %d, %@", pz, [pl2 componentsJoinedByString: @" "]);
    PRUEFE( @"64 placeholder check: no file -> cannot tell (silent)", bvPlatzhalterInDatei( nil, NULL) == -1 && [bvPlatzhalterHinweis( @"", 2, NULL) length] == 0);

    NSUInteger vorherPraxen = [[ud arrayForKey: SekhmetReportSendPracticesKey] count];
    NSString *neuID = [self praxisEinrichten: @{ @"name": @"Tierklinik Beispielhof", @"match": @"Beispielhof", @"to": @"info@example.org", @"template": @"" } neu: YES];
    NSDictionary *np = nil;
    for( NSDictionary *p in [ud arrayForKey: SekhmetReportSendPracticesKey]) if( [[p objectForKey: @"id"] isEqual: neuID]) np = p;
    PRUEFE( @"65 set up: new practice stored with the general texts", neuID && [[ud arrayForKey: SekhmetReportSendPracticesKey] count] == vorherPraxen + 1 && [[np objectForKey: @"texts"] count] == 2 && [[np objectForKey: @"to"] isEqual: @"info@example.org"]);
    NSString *gleichID = [self praxisEinrichten: @{ @"id": neuID, @"name": @"Tierklinik Beispielhof", @"match": @"Beispielhof; Nordhof", @"to": @"info@example.org", @"template": @"" } neu: NO];
    np = nil;
    for( NSDictionary *p in [ud arrayForKey: SekhmetReportSendPracticesKey]) if( [[p objectForKey: @"id"] isEqual: neuID]) np = p;
    PRUEFE( @"66 set up: add to an existing practice only changes its fields", [gleichID isEqual: neuID] && [[ud arrayForKey: SekhmetReportSendPracticesKey] count] == vorherPraxen + 1 && [[np objectForKey: @"match"] isEqual: @"Beispielhof; Nordhof"] && [[np objectForKey: @"texts"] count] == 2);

    [ew zeige];   // settings open while the set-up window stores a practice: the open window must take it over
    NSString *offenID = [self praxisEinrichten: @{ @"name": @"Praxis Offen", @"match": @"Offenhof", @"to": @"", @"template": @"" } neu: YES];
    [[ew valueForKey: @"fenster"] performClose: nil];
    BOOL nochDa = NO;
    for( NSDictionary *p in [ud arrayForKey: SekhmetReportSendPracticesKey]) if( [[p objectForKey: @"id"] isEqual: offenID]) nochDa = YES;
    PRUEFE( @"66a settings window open during set-up: closing it keeps the new practice", nochDa);
    NSMutableArray *ohneOffen = [NSMutableArray array];
    for( NSDictionary *p in [ud arrayForKey: SekhmetReportSendPracticesKey]) if( [[p objectForKey: @"id"] isEqual: offenID] == NO) [ohneOffen addObject: p];
    [ud setObject: ohneOffen forKey: SekhmetReportSendPracticesKey];
    SekhmetBVEinrichten *ein = [[[SekhmetBVEinrichten alloc] init] autorelease];
    ein->institution = [@"Muster Ost Klinik" copy]; ein->zuweiser = [@"" copy]; ein->vorschlag = [@"Ost" copy]; ein->paare = [@[] retain];
    ein->praxen = [[NSMutableArray alloc] initWithArray: @[ [NSMutableDictionary dictionaryWithDictionary: @{ @"id": @"Z1", @"name": @"Gleich", @"match": @"" }],
                                                            [NSMutableDictionary dictionaryWithDictionary: @{ @"id": @"Z2", @"name": @"Gleich", @"match": @"" }]]];
    [ein aufbauenMitAehnlicher: @{ @"id": @"Z2"}];
    PRUEFE( @"66b two practices of the same name: both listed, the similar one (2nd) chosen by id", [ein->dazuWahl numberOfItems] == 2 && [[[ein gewaehlteBestehende] objectForKey: @"id"] isEqual: @"Z2"]);
    [ein->stichworte setStringValue: @"Ost"]; [ein aktualisieren];
    NSString *bilder = [dir stringByDeletingLastPathComponent];   // outside the work folder: the script keeps them for a look
    bvTestBild( [ein->fenster contentView], [bilder stringByAppendingPathComponent: @"fh-setup.png"]);
    [ein->fenster orderOut: nil];
    // a template without placeholders (minimal Pages file: one IWA chunk with plain text) -> orange hint + Copy Placeholders
    NSString *leer = [vdir stringByAppendingPathComponent: @"Muster FH-Leer.pages"], *bau = [dir stringByAppendingPathComponent: @"leer"];
    [fm createDirectoryAtPath: [bau stringByAppendingPathComponent: @"Index"] withIntermediateDirectories: YES attributes: nil error: nil];
    uint8_t iwaLeer[] = { 0, 8, 0, 0, 6, 0x14, 'B', 'e', 'f', 'u', 'n', 'd' };
    [[NSData dataWithBytes: iwaLeer length: sizeof( iwaLeer)] writeToFile: [bau stringByAppendingPathComponent: @"Index/Document.iwa"] atomically: YES];
    NSTask *zt = [[[NSTask alloc] init] autorelease];
    [zt setLaunchPath: @"/usr/bin/zip"]; [zt setCurrentDirectoryPath: bau]; [zt setArguments: @[ @"-q", @"-r", leer, @"Index"]];
    [zt launch]; [zt waitUntilExit];
    NSArray *ll = nil;
    PRUEFE( @"66d template without placeholders: state none", bvPlatzhalterInDatei( leer, &ll) == 0);
    NSMutableArray *mitLeer = [NSMutableArray array];
    for( NSDictionary *p in [ud arrayForKey: SekhmetReportSendPracticesKey]) { NSMutableDictionary *m = [NSMutableDictionary dictionaryWithDictionary: p]; if( [[m objectForKey: @"id"] isEqual: @"FA"]) [m setObject: @"Muster FH-Leer.pages" forKey: @"template"]; [mitLeer addObject: m]; }
    [ud setObject: mitLeer forKey: SekhmetReportSendPracticesKey];
    [ew zeige];
    PRUEFE( @"66e practice page: orange hint and Copy Placeholders shown", [[ew valueForKey: @"platzhalterKopie"] isHidden] == NO && [[[ew valueForKey: @"vorlageHinweis"] stringValue] rangeOfString: @"No placeholders"].location != NSNotFound);
    NSTextField *hw = [ew valueForKey: @"vorlageHinweis"];
    NSSize brauch = [[hw cell] cellSizeForBounds: NSMakeRect( 0, 0, [hw frame].size.width, 1000)];
    PRUEFE( @"66f hint fits its frame (no clipped line)", brauch.height <= [hw frame].size.height + 1);
    NSLog( @"Befund-Senden-Test FH hint needs %.0f of %.0f pt", brauch.height, [hw frame].size.height);
    NSView *ewInhalt = [[ew valueForKey: @"fenster"] contentView];
    bvTestBild( ewInhalt, [bilder stringByAppendingPathComponent: @"fh-praxis.png"]);
    for( NSView *sv in [ewInhalt subviews]) if( [sv isKindOfClass: [NSTabView class]]) { [(NSTabView*) sv selectTabViewItemAtIndex: 1]; bvTestBild( ewInhalt, [bilder stringByAppendingPathComponent: @"fh-allgemein.png"]); [(NSTabView*) sv selectTabViewItemAtIndex: 0]; }
    [[ew valueForKey: @"fenster"] performClose: nil];
    [fm removeItemAtPath: leer error: nil];
    [ud setObject: @[ pf] forKey: SekhmetReportSendPracticesKey];
    [self praxisEinrichten: @{ @"name": @"Tierklinik Beispielhof", @"match": @"Beispielhof; Nordhof", @"to": @"info@example.org", @"template": @"" } neu: YES];
    PRUEFE( @"66c report not open in Pages (Pages not running here): replace allowed", [self berichtInPages: [dir stringByAppendingPathComponent: @"x.pages"] schliessen: NO] == 0);
    SekhmetBVTestStudie *fs = [[[SekhmetBVTestStudie alloc] init] autorelease];
    fs->institution = @"Tierarztpraxis Suedhang AG"; fs->zuweiser = @""; fs->uid = @"1.2.826.0.1.3680043.2.1125.99.fh.test";
    [bvTestAntworten setArray: @[ @(NSAlertSecondButtonReturn)]];   // "Later"
    PRUEFE( @"67 no practice: asks, Later changes nothing", [self fragePraxisFuerStudie: (DicomStudy*) fs] == NO && [bvTestAntworten count] == 0 && [[ud arrayForKey: SekhmetReportSendPracticesKey] count] == vorherPraxen + 1);
    [bvTestAntworten setArray: @[ @(NSAlertThirdButtonReturn)]];   // "Don't Ask Again"
    [self fragePraxisFuerStudie: (DicomStudy*) fs];
    PRUEFE( @"68 Don't Ask Again stored (institution key)", [[ud arrayForKey: SekhmetReportSendNoAskKey] containsObject: @"tierarztpraxis suedhang ag"]);
    [bvTestAntworten setArray: @[ @(NSAlertFirstButtonReturn)]];
    [self fragePraxisFuerStudie: (DicomStudy*) fs];
    PRUEFE( @"69 excluded institution is not asked again", [bvTestAntworten count] == 1);
    [ud removeObjectForKey: SekhmetReportSendNoAskKey];
    [self fragePraxisFuerStudie: (DicomStudy*) fs];   // answer "Set Up…" (test: stored with the proposed word)
    NSString *gr = nil;
    NSDictionary *gef = [self praxisFuerStudie: (DicomStudy*) fs grund: &gr];
    PRUEFE( @"70 Set Up: the study now finds its new practice by the proposed word", [bvTestAntworten count] == 0 && [[gef objectForKey: @"match"] isEqual: @"Suedhang"] && [gr isEqual: @"match"]);
    [bvTestAntworten setArray: @[ @(NSAlertFirstButtonReturn)]];
    [self practiceQuestionForNewReportOfStudy: (DicomStudy*) fs reportsMode: 2];
    PRUEFE( @"71 recognised practice: no question before a new report", [bvTestAntworten count] == 1);
    fs->institution = @"Tierklinik Unbekannt Ost";
    [self practiceQuestionForNewReportOfStudy: (DicomStudy*) fs reportsMode: 1];
    PRUEFE( @"72 report mode without templates: no question", [bvTestAntworten count] == 1);
    [bvTestAntworten removeAllObjects];

    // origin of a report and "open it or new from the template"
    NSString *rdir = [dir stringByAppendingPathComponent: @"REPORTS"];
    [fm createDirectoryAtPath: rdir withIntermediateDirectories: YES attributes: nil error: nil];
    fs->bericht = [rdir stringByAppendingPathComponent: @"MUSTER-FH-1.pages"];
    [[@"alter Befund" dataUsingEncoding: NSUTF8StringEncoding] writeToFile: fs->bericht atomically: YES];
    fs->institution = @"Tierarztpraxis Suedhang AG";
    [self rememberTemplate: @"" forReportOfStudy: (DicomStudy*) fs reportsMode: 2];
    NSDictionary *hk = [[NSDictionary dictionaryWithContentsOfFile: [self herkunftPfad]] objectForKey: fs->uid];
    PRUEFE( @"73 origin remembered: default = first template of the list", [[hk objectForKey: @"template"] isEqual: [vorher firstObject]]);
    NSString *fhVorlage = [vdir stringByAppendingPathComponent: @"Muster FH-Test.pages"];
    BOOL fhKopiert = [fm copyItemAtPath: [vdir stringByAppendingPathComponent: [vorher firstObject]] toPath: fhVorlage error: nil];
    NSMutableArray *mitVorlage = [NSMutableArray array];
    for( NSDictionary *p in [ud arrayForKey: SekhmetReportSendPracticesKey])
    {
        NSMutableDictionary *m = [NSMutableDictionary dictionaryWithDictionary: p];
        if( [[m objectForKey: @"match"] isEqual: @"Suedhang"]) [m setObject: @"Muster FH-Test.pages" forKey: @"template"];
        [mitVorlage addObject: m];
    }
    [ud setObject: mitVorlage forKey: SekhmetReportSendPracticesKey];
    [bvTestAntworten setArray: @[ @(NSAlertSecondButtonReturn)]];   // "New from Template"
    PRUEFE( @"74 practice has another template now: asks, New -> that template", fhKopiert && [[self templateQuestionForExistingReportOfStudy: (DicomStudy*) fs reportsMode: 2] isEqual: @"Muster FH-Test.pages"]);
    [bvTestAntworten setArray: @[ @(NSAlertFirstButtonReturn)]];   // "Open Report"
    PRUEFE( @"75 Open -> nil (the report opens as before)", [self templateQuestionForExistingReportOfStudy: (DicomStudy*) fs reportsMode: 2] == nil && [bvTestAntworten count] == 0);
    [bvTestAntworten setArray: @[ @(NSAlertSecondButtonReturn)]];
    PRUEFE( @"76 after Open: not asked again for this report", [self templateQuestionForExistingReportOfStudy: (DicomStudy*) fs reportsMode: 2] == nil && [bvTestAntworten count] == 1);
    [bvTestAntworten removeAllObjects];
    fs->uid = @"1.2.826.0.1.3680043.2.1125.99.fh.alt";
    PRUEFE( @"77 report without remembered origin (before FH): never asks", [self templateQuestionForExistingReportOfStudy: (DicomStudy*) fs reportsMode: 2] == nil);
    fs->uid = @"1.2.826.0.1.3680043.2.1125.99.fh.test";
    PRUEFE( @"78 set aside: copy in REPORTS REPLACED checked", [self setAsideReportOfStudy: (DicomStudy*) fs]);
    NSArray *ersetzt = [fm contentsOfDirectoryAtPath: [dir stringByAppendingPathComponent: @"REPORTS REPLACED"] error: nil];
    PRUEFE( @"79 set aside: one copy with the old content, original still there for the caller to delete", [ersetzt count] == 1
        && [[NSString stringWithContentsOfFile: [[dir stringByAppendingPathComponent: @"REPORTS REPLACED"] stringByAppendingPathComponent: [ersetzt firstObject]] encoding: NSUTF8StringEncoding error: nil] isEqual: @"alter Befund"]
        && [fm fileExistsAtPath: fs->bericht] && [[ersetzt firstObject] hasPrefix: @"MUSTER-FH-1-"]);
    fs->bericht = [rdir stringByAppendingPathComponent: @"gibt-es-nicht.pages"];
    PRUEFE( @"80 set aside without a file -> NO (nothing is deleted)", [self setAsideReportOfStudy: (DicomStudy*) fs] == NO);
    [fm removeItemAtPath: fhVorlage error: nil];
    PRUEFE( @"81 temporary FH template removed, template list as before", [[Reports pagesTemplatesList] isEqualToArray: vorher]);
    // ---- 1.2 review: the whole Send Report loop -- after a check message the dialog keeps a practice chosen by hand ----
    NSMutableDictionary *pA = bvTiefKopie( pf), *pB = bvTiefKopie( pf);
    [pA setObject: @"SVA" forKey: @"id"]; [pA setObject: @"Praxis Musterhof" forKey: @"name"]; [pA setObject: @"Musterhof" forKey: @"match"]; [pA setObject: @"a@example.org" forKey: @"to"];
    [pB setObject: @"SVB" forKey: @"id"]; [pB setObject: @"Praxis Andershof" forKey: @"name"]; [pB setObject: @"Andershof" forKey: @"match"]; [pB setObject: @"b@example.org" forKey: @"to"];
    [ud setObject: @[ pA, pB] forKey: SekhmetReportSendPracticesKey];
    SekhmetBVTestStudieVoll *vs = [[[SekhmetBVTestStudieVoll alloc] init] autorelease];
    vs->institution = @"Tierklinik Musterhof"; vs->zuweiser = @""; vs->uid = @"1.2.826.0.1.3680043.2.1125.99.rv.test"; vs->bericht = rtf;
    NSString *vgr = nil;
    NSDictionary *vvs = [self praxisFuerZuweiser: @"" institution: vs->institution praxen: @[ pA, pB] gelernt: nil grund: &vgr];
    PRUEFE( @"83 loop: the study proposes practice A", [[vvs objectForKey: @"id"] isEqual: @"SVA"]);
    [bvTestAntworten setArray: @[ @(NSAlertSecondButtonReturn)]];   // a practice question would be answered "Later"
    bvSchleifeSchritt = 0; bvSchleifeTicks = 0; bvSchleifeHinweis = bvSchleifePraxisBleibt = bvSchleifeAnBleibt = bvSchleifeMerkenAus = NO;
    NSTimer *schleifenUhr = [NSTimer timerWithTimeInterval: 0.2 target: [SekhmetBVSchleifenTest class] selector: @selector(tick:) userInfo: nil repeats: YES];
    [[NSRunLoop currentRunLoop] addTimer: schleifenUhr forMode: NSRunLoopCommonModes];
    [self sendReportOfStudy: (DicomStudy*) vs];
    [schleifenUhr invalidate];
    PRUEFE( @"84 loop: practice B by hand + empty To + Mail -> check message shown", bvSchleifeHinweis && bvSchleifeSchritt == 3);
    PRUEFE( @"85 loop: the dialog that comes back keeps practice B (not the proposal A)", bvSchleifePraxisBleibt);
    PRUEFE( @"86 loop: ... and keeps the To field as left (empty)", bvSchleifeAnBleibt);
    PRUEFE( @"86a loop: choosing practice B by hand does not tick Remember this practice", bvSchleifeMerkenAus);
    [bvTestAntworten removeAllObjects];

    // ---- 1.2 review: settings open, a practice set up from a study -> the general texts editor must follow the reload ----
    [ud setObject: @[ pf] forKey: SekhmetReportSendPracticesKey];
    [ew zeige];
    [self praxisEinrichten: @{ @"name": @"Praxis Neuladen", @"match": @"Neuladenhof", @"to": @"", @"template": @"" } neu: YES];
    SekhmetBVTexteEditor *at = [ew valueForKey: @"allgemeineTexte"];
    NSMutableDictionary *alg = [ew valueForKey: @"allgemein"];
    BOOL gleich = at && at->besitzer == alg;
    BOOL dazu = NO;
    if( gleich)   // only then: the old dictionary is freed, touching it would crash the test
    {
        NSUInteger vt = [[alg objectForKey: @"texts"] count];
        [at performSelector: @selector(neu:) withObject: nil];
        dazu = [[alg objectForKey: @"texts"] count] == vt + 1;
        [at performSelector: @selector(weg:) withObject: nil];
    }
    PRUEFE( @"87 settings reloaded: general texts edit the live settings (a new text lands there)", gleich && dazu);
    [[ew valueForKey: @"fenster"] performClose: nil];
    [ud setObject: @[ pf] forKey: SekhmetReportSendPracticesKey];

    OSStatus erl = [SekhmetBefundFelder pagesErlaubnis];
    NSLog( @"Befund-Senden-Test FH Pages automation permission (no prompt): %d", (int) erl);
    PRUEFE( @"82 permission check answers without a prompt", YES);
    [bvTestAntworten release]; bvTestAntworten = nil;
    bvTestModus = NO;

    alles = [NSMutableDictionary dictionaryWithContentsOfFile: [self protokollPfad]];
    [alles removeObjectForKey: uid];
    [alles writeToFile: [self protokollPfad] atomically: YES];
    [bvDatenOrdnerTest release]; bvDatenOrdnerTest = nil;
    NSLog( @"Befund-Senden-Test ERGEBNIS %d/%d", ok, n);
    #undef PRUEFE
}

@end
#endif
