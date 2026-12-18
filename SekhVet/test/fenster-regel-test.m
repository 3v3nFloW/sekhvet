// SekhVet Paket GN (16.12.2026): window on opening -- bash SekhVet/test/fenster-regel-test.sh
// Kernels and series names from the practice's Orthanc (LOCAL, checked 16.12.2026 in SekhVet To-Go with the real files).

#import "SekhmetFensterRegel.h"

static int pass = 0, fail = 0;

static NSDictionary* regel( NSString *m, NSString *kw, float wl, float ww, NSString *n)
{
    return @{ @"modality": m, @"keywords": kw, @"wl": @( wl), @"ww": @( ww), @"name": n };
}

// Factory rules of this package (SekhmetWindowing.m defaultRules)
static NSArray* werk( void)
{
    return @[ regel( @"CT", @"LUNG|Lunge|Bl64|Bl57|FC81|FC85|FC86", -500, 1400, @"Lung"),
              regel( @"CT", @"Bone|Knochen|Osso|KF |Br64|Br69|Hr64|Hr68|BONEPLUS|EDGE|FC30|FC31|FC35|stitch", 700, 5000, @"Bone (vet)"),
              regel( @"CT", @"", 40, 400, @"Soft tissue"),
              regel( @"MR", @"", 1000, 2500, @"MRI") ];
}

static void erwarte( NSArray *rules, NSString *m, NSString *kern, NSString *studie, NSString *serie, NSString *soll)
{
    NSString *desc = [NSString stringWithFormat: @"%@ %@", studie, serie];
    NSDictionary *r = sekhmetWindowRule( rules, m, kern, desc, serie);
    NSString *ist = r ? [NSString stringWithFormat: @"%.0f/%.0f", [r[ @"wl"] floatValue], [r[ @"ww"] floatValue]] : @"Datei";
    BOOL ok = [ist isEqualToString: soll];
    if( ok) pass++; else fail++;
    printf( "  %s %s [%s] „%s“ → %s%s\n", ok ? "✅" : "❌", m.UTF8String, kern.UTF8String, serie.UTF8String, ist.UTF8String,
           ok ? "" : [NSString stringWithFormat: @"  (soll %@)", soll].UTF8String);
}

static void klasse( NSString *kern, NSString *soll)
{
    NSDictionary *r = sekhmetWindowRule( werk(), @"CT", kern, @"Thorax", nil);
    BOOL ok = [r[ @"name"] isEqualToString: soll];
    if( ok) pass++; else fail++;
    printf( "  %s Protokoll-Einordnung [%s] → %s\n", ok ? "✅" : "❌", kern.UTF8String, [r[ @"name"] UTF8String]);
}

int main( void)
{
    @autoreleasepool
    {
        NSArray *w = werk();
        printf( "Kern entscheidet:\n");
        erwarte( w, @"CT", @"Br64f", @"Abdomen Ganzkörper", @"Abdomen KM 0,80 Br64", @"700/5000");
        erwarte( w, @"CT", @"Br40f\\2", @"Abdomen Ganzkörper", @"Abdomen KM 0,80 Br40 S2", @"40/400");
        erwarte( w, @"CT", @"BONE", @"", @"KF KM Vol 0.5  BONE", @"700/5000");
        erwarte( w, @"CT", @"EDGE", @"", @"Head Edge N", @"700/5000");
        erwarte( w, @"CT", @"FC26", @"", @"WT KM Vol 0.5  FC26", @"40/400");
        erwarte( w, @"CT", @"STANDARD", @"", @"Head C", @"40/400");
        printf( "Lunge nur, wenn die Serie so heisst:\n");
        erwarte( w, @"CT", @"Bl64f", @"Kopf 15 bis 30kg", @"Thorax KM 0,80 Bl64", @"700/5000");
        erwarte( w, @"CT", @"LUNG", @"", @"Lunge nativ Vol 0.5  LUNG", @"-500/1400");
        erwarte( w, @"CT", @"LUNG", @"", @"Thorax Lung N", @"-500/1400");
        erwarte( w, @"CT", @"LUNG", @"", @"Torace Lung", @"-500/1400");
        erwarte( w, @"CT", @"FC86", @"", @"Thorax-Lunge 1.0", @"-500/1400");
        erwarte( w, @"CT", @"Bl64f", @"Thorax Lunge", @"Thorax KM 0,80 Bl64", @"700/5000");        // nur die Studie heisst so
        erwarte( w, @"CT", @"Br64f", @"", @"Thorax Lunge Br64", @"700/5000");                    // Knochenkern bleibt Knochen
        erwarte( w, @"CT", @"Br40f", @"", @"Thorax Lunge Br40", @"40/400");                      // Weichteilkern bleibt Weichteil
        erwarte( w, @"CT", @"Bl64f", @"", @"Schwellung Hals Bl64", @"700/5000");                // „lung“ mitten im Wort zählt nicht
        printf( "Ohne Kern (Beschreibung):\n");
        erwarte( w, @"CT", @"", @"", @"Lunge", @"-500/1400");
        erwarte( w, @"CT", @"", @"", @"Thorax", @"40/400");
        erwarte( w, @"CT", @"", @"Lunge", @"Thorax", @"40/400");                                  // nur die Studie heisst so
        erwarte( w, @"CT", @"", @"", @"Behandlung", @"40/400");                                // „lung“ mitten im Wort
        erwarte( w, @"CT", @"", @"", @"KF KM Vol 0.5 BONE", @"700/5000");
        printf( "MR, andere:\n");
        erwarte( w, @"MR", @"", @"", @"HKCL SE T1 tra post KM HawkAI", @"1000/2500");
        erwarte( w, @"DX", @"", @"", @"Thorax", @"Datei");
        printf( "Gespeicherte Liste, eigene Werte (Knochen 300/1500, MR 400/800):\n");
        NSArray *eigen = @[ regel( @"CT", @"LUNG|Lunge|Bl64|FC81", -600, 1600, @"Lunge eigen"),
                            regel( @"CT", @"Br64|BONE", 300, 1500, @"Knochen eigen"),
                            regel( @"CT", @"", 50, 350, @"Weich eigen"),
                            regel( @"MR", @"", 400, 800, @"MR alt") ];
        erwarte( eigen, @"CT", @"FC81", @"", @"Thorax", @"300/1500");                           // Lungenkern → eigene Knochenregel
        erwarte( eigen, @"CT", @"FC81", @"", @"Thorax Lunge", @"-600/1600");
        erwarte( eigen, @"CT", @"Br40f", @"", @"Abdomen", @"50/350");
        erwarte( eigen, @"MR", @"", @"", @"T2 sag", @"400/800");                               // gespeicherte MR-Werte bleiben
        printf( "Gespeicherte Liste ohne Knochenregel:\n");
        NSArray *ohneKnochen = @[ regel( @"CT", @"Bl64", -500, 1400, @"Lung"), regel( @"CT", @"", 40, 400, @"Soft tissue") ];
        erwarte( ohneKnochen, @"CT", @"Bl64f", @"", @"Thorax", @"40/400");                       // kein Knochen da → nächste Regel
        printf( "Hanging-Protokolle ordnen weiter nach dem Kern (ohne Seriennamen):\n");
        klasse( @"Bl64f", @"Lung");
        klasse( @"Br64f", @"Bone (vet)");
        klasse( @"Br40f", @"Soft tissue");
        printf( "\n%d ok, %d falsch\n", pass, fail);
    }
    return fail ? 1 : 0;
}
