// SekhVet Paket EV: unit test of the pure logic of Send Report (SekhmetBefundVersand.m).
// Only example.org addresses and invented names.
#import <Foundation/Foundation.h>
#import "SekhmetBefundVersand.h"

static int ok = 0, bad = 0;
static void check( const char *what, id got, id want)
{
    if( (got == nil && want == nil) || [got isEqual: want]) { ok++; printf( "ok   %-56s %s\n", what, [[got description] UTF8String]); }
    else { bad++; printf( "FAIL %-56s %s (expected %s)\n", what, [[got description] UTF8String], [[want description] UTF8String]); }
}
#define SB SekhmetBefundVersand

int main( void)
{
    @autoreleasepool
    {
        // normalising
        check( "1 umlaut and case", [SB normalisiert: @"Dr. MÜLLER-Lüdenscheidt"], @"dr muller ludenscheidt");
        check( "2 sharp s", [SB normalisiert: @"Tierklinik Straße"], @"tierklinik strasse");
        check( "3 nil", [SB normalisiert: nil], @"");
        check( "4 DICOM name with ^", [SB normalisiert: @"Muster^Anna^^Dr."], @"muster anna dr");
        check( "5 learn key", [SB lernSchluesselFuerZuweiser: @"Dr. Muster" institution: @"Tierarztpraxis Beispiel"], @"dr muster|tierarztpraxis beispiel");
        check( "6 learn key nil when both empty", [SB lernSchluesselFuerZuweiser: @" - " institution: nil], nil);
        check( "7 match words", [SB stichworteAus: @"Muster; Beispiel,\nAB; x ; Muster"], (@[ @"muster", @"beispiel"]));

        // practice choice
        NSDictionary *pa = @{ @"id": @"A", @"name": @"Praxis Muster", @"match": @"Muster; Kleintierpraxis Muster" };
        NSDictionary *pb = @{ @"id": @"B", @"name": @"Tierklinik Beispiel", @"match": @"Beispiel" };
        NSDictionary *pc = @{ @"id": @"C", @"name": @"Musterhof", @"match": @"Musterhof" };
        NSArray *praxen = @[ pa, pb, pc];
        NSString *g = nil;
        check( "8 one match", [[SB praxisFuerZuweiser: @"Dr. Anna Muster" institution: nil praxen: praxen gelernt: nil grund: &g] objectForKey: @"id"], @"A");
        check( "9   reason match", g, @"match");
        check( "10 whole words: Musterhof is not Muster", [[SB praxisFuerZuweiser: nil institution: @"Pferdeklinik Musterhof" praxen: praxen gelernt: nil grund: &g] objectForKey: @"id"], @"C");
        check( "11 two practices match -> none", [SB praxisFuerZuweiser: @"Dr. Muster" institution: @"Tierklinik Beispiel" praxen: praxen gelernt: nil grund: &g], nil);
        check( "12   reason ambiguous", g, @"ambiguous");
        check( "13 no match", [SB praxisFuerZuweiser: @"Dr. Unbekannt" institution: @"" praxen: praxen gelernt: nil grund: &g], nil);
        check( "14   reason none", g, @"none");
        NSDictionary *gelernt = @{ @"dr muster|tierklinik beispiel": @"B" };
        check( "15 learned beats ambiguous match", [[SB praxisFuerZuweiser: @"Dr. Muster" institution: @"Tierklinik Beispiel" praxen: praxen gelernt: gelernt grund: &g] objectForKey: @"id"], @"B");
        check( "16   reason learned", g, @"learned");
        check( "17 learned id of a removed practice -> matching", [[SB praxisFuerZuweiser: @"Dr. Muster" institution: nil praxen: praxen gelernt: @{ @"dr muster|": @"X" } grund: &g] objectForKey: @"id"], @"A");
        check( "18 umlaut in match word and study", [[SB praxisFuerZuweiser: @"Dr. Müller" institution: nil praxen: @[ @{ @"id": @"M", @"match": @"Mueller; Müller" }] gelernt: nil grund: &g] objectForKey: @"id"], @"M");

        // names and folders
        check( "19 file name part", [SB dateinameTeil: @"Muster^Bello / 2:3\\x"], @"Muster Bello 23x");
        check( "20 leading dots", [SB dateinameTeil: @"..hidden"], @"hidden");
        check( "21 empty -> Report", [SB dateinameTeil: @"  / "], @"Report");
        NSString *lang = [@"" stringByPaddingToLength: 150 withString: @"ä" startingAtIndex: 0];
        check( "22 at most 100 characters", @([[SB dateinameTeil: lang] length]), @100);
        NSDictionary *w = @{ @"name": @"Muster^Bello", @"studyDate": @"2026-11-12", @"year": @"2026", @"practice": @"Praxis/Muster" };
        check( "23 fill pattern", [SB fuelle: @"«name» «studyDate» Report" werte: w], @"Muster Bello 2026-11-12 Report");
        check( "24 unknown placeholder vanishes", [SB fuelle: @"«name»«nope» x" werte: w], @"Muster Bello x");
        check( "25 folders, .. dropped", [SB fuelle: @"../«year»/./«practice»/" werte: w], @"2026/PraxisMuster");
        check( "26 empty value leaves no empty folder", [SB fuelle: @"«missing»/«year»" werte: w], @"2026");
        NSDictionary *e = [SB einstellungenMitVorgaben: @{ @"baseFolder": @"/Volumes/NAS/Befunde", @"subfolderPattern": @"«year»" }];
        check( "27 folder from base + practice name", [SB ordnerFuerPraxis: pa einstellungen: e werte: w], @"/Volumes/NAS/Befunde/Praxis Muster/2026");
        check( "28 own folder wins", [SB ordnerFuerPraxis: @{ @"name": @"X", @"folder": @"/Volumes/Share/Reports X " } einstellungen: e werte: w], @"/Volumes/Share/Reports X/2026");
        check( "29 no folder at all -> nil", [SB ordnerFuerPraxis: pa einstellungen: [SB vorgabeEinstellungen] werte: w], nil);
        check( "30 tilde expanded", [[SB ordnerFuerPraxis: @{ @"name": @"X", @"folder": @"~/R" } einstellungen: [SB vorgabeEinstellungen] werte: w] hasPrefix: @"~"] ? @"tilde" : @"ok", @"ok");

        // numbering
        NSSet *da = [NSSet setWithObjects: @"/r/a.pdf", @"/r/a_2.pdf", @"/r/b", nil];
        BOOL (^gibts)(NSString*) = ^BOOL( NSString *p) { return [da containsObject: p]; };
        check( "31 free name stays", [SB freierPfad: @"/r/c.pdf" existiert: gibts], @"/r/c.pdf");
        check( "32 _3 after _2", [SB freierPfad: @"/r/a.pdf" existiert: gibts], @"/r/a_3.pdf");
        check( "33 no extension", [SB freierPfad: @"/r/b" existiert: gibts], @"/r/b_2");
        check( "34 package .pages", [SB freierPfad: @"/r/a.pages" existiert: ^BOOL( NSString *p) { return [p isEqual: @"/r/a.pages"]; }], @"/r/a_2.pages");

        // addresses and mailto
        check( "35 addresses", [SB adressenAus: @"Praxis Muster <info@example.org>; befund@example.org,\nINFO@example.org  kein-mail x@y"], (@[ @"info@example.org", @"befund@example.org"]));
        check( "36 two @ refused", [SB adressenAus: @"a@b@example.org"], @[]);
        NSURL *u = [SB mailtoAn: @[ @"info@example.org", @"b+c@example.org"] cc: @[ @"cc@example.org"] betreff: @"Befund Müller & Co" text: @"Zeile 1\nZeile 2?"];
        check( "37 mailto", [u absoluteString], @"mailto:info@example.org,b+c@example.org?cc=cc@example.org&subject=Befund%20M%C3%BCller%20%26%20Co&body=Zeile%201%0D%0AZeile%202%3F");
        check( "38 mailto without cc/subject", [[SB mailtoAn: @[ @"a@example.org"] cc: nil betreff: @"" text: nil] absoluteString], @"mailto:a@example.org");

        // settings and texts
        check( "39 wrong type ignored", [[SB einstellungenMitVorgaben: @{ @"filePDF": @"ja", @"commentField": @2 }] objectForKey: @"filePDF"], @YES);
        check( "40 right type taken", [[SB einstellungenMitVorgaben: @{ @"commentField": @2 }] objectForKey: @"commentField"], @2);
        check( "40a mail program: default empty, own one kept", ([NSString stringWithFormat: @"[%@] %@", [[SB vorgabeEinstellungen] objectForKey: @"mailApp"], [[SB einstellungenMitVorgaben: @{ @"mailApp": @"ch.protonmail.desktop" }] objectForKey: @"mailApp"]]), @"[] ch.protonmail.desktop");
        check( "41 general texts for a practice without own", @([[SB texteFuerPraxis: pa einstellungen: e] count]), @2);
        NSDictionary *pt = @{ @"texts": @[ @{ @"title": @"Kurz" }, @{ @"title": @"Lang" }, @{ @"title": @"Nachtrag" }], @"defaultText": @2 };
        check( "42 own texts", [[[SB texteFuerPraxis: pt einstellungen: e] objectAtIndex: 1] objectForKey: @"title"], @"Lang");
        check( "43 own default", @([SB vorgabeTextFuerPraxis: pt einstellungen: e]), @2);
        check( "44 default clamped", @([SB vorgabeTextFuerPraxis: @{ @"texts": @[ @{}], @"defaultText": @7 } einstellungen: e]), @0);
        check( "45 never empty", @([[SB texteFuerPraxis: nil einstellungen: @{ @"texts": @[]}] count]), @2);

        // note
        NSDateComponents *c = [[[NSDateComponents alloc] init] autorelease];
        [c setYear: 2026]; [c setMonth: 11]; [c setDay: 12]; [c setHour: 12];
        NSDate *d = [[NSCalendar currentCalendar] dateFromComponents: c];
        check( "46 note sent", [SB vermerkAm: d praxis: @"Praxis Muster" gesendet: YES], @"Report sent 2026-11-12 Praxis Muster");
        check( "47 note filed, no practice", [SB vermerkAm: d praxis: @"" gesendet: NO], @"Report filed 2026-11-12");
        check( "48 own note may be replaced", @([SB darfKommentarErsetzen: @"Report sent 2026-11-01 X"]), @YES);
        check( "49 other text stays", @([SB darfKommentarErsetzen: @"Owner calls back"]), @NO);
        check( "50 empty may be replaced", @([SB darfKommentarErsetzen: @"  "]), @YES);

        // SekhVet Paket EY: billing codes and the monthly list
        NSTimeZone *tz = [NSTimeZone timeZoneWithName: @"Europe/Zurich"];
        NSCalendar *kal = [[[NSCalendar alloc] initWithCalendarIdentifier: NSCalendarIdentifierGregorian] autorelease];
        [kal setTimeZone: tz];
        NSDate* (^am)(int, int, int, int, int) = ^NSDate*( int j, int m, int t, int h, int mi) {
            NSDateComponents *k = [[[NSDateComponents alloc] init] autorelease];
            [k setYear: j]; [k setMonth: m]; [k setDay: t]; [k setHour: h]; [k setMinute: mi];
            return [kal dateFromComponents: k]; };
        check( "51 code list: trimmed, empty and doubles out", [SB leistungsCodesAus: @" MRI 1 \n\nCT 2\nmri 1\r\nX-ray"], (@[ @"MRI 1", @"CT 2", @"X-ray"]));
        check( "52 default code list exists", @([[SB leistungsCodesAus: [[SB vorgabeEinstellungen] objectForKey: @"billingCodes"]] count] > 0), @YES);
        check( "53 billing on, not required by default", ([NSString stringWithFormat: @"%@ %@", [[SB einstellungenMitVorgaben: nil] objectForKey: @"billing"], [[SB einstellungenMitVorgaben: nil] objectForKey: @"billingRequired"]]), @"1 0");
        check( "54 own code list kept by the settings", [[SB einstellungenMitVorgaben: @{ @"billingCodes": @"MRI 1" }] objectForKey: @"billingCodes"], @"MRI 1");
        check( "55 choice cleaned and merged", [SB bereinigteLeistungen: @[ @{ @"code": @" MRI 1 ", @"qty": @1 }, @{ @"code": @"", @"qty": @3 }, @{ @"code": @"CT", @"qty": @0 }, @{ @"code": @"mri 1", @"qty": @"2" }]],
            (@[ @{ @"code": @"MRI 1", @"qty": @3 }, @{ @"code": @"CT", @"qty": @1 }]));
        check( "56 text of a choice", [SB leistungsText: @[ @{ @"code": @"MRI 1", @"qty": @1 }, @{ @"code": @"CT", @"qty": @2 }] nichtVerrechnet: NO], @"MRI 1, CT ×2");
        check( "57 text not billed", [SB leistungsText: @[ @{ @"code": @"MRI 1" }] nichtVerrechnet: YES], @"not billed");

        NSDate *nov30 = am( 2026, 11, 30, 23, 30), *dez1 = am( 2026, 12, 1, 0, 10), *dez5 = am( 2026, 12, 5, 9, 0);
        check( "58 month in local time: 30.11. 23:30", [SB monatVon: nov30 zeitzone: tz], @"2026-11");
        check( "59 month in local time: 01.12. 00:10", [SB monatVon: dez1 zeitzone: tz], @"2026-12");
        check( "60 nothing chosen, nothing stored", [SB leistungsSatzNeu: @{ @"codes": @[], @"practice": @"Praxis Muster" } alt: nil jetzt: nov30], nil);
        NSDictionary *neu1 = @{ @"codes": @[ @{ @"code": @"MRI 1", @"qty": @1 }], @"practice": @"Praxis Muster", @"practiceID": @"A", @"patient": @"Huber «Minka»", @"studyDate": @"2026-11-28", @"modality": @"MR" };
        NSDictionary *s1 = [SB leistungsSatzNeu: neu1 alt: nil jetzt: nov30];
        check( "61 first record: date = now, no changed", ([NSString stringWithFormat: @"%d %d", [[s1 objectForKey: @"date"] isEqual: nov30], [s1 objectForKey: @"changed"] == nil]), @"1 1");
        NSDictionary *s2 = [SB leistungsSatzNeu: neu1 alt: s1 jetzt: dez5];
        check( "62 sent again unchanged: same month, still no changed", ([NSString stringWithFormat: @"%d %d", [[s2 objectForKey: @"date"] isEqual: nov30], [s2 objectForKey: @"changed"] == nil]), @"1 1");
        NSMutableDictionary *neu2 = [NSMutableDictionary dictionaryWithDictionary: neu1];
        [neu2 setObject: @[ @{ @"code": @"MRI 2", @"qty": @1 }] forKey: @"codes"]; [neu2 setObject: @"" forKey: @"patient"];
        NSDictionary *s3 = [SB leistungsSatzNeu: neu2 alt: s2 jetzt: dez5];
        check( "63 corrected in December: month stays November", [SB monatVon: [s3 objectForKey: @"date"] zeitzone: tz], @"2026-11");
        check( "64   changed = December, new code, old patient kept", ([NSString stringWithFormat: @"%d %@ %@", [[s3 objectForKey: @"changed"] isEqual: dez5], [[[s3 objectForKey: @"codes"] firstObject] objectForKey: @"code"], [s3 objectForKey: @"patient"]]), @"1 MRI 2 Huber «Minka»");
        NSDictionary *s4 = [SB leistungsSatzNeu: @{ @"codes": @[ @{ @"code": @"CT" }], @"notBilled": @YES } alt: nil jetzt: dez1];
        check( "65 not billed: stored without codes", ([NSString stringWithFormat: @"%@ %lu", [s4 objectForKey: @"notBilled"], (unsigned long) [[s4 objectForKey: @"codes"] count]]), @"1 0");

        // a month: A (MRI 1 + CT ×2, 30.11.), B same practice (MRI 1), C other practice not billed, D only in the log
        // (sent without a code, first on 30.11., again in December), E record of 01.12. -> not in November
        NSDictionary *saetze = @{
            @"1.A": @{ @"date": nov30, @"codes": @[ @{ @"code": @"MRI 1", @"qty": @1 }, @{ @"code": @"CT", @"qty": @2 }], @"practice": @"Praxis Muster", @"practiceID": @"A", @"patient": @"Huber «Minka»", @"studyDate": @"2026-11-28" },
            @"1.B": @{ @"date": am( 2026, 11, 3, 10, 0), @"codes": @[ @{ @"code": @"mri 1", @"qty": @1 }], @"practice": @"Praxis Muster", @"practiceID": @"A", @"patient": @"Meier «Rex»" },
            @"1.C": @{ @"date": am( 2026, 11, 4, 10, 0), @"codes": @[], @"notBilled": @YES, @"practice": @"Tierklinik Beispiel", @"practiceID": @"B", @"patient": @"Keller «Luna»" },
            @"1.E": @{ @"date": dez1, @"codes": @[ @{ @"code": @"MRI 10", @"qty": @1 }], @"practice": @"Praxis Muster", @"practiceID": @"A", @"patient": @"Brunner «Max»" } };
        NSDictionary *proto = @{
            @"1.A": @[ @{ @"date": nov30, @"practice": @"Praxis Muster" }],
            @"1.D": @[ @{ @"date": dez5, @"practice": @"Tierklinik Beispiel", @"practiceID": @"B", @"patient": @"Graf «Bello» neu" },
                       @{ @"date": am( 2026, 11, 30, 8, 0), @"practice": @"Tierklinik Beispiel", @"practiceID": @"B", @"patient": @"Graf «Bello»" }] };
        NSArray *zn = [SB abrechnungsZeilenFuerMonat: @"2026-11" saetze: saetze protokoll: proto zeitzone: tz];
        NSMutableArray *kurz = [NSMutableArray array];
        for( NSDictionary *z in zn) [kurz addObject: [NSString stringWithFormat: @"%@|%@|%@|%@|%@", [z objectForKey: @"practice"], [z objectForKey: @"patient"], [z objectForKey: @"code"], [z objectForKey: @"qty"], [z objectForKey: @"status"]]];
        check( "66 November rows (sorted, December record left out)", kurz, (@[ @"Praxis Muster|Meier «Rex»|mri 1|1|billed", @"Praxis Muster|Huber «Minka»|CT|2|billed", @"Praxis Muster|Huber «Minka»|MRI 1|1|billed",
            @"Tierklinik Beispiel|Keller «Luna»||0|not billed", @"Tierklinik Beispiel|Graf «Bello» neu||0|no code"]));
        check( "67 log-only study counts in the month of its FIRST entry", @([[SB abrechnungsZeilenFuerMonat: @"2026-12" saetze: saetze protokoll: proto zeitzone: tz] count]), @1);
        check( "68 months newest first", [SB monateMitLeistungen: saetze protokoll: proto zeitzone: tz], (@[ @"2026-12", @"2026-11"]));
        NSArray *zf = [SB zusammenfassung: zn zeitzone: tz];
        NSMutableArray *zk = [NSMutableArray array];
        for( NSDictionary *z in zf) [zk addObject: [NSString stringWithFormat: @"%@|%@|%@|%@", [z objectForKey: @"practice"], [z objectForKey: @"code"], [z objectForKey: @"qty"], [z objectForKey: @"patients"]]];
        check( "69 summary per practice", zk, (@[ @"Praxis Muster|CT|2|Huber «Minka» (2026-11-30, ×2)", @"Praxis Muster|mri 1|2|Meier «Rex» (2026-11-03); Huber «Minka» (2026-11-30)", @"Praxis Muster|Studies|2|",
            @"Tierklinik Beispiel|Not billed|1|Keller «Luna» (2026-11-04)", @"Tierklinik Beispiel|No code recorded|1|Graf «Bello» neu (2026-11-30)", @"Tierklinik Beispiel|Studies|2|"]));
        NSArray *nat = [SB zusammenfassung: @[ @{ @"date": nov30, @"code": @"MRI 10", @"qty": @1, @"status": @"billed", @"uid": @"x" }, @{ @"date": nov30, @"code": @"MRI 2", @"qty": @1, @"status": @"billed", @"uid": @"y" }] zeitzone: tz];
        check( "70 codes in natural order", [[nat firstObject] objectForKey: @"code"], @"MRI 2");

        check( "71 xml text escaped, controls out", [SB xmlText: @"A&B <«x»> \"q\"\x01\tz"], @"A&amp;B &lt;«x»&gt; &quot;q&quot;\tz");
        check( "72 lone surrogate out, emoji kept", [SB xmlText: [NSString stringWithFormat: @"a%Cb🐶", (unichar) 0xD800]], @"ab🐶");
        check( "73 Excel day 2026-11-12", @([SB excelTag: am( 2026, 11, 12, 23, 59) zeitzone: tz]), @46338);
        check( "74 Excel day 1900-03-01", @([SB excelTag: am( 1900, 3, 1, 12, 0) zeitzone: tz]), @61);
        NSDictionary *teile = [SB xlsxTeileFuerMonat: @"2026-11" zeilen: zn zeitzone: tz];
        check( "75 xlsx parts", [[teile allKeys] sortedArrayUsingSelector: @selector(compare:)], (@[ @"[Content_Types].xml", @"_rels/.rels", @"xl/_rels/workbook.xml.rels", @"xl/styles.xml", @"xl/workbook.xml", @"xl/worksheets/sheet1.xml", @"xl/worksheets/sheet2.xml"]));
        int wohlgeformt = 0;
        for( NSString *k in teile)
        {
            NSXMLParser *p = [[[NSXMLParser alloc] initWithData: [teile objectForKey: k]] autorelease];
            if( [p parse]) wohlgeformt++; else printf( "     not well-formed: %s %s\n", [k UTF8String], [[[p parserError] description] UTF8String]);
        }
        check( "76 every part is well-formed XML", @(wohlgeformt), @7);
        NSString *blatt2 = [[[NSString alloc] initWithData: [teile objectForKey: @"xl/worksheets/sheet2.xml"] encoding: NSUTF8StringEncoding] autorelease];
        check( "77 details: date cell, name, 6 rows", ([NSString stringWithFormat: @"%d %d %d", [blatt2 rangeOfString: @"<c r=\"A2\" s=\"2\"><v>"].location != NSNotFound,
            [blatt2 rangeOfString: @"Huber «Minka»"].location != NSNotFound, [blatt2 rangeOfString: @"<row r=\"6\">"].location != NSNotFound && [blatt2 rangeOfString: @"<row r=\"7\">"].location == NSNotFound]), @"1 1 1");

        // log entries from before Paket EY (only the practice name): matched to today's practice, so it is listed once
        NSDictionary *altProto = @{ @"1.F": @[ @{ @"date": am( 2026, 11, 12, 10, 0), @"practice": @"praxis muster" }],
                                    @"1.G": @[ @{ @"date": am( 2026, 11, 12, 10, 5), @"practice": @"Doppelt" }] };
        NSArray *heute = @[ @{ @"id": @"A", @"name": @"Praxis Muster" }, @{ @"id": @"D1", @"name": @"Doppelt" }, @{ @"id": @"D2", @"name": @"doppelt" }];
        NSDictionary *mitIDs = [SB protokoll: altProto mitPraxisIDsAus: heute];
        check( "78 old entry gets the id of today's practice", [[[mitIDs objectForKey: @"1.F"] firstObject] objectForKey: @"practiceID"], @"A");
        check( "79 name used twice: left alone", [[[mitIDs objectForKey: @"1.G"] firstObject] objectForKey: @"practiceID"], nil);
        NSMutableDictionary *gemischt = [NSMutableDictionary dictionaryWithDictionary: saetze];
        NSArray *zm = [SB abrechnungsZeilenFuerMonat: @"2026-11" saetze: gemischt protokoll: mitIDs zeitzone: tz];
        int mustergruppen = 0;
        for( NSDictionary *z in [SB zusammenfassung: zm zeitzone: tz]) if( [[z objectForKey: @"kind"] isEqual: @"studies"] && [[[z objectForKey: @"practice"] lowercaseString] isEqual: @"praxis muster"]) mustergruppen++;
        check( "80 Praxis Muster once in the summary", @(mustergruppen), @1);

        // SekhVet Paket FA: report template per practice
        NSArray *vl = @[ @"Horos Basic Report.pages", @"Dr. Muster Report.pages", @"Klinik Beispiel.pages"];
        check( "81 template: same file name", [SB vorlage: @"Klinik Beispiel.pages" aus: vl], @"Klinik Beispiel.pages");
        check( "82 template: name without extension, other case", [SB vorlage: @"klinik beispiel" aus: vl], @"Klinik Beispiel.pages");
        check( "83 template: dot in the name", [SB vorlage: @"Dr. Muster Report" aus: vl], @"Dr. Muster Report.pages");
        check( "84 template: \"Dr\" is not \"Dr. Muster Report\"", [SB vorlage: @"Dr" aus: vl], nil);
        check( "85 template: empty / missing", [NSString stringWithFormat: @"%@ %@", [SB vorlage: @" " aus: vl], [SB vorlage: @"Gone.pages" aus: vl]], @"(null) (null)");
        NSDictionary *pv = @{ @"id": @"A", @"name": @"Praxis Muster", @"template": @"Dr. Muster Report.pages" };
        NSDictionary *an = @{ @"templateByPractice": @YES }, *aus = @{ @"templateByPractice": @NO };
        NSString *gv = nil;
        check( "86 practice template", [SB berichtsVorlageFuerPraxis: pv einstellungen: an vorlagen: vl grund: &gv], @"Dr. Muster Report.pages");
        check( "87 reason practice", gv, @"practice");
        check( "88 default settings: on", [SB berichtsVorlageFuerPraxis: pv einstellungen: nil vorlagen: vl grund: &gv], @"Dr. Muster Report.pages");
        check( "89 switched off -> default", [NSString stringWithFormat: @"%@ %@", [SB berichtsVorlageFuerPraxis: pv einstellungen: aus vorlagen: vl grund: &gv], gv], @"(null) off");
        check( "90 no practice -> default", [NSString stringWithFormat: @"%@ %@", [SB berichtsVorlageFuerPraxis: nil einstellungen: an vorlagen: vl grund: &gv], gv], @"(null) no practice");
        check( "91 practice without template -> default", [NSString stringWithFormat: @"%@ %@", [SB berichtsVorlageFuerPraxis: pa einstellungen: an vorlagen: vl grund: &gv], gv], @"(null) none");
        check( "92 template deleted -> default", [NSString stringWithFormat: @"%@ %@", [SB berichtsVorlageFuerPraxis: @{ @"template": @"Gone.pages" } einstellungen: an vorlagen: vl grund: &gv], gv], @"(null) not found");
        check( "93 Word template in Pages mode -> default", [SB berichtsVorlageFuerPraxis: @{ @"template": @"Praxis.docx" } einstellungen: an vorlagen: vl grund: NULL], nil);
        check( "94 settings without the key: on", [[SB einstellungenMitVorgaben: @{ @"filePDF": @NO }] objectForKey: @"templateByPractice"], @YES);

        // SekhVet Paket FH: setting up a practice from a study
        check( "95 proposal: distinctive word", [SB stichwortVorschlagFuerInstitution: @"Muster Clinica Veterinaria"], @"Muster");
        check( "96 proposal: longest after general words", [SB stichwortVorschlagFuerInstitution: @"Pferde- und Kleintierpraxis Beispielhof & Muster OG"], @"Beispielhof");
        check( "97 proposal: German clinic", [SB stichwortVorschlagFuerInstitution: @"Tierklinik am Musterberg AG"], @"Musterberg");
        check( "98 proposal: only general words -> whole", [SB stichwortVorschlagFuerInstitution: @" Tierklinik AG "], @"Tierklinik AG");
        check( "99 proposal: empty", [SB stichwortVorschlagFuerInstitution: nil], @"");
        check( "100 proposal: digits-only words skipped", [SB stichwortVorschlagFuerInstitution: @"Praxis 12345 Ost"], @"Ost");
        NSDictionary *neu = @{ @"id": @"N", @"name": @"Muster", @"match": @"Muster" };
        NSArray *paare = @[ @{ @"institution": @"Muster Clinica Veterinaria", @"referrer": @"", @"count": @8 },
                            @{ @"institution": @"Muster Centro Veterinario", @"referrer": @"Dr. Beispiel", @"count": @2 },
                            @{ @"institution": @"Tierklinik Andere", @"referrer": @"", @"count": @5 },
                            @{ @"institution": @"", @"referrer": @"Dr. Muster", @"count": @1 } ];
        NSDictionary *vs = [SB vorschauFuerPraxis: neu praxen: @[] paare: paare];
        check( "101 preview: studies", [vs objectForKey: @"studies"], @11);
        check( "102 preview: most studies first", [[[vs objectForKey: @"institutions"] firstObject] objectForKey: @"name"], @"Muster Clinica Veterinaria");
        check( "103 preview: referrer stands in for missing institution", [[[vs objectForKey: @"institutions"] lastObject] objectForKey: @"name"], @"Dr. Muster");
        NSDictionary *bsp = @{ @"id": @"B", @"name": @"Beispiel", @"match": @"Beispiel" };
        vs = [SB vorschauFuerPraxis: neu praxen: @[ bsp] paare: paare];
        check( "104 preview: shared with another practice", [vs objectForKey: @"shared"], @2);
        check( "105   and not counted", [vs objectForKey: @"studies"], @9);
        NSDictionary *neuKurz = @{ @"id": @"N", @"name": @"Muster", @"match": @"Mu" };
        check( "106 preview: word under 3 characters finds nothing", [[SB vorschauFuerPraxis: neuKurz praxen: @[ neu] paare: paare] objectForKey: @"studies"], @0);
        check( "107 preview: edited practice replaces the stored one", [[SB vorschauFuerPraxis: neu praxen: @[ neuKurz, bsp] paare: paare] objectForKey: @"shared"], @2);
        NSDictionary *alt = @{ @"id": @"A", @"name": @"Muster", @"match": @"Muster Clinica" };
        check( "108 similar practice by name", [[SB aehnlichePraxisFuerInstitution: @"Muster Centro Veterinario" praxen: @[ alt, bsp]] objectForKey: @"id"], @"A");
        check( "109 similar: general words do not count", [SB aehnlichePraxisFuerInstitution: @"Clinica Veterinaria Nord" praxen: @[ alt, bsp]], nil);
        NSDictionary *alt2 = @{ @"id": @"C", @"name": @"Muster Ost", @"match": @"" };
        check( "110 similar: two candidates -> nil", [SB aehnlichePraxisFuerInstitution: @"Muster Centro" praxen: @[ alt, alt2]], nil);
        check( "111 ask key: institution", [SB nachfrageSchluesselFuerInstitution: @"Tierklinik Andere AG" zuweiser: @"Dr. X"], @"tierklinik andere ag");
        check( "112 ask key: referrer when no institution", [SB nachfrageSchluesselFuerInstitution: @"" zuweiser: @"Dr. Muster"], @"|dr muster");
        check( "113 ask: none + institution", @([SB sollPraxisNachfragen: 2 grund: @"none" institution: @"Tierklinik Andere" zuweiser: nil nichtFragen: nil]), @YES);
        check( "114 ask: not without practices", @([SB sollPraxisNachfragen: 0 grund: @"none" institution: @"Tierklinik Andere" zuweiser: nil nichtFragen: nil]), @NO);
        check( "115 ask: not when ambiguous", @([SB sollPraxisNachfragen: 2 grund: @"ambiguous" institution: @"Tierklinik Andere" zuweiser: nil nichtFragen: nil]), @NO);
        check( "116 ask: not when excluded", @([SB sollPraxisNachfragen: 2 grund: @"none" institution: @"Tierklinik Andere" zuweiser: nil nichtFragen: @[ @"tierklinik andere"]]), @NO);
        check( "117 ask: not without institution and referrer", @([SB sollPraxisNachfragen: 2 grund: @"none" institution: @" " zuweiser: nil nichtFragen: nil]), @NO);
        check( "118 template question: other template", @([SB sollNachVorlageFragen: @{ @"template": @"" } praxisVorlage: @"Muster Report.pages"]), @YES);
        check( "119 template question: same template", @([SB sollNachVorlageFragen: @{ @"template": @"Muster Report" } praxisVorlage: @"muster report.pages"]), @NO);
        check( "120 template question: chose Open before", @([SB sollNachVorlageFragen: @{ @"template": @"", @"keepOpen": @YES } praxisVorlage: @"Muster Report.pages"]), @NO);
        check( "121 template question: report from before FH", @([SB sollNachVorlageFragen: nil praxisVorlage: @"Muster Report.pages"]), @NO);
        check( "122 template question: practice without template", @([SB sollNachVorlageFragen: @{ @"template": @"Muster Report" } praxisVorlage: nil]), @NO);
        check( "123 placeholders in text", [SB platzhalterImText: @"Patient: «Patient»\nDate: «Heute» «Patient» « x\n»"], (@[ @"«Heute»", @"«Patient»"]));
        // IWA: chunk 0x00 + 3-byte length + snappy block (varint length, literal "ab«Tier»" , copy)
        NSString *lit = @"x «Tier» y";
        NSData *ld = [lit dataUsingEncoding: NSUTF8StringEncoding];
        NSMutableData *sn = [NSMutableData data];
        uint8_t v = (uint8_t) ([ld length] + 6); [sn appendBytes: &v length: 1];           // decoded length: literal + 6 copied
        uint8_t tag = (uint8_t) (([ld length] - 1) << 2); [sn appendBytes: &tag length: 1]; [sn appendData: ld];
        uint8_t cp[2] = { (uint8_t) (((6 - 4) << 2) | 1), (uint8_t) [ld length] }; [sn appendBytes: cp length: 2];   // copy 6 bytes from the start
        NSMutableData *iwa = [NSMutableData data];
        uint8_t kopf[4] = { 0, (uint8_t) [sn length], 0, 0 }; [iwa appendBytes: kopf length: 4]; [iwa appendData: sn];
        [iwa appendData: iwa];   // two chunks one after another (several .iwa parts concatenated)
        NSData *ent = [SB iwaEntpackt: iwa];
        NSString *es = [[[NSString alloc] initWithData: ent encoding: NSUTF8StringEncoding] autorelease];
        check( "124 IWA decoded (literal + overlapping copy, two chunks)", es, [NSString stringWithFormat: @"%@x «Ti%@x «Ti", lit, lit]);
        check( "125 IWA placeholders", [SB platzhalterImText: es], (@[ @"«Tier»"]));
        NSMutableData *bin = [NSMutableData dataWithBytes: "\x00\x12\xff" length: 3];
        [bin appendData: ent]; [bin appendBytes: "\x08\xc2\xab\x01\xc2\xbb\x00" length: 7];
        check( "125a placeholders in binary data (control byte breaks one)", [SB platzhalterInDaten: bin], (@[ @"«Tier»"]));
        check( "126 IWA broken -> nil", [SB iwaEntpackt: [@"PK\x03\x04 not an iwa" dataUsingEncoding: NSUTF8StringEncoding]], nil);
        NSMutableData *kaputt = [NSMutableData dataWithData: iwa]; [kaputt setLength: [kaputt length] - 3];
        check( "127 IWA truncated -> nil", [SB iwaEntpackt: kaputt], nil);

        // SekhVet Paket GJ: which addresses of a practice with several sites are ticked
        NSArray *zwei = @[ @"info@tierpraxis-lindenweg.ch", @"info@tierzentrum-moosbach.ch"];
        NSString *gr = nil;
        check( "128 addresses: institution of site A -> only A", [SB adressVorwahl: zwei institution: @"Tierpraxis Lindenweg, 9999 Musterdorf" zuweiser: nil gemerkt: nil grund: &gr], (@[ @"info@tierpraxis-lindenweg.ch"]));
        check( "129 addresses: reason guess", gr, @"guess");
        check( "130 addresses: institution of site B -> only B", [SB adressVorwahl: zwei institution: @"Tierzentrum Moosbach" zuweiser: @"" gemerkt: nil grund: &gr], (@[ @"info@tierzentrum-moosbach.ch"]));
        check( "131 addresses: referrer decides when no institution", [SB adressVorwahl: zwei institution: @"" zuweiser: @"Team Moosbach" gemerkt: nil grund: &gr], (@[ @"info@tierzentrum-moosbach.ch"]));
        check( "132 addresses: no match -> all", [SB adressVorwahl: zwei institution: @"Klinik Anderswo" zuweiser: nil gemerkt: nil grund: &gr], zwei);
        check( "133 addresses: reason all", gr, @"all");
        check( "134 addresses: no institution -> all", [SB adressVorwahl: zwei institution: nil zuweiser: nil gemerkt: nil grund: &gr], zwei);
        check( "135 addresses: tie -> all", [SB adressVorwahl: zwei institution: @"Lindenweg Moosbach" zuweiser: nil gemerkt: nil grund: &gr], zwei);
        check( "136 addresses: more shared words wins", [SB adressVorwahl: zwei institution: @"Tierpraxis Lindenweg Moosbach" zuweiser: nil gemerkt: nil grund: &gr], (@[ @"info@tierpraxis-lindenweg.ch"]));
        NSArray *gruppe = @[ @"lindenweg@vetgruppe.ch", @"moosbach@vetgruppe.ch"];
        check( "137 addresses: shared group domain does not decide, local part does", [SB adressVorwahl: gruppe institution: @"Vetgruppe Moosbach" zuweiser: nil gemerkt: nil grund: &gr], (@[ @"moosbach@vetgruppe.ch"]));
        check( "138 addresses: only the shared domain -> all", [SB adressVorwahl: gruppe institution: @"Vetgruppe AG" zuweiser: nil gemerkt: nil grund: &gr], gruppe);
        check( "139 addresses: remembered wins over the guess", [SB adressVorwahl: zwei institution: @"Tierzentrum Moosbach" zuweiser: nil gemerkt: @[ @"INFO@tierpraxis-lindenweg.ch"] grund: &gr], (@[ @"info@tierpraxis-lindenweg.ch"]));
        check( "140 addresses: reason learned", gr, @"learned");
        check( "141 addresses: remembered both, practice order", [SB adressVorwahl: zwei institution: @"Tierzentrum Moosbach" zuweiser: nil gemerkt: @[ @"info@tierzentrum-moosbach.ch", @"info@tierpraxis-lindenweg.ch"] grund: &gr], zwei);
        check( "142 addresses: remembered address gone -> guess", [SB adressVorwahl: zwei institution: @"Tierzentrum Moosbach" zuweiser: nil gemerkt: @[ @"alt@weg.ch"] grund: &gr], (@[ @"info@tierzentrum-moosbach.ch"]));
        check( "143 addresses: a single address stays", [SB adressVorwahl: @[ @"info@tierpraxis-lindenweg.ch"] institution: @"Tierzentrum Moosbach" zuweiser: nil gemerkt: nil grund: &gr], (@[ @"info@tierpraxis-lindenweg.ch"]));
        check( "144 addresses: no addresses -> empty", [SB adressVorwahl: nil institution: @"X" zuweiser: nil gemerkt: nil grund: NULL], (@[]));
        check( "145 address key: institution", [SB adressSchluesselFuerPraxis: @"P1" institution: @"Tierzentrum Moosbach" zuweiser: @"Dr. X"], @"P1|tierzentrum moosbach");
        check( "146 address key: referrer without institution", [SB adressSchluesselFuerPraxis: @"P1" institution: @" " zuweiser: @"Dr. Muster"], @"P1||dr muster");
        check( "147 address key: nil without practice or names", [SB adressSchluesselFuerPraxis: @"" institution: @"X" zuweiser: nil] == nil && [SB adressSchluesselFuerPraxis: @"P1" institution: nil zuweiser: nil] == nil ? @"nil" : @"?", @"nil");

        printf( "ERGEBNIS %d/%d\n", ok, ok + bad);
    }
    return bad ? 1 : 0;
}
