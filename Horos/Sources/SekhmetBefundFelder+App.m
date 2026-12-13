// SekhVet Paket EW — fill report templates of today's Pages: read the fields of a study, fill a copy in Pages through
// AppleScript (arguments only, no string building). Part of the SekhVet fork of Horos, LGPL-3.0. Manual retain/release.

#import <Cocoa/Cocoa.h>
#import <CoreServices/CoreServices.h> // SekhVet Paket FH: AEDeterminePermissionToAutomateTarget
#import "SekhmetBefundFelder.h"
#import "SekhmetTesthaken.h" // SekhVet Paket GD: SEKHVET_LOG_DATEI
#import "DicomStudy.h"
#import "DicomSeries.h"
#import "DicomImage.h"
#import "BrowserController.h"
#import "NSAppleScript+N2.h"
#import "DCMObject.h"
#import "DCMAttribute.h"
#import "DCMAttributeTag.h"
#import "DCMCalendarDate.h"

static NSString* bfaText( id o) { return [o isKindOfClass: [NSString class]] ? o : @""; }

// Pass 1: open the copy, give back all its text (body + text boxes) so that SekhVet sees which placeholders it uses.
static NSString* const SekhmetPagesLesen = @"on run argv\n"
    "  set p to item 1 of argv\n"
    "  set d to missing value\n"
    "  set letzter to 0\n"
    "  set fehlerInFolge to 0\n"
    "  set beginn to current date\n"
    // SekhVet opened the file with Launch Services before: an open event sent to a Pages that is just starting gets
    // lost (measured 12.11.2026, 47 s and nothing); the script only waits until Pages lists the document.
    // Paket FS (30.11.2026): a Pages that is still starting may refuse the first events -- an error inside the loop is
    // retried; "not allowed" (-1743) ends it at once, eight errors in a row (2 s) end it with that error's number, so that
    // SekhVet tries again with a fresh script and logs the number. At most 8 s per pass.
    // 1.2 review: a hung Pages (iCloud stall, a sheet at launch) let each event wait the default 120 s, up to 8 x 120 s x 3
    // passes with SekhVet beachballing. Each poll now waits 10 s at most (a slow answer counts like any other error and is
    // retried) and the waiting ends after 30 s with -1712; SekhVet then does not try again. Before, a pass was 32 polls,
    // and a Pages that was still opening the report had three passes: 30 s cover the cold starts measured (Paket FS).
    "  repeat\n"
    "    if ((current date) - beginn) > 30 then error \"Pages did not list the report in time\" number -1712\n"
    "    try\n"
    "      with timeout of 10 seconds\n"
    "        tell application \"Pages\"\n"
    "          repeat with x in documents\n"
    "            try\n"
    "              if (POSIX path of ((file of x) as alias)) is p then set d to contents of x\n"
    "            on error m number n\n"
    "              if n is -1712 then error m number n\n"
    "            end try\n"
    "          end repeat\n"
    "        end tell\n"
    "      end timeout\n"
    "      set fehlerInFolge to 0\n"
    "    on error m number n\n"
    "      if n is -1743 then error m number n\n"
    "      set letzter to n\n"
    "      set fehlerInFolge to fehlerInFolge + 1\n"
    "      if fehlerInFolge > 7 then error m number n\n"
    "    end try\n"
    "    if d is not missing value then exit repeat\n"
    "    delay 0.25\n"
    "  end repeat\n"
    "  if d is missing value and letzter is not 0 then error \"Pages did not open the report\" number letzter\n"
    "  if d is missing value then error \"Pages did not open the report\"\n"
    "  tell application \"Pages\"\n"
    "    set t to (body text of d) as text\n"
    "    try\n"
    "      repeat with i from 1 to (count of text items of d)\n"
    "        try\n"
    "          set t to t & linefeed & ((object text of text item i of d) as text)\n"
    "        end try\n"
    "      end repeat\n"
    "    end try\n"
    "  end tell\n"
    "  return t\n"
    "end run\n";

