// SekhVet Paket EW: unit test of the report template fields (SekhmetBefundFelder.m). Cases 1-11 and 13-27 are those of
// reference cases (invented names) for the patient line.
#import <Foundation/Foundation.h>
#import "SekhmetBefundFelder.h"

static int ok = 0, bad = 0;
static void check( const char *what, id got, id want)
{
    if( (got == nil && want == nil) || [got isEqual: want]) { ok++; printf( "ok   %-58s %s\n", what, [[got description] UTF8String]); }
    else { bad++; printf( "FAIL %-58s %s (expected %s)\n", what, [[got description] UTF8String], [[want description] UTF8String]); }
}
#define BF SekhmetBefundFelder
static NSString *b( NSString *n)
{
    NSDictionary *k = [BF besitzerUndTierAus: n];
    return [NSString stringWithFormat: @"%@|%@|%@|%@", k[ @"besitzer"], k[ @"tier"], k[ @"rasse"], k[ @"art"]];
}

int main( void)
{
    @autoreleasepool
    {
        check( "1 Last,First^Animal", b( @"Meier,Anna^Bello"), @"Meier|Bello||");
        check( "2 Last First^Animal", b( @"Huber Anna^Bello"), @"Huber|Bello||");
        check( "3 Last^Animal", b( @"Huber^Bello"), @"Huber|Bello||");
        check( "4 breed behind", b( @"Huber Anna^Bella^Maine Coon"), @"Huber|Bella|Maine Coon|");
        check( "5 species behind", b( @"Huber^Fiona^^^Katze"), @"Huber|Fiona||Katze");
        check( "6 call name in quotes", b( @"Huber,Anna^\"Tyler\" Zwinger vom Wald"), @"Huber|Tyler||");
        check( "7 c = dog without ^", b( @"Rossi G., c Tosca"), @"Rossi|Tosca||Hund");
        check( "8 g = cat without ^", b( @"Bianchi E, g Luna"), @"Bianchi|Luna||Katze");
        check( "9 unknown: all to the owner", b( @"Nur Ein Text"), @"Nur Ein Text|||");
        check( "10 empty", b( @""), @"|||");
        check( "11 nil", b( nil), @"|||");

        check( "12 age from birth: years", [BF alterAusGeburt: @"20180305" stichtag: @"20261001" dicomAlter: nil], @"8J");
        check( "13 day before birthday", [BF alterAusGeburt: @"20180305" stichtag: @"20260304" dicomAlter: nil], @"7J");
        check( "14 months under 2 years", [BF alterAusGeburt: @"20250115" stichtag: @"20261001" dicomAlter: nil], @"20M");
        check( "15 exactly 24 months", [BF alterAusGeburt: @"20240930" stichtag: @"20261001" dicomAlter: nil], @"2J");
        check( "16 one day before 2 years", [BF alterAusGeburt: @"20241002" stichtag: @"20261001" dicomAlter: nil], @"23M");
        check( "17 same day", [BF alterAusGeburt: @"20261001" stichtag: @"20261001" dicomAlter: nil], @"0M");
        check( "18 future birth", [BF alterAusGeburt: @"20270101" stichtag: @"20261001" dicomAlter: nil], @"");
        check( "19 no birth date: Patient's Age 006M", [BF alterAusGeburt: @"" stichtag: @"20261001" dicomAlter: @"006M"], @"6M");
        check( "20 Patient's Age 009Y", [BF alterAusGeburt: nil stichtag: nil dicomAlter: @"009Y"], @"9J");
        check( "21 Patient's Age 001Y -> 12M", [BF alterAusGeburt: nil stichtag: nil dicomAlter: @"001Y"], @"12M");
        check( "22 Patient's Age 030M -> 2J", [BF alterAusGeburt: nil stichtag: nil dicomAlter: @"030M"], @"2J");
        check( "23 nothing", [BF alterAusGeburt: nil stichtag: nil dicomAlter: @""], @"");

        check( "24 m. mk. w. wk.", ([NSString stringWithFormat: @"%@ %@ %@ %@ [%@]", [BF geschlechtKurz: @"M" kastriert: @"UNALTERED"], [BF geschlechtKurz: @"M" kastriert: @"ALTERED"],
            [BF geschlechtKurz: @"F" kastriert: nil], [BF geschlechtKurz: @"F" kastriert: @"ALTERED"], [BF geschlechtKurz: @"O" kastriert: @"ALTERED"]]), @"m. mk. w. wk. []");
        check( "25 weight 32.5", [BF gewichtText: @"32.5"], @"32,5 kg");
        check( "26 weight 4.20", [BF gewichtText: @"4.20"], @"4,2 kg");
        check( "27 weight 0", [BF gewichtText: @"0"], @"");
        check( "28 weight 12", [BF gewichtText: @"12"], @"12 kg");

        check( "29 line minimal", [BF patientZeile: @{ @"besitzer": @"Huber", @"tier": @"Bello", @"alter": @"9J" }], @"Huber «Bello», 9J");
        check( "30 line full", [BF patientZeile: @{ @"besitzer": @"Huber", @"tier": @"Minka", @"rasse": @"BKH", @"geschlecht": @"mk.", @"alter": @"6M", @"gewicht": @"4,2 kg" }], @"Huber «Minka», BKH, mk., 6M, 4,2 kg");
        check( "31 line without owner", [BF patientZeile: @{ @"besitzer": @"", @"tier": @"Bello", @"alter": @"18M" }], @"«Bello», 18M");
        check( "32 line empty", [BF patientZeile: @{ @"besitzer": @" " }], @"");

        check( "33 person name", [BF personName: @"Muster^Anna^^Dr."], @"Dr. Anna Muster");
        check( "34 person name plain", [BF personName: @"Tierarztpraxis Beispiel"], @"Tierarztpraxis Beispiel");
        check( "35 modalities", [BF modalitaetText: @"CT\\SR\\PR"], @"CT");
        check( "36 modalities two", [BF modalitaetText: @"DX\\CR\\US"], @"Röntgen, Ultraschall");
        check( "37 date", [BF datumDeutsch: @"20261112"], @"12.11.2026");
        check( "38 bad date", [BF datumDeutsch: @"2026-11-12"], @"");

        NSDictionary *tags = @{ @"0010,0010": @"Huber^Minka", @"0010,0030": @"20260512", @"0010,0040": @"M", @"0010,2203": @"ALTERED",
            @"0010,2292": @"BKH", @"0010,2201": @"Cat", @"0010,1030": @"4.2", @"0008,0020": @"20261112", @"0008,0061": @"CT\\SR",
            @"0008,1030": @"Thorax", @"0008,0080": @"Tierklinik Beispiel", @"0008,0090": @"Muster^Anna^^Dr.", @"today": @"20261113" };
        NSDictionary *p = [BF platzhalterAusDicom: tags];
        check( "39 «Patient» reference line", p[ @"Patient"], @"Huber «Minka», BKH, mk., 6M, 4,2 kg");
        check( "40 «PatientLine» = «Patient»", p[ @"PatientLine"], p[ @"Patient"]);
        check( "41 «Tierart» from 0010,2201", p[ @"Tierart"], @"Katze");
        check( "42 «Untersuchungszeitpunkt» date (practice)", p[ @"Untersuchungszeitpunkt"], @"12.11.2026 (Tierklinik Beispiel)");
        check( "43 «Untersuchung» modality. region", p[ @"Untersuchung"], @"CT. Thorax");
        check( "44 «Zuweiser»", p[ @"Zuweiser"], @"Dr. Anna Muster");
        check( "45 «Anamnese» empty when missing", p[ @"Anamnese"], @"");
        check( "46 «Heute»", p[ @"Heute"], @"13.11.2026");
        NSDictionary *q = [BF platzhalterAusDicom: @{ @"0010,0010": @"Minka", @"0010,2297": @"Huber^Hans", @"0008,0060": @"MR", @"0010,1010": @"003Y" }];
        check( "47 owner from Responsible Person, name = animal", q[ @"Patient"], @"Huber «Minka», 3J");
        check( "48 modality without region", q[ @"Untersuchung"], @"MRT");
        check( "49 date missing -> zeitpunkt empty", q[ @"Untersuchungszeitpunkt"], @"");

        check( "50 placeholders in text", [BF platzhalterIn: @"Patient: «Patient» «x «Tier»» «DICOM_FIELD:0010,2297» «Patient» « »"], (@[ @"Patient", @"Tier", @"DICOM_FIELD:0010,2297", @" "]));
        check( "51 value exact", [BF wertFuer: @"Tier" in: p], @"Minka");
        check( "52 value case-insensitive", [BF wertFuer: @"patient" in: p], p[ @"Patient"]);
        check( "53 unknown -> nil (stays visible)", [BF wertFuer: @"Tippfehler" in: p], nil);

        printf( "ERGEBNIS %d/%d\n", ok, ok + bad);
    }
    return bad ? 1 : 0;
}
