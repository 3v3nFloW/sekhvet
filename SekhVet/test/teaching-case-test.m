// SekhVet Paket FI: unit test of the pure logic of Teaching Cases (SekhmetTeachingCase.m). Invented names only.
#import <Foundation/Foundation.h>
#import "SekhmetTeachingCase.h"

static int ok = 0, bad = 0;
static void check( const char *what, id got, id want)
{
    if( (got == nil && want == nil) || [got isEqual: want]) { ok++; printf( "ok   %-58s %s\n", what, [[[got description] stringByReplacingOccurrencesOfString: @"\n" withString: @"⏎"] UTF8String]); }
    else { bad++; printf( "FAIL %-58s %s (expected %s)\n", what, [[got description] UTF8String], [[want description] UTF8String]); }
}
#define TC SekhmetTeachingCase
#define B(x) [NSNumber numberWithBool: (x)]
#define N(x) [NSNumber numberWithUnsignedInteger: (x)]

static NSArray* regionsOf( NSString *group)
{
    for( NSDictionary *g in [TC defaultCategories]) if( [[g objectForKey: @"group"] isEqualToString: group]) return [g objectForKey: @"regions"];
    return nil;
}

int main( void)
{
    @autoreleasepool
    {
        NSArray *def = [TC defaultCategories];
        check( "1 four groups in order", [def valueForKey: @"group"], (@[ @"Radiography", @"CT", @"MRI", @"Ultrasound"]));
        check( "2 CT regions", regionsOf( @"CT"), (@[ @"Neuro", @"Head", @"Thorax", @"Abdomen", @"Musculoskeletal", @"Other"]));
        check( "3 categoriesFrom nil -> default", [TC categoriesFrom: nil], def);
        check( "4 categoriesFrom a string -> default", [TC categoriesFrom: @"x"], def);
        NSArray *mixed = @[ @{ @"group": @"CT", @"regions": @[ @"Neuro", @"Dental"]}, @{ @"group": @"", @"regions": @[ @"Other"]},
                            @{ @"group": @"MRI", @"regions": @[]}, @{ @"group": @"US", @"regions": @[ @"", @"Abdomen"]}, @"junk"];
        check( "5 categoriesFrom keeps the valid entry only", [TC categoriesFrom: mixed], (@[ @{ @"group": @"CT", @"regions": @[ @"Neuro", @"Dental"]}]));
        check( "6 categoriesFrom nothing valid -> default", [TC categoriesFrom: @[ @{ @"group": @"X"}]], def);

        check( "7 CT", [TC groupForModalities: @"CT"], @"CT");
        check( "8 CT\\DX scout -> CT", [TC groupForModalities: @"CT\\DX"], @"CT");
        check( "9 dx lower case -> Radiography", [TC groupForModalities: @"dx"], @"Radiography");
        check( "10 MR, SR -> MRI", [TC groupForModalities: @" MR , SR"], @"MRI");
        check( "11 US -> Ultrasound", [TC groupForModalities: @"US"], @"Ultrasound");
        check( "12 OT -> empty", [TC groupForModalities: @"OT"], @"");
        check( "13 nil -> empty", [TC groupForModalities: nil], @"");
        check( "14 DX\\US -> Ultrasound before Radiography", [TC groupForModalities: @"DX\\US"], @"Ultrasound");

        check( "15 Kopf und HWS, MRI -> Neuro", [TC regionCategoryForRegion: @"Kopf und HWS" group: @"MRI" regions: regionsOf( @"MRI")], @"Neuro");
        check( "16 BWS-LWS, CT -> Neuro", [TC regionCategoryForRegion: @"BWS-LWS" group: @"CT" regions: regionsOf( @"CT")], @"Neuro");
        check( "17 HWS, MRI -> Spine", [TC regionCategoryForRegion: @"HWS" group: @"MRI" regions: regionsOf( @"MRI")], @"Spine");
        check( "18 LWS, Radiography -> Musculoskeletal", [TC regionCategoryForRegion: @"LWS" group: @"Radiography" regions: regionsOf( @"Radiography")], @"Musculoskeletal");
        check( "19 Becken, Radiography -> Musculoskeletal", [TC regionCategoryForRegion: @"Becken" group: @"Radiography" regions: regionsOf( @"Radiography")], @"Musculoskeletal");
        check( "20 Hals, CT -> Other", [TC regionCategoryForRegion: @"Hals" group: @"CT" regions: regionsOf( @"CT")], @"Other");
        check( "21 Thorax, Ultrasound -> Other", [TC regionCategoryForRegion: @"Thorax" group: @"Ultrasound" regions: regionsOf( @"Ultrasound")], @"Other");
        check( "22 Kopf, CT -> Head", [TC regionCategoryForRegion: @"Kopf" group: @"CT" regions: regionsOf( @"CT")], @"Head");
        check( "23 Kopf-Hals-Thorax, CT -> Head", [TC regionCategoryForRegion: @"Kopf-Hals-Thorax" group: @"CT" regions: regionsOf( @"CT")], @"Head");
        check( "24 Kniegelenke, MRI -> Musculoskeletal", [TC regionCategoryForRegion: @"Kniegelenke" group: @"MRI" regions: regionsOf( @"MRI")], @"Musculoskeletal");
        check( "25 Abdomen, Ultrasound -> Abdomen", [TC regionCategoryForRegion: @"Abdomen" group: @"Ultrasound" regions: regionsOf( @"Ultrasound")], @"Abdomen");
        check( "26 empty -> empty", [TC regionCategoryForRegion: @"" group: @"CT" regions: regionsOf( @"CT")], @"");
        check( "27 unknown word -> empty", [TC regionCategoryForRegion: @"Zahn" group: @"CT" regions: regionsOf( @"CT")], @"");
        check( "28 wish missing in own list -> empty", [TC regionCategoryForRegion: @"Thorax" group: @"CT" regions: @[ @"Neuro"]], @"");

        check( "29 Hund -> Dog", [TC speciesEnglish: @" Hund "], @"Dog");
        check( "30 FELINE -> Cat", [TC speciesEnglish: @"FELINE"], @"Cat");
        check( "31 Pferd -> Horse", [TC speciesEnglish: @"Pferd"], @"Horse");
        check( "32 unknown stays", [TC speciesEnglish: @" Kaninchen "], @"Kaninchen");
        check( "33 nil -> empty", [TC speciesEnglish: nil], @"");

        check( "34 keywords split, collapse, dedupe", [TC keywordsFromText: @"Lunge, lunge; Metastase\n\n  Osteo   sarkom "], (@[ @"Lunge", @"Metastase", @"Osteo sarkom"]));
        check( "35 keywords diacritic duplicate", [TC keywordsFromText: @"Müller-Gang, muller-gang"], (@[ @"Müller-Gang"]));
        check( "36 keywords empty", [TC keywordsFromText: @" , ;"], @[]);
        check( "37 keywords nil", [TC keywordsFromText: nil], @[]);

        check( "38 history new first, no duplicates", [TC keywordHistory: @[ @"alt", @"Lunge"] adding: @[ @"lunge", @"neu"] max: 10], (@[ @"lunge", @"neu", @"alt"]));
        check( "39 history max", [TC keywordHistory: @[ @"a", @"b", @"c"] adding: @[ @"d"] max: 2], (@[ @"d", @"a"]));
        check( "40 history nil old", [TC keywordHistory: nil adding: @[ @"x"] max: 5], (@[ @"x"]));

        check( "41 marker full", [TC markerForGroup: @"CT" region: @"Thorax" species: @"Dog" breed: @"Labrador" keywords: @[ @"lung metastases", @"osteosarcoma"]],
               @"TC: CT Thorax · Dog, Labrador · lung metastases, osteosarcoma");
        check( "42 marker no breed", [TC markerForGroup: @"CT" region: @"Thorax" species: @"Dog" breed: @"" keywords: @[ @"x"]], @"TC: CT Thorax · Dog · x");
        check( "43 marker no animal", [TC markerForGroup: @"CT" region: @"Thorax" species: nil breed: @" " keywords: @[ @"x"]], @"TC: CT Thorax · x");
        check( "44 marker no keywords", [TC markerForGroup: @"MRI" region: @"Neuro" species: @"Cat" breed: nil keywords: @[]], @"TC: MRI Neuro · Cat");
        check( "45 marker all empty", [TC markerForGroup: @"" region: nil species: nil breed: nil keywords: nil], @"TC:");
        check( "46 marker no region", [TC markerForGroup: @"CT" region: @"" species: nil breed: nil keywords: nil], @"TC: CT");

        check( "47 isMarker", B( [TC isMarker: @"  TC: CT"]), @YES);
        check( "48 isMarker lower case no", B( [TC isMarker: @"tc: x"]), @NO);
        check( "49 may write over nil", B( [TC mayWriteMarkerOver: nil]), @YES);
        check( "50 may write over spaces", B( [TC mayWriteMarkerOver: @" \n "]), @YES);
        check( "51 may write over a marker", B( [TC mayWriteMarkerOver: @"TC: old"]), @YES);
        check( "52 never over own text", B( [TC mayWriteMarkerOver: @"meine Notiz"]), @NO);

        NSDateComponents *dc = [[[NSDateComponents alloc] init] autorelease];
        dc.year = 2026; dc.month = 9; dc.day = 4; dc.hour = 12;
        NSDate *d = [[NSCalendar currentCalendar] dateFromComponents: dc];
        check( "53 zip name full", [TC zipNameForDate: d group: @"CT" region: @"Thorax" species: @"Dog" breed: @"Labrador" keywords: @[ @"lung metastases", @"b"]],
               @"2026-09_CT-Thorax_Dog-Labrador_lung metastases.zip");
        check( "54 zip name all empty", [TC zipNameForDate: nil group: @"" region: @"" species: @"" breed: @"" keywords: @[]], @"teaching-case.zip");
        check( "55 zip name without breed, slash cleaned", [TC zipNameForDate: d group: @"CT" region: @"Head" species: @"Cat" breed: nil keywords: @[ @"a/b"]], @"2026-09_CT-Head_Cat_a-b.zip");
        NSString *lang = [TC zipNameForDate: nil group: nil region: nil species: nil breed: nil keywords: @[ @"aaaaaaaaaabbbbbbbbbbccccccccccddddddddddeeee"]];
        check( "56 first keyword cut to 40", lang, @"aaaaaaaaaabbbbbbbbbbccccccccccdddddddddd.zip");
        check( "57 breed only", [TC zipNameForDate: nil group: @"US" region: nil species: nil breed: @"Mops" keywords: nil], @"US_Mops.zip");

        check( "58 folder", [TC relativeFolderForGroup: @"CT" region: @"Thorax"], @"CT/Thorax");
        check( "59 folder empty parts -> Other", [TC relativeFolderForGroup: @"" region: nil], @"Other/Other");
        check( "60 folder cleaned", [TC relativeFolderForGroup: @"A/B" region: @"C:D"], @"A-B/C-D");

        NSDate *ex = [[NSCalendar currentCalendar] dateFromComponents: ({ NSDateComponents *e = [[[NSDateComponents alloc] init] autorelease]; e.year = 2026; e.month = 11; e.day = 19; e.hour = 9; e.minute = 5; e; })];
        NSDictionary *info = @{ @"group": @"CT", @"region": @"Thorax", @"patient": @"Muster^Bello", @"patientID": @"T-1", @"species": @"Dog", @"breed": @"Labrador",
                                @"studies": @[ @{ @"date": d, @"description": @"Thorax nativ", @"uid": @"1.2.3", @"modality": @"CT", @"images": @12},
                                               @{ @"date": d, @"description": @"", @"uid": @"1.2.4", @"modality": @"CT", @"images": @3} ],
                                @"keywords": @[ @"lung metastases", @"osteosarcoma"], @"comment": @"Zwei Zeilen\nzweite", @"exported": ex, @"exportedBy": @"Tester",
                                @"zip": @"x.zip", @"files": @17, @"report": @[ @"report/report.pdf"] };
        check( "61 comments.txt full", [TC commentsTextFor: info],
               @"Teaching case\nCategory: CT › Thorax\nPatient: Muster^Bello\nPatient ID: T-1\nSpecies: Dog\nBreed: Labrador\nStudy date: 2026-09-04, 2026-09-04\n"
               "Studies: Thorax nativ\nKeywords: lung metastases, osteosarcoma\nExported: 2026-11-19 09:05 by Tester\n\nComment:\nZwei Zeilen\nzweite\n");
        check( "62 comments.txt minimal", [TC commentsTextFor: @{ @"group": @"MRI", @"comment": @"  "}], @"Teaching case\nCategory: MRI\n");

        NSData *json = [TC caseJSONFor: info];
        NSDictionary *back = [TC caseFromJSON: json];
        check( "63 json round trip keywords", [back objectForKey: @"keywords"], (@[ @"lung metastases", @"osteosarcoma"]));
        check( "64 json study UIDs", [TC studyUIDsOfCase: back], (@[ @"1.2.3", @"1.2.4"]));
        check( "65 json study date as day", [[[back objectForKey: @"studies"] firstObject] objectForKey: @"date"], @"2026-09-04");
        check( "66 json format/version/files", ([NSString stringWithFormat: @"%@ %@ %@", [back objectForKey: @"format"], [back objectForKey: @"version"], [back objectForKey: @"files"]]), @"sekhvet-teaching-case 1 17");
        check( "67 json report list", [back objectForKey: @"report"], (@[ @"report/report.pdf"]));
        check( "68 json slashes not escaped", B( [[[[NSString alloc] initWithData: json encoding: NSUTF8StringEncoding] autorelease] rangeOfString: @"report/report.pdf"].location != NSNotFound), @YES);
        check( "69 json other format -> nil", [TC caseFromJSON: [@"{\"format\":\"x\"}" dataUsingEncoding: NSUTF8StringEncoding]], nil);
        check( "70 json no object -> nil", [TC caseFromJSON: [@"[1]" dataUsingEncoding: NSUTF8StringEncoding]], nil);
        check( "71 json garbage -> nil", [TC caseFromJSON: [@"{no" dataUsingEncoding: NSUTF8StringEncoding]], nil);
        check( "72 json empty -> nil", [TC caseFromJSON: [NSData data]], nil);
        check( "73 UIDs of nil", [TC studyUIDsOfCase: nil], @[]);
        check( "74 distantPast date left out", [TC commentsTextFor: @{ @"studies": @[ @{ @"date": [NSDate distantPast]}]}], @"Teaching case\n");

        // Paket FM: attachments
        NSMutableSet *taken = [NSMutableSet set];
        check( "75 attachment name", [TC attachmentEntryNameFor: @"/Volumes/x/Downloads/Smith 2024 - Lung mets.pdf" taken: taken], @"attachments/Smith 2024 - Lung mets.pdf");
        check( "76 same name again -> ' 2'", [TC attachmentEntryNameFor: @"/other/smith 2024 - lung mets.PDF" taken: taken], @"attachments/smith 2024 - lung mets 2.pdf");
        check( "77 third -> ' 3'", [TC attachmentEntryNameFor: @"Smith 2024 - Lung mets.pdf" taken: taken], @"attachments/Smith 2024 - Lung mets 3.pdf");
        check( "78 bad characters cleaned, upper-case PDF", [TC attachmentEntryNameFor: @"Anamnese: Bello/Teil*1.PDF" taken: taken], @"attachments/Teil-1.pdf");
        check( "79 hidden / empty name", [TC attachmentEntryNameFor: @".pdf" taken: taken], @"attachments/attachment.pdf");
        check( "80 leading dot dropped", [TC attachmentEntryNameFor: @"..geheim.pdf" taken: taken], @"attachments/geheim.pdf");
        check( "81 nil name", [TC attachmentEntryNameFor: nil taken: taken], @"attachments/attachment 2.pdf");
        check( "82 attachmentsOfCase filters", [TC attachmentsOfCase: @{ @"attachments": @[ @"attachments/a.pdf", @"attachments/../x.pdf", @"report/report.pdf", @"attachments/b.docx",
                                                                                         @"attachments/sub/c.pdf", @"attachments/.d.pdf", @"attachments/a.pdf", @3, @"attachments/E.PDF"]}],
               (@[ @"attachments/a.pdf", @"attachments/E.PDF"]));
        check( "83 attachmentsOfCase none", [TC attachmentsOfCase: @{}], @[]);
        NSMutableDictionary *infoA = [[info mutableCopy] autorelease];
        [infoA setObject: @[ @"attachments/Smith 2024.pdf", @"attachments/Krankengeschichte.pdf"] forKey: @"attachments"];
        check( "84 comments.txt attachments line", B( [[TC commentsTextFor: infoA] rangeOfString: @"Keywords: lung metastases, osteosarcoma\nAttachments: Smith 2024.pdf, Krankengeschichte.pdf\nExported:"].location != NSNotFound), @YES);
        check( "85 json attachments round trip", [[TC caseFromJSON: [TC caseJSONFor: infoA]] objectForKey: @"attachments"], (@[ @"attachments/Smith 2024.pdf", @"attachments/Krankengeschichte.pdf"]));
        check( "86 json without attachments -> empty list", [back objectForKey: @"attachments"], @[]);
        NSString *dirT = [NSTemporaryDirectory() stringByAppendingPathComponent: @"sekhvet-tc-fm-test"];
        [[NSFileManager defaultManager] createDirectoryAtPath: dirT withIntermediateDirectories: YES attributes: nil error: NULL];
        NSString *pdfT = [dirT stringByAppendingPathComponent: @"a.pdf"], *fakeT = [dirT stringByAppendingPathComponent: @"b.pdf"];
        [@"%PDF-1.4\n%%EOF\n" writeToFile: pdfT atomically: YES encoding: NSUTF8StringEncoding error: NULL];
        [@"<html>not a pdf</html>" writeToFile: fakeT atomically: YES encoding: NSUTF8StringEncoding error: NULL];
        check( "87 isPDF: real header", B( [TC isPDFAtPath: pdfT]), @YES);
        check( "88 isPDF: .pdf name, other content (knockout)", B( [TC isPDFAtPath: fakeT]), @NO);
        check( "89 isPDF: folder / missing / nil", ([NSString stringWithFormat: @"%d%d%d", [TC isPDFAtPath: dirT], [TC isPDFAtPath: [dirT stringByAppendingPathComponent: @"x.pdf"]], [TC isPDFAtPath: nil]]), @"000");
        [[NSFileManager defaultManager] removeItemAtPath: dirT error: NULL];

        printf( "\nTeaching case logic: %d ok, %d failed\n", ok, bad);
    }
    return bad ? 1 : 0;
}
