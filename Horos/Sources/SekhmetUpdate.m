/*=========================================================================
 SekhVet Paket CB — Update-Pruefung gegen die GitHub-Releases. Siehe Header.
 ============================================================================*/

#import "SekhmetUpdate.h"
#import "SekhmetTesthaken.h"
#import <objc/message.h>   // SekhVet Paket GE

#define SEKHMET_RELEASES @"https://api.github.com/repos/3v3nFloW/sekhvet/releases"
// SekhVet Paket CS: the only addresses the update dialog may open in the browser
#define SEKHMET_SEITE_PRAEFIX @"https://github.com/3v3nFloW/sekhvet/"
#define SEKHMET_SEITE_RELEASES @"https://github.com/3v3nFloW/sekhvet/releases"
#define SEKHMET_UPDATE_ABSTAND (24 * 60 * 60)

static BOOL laeuft = NO;

static NSInteger ersteZahl( NSString *s, NSString *muster)
{
    if( s.length == 0) return 0;
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern: muster options: NSRegularExpressionCaseInsensitive error: nil];
    NSTextCheckingResult *m = [re firstMatchInString: s options: 0 range: NSMakeRange( 0, s.length)];
    return m ? [[s substringWithRange: [m rangeAtIndex: 1]] integerValue] : 0;
}

static NSInteger eigenerBuild( void)
{
    return [[[NSBundle mainBundle] objectForInfoDictionaryKey: @"CFBundleVersion"] integerValue];
}

// SekhVet Paket ET: the running version ("1.1.3"), compared when a release carries no build number
static NSString* eigeneVersion( void)
{
    id v = [[NSBundle mainBundle] objectForInfoDictionaryKey: @"CFBundleShortVersionString"];
    return [v isKindOfClass: [NSString class]] ? v : @"";
}

// SekhVet Paket CS: the GitHub answer is untrusted input -- every field is type-checked before use.
static NSString* text( id v)
{
    return [v isKindOfClass: [NSString class]] ? v : nil;
}

static BOOL wahr( id v)
{
    return [v isKindOfClass: [NSNumber class]] && [v boolValue];
}

// Erstes DMG-Asset eines Releases, nil = keines.
static NSDictionary* dmgAsset( NSDictionary *r)
{
    NSArray *assets = [r[@"assets"] isKindOfClass: [NSArray class]] ? r[@"assets"] : nil;
    for( NSDictionary *a in assets)
        if( [a isKindOfClass: [NSDictionary class]] && [[text( a[@"name"]) lowercaseString] hasSuffix: @".dmg"] && text( a[@"browser_download_url"]).length) return a;
    return nil;
}

static BOOL kommtInFrage( id r, BOOL betas)
{
    if( ![r isKindOfClass: [NSDictionary class]]) return NO;
    if( wahr( r[@"draft"])) return NO;
    if( wahr( r[@"prerelease"]) && !betas) return NO;
    return YES;
}

@implementation SekhmetUpdate

// SekhVet Paket CS: only https://github.com/3v3nFloW/sekhvet/... is ever handed to the browser;
// anything else (other scheme, host or repository, path tricks) falls back to the releases page.
+ (NSString*) sichereAdresse:(id) adresse
{
    NSString *a = text( adresse);
    if( a == nil || ![a hasPrefix: SEKHMET_SEITE_PRAEFIX]) return SEKHMET_SEITE_RELEASES;
    if( [a rangeOfString: @".."].location != NSNotFound || [a rangeOfString: @"\\"].location != NSNotFound || [a rangeOfString: @"@"].location != NSNotFound) return SEKHMET_SEITE_RELEASES;
    if( [a rangeOfString: @"%2e" options: NSCaseInsensitiveSearch].location != NSNotFound || [a rangeOfString: @"%2f" options: NSCaseInsensitiveSearch].location != NSNotFound || [a rangeOfString: @"%5c" options: NSCaseInsensitiveSearch].location != NSNotFound) return SEKHMET_SEITE_RELEASES;
    if( [a rangeOfCharacterFromSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]].location != NSNotFound || [a rangeOfCharacterFromSet: [NSCharacterSet controlCharacterSet]].location != NSNotFound) return SEKHMET_SEITE_RELEASES;
    NSURL *u = [NSURL URLWithString: a];
    if( u == nil || ![[u scheme] isEqualToString: @"https"] || ![[u host] isEqualToString: @"github.com"] || [u port] != nil || [u user] != nil) return SEKHMET_SEITE_RELEASES;
    return a;
}

