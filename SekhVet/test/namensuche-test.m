// Paket GO: bash SekhVet/test/namensuche-test.sh
// Evaluates the database-window name search against invented test patients in real name forms, and the unchanged DICOM prefix rule.

#import "../../Horos/Sources/SekhmetNamensuche.h"

static int pass = 0, fail = 0;

static void check( NSString *n, BOOL c, NSString *d)
{
    if( c) { pass++; printf( "  ok    %s\n", n.UTF8String); }
    else { fail++; printf( "  FAIL  %s  %s\n", n.UTF8String, (d ? d : @"").UTF8String); }
}

static NSArray *NAMEN;

static NSArray* treffer( NSString *suche, BOOL wordStart)
{
    NSPredicate *p = SekhmetNamenPredicate( suche, NO, wordStart, nil);
    NSMutableArray *r = [NSMutableArray array];
    for( NSString *n in NAMEN)
        if( [p evaluateWithObject: @{ @"name": n}])
            [r addObject: n];
    return r;
}

static void erwarte( NSString *titel, NSString *suche, BOOL wordStart, NSArray *soll)
{
    NSArray *ist = treffer( suche, wordStart);
    check( titel, [[NSSet setWithArray: ist] isEqualToSet: [NSSet setWithArray: soll]],
          [NSString stringWithFormat: @"suche '%@': ist %@ soll %@", suche, [ist componentsJoinedByString: @" | "], [soll componentsJoinedByString: @" | "]]);
}

int main( void)
{
    @autoreleasepool
    {
        NAMEN = @[ @"Testkern^Kiwi", @"Testbesitzer,Anna^Testdana", @"Almaxo^Rex", @"Max^Bello", @"Mueller-Meier^Luna", @"Kira Muster", @"Zucchini^Bobby", @"Müller^Félix", @"Muster Bello/Luna^Katze"];

        printf( "Datenbankfenster (Wortanfang):\n");
        erwarte( @"Tiername allein findet den Fall", @"Kiwi", YES, @[ @"Testkern^Kiwi"]);
        erwarte( @"Nachname findet weiter", @"Testkern", YES, @[ @"Testkern^Kiwi"]);
        erwarte( @"Anfang des Tiernamens", @"Ki", YES, @[ @"Testkern^Kiwi", @"Kira Muster"]);
        erwarte( @"Knockout: max trifft nicht Almaxo", @"max", YES, @[ @"Max^Bello"]);
        erwarte( @"Knockout: chini trifft nicht Zucchini", @"chini", YES, @[]);
        erwarte( @"Name mit Komma: Nachname", @"Testbesitzer", YES, @[ @"Testbesitzer,Anna^Testdana"]);
        erwarte( @"Name mit Komma: Vorname des Besitzers", @"Anna", YES, @[ @"Testbesitzer,Anna^Testdana"]);
        erwarte( @"Name mit Komma: Tier", @"Testdana", YES, @[ @"Testbesitzer,Anna^Testdana"]);
        erwarte( @"Display only this patient (Anzeigeform)", @"Testbesitzer,Anna Testdana", YES, @[ @"Testbesitzer,Anna^Testdana"]);
        erwarte( @"Gespeicherte Form mit ^", @"Testbesitzer,Anna^Testdana", YES, @[ @"Testbesitzer,Anna^Testdana"]);
        erwarte( @"Doppelname zweiter Teil", @"Meier", YES, @[ @"Mueller-Meier^Luna"]);
        erwarte( @"Zweites Tier nach Schraegstrich", @"Luna", YES, @[ @"Muster Bello/Luna^Katze", @"Mueller-Meier^Luna"]);
        erwarte( @"Erstes Tier vor Schraegstrich", @"Bello", YES, @[ @"Muster Bello/Luna^Katze", @"Max^Bello"]);
        erwarte( @"Gross/klein + Akzente", @"felix", YES, @[ @"Müller^Félix"]);
        erwarte( @"Zwei Woerter: Besitzer + Tier", @"Testkern Kiwi", YES, @[ @"Testkern^Kiwi"]);
        erwarte( @"Zwei Woerter: Tier + Besitzer", @"Kiwi Testkern", YES, @[ @"Testkern^Kiwi"]);
        erwarte( @"Stern vorne = irgendwo (wie bisher)", @"*maxo", YES, @[ @"Almaxo^Rex"]);
        erwarte( @"Leerzeichen am Ende stoert nicht", @"Kiwi ", YES, @[ @"Testkern^Kiwi"]);
        erwarte( @"Leerzeichen vorne stoert nicht", @" Kiwi", YES, @[ @"Testkern^Kiwi"]);

        printf( "DICOM-Weg (C-FIND, Web-Portal) unveraendert Praefix:\n");
        erwarte( @"Tiername allein findet NICHT (Praefixregel)", @"Kiwi", NO, @[]);
        erwarte( @"Nachname-Praefix wie bisher", @"Testk", NO, @[ @"Testkern^Kiwi"]);
        erwarte( @"Praefix mit Stern hinten", @"Max*", NO, @[ @"Max^Bello"]);

        printf( "Display only this patient (nach patientUID, Review 17.12.2026):\n");
        {
            // Swapped name parts: another owner/animal. The UID filter must show only the selected patient.
            NSArray *studien = @[ @{ @"name": @"Max^Bello", @"patientUID": @"MAXBELLO-P1-20180101"},
                                  @{ @"name": @"Max^Bello", @"patientUID": @"maxbello-p1-20180101"},
                                  @{ @"name": @"Bello^Maxi", @"patientUID": @"BELLOMAXI-P2-20190202"},
                                  @{ @"name": @"Bello, Max^Rex", @"patientUID": @"BELLOMAXREX-P3-20200303"},
                                  @{ @"name": @"Max^Bello", @"patientUID": @"MAXBELLO-P9-20210404"}];
            NSPredicate *name = SekhmetNamenPredicate( @"Max^Bello", NO, YES, nil);
            int nameTreffer = 0, uidTreffer = 0;
            NSPredicate *uid = SekhmetDiesenPatientenPredicate( @"Max^Bello", @"Max^Bello", @"MAXBELLO-P1-20180101");
            for( NSDictionary *d in studien)
            {
                if( [name evaluateWithObject: d]) nameTreffer++;
                if( uid && [uid evaluateWithObject: d]) uidTreffer++;
            }
            check( @"Knockout: Namenssuche trifft vertauschte Namensteile", nameTreffer == 5, [NSString stringWithFormat: @"%d", nameTreffer]);
            check( @"UID-Filter zeigt nur diesen Patienten (gross/klein egal)", uidTreffer == 2, [NSString stringWithFormat: @"%d", uidTreffer]);
            check( @"Anderer Suchtext -> Namenssuche", SekhmetDiesenPatientenPredicate( @"Bello", @"Max^Bello", @"MAXBELLO-P1-20180101") == nil, nil);
            check( @"Ohne UID -> Namenssuche", SekhmetDiesenPatientenPredicate( @"Max^Bello", @"Max^Bello", @"") == nil, nil);
            check( @"Leeres Suchfeld -> kein Filter", SekhmetDiesenPatientenPredicate( @"", @"Max^Bello", @"MAXBELLO-P1-20180101") == nil, nil);
            check( @"Nichts gemerkt -> Namenssuche", SekhmetDiesenPatientenPredicate( @"Max^Bello", nil, nil) == nil, nil);
        }

        printf( "\nERGEBNIS %d/%d\n", pass, pass + fail);
    }
    return fail ? 1 : 0;
}