// Pass 2: replace placeholders back to front (earlier positions stay valid): delete all but the first character of
// «Name», then set that character to the value — the value keeps the formatting of the placeholder. Empty value: the
// placeholder goes. Names and values come as two lists separated by character id 31.
static NSString* const SekhmetPagesFuellen = @"on run argv\n"
    "  set p to item 1 of argv\n"
    "  set AppleScript's text item delimiters to (character id 31)\n"
    "  set ks to text items of (item 2 of argv)\n"
    "  set vs to text items of (item 3 of argv)\n"
    "  set AppleScript's text item delimiters to \"\"\n"
    "  tell application \"Pages\"\n"
    "    set d to missing value\n"
    "    repeat with x in documents\n"
    "      try\n"
    "        if (POSIX path of ((file of x) as alias)) is p then set d to contents of x\n"
    "      end try\n"
    "    end repeat\n"
    "  end tell\n"
    "  if d is missing value then error \"Pages did not open the report\"\n"   // 1.2 review: never the front document
    "  tell application \"Pages\" to set br to a reference to body text of d\n"
    "  set n to my fuelle(br, ks, vs)\n"
    "  try\n"
    "    tell application \"Pages\" to set c to count of text items of d\n"
    "    repeat with i from 1 to c\n"
    "      try\n"
    "        tell application \"Pages\" to set r to a reference to object text of text item i of d\n"
    "        set n to n + (my fuelle(r, ks, vs))\n"
    "      end try\n"
    "    end repeat\n"
    "  end try\n"
    "  tell application \"Pages\"\n"
    "    save d\n"
    "    activate\n"
    "  end tell\n"
    "  return n as text\n"
    "end run\n"
    "\n"
    "on fuelle(r, ks, vs)\n"
    "  tell application \"Pages\" to set t to (r as text)\n"
    "  set treffer to {}\n"
    "  set i to 1\n"
    "  set laenge to length of t\n"
    "  repeat while i < laenge\n"
    "    set o to offset of \"«\" in (text i thru -1 of t)\n"
    "    if o is 0 then exit repeat\n"
    "    set s to i + o - 1\n"
    "    if s ≥ laenge then exit repeat\n"
    "    set c to offset of \"»\" in (text (s + 1) thru -1 of t)\n"
    "    if c is 0 then exit repeat\n"
    "    set e to s + c\n"
    "    set i to e + 1\n"
    "    if e > s + 1 then\n"
    "      set k to text (s + 1) thru (e - 1) of t\n"
    "      if k does not contain \"«\" then\n"
    "        repeat with j from 1 to count of ks\n"
    "          if item j of ks is k then\n"
    "            set end of treffer to {s, e, item j of vs}\n"
    "            exit repeat\n"
    "          end if\n"
    "        end repeat\n"
    "      else\n"
    "        set i to s + 1\n"
    "      end if\n"
    "    end if\n"
    "  end repeat\n"
    "  repeat with j from (count of treffer) to 1 by -1\n"
    "    set {s, e, v} to item j of treffer\n"
    "    tell application \"Pages\"\n"
    "      if v is \"\" then\n"
    "        delete (characters s thru e of r)\n"
    "      else\n"
    "        delete (characters (s + 1) thru e of r)\n"
    "        set character s of r to v\n"
    "      end if\n"
    "    end tell\n"
    "  end repeat\n"
    "  return count of treffer\n"
    "end fuelle\n";

@implementation SekhmetBefundFelder (App)

+ (BOOL) istModernePagesDatei:(NSString*) pfad
{
    BOOL ordner = NO;
    if( [[NSFileManager defaultManager] fileExistsAtPath: pfad isDirectory: &ordner] == NO) return NO;
    if( ordner)
        return [[NSFileManager defaultManager] fileExistsAtPath: [pfad stringByAppendingPathComponent: @"Index/Document.iwa"]]
            || [[NSFileManager defaultManager] fileExistsAtPath: [pfad stringByAppendingPathComponent: @"Index.zip"]];
    // a zip: the names of the entries are stored uncompressed (local headers and central directory)
    NSData *d = [NSData dataWithContentsOfFile: pfad options: NSDataReadingMappedIfSafe error: nil];
    return [d rangeOfData: [@"Index/Document.iwa" dataUsingEncoding: NSASCIIStringEncoding] options: 0 range: NSMakeRange( 0, [d length])].location != NSNotFound;
}

static NSString* bfaWert( id v)
{
    if( v == nil) return @"";
    if( [v respondsToSelector: @selector(dateString)]) return bfaText( [v dateString]);
    return [v isKindOfClass: [NSString class]] ? v : [v description];
}

