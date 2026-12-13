// SekhVet Paket FC: MRI sequence list for «Sequenzen» / «Sequences» (SekhmetBefundFelder +sequenzTextAusSerien:englisch:).
// Expected lines are the reference cases in sequenzliste-faelle.json:
// 22 real MR studies of both PACS (ESAOTE Vet-MR Grande, 13.11.2026) and edge cases. Both programs must write the same line.
#import <Foundation/Foundation.h>
#import "SekhmetBefundFelder.h"

static int ok = 0, bad = 0;
static void check( NSString *what, NSString *got, NSString *want)
{
    if( [got isEqualToString: want]) { ok++; printf( "ok   %s\n", what.UTF8String); }
    else { bad++; printf( "FAIL %s\n     got  %s\n     want %s\n", what.UTF8String, got.UTF8String, want.UTF8String); }
}

int main( int argc, char **argv)
{
    @autoreleasepool
    {
        NSString *pfad = [[[NSString stringWithUTF8String: argv[0]] stringByDeletingLastPathComponent] stringByAppendingPathComponent: @"sequenzliste-faelle.json"];
        if( argc > 1) pfad = [NSString stringWithUTF8String: argv[1]];
        NSDictionary *f = [NSJSONSerialization JSONObjectWithData: [NSData dataWithContentsOfFile: pfad] options: 0 error: nil];
        NSArray *faelle = f[ @"faelle"];
        if( [faelle count] < 30) { printf( "FAIL fixture %s not readable or too short\n", pfad.UTF8String); return 1; }
        for( NSDictionary *fall in faelle)
        {
            check( [NSString stringWithFormat: @"de  %@", fall[ @"name"]], [SekhmetBefundFelder sequenzTextAusSerien: fall[ @"serien"] englisch: NO], fall[ @"de"]);
            check( [NSString stringWithFormat: @"en  %@", fall[ @"name"]], [SekhmetBefundFelder sequenzTextAusSerien: fall[ @"serien"] englisch: YES], fall[ @"en"]);
            check( [NSString stringWithFormat: @"reg %@", fall[ @"name"]], [SekhmetBefundFelder regionAusSerien: fall[ @"serien"]], fall[ @"region"]);
        }
        // placeholders: only with a collected series list, both names
        NSDictionary *mit = [SekhmetBefundFelder platzhalterAusDicom: @{ @"0008,0060": @"MR", @"serien": faelle[ 0][ @"serien"] }];
        check( @"placeholder «Sequenzen»", [SekhmetBefundFelder wertFuer: @"Sequenzen" in: mit], faelle[ 0][ @"de"]);
        check( @"placeholder «sequences» (case-insensitive)", [SekhmetBefundFelder wertFuer: @"sequences" in: mit], faelle[ 0][ @"en"]);
        NSDictionary *ohne = [SekhmetBefundFelder platzhalterAusDicom: @{ @"0008,0060": @"MR" }];
        check( @"without series list: «Sequenzen» unknown (placeholder stays, nothing read)", [SekhmetBefundFelder wertFuer: @"Sequenzen" in: ohne] ?: @"(nil)", @"(nil)");
        check( @"CT series only: empty (placeholder removed)", [SekhmetBefundFelder sequenzTextAusSerien: @[ @{ @"m": @"CT", @"b": @"Thorax 1.0 Br40" }] englisch: NO], @"");
        // Paket FD: "Unnamed" (Horos, study without description) -> region of the series; none recognisable -> no region
        NSDictionary *kopf = [SekhmetBefundFelder platzhalterAusDicom: @{ @"0008,0060": @"MR", @"0008,1030": @"Unnamed", @"serien": faelle[ 0][ @"serien"] }];
        check( @"Unnamed + series: «Untersuchung» = MRT. Kopf", [SekhmetBefundFelder wertFuer: @"Untersuchung" in: kopf], @"MRT. Kopf");
        check( @"Unnamed + series: «Region» = Kopf", [SekhmetBefundFelder wertFuer: @"Region" in: kopf], @"Kopf");
        NSDictionary *nichts = [SekhmetBefundFelder platzhalterAusDicom: @{ @"0008,0060": @"MR", @"0008,1030": @"Unnamed", @"serien": @[ @{ @"m": @"MR", @"b": @"FSE T2 sag" }] }];
        check( @"Unnamed, no region in the series: «Untersuchung» = MRT (fallback)", [SekhmetBefundFelder wertFuer: @"Untersuchung" in: nichts], @"MRT");
        NSDictionary *ohneSerien = [SekhmetBefundFelder platzhalterAusDicom: @{ @"0008,0060": @"MR", @"0008,1030": @"unnamed" }];
        check( @"Unnamed without series list: «Untersuchung» = MRT, never Unnamed", [SekhmetBefundFelder wertFuer: @"Untersuchung" in: ohneSerien], @"MRT");
        NSDictionary *eigene = [SekhmetBefundFelder platzhalterAusDicom: @{ @"0008,0060": @"CT", @"0008,1030": @"Schulter Ellbogen", @"serien": faelle[ 0][ @"serien"] }];
        check( @"own description wins over the series", [SekhmetBefundFelder wertFuer: @"Untersuchung" in: eigene], @"CT. Schulter Ellbogen");
        printf( "\n%d ok, %d failed\n", ok, bad);
    }
    return bad ? 1 : 0;
}