+ (NSInteger) buildAusName:(NSString*) dmgName tag:(NSString*) tag
{
    NSInteger b = ersteZahl( dmgName, @"(?<![a-z])build[-_ ]?([0-9]+)");   // 1.2 review: not inside a word ("rebuild2" is no build 2)
    // "v1.0-beta.117"; ein "v1.0" ohne DMG-Nummer zaehlt nicht.
    // SekhVet Paket CS: a plain version tag ("v1.1", "v2.0") carries no build number at all -- its last
    // component used to be read as build 1 resp. 0, so "v1.0" was skipped only because it ends in 0.
    // SekhVet Paket ET: also with three or more components ("v1.1.3") -- read as build 3, the 1.1.3
    // release (DMG without "build<N>") was reported as "up-to-date" to every older build.
    if( b == 0 && tag.length && [self versionAusTag: tag] == nil)
        b = ersteZahl( tag, @"[.-]([0-9]+)$");
    return b;
}

// SekhVet Paket ET: "v1.1.3" / "1.2" -> "1.1.3" / "1.2"; anything else (betas, build suffixes) -> nil.
+ (NSString*) versionAusTag:(NSString*) tag
{
    NSString *t = text( tag);
    if( t.length == 0 || [t rangeOfString: @"^v?[0-9]+(\\.[0-9]+)*$" options: NSRegularExpressionSearch | NSCaseInsensitiveSearch].location == NSNotFound) return nil;
    return [t hasPrefix: @"v"] || [t hasPrefix: @"V"] ? [t substringFromIndex: 1] : t;
}

// SekhVet Paket ET: numerically per component, missing components count as 0 ("1.10" > "1.9", "1.1" == "1.1.0").
+ (NSComparisonResult) vergleicheVersion:(NSString*) a mit:(NSString*) b
{
    NSArray *x = [text( a) ?: @"" componentsSeparatedByString: @"."], *y = [text( b) ?: @"" componentsSeparatedByString: @"."];
    for( NSUInteger i = 0; i < MAX( x.count, y.count); i++)
    {
        NSInteger p = i < x.count ? [x[i] integerValue] : 0, q = i < y.count ? [y[i] integerValue] : 0;
        if( p != q) return p < q ? NSOrderedAscending : NSOrderedDescending;
    }
    return NSOrderedSame;
}

// SekhVet Paket ET: the build number decides when the release carries one; otherwise its version tag is
// compared with the running version (CFBundleShortVersionString). Without either, nothing is newer.
+ (BOOL) angebot:(NSDictionary*) angebot istNeuerAlsBuild:(NSInteger) hier version:(NSString*) hierVersion
{
    if( ![angebot isKindOfClass: [NSDictionary class]]) return NO;
    NSInteger neu = [angebot[@"build"] isKindOfClass: [NSNumber class]] ? [angebot[@"build"] integerValue] : 0;
    if( neu > 0) return neu > hier;
    NSString *v = text( angebot[@"version"]);
    if( v.length == 0 || [self versionAusTag: hierVersion] == nil) return NO;
    return [self vergleicheVersion: v mit: [self versionAusTag: hierVersion]] == NSOrderedDescending;
}