+ (NSString*) ersteDateiVon:(DicomStudy*) study
{
    BrowserController *b = [BrowserController currentBrowser];
    for( id serie in [b childrenArray: study])
    {
        NSArray *p = [b imagesPathArray: serie];
        if( [p count] && [[NSFileManager defaultManager] fileExistsAtPath: [p firstObject]]) return [p firstObject];
    }
    return nil;
}

static NSString* bfaTagWerte( DCMObject *o, NSString *t)
{
    id a = nil;
    @try { a = [o attributeForTag: [DCMAttributeTag tagWithTagString: t]]; } @catch( NSException *e) { a = nil; }
    if( [a isKindOfClass: [DCMAttribute class]] == NO) return @"";
    NSMutableArray *w = [NSMutableArray array];
    for( id v in [a values]) { NSString *x = bfaWert( v); if( [x length]) [w addObject: x]; }
    return [w componentsJoinedByString: @"\\"];
}

/** SekhVet Paket FC: one dictionary per series for +sequenzTextAusSerien:englisch: (short keys: d description, p protocol, k kernel …). Headers are
    read for at most 2 s in total (files over 20 MB skipped); after that only the database values (name, modality) count. */
+ (NSArray*) serienVon:(DicomStudy*) study
{
    NSMutableArray *liste = [NSMutableArray array];
    @try
    {
        NSArray *serien = [[study imageSeries] sortedArrayUsingDescriptors: @[ [NSSortDescriptor sortDescriptorWithKey: @"id" ascending: YES]]];
        NSDate *start = [NSDate date];
        for( DicomSeries *s in serien)
        {
            if( [liste count] >= 60) break;
            @autoreleasepool
            {
                NSMutableDictionary *d = [NSMutableDictionary dictionary];
                [d setObject: [bfaText( s.modality) uppercaseString] forKey: @"m"];
                [d setObject: bfaText( s.name) forKey: @"b"];
                int bilder = abs( [s.numberOfImages intValue]);
                if( bilder > 0) [d setObject: @( bilder) forKey: @"n"];
                if( -[start timeIntervalSinceNow] < 2.0)
                {
                    NSString *datei = [[[s images] anyObject] completePath];
                    NSDictionary *at = datei ? [[NSFileManager defaultManager] attributesOfItemAtPath: datei error: nil] : nil;
                    DCMObject *k = nil;
                    @try { k = at && [at fileSize] <= 20 * 1024 * 1024 ? [DCMObject objectWithContentsOfFile: datei decodingPixelData: NO] : nil; } @catch( NSException *e) { k = nil; }
                    if( k)
                    {
                        NSString *kontrast = bfaTagWerte( k, @"0018,0010");
                        NSDictionary *felder = @{ @"p": bfaTagWerte( k, @"0018,1030"), @"t": bfaTagWerte( k, @"0018,0015"), @"k": bfaTagWerte( k, @"0018,1210"),
                                                  @"c": [kontrast length] ? kontrast : bfaTagWerte( k, @"0018,1040"), @"i": bfaTagWerte( k, @"0008,0008"),
                                                  @"h": bfaTagWerte( k, @"0008,0070"), @"g": bfaTagWerte( k, @"0008,1090") };
                        for( NSString *f in felder) if( [felder[ f] length]) [d setObject: felder[ f] forKey: f];
                    }
                }
                [liste addObject: d];
            }
        }
    }
    @catch( NSException *e) { NSLog( @"SekhVet Pages fields: series list left out (%@)", e.reason); }
    return liste;
}

