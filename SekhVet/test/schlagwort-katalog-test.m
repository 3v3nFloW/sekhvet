// SekhVet Paket FO: parity test of SekhmetSchlagwortKatalog against the Python indexer (~/bildpool-sichtung/index.py).
// Usage: schlagwort-katalog-test <katalog.json> <bildpool-index.json> <fo-fixture.json>   (real data: stays on the Studio, never in git)
// Without arguments: a few invented checks only.
#import <Foundation/Foundation.h>
#import "SekhmetSchlagwortKatalog.h"
static int ok = 0, bad = 0, gezeigt = 0;
static void check( NSString *what, id got, id want)
{
    if( (got == nil && want == nil) || [got isEqual: want]) { ok++; return; }
    bad++;
    if( gezeigt++ < 25) printf( "FAIL %s\n   got  %s\n   want %s\n", [what UTF8String], [[got description] UTF8String], [[want description] UTF8String]);
}
static id lade( const char *p) { NSData *d = [NSData dataWithContentsOfFile: [NSString stringWithUTF8String: p]]; return d ? [NSJSONSerialization JSONObjectWithData: d options: 0 error: NULL] : nil; }
int main( int argc, char **argv)
{
    @autoreleasepool
    {
        if( argc < 4)
        {
            NSDictionary *k = @{ @"regeln": @{ @"nur_token": @[ @"blase"]},
                                 @"begriffe": @[ @{ @"id": @"trauma", @"en": @"trauma", @"de": @[ @"Unfall"], @"lat": @"", @"kuerzel": @[], @"kuerzel_cs": @[]},
                                                 @{ @"id": @"fracture", @"en": @"fracture", @"de": @[ @"Fraktur"], @"lat": @"", @"parent": @"trauma", @"kuerzel": @[ @"Fx"], @"kuerzel_cs": @[]},
                                                 @{ @"id": @"bladder", @"en": @"bladder", @"de": @[ @"Harnblase", @"Blase"], @"lat": @"", @"kuerzel": @[], @"kuerzel_cs": @[]},
                                                 @{ @"id": @"gallbladder", @"en": @"gallbladder", @"de": @[ @"Gallenblase"], @"lat": @"", @"kuerzel": @[], @"kuerzel_cs": @[]},
                                                 @{ @"id": @"hip-dysplasia", @"en": @"hip dysplasia", @"de": @[], @"lat": @"", @"kuerzel": @[], @"kuerzel_cs": @[ @"HD"]}],
                                 @"tierarten": @[ @{ @"id": @"Cat", @"namen": @[ @"Katze"], @"codes": @[ @"Kt"]}], @"modalitaeten": @[]};
            SekhmetSchlagwortKatalog *kat = [SekhmetSchlagwortKatalog katalogAusDaten: [NSJSONSerialization dataWithJSONObject: k options: 0 error: NULL]];
            check( @"1 norm", [SekhmetSchlagwortKatalog norm: @"Straße MÄX Méningeom"], @"strasse max meningeom");
            check( @"2 substring in compound", [kat findeIn: @"Kt Trümmerfraktur" tierart: nil region: nil], @{ @"fracture": @"ja"});
            check( @"3 longest wins", [kat findeIn: @"Gallenblase" tierart: nil region: nil], @{ @"gallbladder": @"ja"});
            check( @"4 HD exact spelling", [kat findeIn: @"Hd HD" tierart: nil region: nil], @{ @"hip-dysplasia": @"ja"});
            check( @"5 Hd is not HD", [kat findeIn: @"2201Hd Lahm" tierart: nil region: nil], @{});
            check( @"6 kein", [kat findeIn: @"keine Fx" tierart: nil region: nil], @{ @"fracture": @"verneint"});
            NSDictionary *l = [kat loeseAuf: @"Katze Trauma"];
            NSDictionary *zeile = @{ @"tierart": @"Cat", @"begriffe": @[ @"fracture"], @"pfadNorm": @"", @"extraNorm": @""};
            check( @"7 Trauma finds a fracture of a cat", [NSNumber numberWithInteger: [kat stufe: zeile bedingungen: [l objectForKey: @"bedingungen"]]], @0);
            check( @"8 short explanation", [l objectForKey: @"kurz"], @"Trauma → trauma + fracture");
            printf( "\nschlagwort-katalog (invented): %d ok, %d FAIL\n", ok, bad);
            return bad ? 1 : 0;
        }
        NSData *kd = [NSData dataWithContentsOfFile: [NSString stringWithUTF8String: argv[ 1]]];
        SekhmetSchlagwortKatalog *kat = [SekhmetSchlagwortKatalog katalogAusDaten: kd];
        NSDictionary *idx = lade( argv[ 2]), *fx = lade( argv[ 3]);
        if( kat == nil || idx == nil || fx == nil) { printf( "Daten fehlen\n"); return 2; }
        NSUInteger i = 0;
        for( NSDictionary *v in [fx objectForKey: @"finde"])
        {
            id ta = [v objectForKey: @"tierart"];
            NSDictionary *got = [kat findeIn: [v objectForKey: @"text"] tierart: [ta isKindOfClass: [NSString class]] ? ta : nil region: [v objectForKey: @"region"]];
            check( [NSString stringWithFormat: @"finde %lu '%@' %@", (unsigned long) i++, [v objectForKey: @"text"], ta], got, [v objectForKey: @"erwartet"]);
        }
        int findeOk = ok, findeBad = bad;
        NSMutableArray *zeilen = [NSMutableArray array];
        for( NSDictionary *f in [idx objectForKey: @"faelle"])
        {
            NSMutableDictionary *z = [[[SekhmetSchlagwortKatalog suchfelderBildpool: f] mutableCopy] autorelease];
            [z setObject: [f objectForKey: @"key"] forKey: @"key"];
            [zeilen addObject: z];
        }
        NSDate *t0 = [NSDate date];
        for( NSDictionary *s in [fx objectForKey: @"suchen"])
        {
            NSDictionary *l = [kat loeseAuf: [s objectForKey: @"q"]];
            check( [NSString stringWithFormat: @"erklaerung '%@'", [s objectForKey: @"q"]], [l objectForKey: @"erklaerung"], [s objectForKey: @"erklaerung"]);
            NSMutableArray *oben = [NSMutableArray array], *unten = [NSMutableArray array];
            for( NSDictionary *z in zeilen)
            {
                NSInteger st = [kat stufe: z bedingungen: [l objectForKey: @"bedingungen"]];
                if( st == 0) [oben addObject: @[ [z objectForKey: @"key"], @0]];
                else if( st > 0) [unten addObject: @[ [z objectForKey: @"key"], [NSNumber numberWithInteger: st]]];
            }
            NSComparator c = ^NSComparisonResult( NSArray *a, NSArray *b) {
                NSComparisonResult r = [[a objectAtIndex: 0] compare: [b objectAtIndex: 0] options: NSLiteralSearch];
                return r != NSOrderedSame ? r : [[a objectAtIndex: 1] compare: [b objectAtIndex: 1]];
            };
            NSArray *got = [[oben sortedArrayUsingComparator: c] arrayByAddingObjectsFromArray: [unten sortedArrayUsingComparator: c]];
            NSArray *want = [s objectForKey: @"treffer"];
            if( [got isEqual: want] == NO)
            {
                NSMutableSet *g = [NSMutableSet setWithArray: got], *w = [NSMutableSet setWithArray: want];
                NSMutableSet *nurG = [[g mutableCopy] autorelease]; [nurG minusSet: w];
                NSMutableSet *nurW = [[w mutableCopy] autorelease]; [nurW minusSet: g];
                check( [NSString stringWithFormat: @"suche '%@' (%lu vs %lu) nur SekhVet %@ / nur Python %@", [s objectForKey: @"q"], (unsigned long) got.count, (unsigned long) want.count,
                        [[nurG allObjects] subarrayWithRange: NSMakeRange( 0, MIN( (NSUInteger) 3, nurG.count))], [[nurW allObjects] subarrayWithRange: NSMakeRange( 0, MIN( (NSUInteger) 3, nurW.count))]], @NO, @YES);
            }
            else check( @"suche", @YES, @YES);
        }
        printf( "\nfinde: %d ok, %d FAIL · suchen+erklaerung: %d ok, %d FAIL · %lu Fälle, %.2f s für %lu Suchen\n", findeOk, findeBad, ok - findeOk, bad - findeBad,
                (unsigned long) zeilen.count, -[t0 timeIntervalSinceNow], (unsigned long) [[fx objectForKey: @"suchen"] count]);
    }
    return bad ? 1 : 0;
}