+ (NSDictionary*) angebotAus:(id) json betas:(BOOL) betas
{
    NSArray *liste = [json isKindOfClass: [NSArray class]] ? json : ([json isKindOfClass: [NSDictionary class]] ? @[ json] : nil);

    for( NSDictionary *r in liste)
    {
        if( !kommtInFrage( r, betas)) continue;

        NSDictionary *dmg = dmgAsset( r);
        if( dmg == nil) continue;   // ohne DMG gibt es nichts zu verweisen

        NSString *tag = text( r[@"tag_name"]) ?: @"";
        NSInteger build = [self buildAusName: text( dmg[@"name"]) tag: tag];
        NSString *version = [self versionAusTag: tag];   // SekhVet Paket ET: "v1.1.3" without build number is comparable by version
        if( build <= 0 && version == nil) continue;

        NSString *name = text( r[@"name"]).length ? text( r[@"name"]) : tag;
        NSString *notizen = text( r[@"body"]) ?: @"";
        // SekhVet Paket CS: both links are restricted to the SekhVet repository on github.com
        return @{ @"build": @(MAX( build, 0)), @"version": version ?: @"", @"dmg": [self sichereAdresse: dmg[@"browser_download_url"]], @"name": name, @"seite": [self sichereAdresse: r[@"html_url"]], @"notizen": notizen};
    }
    return nil;
}

// SekhVet Paket CS: the NEWEST release that qualifies (not a draft, DMG attached) carries no build
// number -- neither "build<N>" in the DMG name nor a numeric tag suffix. It cannot be compared with the
// running build (a publishing date is no substitute: the app does not know its own), so it is never
// offered by itself. The explicit "Check for Updates" mentions it instead of claiming "up to date".
// Liefert {name, seite} oder nil.
+ (NSDictionary*) unklaresReleaseAus:(id) json betas:(BOOL) betas
{
    NSArray *liste = [json isKindOfClass: [NSArray class]] ? json : ([json isKindOfClass: [NSDictionary class]] ? @[ json] : nil);

    for( NSDictionary *r in liste)
    {
        if( !kommtInFrage( r, betas)) continue;
        NSDictionary *dmg = dmgAsset( r);
        if( dmg == nil) continue;
        NSString *tag = text( r[@"tag_name"]) ?: @"";
        if( [self buildAusName: text( dmg[@"name"]) tag: tag] > 0 || [self versionAusTag: tag]) return nil;   // das neueste ist vergleichbar (Build oder Version, Paket ET)
        NSString *name = text( r[@"name"]).length ? text( r[@"name"]) : tag;
        return @{ @"name": name.length ? name : @"SekhVet", @"seite": [self sichereAdresse: r[@"html_url"]]};
    }
    return nil;
}

+ (void) pruefenNachStart
{
    [self performSelector: @selector(pruefenStill) withObject: nil afterDelay: 15]; // Default-Modus: nie ueber dem Hinweis beim ersten Start
}

+ (void) pruefenStill
{
    [self pruefen: NO];
}

+ (void) pruefen:(BOOL) ausdruecklich
{
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];

    if( !ausdruecklich)
    {
        if( ![d boolForKey: @"CheckHorosUpdates"]) return;
        // SekhVet Paket GE: the clinic updates its Macs itself. Looked up at run time so that this file stays standalone (update-test.sh).
        Class einst = NSClassFromString( @"SekhmetEinstellungen");
        SEL frage = NSSelectorFromString( @"klinikSchaltetUpdatePruefungAus");
        if( [einst respondsToSelector: frage] && ((BOOL (*)( id, SEL)) objc_msgSend)( einst, frage)) return;
        NSDate *zuletzt = [d objectForKey: @"SekhmetUpdateLetztePruefung"];
        if( [zuletzt isKindOfClass: [NSDate class]] && -[zuletzt timeIntervalSinceNow] < SEKHMET_UPDATE_ABSTAND) return;
    }
    if( laeuft) return;
    laeuft = YES;

    BOOL betas = [d boolForKey: @"SekhmetUpdateBetas"];
    NSString *adresse = betas ? SEKHMET_RELEASES @"?per_page=10" : SEKHMET_RELEASES @"/latest";