+ (NSDictionary*) werteFuerStudie:(DicomStudy*) study gesucht:(NSArray*) gesucht
{
    NSMutableDictionary *w = [NSMutableDictionary dictionary];
    if( study == nil) return w;

    // 1. Horos placeholders: every attribute of the study entity (dates in the short style, as Reports.m does)
    NSDateFormatter *kurz = [[[NSDateFormatter alloc] init] autorelease];
    [kurz setDateStyle: NSDateFormatterShortStyle];
    NSArray *attribute = [[[[[[study managedObjectContext] persistentStoreCoordinator] managedObjectModel] entitiesByName] objectForKey: @"Study"] attributesByName].allKeys;
    for( NSString *a in attribute)
    {
        id v = nil;
        @try { v = [study valueForKey: a]; } @catch( NSException *e) { v = nil; }
        [w setObject: [v isKindOfClass: [NSDate class]] ? [kurz stringFromDate: v] : (v ? [v description] : @"") forKey: a];
    }
    [w setObject: [kurz stringFromDate: [NSDate date]] forKey: @"today"];
    NSDateFormatter *lang = [[[NSDateFormatter alloc] init] autorelease];
    [lang setDateStyle: NSDateFormatterLongStyle];
    [w setObject: [lang stringFromDate: [NSDate date]] forKey: @"longtoday"];

    // 2. the vet fields from the first image (patient name with ^, sex neutered, breed, weight …)
    NSString *datei = [self ersteDateiVon: study];
    DCMObject *dcm = nil;
    @try { dcm = datei ? [DCMObject objectWithContentsOfFile: datei decodingPixelData: NO] : nil; } @catch( NSException *e) { dcm = nil; }
    NSMutableDictionary *tags = [NSMutableDictionary dictionary];
    for( NSString *t in [self benoetigteTags])
    {
        id a = [dcm attributeForTag: [DCMAttributeTag tagWithTagString: t]];
        if( [a isKindOfClass: [DCMAttribute class]])
        {
            NSMutableArray *teile = [NSMutableArray array];
            for( id v in [a values]) [teile addObject: bfaWert( v)];
            [tags setObject: [teile componentsJoinedByString: @"\\"] forKey: t];
        }
    }
    // what the file does not carry, the database knows
    NSDateFormatter *dicomTag = [[[NSDateFormatter alloc] init] autorelease];
    [dicomTag setLocale: [NSLocale localeWithLocaleIdentifier: @"en_US_POSIX"]];
    [dicomTag setDateFormat: @"yyyyMMdd"];
    if( [bfaText( [tags objectForKey: @"0008,0020"]) length] == 0 && [study date]) [tags setObject: [dicomTag stringFromDate: [study date]] forKey: @"0008,0020"];
    if( [bfaText( [tags objectForKey: @"0010,0030"]) length] == 0 && [study dateOfBirth]) [tags setObject: [dicomTag stringFromDate: [study dateOfBirth]] forKey: @"0010,0030"];
    if( [bfaText( [tags objectForKey: @"0008,0061"]) length] == 0 && [bfaText( [tags objectForKey: @"0008,0060"]) length] == 0 && [study modality]) [tags setObject: [study modality] forKey: @"0008,0060"];
    if( [bfaText( [tags objectForKey: @"0008,1030"]) length] == 0 && [study studyName]) [tags setObject: [study studyName] forKey: @"0008,1030"];
    if( [bfaText( [tags objectForKey: @"0008,0080"]) length] == 0 && [study institutionName]) [tags setObject: [study institutionName] forKey: @"0008,0080"];
    if( [bfaText( [tags objectForKey: @"0010,0010"]) length] == 0 && [study name]) [tags setObject: [study name] forKey: @"0010,0010"];
    [tags setObject: [dicomTag stringFromDate: [NSDate date]] forKey: @"today"];
    // SekhVet Paket FC/FD: the series only when the template asks for «Sequenzen» / «Sequences», or for the region of a study
    // without description («Region», «Untersuchung» …; Horos then has "Unnamed")
    NSString *beschreibung = [bfaText( [tags objectForKey: @"0008,1030"]) lowercaseString];
    BOOL ohneBeschreibung = [[beschreibung stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]] length] == 0 || [beschreibung isEqualToString: @"unnamed"];
    NSSet *mitSerien = [NSSet setWithObjects: @"sequenzen", @"sequences", nil];
    NSSet *mitRegion = [NSSet setWithObjects: @"region", @"untersuchung", @"studydescription", @"examination", nil];
    for( NSString *g in gesucht)
        if( [mitSerien containsObject: [g lowercaseString]] || (ohneBeschreibung && [mitRegion containsObject: [g lowercaseString]])) { [tags setObject: [self serienVon: study] forKey: @"serien"]; break; }
    [w addEntriesFromDictionary: [self platzhalterAusDicom: tags]];

    // 3. «DICOM_FIELD:gggg,eeee» as in the Horos templates (first value, sequences not followed)
    for( NSString *g in gesucht)
    {
        if( [g hasPrefix: @"DICOM_FIELD:"] == NO) continue;
        NSString *t = [[g substringFromIndex: 12] stringByReplacingOccurrencesOfString: @" " withString: @""];
        id a = nil;
        @try { a = [dcm attributeWithName: t] ? : [dcm attributeForTag: [DCMAttributeTag tagWithTagString: t]]; } @catch( NSException *e) { a = nil; }
        [w setObject: [a isKindOfClass: [DCMAttribute class]] ? bfaWert( [(DCMAttribute*) a value]) : @"" forKey: g];
    }
    return w;
}

