// SekhVet 1.2 review: katalog.json / bildpool-index.json mit falschen Typen duerfen keine Ausnahme werfen.
#import <Foundation/Foundation.h>
#import "SekhmetSchlagwortKatalog.h"
int main( void) { @autoreleasepool {
    int bad = 0;
    NSArray *faelle = @[
      @"{\"begriffe\":[{\"id\":\"lunge\",\"en\":\"Lung\",\"de\":[\"Lunge\"]}],\"regeln\":[]}",
      @"{\"begriffe\":[{\"id\":\"lunge\",\"en\":\"Lung\"}],\"tierarten\":[1,\"x\",{\"id\":\"hund\",\"namen\":[\"Hund\",3]}],\"modalitaeten\":[null]}",
      @"{\"begriffe\":[{\"id\":\"lunge\",\"en\":\"Lung\"}],\"kontext\":[{\"kuerzel\":\"ap\",\"standard\":5,\"regeln\":[7,{\"wenn_tierart\":[],\"begriff\":{}}]}]}",
      @"{\"begriffe\":[{\"id\":\"lunge\",\"en\":\"Lung\"}],\"zusatz\":[1,{\"bedeutung\":\"lunge\",\"cs\":null,\"kuerzel\":[\"LU\"]},{\"bedeutung\":\"lunge\",\"cs\":[1]}]}",
      @"{\"begriffe\":\"x\"}", @"[1,2]", @"{kaputt"];
    for( NSString *j in faelle) {
        @try {
            SekhmetSchlagwortKatalog *k = [SekhmetSchlagwortKatalog katalogAusDaten: [j dataUsingEncoding: NSUTF8StringEncoding]];
            [k findeIn: @"Lunge ap Hund LU" tierart: @"hund" region: @[ @"thorax"]];
            NSDictionary *f = [SekhmetSchlagwortKatalog suchfelderBildpool: @{ @"pfad": @"a/b", @"modalitaet": @[ @1, @"CT", [NSNull null]], @"begriffe": @[ @{}, @"lunge"], @"dicom": [NSNull null]}];
            NSArray *m = [f objectForKey: @"modalitaet"];
            for( id x in m) if( ![x isKindOfClass: [NSString class]]) { printf( "FAIL nicht-String in modalitaet\n"); bad++; }
            printf( "ok   %s\n", [[j substringToIndex: MIN( 50, j.length)] UTF8String]);
        } @catch( NSException *e) { bad++; printf( "FAIL %s: %s\n", [[j substringToIndex: MIN( 50, j.length)] UTF8String], [e.reason UTF8String]); }
    }
    printf( "%d FAIL\n", bad); return bad;
} }