#if SEKHVET_TESTHAKEN   // SekhVet Paket CS: like every other test hook, compiled only into test builds
    if( sekhvetTesthaken( "SEKHVET_UPDATE_URL")) adresse = @(sekhvetTesthaken( "SEKHVET_UPDATE_URL"));
#endif

    NSMutableURLRequest *anfrage = [NSMutableURLRequest requestWithURL: [NSURL URLWithString: adresse] cachePolicy: NSURLRequestReloadIgnoringLocalCacheData timeoutInterval: 15];
    [anfrage setValue: @"application/vnd.github+json" forHTTPHeaderField: @"Accept"];
    [anfrage setValue: [NSString stringWithFormat: @"SekhVet/%ld", (long) eigenerBuild()] forHTTPHeaderField: @"User-Agent"];

    NSURLSessionDataTask *t = [[NSURLSession sharedSession] dataTaskWithRequest: anfrage completionHandler: ^( NSData *daten, NSURLResponse *antwort, NSError *fehler) {
        NSInteger status = [antwort isKindOfClass: [NSHTTPURLResponse class]] ? [(NSHTTPURLResponse*) antwort statusCode] : 200; // file:// im Test
        id json = nil;
        @try { json = daten ? [NSJSONSerialization JSONObjectWithData: daten options: 0 error: nil] : nil; }   // SekhVet Paket CS: background queue, nothing may escape
        @catch (NSException *e) { json = nil; }

        dispatch_async( dispatch_get_main_queue(), ^{
            laeuft = NO;

            // 404 auf /latest = es gibt noch kein stabiles Release; das ist "aktuell", kein Fehler.
            BOOL keinStabiles = (status == 404 && !betas);
            if( fehler || (!keinStabiles && (status != 200 || json == nil)))
            {
                NSLog( @"SekhVet update check failed: HTTP %ld %@", (long) status, fehler.localizedDescription ?: @"");
                if( ausdruecklich)
                {
                    NSAlert *a = [[[NSAlert alloc] init] autorelease];
                    a.messageText = NSLocalizedString( @"No Internet connection", nil);
                    a.informativeText = NSLocalizedString( @"Unable to check latest version available.", nil);
                    [a runModal];
                }
                return;
            }

            [d setObject: [NSDate date] forKey: @"SekhmetUpdateLetztePruefung"];

            NSDictionary *angebot = keinStabiles ? nil : [self angebotAus: json betas: betas];
            NSInteger neu = [angebot[@"build"] integerValue], hier = eigenerBuild();
            NSString *neuVersion = text( angebot[@"version"]) ?: @"", *hierVersion = eigeneVersion();
            NSLog( @"SekhVet update check: this build %ld (version %@), offered build %ld (version %@)", (long) hier, hierVersion, (long) neu, neuVersion);

            if( ![self angebot: angebot istNeuerAlsBuild: hier version: hierVersion])   // SekhVet Paket ET: build, else version
            {
                if( ausdruecklich)
                {
                    // SekhVet Paket CS: newest release without a build number -> say so instead of "up to date"
                    NSDictionary *unklar = keinStabiles ? nil : [self unklaresReleaseAus: json betas: betas];
                    NSAlert *a = [[[NSAlert alloc] init] autorelease];
                    if( unklar)
                    {
                        a.messageText = [NSString stringWithFormat: NSLocalizedString( @"%@ is published", nil), unklar[@"name"]];
                        a.informativeText = [NSString stringWithFormat: NSLocalizedString( @"This release carries no build number, so SekhVet cannot tell whether it is newer than your build %ld. Open the releases page to compare.", nil), (long) hier];
                        [a addButtonWithTitle: NSLocalizedString( @"Open Releases Page", nil)];
                        [a addButtonWithTitle: NSLocalizedString( @"Close", nil)];
                        if( [a runModal] == NSAlertFirstButtonReturn)
                            [[NSWorkspace sharedWorkspace] openURL: [NSURL URLWithString: [self sichereAdresse: unklar[@"seite"]]]];
                        return;
                    }
                    a.messageText = NSLocalizedString( @"SekhVet is up-to-date", nil);
                    a.informativeText = [NSString stringWithFormat: NSLocalizedString( @"You have the most recent version of SekhVet (build %ld).", nil), (long) hier];
                    [a runModal];
                }
                return;
            }

            if( !ausdruecklich && neu > 0 && [d integerForKey: @"SekhmetUpdateUebersprungen"] == neu) return;
            if( !ausdruecklich && neu <= 0 && [[d stringForKey: @"SekhmetUpdateUebersprungeneVersion"] isEqualToString: neuVersion]) return;   // SekhVet Paket ET

            [self zeigeAngebot: angebot hier: hier];
        });
    }];
    [t resume];
}