/** Today's Pages is com.apple.Pages ("Pages Creator Studio", 2026), the one before com.apple.iWork.Pages; AppleScript
    "Pages" finds the former first, so it is the one to open the file with. */
+ (NSURL*) pagesProgramm
{
    for( NSString *b in @[ @"com.apple.Pages", @"com.apple.iWork.Pages"])
    {
        NSURL *u = [[NSWorkspace sharedWorkspace] URLForApplicationWithBundleIdentifier: b];
        if( u) return u;
    }
    return nil;
}

/** Paket FS: is Pages running and done starting? Fresh NSRunningApplication objects carry the current state (no run loop
    needed, measured 30.11.2026: process seen after 0.1 s, finished launching after 0.65 s on the laptop). */
+ (BOOL) pagesBereit:(NSString*) bid
{
    if( bid == nil) return NO;
    for( NSRunningApplication *a in [NSRunningApplication runningApplicationsWithBundleIdentifier: bid])
        if( [a isFinishedLaunching] && [a isTerminated] == NO) return YES;
    return NO;
}

+ (BOOL) fuellePagesBericht:(NSString*) pfad studie:(DicomStudy*) study
{
    NSURL *pages = [self pagesProgramm];
    if( pages == nil) { NSLog( @"SekhVet Pages fields: Pages is not installed"); return NO; }
    NSString *bid = [[NSBundle bundleWithURL: pages] bundleIdentifier];
    BOOL lief = [self pagesBereit: bid];
    // Paket FS (30.11.2026): both reports that failed (29.11. 21:20, 30.11. 09:58) came with a Pages that SekhVet had just
    // started -- the read pass gave up 50 ms after the launch request. Compile before Pages starts, wait until it is up.
    NSAppleScript *lesen = [[[NSAppleScript alloc] initWithSource: SekhmetPagesLesen] autorelease];
    NSDictionary *errs = nil;
    if( [lesen compileAndReturnError: &errs] == NO)
        NSLog( @"SekhVet Pages fields: read script did not compile (%d)", [[errs objectForKey: NSAppleScriptErrorNumber] intValue]);
    NSWorkspaceOpenConfiguration *k = [NSWorkspaceOpenConfiguration configuration];
    [k setActivates: YES];
    [[NSWorkspace sharedWorkspace] openURLs: @[ [NSURL fileURLWithPath: pfad]] withApplicationAtURL: pages configuration: k completionHandler: nil];
    if( lief == NO)
    {
        NSDate *start = [NSDate date];
        while( [self pagesBereit: bid] == NO && [start timeIntervalSinceNow] > -10) [NSThread sleepForTimeInterval: 0.1];
        NSLog( @"SekhVet Pages fields: Pages started, ready after %d ms", (int) (-[start timeIntervalSinceNow] * 1000));
        [NSThread sleepForTimeInterval: 0.3];
    }
    id text = nil;
    for( int versuch = 1; versuch <= 3; versuch++)
    {
        errs = nil;
        text = [lesen runWithArguments: @[ pfad] error: &errs];
        if( errs == nil) break;
        int nr = [[errs objectForKey: NSAppleScriptErrorNumber] intValue];
        NSLog( @"SekhVet Pages fields: read pass %d failed, AppleScript error %d, Pages was running before %d", versuch, nr, (int) lief);
        if( nr == errAEEventNotPermitted || nr == errAEEventWouldRequireUserConsent || nr == errAETimeout || versuch == 3) break;   // 1.2: a hung Pages is not asked again
        [NSThread sleepForTimeInterval: 1.0];
        lesen = [[[NSAppleScript alloc] initWithSource: SekhmetPagesLesen] autorelease];   // fresh: no connection kept from the failed try
    }
    if( errs) { NSLog( @"SekhVet Pages fields: Pages could not open %@: %@", SEKHVET_LOG_DATEI( pfad), errs); return NO; }
    NSArray *gesucht = [self platzhalterIn: [text description]];
    if( [gesucht count] == 0) { NSLog( @"SekhVet Pages fields: no placeholders in %@", SEKHVET_LOG_DATEI( pfad)); return YES; }
    NSDictionary *werte = [self werteFuerStudie: study gesucht: gesucht];
    NSMutableArray *namen = [NSMutableArray array], *inhalte = [NSMutableArray array];
    NSCharacterSet *trenner = [NSCharacterSet characterSetWithRange: NSMakeRange( 31, 1)];
    for( NSString *g in gesucht)
    {
        NSString *v = [self wertFuer: g in: werte];
        if( v == nil) continue;   // unknown: stays visible in the report
        [namen addObject: g];
        [inhalte addObject: [[v componentsSeparatedByCharactersInSet: trenner] componentsJoinedByString: @" "]];
    }
    NSString *sep = [NSString stringWithFormat: @"%C", (unichar) 31];
    errs = nil;
    id n = [[[[NSAppleScript alloc] initWithSource: SekhmetPagesFuellen] autorelease] runWithArguments: @[ pfad, [namen componentsJoinedByString: sep], [inhalte componentsJoinedByString: sep]] error: &errs];
    if( errs) { NSLog( @"SekhVet Pages fields: filling %@ failed: %@", SEKHVET_LOG_DATEI( pfad), errs); return NO; }
    NSLog( @"SekhVet Pages fields: %@ placeholder(s) filled in %@ (%d known of %d)", n, SEKHVET_LOG_DATEI( pfad), (int) [namen count], (int) [gesucht count]);
    return YES;
}

