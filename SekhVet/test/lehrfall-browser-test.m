// SekhVet Paket FL: unit test of the pure logic of SekhmetLehrfallBrowser. Invented values only.
#import <Foundation/Foundation.h>
#import "SekhmetLehrfallBrowser.h"
static int ok = 0, bad = 0;
static void check( const char *what, id got, id want)
{
    if( (got == nil && want == nil) || [got isEqual: want]) { ok++; printf( "ok   %-58s %s\n", what, [[got description] UTF8String]); }
    else { bad++; printf( "FAIL %-58s %s (expected %s)\n", what, [[got description] UTF8String], [[want description] UTF8String]); }
}
#define LB SekhmetLehrfallBrowser
#define B(x) [NSNumber numberWithBool: (x)]
int main( int argc, char **argv)
{
    @autoreleasepool
    {
        NSString *root = @"/Volumes/homes/1 BILDPOOL/Teaching Cases";
        check( "1 person from the path", [LB personVon: [root stringByAppendingString: @"/Ben/CT/Thorax/a.zip"] root: root], @"Ben");
        check( "2 not under root -> empty", [LB personVon: @"/elsewhere/Anna/a.zip" root: root], @"");
        check( "3 root with trailing slash", [LB personVon: [root stringByAppendingString: @"/Anna/x.zip"] root: [root stringByAppendingString: @"/"]], @"Anna");
        NSDictionary *fall = @{ @"format": @"sekhvet-teaching-case", @"group": @"CT", @"region": @"Thorax", @"species": @"Dog", @"breed": @"Labrador",
                                @"keywords": @[ @"Lungenmetastasen", @"Osteosarkom"], @"comment": @"Schöner Fall mit Pleuraerguss", @"patient": @"Müller Bello",
                                @"report": @[ @"report/report.pdf", @"report/report.pages"], @"exported": @"2026-11-19T10:00:00+01:00",
                                @"studies": @[ @{ @"date": @"2026-11-02", @"uid": @"1.2.3", @"images": @400, @"description": @"CT Thorax nativ"},
                                               @{ @"date": @"2026-11-09", @"uid": @"1.2.4", @"images": @20, @"description": @"Kontrolle"}]};
        NSDictionary *z = [LB zeileAus: fall zip: [root stringByAppendingString: @"/Anna/CT/Thorax/2026-11_CT-Thorax_Dog-Labrador_Lungenmetastasen.zip"] root: root];
        check( "4 category with U+203A", [z objectForKey: @"category"], @"CT › Thorax");
        check( "5 animal", [z objectForKey: @"animal"], @"Dog, Labrador");
        check( "6 keywords joined", [z objectForKey: @"keywords"], @"Lungenmetastasen, Osteosarkom");
        check( "7 first study date", [z objectForKey: @"date"], @"2026-11-02");
        check( "8 uids + images", [NSString stringWithFormat: @"%@|%@", [[z objectForKey: @"uids"] componentsJoinedByString: @","], [z objectForKey: @"images"]], @"1.2.3,1.2.4|420");
        check( "9 report pdf seen", [z objectForKey: @"report"], @YES);
        check( "10 person", [z objectForKey: @"person"], @"Anna");
        check( "11 no study uid -> no row", [LB zeileAus: @{ @"group": @"CT", @"studies": @[ @{ @"uid": @""}]} zip: @"/a.zip" root: @"/"], nil);
        check( "12 garbage -> no row", [LB zeileAus: (id) @"x" zip: @"/a.zip" root: @"/"], nil);
        NSDictionary *z2 = [LB zeileAus: @{ @"group": @"Radiography", @"region": @"", @"species": @"Cat", @"keywords": @[ @"Fraktur"],
                                            @"studies": @[ @{ @"uid": @"9", @"date": @"2026-10-01"}]} zip: [root stringByAppendingString: @"/Ben/Radiography/Other/b.zip"] root: root];
        check( "13 only group when no region", [z2 objectForKey: @"category"], @"Radiography");
        NSArray *alle = @[ z, z2];
        check( "14 search: case and accents ignored, all words", [[LB zeilen: alle suche: @"  muller  PLEURAERGUSS " person: @"" gruppe: @""] valueForKey: @"person"], @[ @"Anna"]);
        check( "15 search: one word missing -> nothing", [LB zeilen: alle suche: @"pleuraerguss fraktur" person: @"" gruppe: @""], @[]);
        check( "16 search in study description", [[LB zeilen: alle suche: @"kontrolle" person: @"" gruppe: @""] valueForKey: @"person"], @[ @"Anna"]);
        check( "17 filter person", [[LB zeilen: alle suche: @"" person: @"ben" gruppe: @""] valueForKey: @"group"], @[ @"Radiography"]);
        check( "18 filter group", [[LB zeilen: alle suche: nil person: nil gruppe: @"CT"] valueForKey: @"person"], @[ @"Anna"]);
        check( "19 empty search = all", [NSNumber numberWithUnsignedInteger: [[LB zeilen: alle suche: @"" person: @"" gruppe: @""] count]], @2);
        NSString *tmp = @"/tmp/SekhVet-TC-Import-x";
        check( "20 inside", B( [LB bleibtIn: tmp pfad: @"/tmp/SekhVet-TC-Import-x/DICOM/S001/IM0001.dcm"]), @YES);
        check( "21 .. leaves", B( [LB bleibtIn: tmp pfad: @"/tmp/SekhVet-TC-Import-x/DICOM/../../evil.dcm"]), @NO);
        check( "22 sibling with same prefix", B( [LB bleibtIn: tmp pfad: @"/tmp/SekhVet-TC-Import-xy/a.dcm"]), @NO);
        check( "23 relative path", B( [LB bleibtIn: tmp pfad: @"DICOM/a.dcm"]), @NO);
        check( "24 person folder is not the root", B( [LB istWurzelAllerPersonen: (@{ @"CT": @[ @"Thorax"], @"Radiography": @[ @"Abdomen"]})]), @NO);
        check( "25 root of all people", B( [LB istWurzelAllerPersonen: (@{ @"Anna": @[ @"CT", @"MRI"], @"Ben": @[]})]), @YES);
        check( "26 empty new folder", B( [LB istWurzelAllerPersonen: @{}]), @NO);
        // Paket FM: attachments
        NSDictionary *z3 = [LB zeileAus: @{ @"group": @"CT", @"studies": @[ @{ @"uid": @"7"}], @"attachments": @[ @"attachments/Smith 2024 Lungenmetastasen.pdf", @"report/report.pdf", @"attachments/", @3, @"attachments/Smith 2024 Lungenmetastasen.pdf"]}
                                    zip: [root stringByAppendingString: @"/Anna/CT/Other/c.zip"] root: root];
        check( "27 attachments of the row (junk dropped)", [z3 objectForKey: @"attachments"], @[ @"attachments/Smith 2024 Lungenmetastasen.pdf"]);
        check( "28 clip count", [z3 objectForKey: @"clip"], @"1");
        check( "29 no attachments -> empty clip", [z objectForKey: @"clip"], @"");
        check( "30 search finds the attachment name", [[LB zeilen: @[ z, z2, z3] suche: @"smith 2024" person: @"" gruppe: @""] valueForKey: @"clip"], @[ @"1"]);
        // Paket FO: catalogue + Bildpool rows
        NSDictionary *kd = @{ @"regeln": @{ @"nur_token": @[]}, @"region_begriff": @{ @"Thorax": @"thorax"},
                              @"begriffe": @[ @{ @"id": @"trauma", @"en": @"trauma", @"de": @[ @"Trauma"], @"lat": @""},
                                              @{ @"id": @"fracture", @"en": @"fracture", @"de": @[ @"Fraktur"], @"lat": @"", @"parent": @"trauma", @"kuerzel": @[ @"Fx"]},
                                              @{ @"id": @"thorax", @"en": @"thorax", @"de": @[ @"Thorax"], @"lat": @""},
                                              @{ @"id": @"metastases", @"en": @"metastases", @"de": @[ @"Metastasen"], @"lat": @""}],
                              @"tierarten": @[ @{ @"id": @"Cat", @"namen": @[ @"Katze"], @"codes": @[ @"Kt"]}], @"modalitaeten": @[]};
        SekhmetSchlagwortKatalog *kat = [SekhmetSchlagwortKatalog katalogAusDaten: [NSJSONSerialization dataWithJSONObject: kd options: 0 error: NULL]];
        NSDictionary *idx = @{ @"faelle": @[ @{ @"pfad": @"FDC/2201Kt Fx Femur ", @"name": @"2201Kt Fx Femur ", @"tierart": @"Cat", @"modalitaet": @[ @"Radiography", @"CT"],
                                                  @"begriffe": @[ @"fracture"], @"dicom": @YES, @"bilder": @3},
                                               @{ @"pfad": @"Flo/Kt kein Trauma", @"name": @"Kt kein Trauma", @"tierart": @"Cat", @"modalitaet": @[ @"Radiography"], @"verneint": @[ @"trauma"]},
                                               @{ @"pfad": @"../../etc", @"tierart": @"Cat", @"begriffe": @[ @"fracture"]},
                                               @{ @"pfad": @"Flo/../../x", @"tierart": @"Cat"}]};
        NSString *pool = @"/Volumes/homes/1 BILDPOOL";
        NSArray *bp = [LB zeilenAusBildpool: idx poolRoot: pool katalog: kat];
        check( "31 Bildpool rows: paths leaving the pool dropped", [bp valueForKey: @"patient"], (@[ @"2201Kt Fx Femur ", @"Kt kein Trauma"]));
        check( "32 folder keeps the trailing space", [[bp firstObject] objectForKey: @"ordner"], @"/Volumes/homes/1 BILDPOOL/FDC/2201Kt Fx Femur ");
        check( "33 keywords shown in English", [[bp firstObject] objectForKey: @"keywords"], @"fracture");
        NSArray *tc = @[ [LB mitSuchfeldern: z katalog: kat], [LB mitSuchfeldern: z2 katalog: kat]];
        check( "34 teaching case terms from keywords + region", [[tc firstObject] objectForKey: @"begriffe"], (@[ @"metastases", @"thorax"]));
        NSString *erkl = nil;
        NSArray *alle2 = [tc arrayByAddingObjectsFromArray: bp];
        NSArray *t = [LB zeilen: alle2 suche: @"katze trauma" person: @"" gruppe: @"" katalog: kat erklaerung: &erkl];
        check( "35 'katze trauma': teaching case (Fraktur) + Bildpool hit, negated last", [t valueForKey: @"stufe"], (@[ @0, @0, @2]));
        check( "36 explanation", erkl, @"trauma → trauma + fracture");
        check( "37 filter modality: Bildpool row with two modalities", [[LB zeilen: alle2 suche: @"" person: @"" gruppe: @"CT" katalog: kat erklaerung: NULL] valueForKey: @"patient"], (@[ @"Müller Bello", @"2201Kt Fx Femur "]));
        check( "38 no catalogue: plain search unchanged", [[LB zeilen: alle suche: @"kontrolle" person: @"" gruppe: @"" katalog: nil erklaerung: NULL] valueForKey: @"person"], @[ @"Anna"]);
        check( "39 species groups", [@[ @"Dog", @"cat", @"Horse", @"Goat", @"Rabbit", @"Guinea pig", @"", @"Other"] valueForKey: @"self"] ? [NSString stringWithFormat: @"%@,%@,%@,%@,%@,%@,%@,%@",
               [LB tiergruppe: @"Dog"], [LB tiergruppe: @"cat"], [LB tiergruppe: @"Horse"], [LB tiergruppe: @"Goat"], [LB tiergruppe: @"Rabbit"], [LB tiergruppe: @"Guinea pig"], [LB tiergruppe: @""], [LB tiergruppe: @"Other"]] : nil,
               @"Dog,Cat,Horse,Farm animals,Exotics,Exotics,Unknown,Exotics");
        check( "40 filter species Cat + modality CT", [NSNumber numberWithBool: [LB zeile: [bp firstObject] person: @"" gruppe: @"ct" tiergruppe: @"Cat"]], @YES);
        check( "41 filter species Dog drops the cat", [NSNumber numberWithBool: [LB zeile: [bp firstObject] person: nil gruppe: nil tiergruppe: @"Dog"]], @NO);
        check( "42 modalities of a Bildpool row", [LB gruppenVon: [bp firstObject]], (@[ @"Radiography", @"CT"]));
        printf( "\nlehrfall-browser: %d ok, %d FAIL\n", ok, bad);
    }
    return bad ? 1 : 0;
}
