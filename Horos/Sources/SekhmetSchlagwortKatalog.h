/*=========================================================================
 SekhVet Paket FO — keyword catalogue and Bildpool search (pure logic). Part of the SekhVet fork of Horos, LGPL-3.0.

 Premises (owner, grill-me 21./22.11.2026, S1-S13, B1-B9):
 - One shared catalogue "katalog.json" in the teaching case root ("Teaching Cases/"): terms with an English main term, German and
   Latin synonyms, abbreviations, one parent, an axis (Anatomy/Finding/Cause/Procedure). A search word finds its term AND every term
   below it (Trauma finds Fraktur). Species and modality words are facets ("Katze" = species Cat, "Rö" = Radiography).
 - The Bildpool stays where it is on the NAS; only "bildpool-index.json" (written by the weekly job on the Studio) lies in the root.
 - Hits only in a report text, and negated hits ("kein Ileus", "Ileus NEIN"), come last with a note.
 The rules are the same as in the Python indexer (~/bildpool-sichtung/index.py); SekhVet/test/schlagwort-katalog-test.sh checks the
 parity against fixtures exported from it.
 Match rules: synonyms with >= 5 characters as a substring (case and accents ignored, so German compounds hit), shorter ones and all
 abbreviations only as a whole word, "kuerzel_cs" only as a whole word in exactly that spelling (HD = hip dysplasia, Hd = dog);
 overlapping hits: the longest wins (Gallenblase beats Blase); "kontext" rules pick another term by species or region (HG in a
 horse = coffin joint, EB in an abdomen case = vomiting, no term).
 ============================================================================*/

#import <Foundation/Foundation.h>

@interface SekhmetSchlagwortKatalog : NSObject
{
    NSDictionary *daten;
    NSArray *begriffe;              // dictionaries from the file, in file order
    NSDictionary *nachId;           // id -> term
    NSDictionary *kinder;           // id -> [child ids]
    NSArray *muster;                // [ @[regex, @(cs), id] ] in Python order
    NSArray *kontext;               // [ @[regex, rule dictionary] ]
    NSSet *kontextKuerzel, *nurToken;
    NSDictionary *arten, *modalitaeten;   // normalised name or code -> id
}
+ (SekhmetSchlagwortKatalog*) katalogAusDaten:(NSData*) json;   // nil when the data is no catalogue
+ (NSString*) norm:(NSString*) s;                               // lower case, ß -> ss, no accents (NFKD without marks)
@property (readonly) NSArray *begriffe;
- (NSDictionary*) begriff:(NSString*) ident;
- (NSString*) begriffFuerRegion:(NSString*) region;           // "Spine" -> "spine" (region_begriff), nil when none
// { id: @"ja" | @"verneint" } for a text (folder name, keywords, comment); tierart/region pick the context rules
- (NSDictionary*) findeIn:(NSString*) text tierart:(NSString*) tierart region:(NSArray*) region;
// The search words resolved: { bedingungen: [...], erklaerung: [@"Trauma → trauma, … (+21 Unterbegriffe)"], kurz: @"Trauma → also: fracture, luxation …" }
- (NSDictionary*) loeseAuf:(NSString*) suche;
// Rank of a row for the resolved conditions: -1 no hit, 0 hit, 1 only in the report, 2 only negated.
// Row keys: tierart (string), modalitaet (array), begriffe / nur_bericht / verneint (arrays of ids), pfadNorm (normalised searchable
// text), extraNorm (more normalised text, e.g. unsorted terms), pfadRoh (the raw text for exact-spelling abbreviations), berichtNorm.
- (NSInteger) stufe:(NSDictionary*) zeile bedingungen:(NSArray*) bedingungen;
// The search keys of one case of bildpool-index.json (tierart, modalitaet, begriffe, nur_bericht, verneint, pfadNorm, extraNorm, pfadRoh,
// berichtNorm); nil when it is no case.
+ (NSDictionary*) suchfelderBildpool:(NSDictionary*) fall;
@end