/** Automation permission of SekhVet for the Pages that opens reports, without asking: noErr = allowed,
    errAEEventNotPermitted = denied, errAEEventWouldRequireUserConsent = not asked yet, procNotFound = Pages not running. */
+ (OSStatus) pagesErlaubnis
{
    NSString *bid = [[NSBundle bundleWithURL: [self pagesProgramm]] bundleIdentifier];
    if( bid == nil) return procNotFound;
    AEAddressDesc ziel;
    const char *b = [bid UTF8String];
    if( AECreateDesc( typeApplicationBundleID, b, strlen( b), &ziel) != noErr) return procNotFound;
    OSStatus s = AEDeterminePermissionToAutomateTarget( &ziel, typeWildCard, typeWildCard, false);
    AEDisposeDesc( &ziel);
    return s;
}

+ (void) meldeFuellFehler:(NSString*) pfad
{
    OSStatus s = [self pagesErlaubnis];
    BOOL verweigert = s == errAEEventNotPermitted;
    NSLog( @"SekhVet Pages fields: not filled, automation permission %d%@", (int) s, verweigert ? @" (denied)" : @"");
    // the report must not stay hidden: open it in the same Pages and bring Pages to the front
    NSURL *pages = [self pagesProgramm];
    if( pfad && pages)
    {
        NSWorkspaceOpenConfiguration *k = [NSWorkspaceOpenConfiguration configuration];
        [k setActivates: YES];
        [[NSWorkspace sharedWorkspace] openURLs: @[ [NSURL fileURLWithPath: pfad]] withApplicationAtURL: pages configuration: k completionHandler: nil];
    }
    else if( pfad) [[NSWorkspace sharedWorkspace] openURL: [NSURL fileURLWithPath: pfad]];
#if SEKHVET_TESTHAKEN
    if( getenv( "SEKHVET_REPORT_SEND_TEST")) { NSLog( @"SekhVet Pages fields: message %@", verweigert ? @"denied" : @"not reported"); return; }
#endif
    NSAlert *a = [[[NSAlert alloc] init] autorelease];
    [a setMessageText: NSLocalizedString( @"SekhVet could not fill in the patient data.", nil)];
    if( verweigert)
    {
        [a setInformativeText: NSLocalizedString( @"SekhVet is not allowed to control Pages. Switch on Pages under SekhVet in System Settings › Privacy & Security › Automation, then delete this report and make it again (or fill it in by hand). The report is open in Pages.", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"Open System Settings", nil)];
        [a addButtonWithTitle: NSLocalizedString( @"OK", nil)];
        if( [a runModal] == NSAlertFirstButtonReturn)
            [[NSWorkspace sharedWorkspace] openURL: [NSURL URLWithString: @"x-apple.systempreferences:com.apple.preference.security?Privacy_Automation"]];
    }
    else
    {
        [a setInformativeText: NSLocalizedString( @"The report was made from the template and is open in Pages, but Pages did not answer SekhVet (it tried three times). Fill in the patient data by hand, or delete this report and make it again now that Pages is running.", nil)];
        [a runModal];
    }
}