+ (void) zeigeAngebot:(NSDictionary*) angebot hier:(NSInteger) hier
{
    NSString *notizen = text( angebot[@"notizen"]) ?: @"";
    if( notizen.length > 700) notizen = [[notizen substringToIndex: [notizen rangeOfComposedCharacterSequenceAtIndex: 700].location] stringByAppendingString: @" …"];

    NSAlert *a = [[[NSAlert alloc] init] autorelease];
    a.messageText = [NSString stringWithFormat: NSLocalizedString( @"%@ is available", nil), angebot[@"name"]];
    // SekhVet Paket ET: a release without build number is announced by its version
    NSInteger neu = [angebot[@"build"] integerValue];
    NSString *stand = neu > 0 ? [NSString stringWithFormat: NSLocalizedString( @"You are using build %ld; the new version is build %ld.", nil), (long) hier, (long) neu]
                              : [NSString stringWithFormat: NSLocalizedString( @"You are using version %@ (build %ld); the new version is %@.", nil), eigeneVersion(), (long) hier, text( angebot[@"version"]) ?: @""];
    a.informativeText = [NSString stringWithFormat: NSLocalizedString( @"%@\n\nSekhVet does not update itself. “Download” opens your web browser, which downloads the disk image (.dmg) from GitHub. Install it by hand: quit SekhVet, open the downloaded disk image and drag SekhVet onto the Applications folder, replacing the old version. Your database and settings stay as they are.%@%@", nil),
                         stand, notizen.length ? @"\n\n" : @"", notizen];
    [a addButtonWithTitle: NSLocalizedString( @"Download", nil)];
    [a addButtonWithTitle: NSLocalizedString( @"Release Notes", nil)];
    [a addButtonWithTitle: NSLocalizedString( @"Later", nil)];
    a.showsSuppressionButton = YES;
    a.suppressionButton.title = NSLocalizedString( @"Skip this version", nil);

    NSModalResponse r = [a runModal];

    if( a.suppressionButton.state == NSControlStateValueOn)
    {
        if( neu > 0) [[NSUserDefaults standardUserDefaults] setInteger: neu forKey: @"SekhmetUpdateUebersprungen"];
        else [[NSUserDefaults standardUserDefaults] setObject: text( angebot[@"version"]) ?: @"" forKey: @"SekhmetUpdateUebersprungeneVersion"];   // SekhVet Paket ET
    }

    // SekhVet Paket CS: checked again at the point of use -- only the SekhVet repository on github.com
    if( r == NSAlertFirstButtonReturn)
        [[NSWorkspace sharedWorkspace] openURL: [NSURL URLWithString: [self sichereAdresse: angebot[@"dmg"]]]];
    else if( r == NSAlertSecondButtonReturn)
        [[NSWorkspace sharedWorkspace] openURL: [NSURL URLWithString: [self sichereAdresse: angebot[@"seite"]]]];
}

@end