@end

// ---------------------------------------------------------------------------------------------------------------------
#pragma mark Test hook

#if SEKHVET_TESTHAKEN
#import "DicomDatabase.h"
#import "SekhmetTesthaken.h"
@implementation SekhmetBefundFelder (Test)

/** Letters masked (no patient data in the log): "Xxxx «Xxxxx», XXX, mk., 6M" shows the shape of the line. */
+ (NSString*) maskiert:(NSString*) s
{
    NSMutableString *m = [NSMutableString stringWithString: s ? s : @""];
    for( NSUInteger i = 0; i < [m length]; i++)
    {
        unichar c = [m characterAtIndex: i];
        if( [[NSCharacterSet uppercaseLetterCharacterSet] characterIsMember: c]) [m replaceCharactersInRange: NSMakeRange( i, 1) withString: @"X"];
        else if( [[NSCharacterSet lowercaseLetterCharacterSet] characterIsMember: c]) [m replaceCharactersInRange: NSMakeRange( i, 1) withString: @"x"];
    }
    return m;
}

// SEKHVET_REPORT_FIELDS_TEST=1: reads the fields of up to 8 studies of the database (no Pages, nothing written) and logs
// the shape of the patient line; checks that the patient name keeps its ^ (owner and animal apart) and dates are read.
+ (void) debugFieldsFromEnvironment
{
    if( sekhvetTesthaken( "SEKHVET_REPORT_FIELDS_TEST") == NULL) return;
    NSArray *studien = [[DicomDatabase activeLocalDatabase] objectsForEntity: @"Study"];
    int n = 0, mitBesitzerUndTier = 0, mitDatum = 0, mitModalitaet = 0;
    for( DicomStudy *s in studien)
    {
        if( n >= 8) break;
        n++;
        NSDictionary *w = [self werteFuerStudie: s gesucht: @[ @"DICOM_FIELD:0010,0010", @"DICOM_FIELD:PatientsName"]];
        if( [[w objectForKey: @"Besitzer"] length] && [[w objectForKey: @"Tier"] length]) mitBesitzerUndTier++;
        if( [[w objectForKey: @"Untersuchungsdatum"] length] == 10) mitDatum++;
        if( [[w objectForKey: @"Modalität"] length]) mitModalitaet++;
        NSLog( @"Befund-Felder-Test Studie %d: Patient [%@] Zeitpunkt [%@] Untersuchung [%@] roh-^ %d name [%@]", n,
            [self maskiert: [w objectForKey: @"Patient"]], [self maskiert: [w objectForKey: @"Untersuchungszeitpunkt"]], [self maskiert: [w objectForKey: @"Untersuchung"]],
            (int) ([[w objectForKey: @"DICOM_FIELD:0010,0010"] rangeOfString: @"^"].location != NSNotFound), [self maskiert: [w objectForKey: @"name"]]);
    }
    NSLog( @"Befund-Felder-Test ERGEBNIS Studien %d, mit Besitzer+Tier %d, mit Datum %d, mit Modalitaet %d", n, mitBesitzerUndTier, mitDatum, mitModalitaet);
    // Paket FC: «Sequenzen» / «Sequences» of up to 5 MR studies (series names are no patient data -- logged as they are)
    int mr = 0, mitSequenzen = 0;
    for( DicomStudy *s in studien)
    {
        if( mr >= 5) break;
        if( [[[s modality] uppercaseString] rangeOfString: @"MR"].location == NSNotFound) continue;
        mr++;
        NSDictionary *w = [self werteFuerStudie: s gesucht: @[ @"Sequenzen", @"Untersuchung"]];
        if( [[w objectForKey: @"Sequenzen"] length]) mitSequenzen++;
        NSLog( @"Befund-Felder-Test MR %d: Untersuchung [%@] Sequenzen [%@] Sequences [%@]", mr, [w objectForKey: @"Untersuchung"], [w objectForKey: @"Sequenzen"], [w objectForKey: @"Sequences"]);
    }
    NSLog( @"Befund-Felder-Test SEQUENZEN MR-Studien %d, mit Sequenzen %d", mr, mitSequenzen);
}


// Paket FN -- SEKHVET_REPORT_SYNC_TEST=1: simulates "Pages saves the open report" on a study without a report:
// writes a report file with a fractional mtime (as APFS keeps it), lets the SR sync run (archiveReportAsDICOMSR,
// which re-imports the SR) and checks that the file on disk is still the same (inode + mtime with fraction).
// Before FN the re-import replaced it from the SR (new inode, whole-second mtime) -> Pages: "changed by another program".
+ (void) debugReportSyncFromEnvironment
{
    if( sekhvetTesthaken( "SEKHVET_REPORT_SYNC_TEST") == NULL) return;
    NSFileManager *fm = [NSFileManager defaultManager];
    DicomStudy *st = nil;
    for( DicomStudy *s in [[DicomDatabase activeLocalDatabase] objectsForEntity: @"Study"])
        if( [s.hasDICOM boolValue] && [[s primitiveValueForKey: @"reportURL"] length] == 0 && [[s.patientID description] isEqualToString: @"FG-4711"]) { st = s; break; }
    if( st == nil)
        for( DicomStudy *s in [[DicomDatabase activeLocalDatabase] objectsForEntity: @"Study"])
            if( [s.hasDICOM boolValue] && [[s primitiveValueForKey: @"reportURL"] length] == 0) { st = s; break; }
    if( st == nil) { NSLog( @"Bericht-Sync-Test ERGEBNIS keine Studie ohne Bericht"); return; }
    NSString *dir = [[DicomDatabase activeLocalDatabase] reportsDirPath];
    [fm createDirectoryAtPath: dir withIntermediateDirectories: YES attributes: nil error: nil];
    NSString *f = [dir stringByAppendingPathComponent: @"SEKHVET-FN-SYNCTEST.txt"];
    int ok = 0, n = 0;
    for( int runde = 1; runde <= 2; runde++)
    {
        [[NSString stringWithFormat: @"FN report sync test, save %d, %@", runde, [NSDate date]] writeToFile: f atomically: NO encoding: NSUTF8StringEncoding error: nil];
        NSDate *d = [NSDate dateWithTimeIntervalSinceReferenceDate: floor( [NSDate timeIntervalSinceReferenceDate]) - 30 + runde + 0.437];
        [fm setAttributes: @{ NSFileModificationDate: d} ofItemAtPath: f error: nil];
        NSDictionary *a0 = [fm attributesOfItemAtPath: f error: nil];
        if( runde == 1) st.reportURL = f; else [st archiveReportAsDICOMSR];
        NSDictionary *a1 = [fm attributesOfItemAtPath: f error: nil];
        BOOL gleich = a1 && [[a0 objectForKey: NSFileSystemFileNumber] isEqual: [a1 objectForKey: NSFileSystemFileNumber]]
            && fabs( [[a0 objectForKey: NSFileModificationDate] timeIntervalSinceDate: [a1 objectForKey: NSFileModificationDate]]) < 0.001;
        DicomImage *sr = [st reportImage];
        NSLog( @"Bericht-Sync-Test Runde %d: SR %@, Inode %@ -> %@, mtime-Bruchteil %.3f -> %.3f, %@", runde, sr ? @"da" : @"FEHLT",
            [a0 objectForKey: NSFileSystemFileNumber], [a1 objectForKey: NSFileSystemFileNumber],
            fmod( [[a0 objectForKey: NSFileModificationDate] timeIntervalSinceReferenceDate], 1.0), fmod( [[a1 objectForKey: NSFileModificationDate] timeIntervalSinceReferenceDate], 1.0),
            gleich ? @"Datei unangetastet" : @"DATEI ERSETZT");
        n++; if( gleich && sr) ok++;
    }
    // aufraeumen: Bericht weg (Horos archiviert dann ein leeres SR, extrahiert nichts)
    [fm removeItemAtPath: f error: nil];
    st.reportURL = nil;
    NSLog( @"Bericht-Sync-Test ERGEBNIS %d/%d", ok, n);
}

@end
#endif
