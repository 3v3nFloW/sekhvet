// SekhVet 1.2.1, Paket GO (17.12.2026): the database search finds the owner's surname AND the animal's name.
//
// Vet patient names are "Owner^Animal" (or "Owner,Firstname^Animal"). Horos matched the first search word only at the very
// start of the name (name BEGINSWITH), so "Kiwi" never found "Testkern^Kiwi". For the database window the first word now matches
// at the start of ANY part of the name: after the beginning, a space, "^", ",", "-", "/" or ".". "Ki" finds "Testkern^Kiwi" and
// "Kira Muster", but "max" does not find "Almaxo". Further words and words with a leading "*" keep CONTAINS, as before.
//
// Only the database window uses wordStart = YES. The C-FIND SCP (OsiriXSCPDataHandler) and the web portal keep the DICOM
// prefix rule (wordStart = NO), because other devices expect "Name*" to mean "begins with".
//
// Pure Foundation: compiled by SekhVet/test/namensuche-test.sh without the application.

#ifndef SEKHMET_NAMENSUCHE_H
#define SEKHMET_NAMENSUCHE_H

#import <Foundation/Foundation.h>

// The first search word at the start of any part of the name.
static inline NSPredicate* SekhmetNameWortanfangPredicate( NSString *component)
{
    return [NSPredicate predicateWithFormat: @"(name BEGINSWITH[cd] %@) OR (name CONTAINS[cd] %@) OR (name CONTAINS[cd] %@) OR (name CONTAINS[cd] %@) OR (name CONTAINS[cd] %@) OR (name CONTAINS[cd] %@) OR (name CONTAINS[cd] %@)",
            component,
            [@" " stringByAppendingString: component],
            [@"^" stringByAppendingString: component],
            [@"," stringByAppendingString: component],
            [@"-" stringByAppendingString: component],
            [@"/" stringByAppendingString: component],   // "Owner Bello/Luna^…" (two animals; seen in the PACS 17.12.2026)
            [@"." stringByAppendingString: component]];  // initials without a space ("M.Bello")
}

// The whole name search, as BrowserController -patientsnamePredicate:soundex: built it, plus wordStart.
// soundexOf returns the soundex code of a word; nil = no soundex (the test passes nil).
static inline NSPredicate* SekhmetNamenPredicate( NSString *s, BOOL soundex, BOOL wordStart, NSString* (^soundexOf)( NSString*))
{
    s = [s stringByReplacingOccurrencesOfString: @"^" withString: @" "];
    s = [s stringByReplacingOccurrencesOfString: @", " withString: @" "];
    s = [s stringByReplacingOccurrencesOfString: @"," withString: @" "];

    if( soundexOf == nil)
        soundex = NO;

    NSMutableArray *predicates = [NSMutableArray array];

    BOOL firstComponent = YES;
    NSArray *nameComponents = [s componentsSeparatedByString: @" "];

    for( NSString *component in nameComponents)
    {
        NSPredicate *p = nil;

        while( [component hasPrefix: @"*"])
        {
            component = [component substringFromIndex: 1];
            firstComponent = NO;
        }

        while( [component hasSuffix: @"*"])
            component = [component substringToIndex: component.length-1];

        // Database window only: an empty word (double or trailing space, a lone "*") adds no condition and does not use up
        // the first word. The DICOM path (wordStart = NO) keeps the old behaviour unchanged.
        if( wordStart && component.length == 0)
            continue;

        if( firstComponent == NO)
        {
            if( soundex && [component length] >= 2)
                p = [NSPredicate predicateWithFormat: @"(soundex CONTAINS[cd] %@) OR (name CONTAINS[cd] %@)", soundexOf( component), component];
            else
                p = [NSPredicate predicateWithFormat: @"name CONTAINS[cd] %@", component];
        }
        else
        {
            NSPredicate *namePart = wordStart ? SekhmetNameWortanfangPredicate( component) : [NSPredicate predicateWithFormat: @"name BEGINSWITH[cd] %@", component];

            if( soundex && [component length] >= 2)
                p = [NSCompoundPredicate orPredicateWithSubpredicates: @[ [NSPredicate predicateWithFormat: @"soundex BEGINSWITH[cd] %@", soundexOf( component)], namePart]];
            else
                p = namePart;
        }

        if( p)
            [predicates addObject: p];

        firstComponent = NO;
    }

    return [NSCompoundPredicate andPredicateWithSubpredicates: predicates];
}


// SekhVet 1.2.1 (Review 17.12.2026): "Display only this patient" must show only THIS animal. With the word-start rule above,
// the name of the selected study ("Max^Bello") also matched other owners and animals whose name parts are swapped
// ("Bello^Maxi", "Bello, Max^Rex"), which looks like a prior study of the same patient. The menu command therefore remembers
// the name it put into the search field together with the study's patientUID (name-ID-birthdate, the same key the comparison
// list uses) and the database window filters by that UID for as long as the search field still holds exactly that name.
// Any other search text (typed by hand) falls back to the name search. Returns nil when the name search applies.
static inline NSPredicate* SekhmetDiesenPatientenPredicate( NSString *searchString, NSString *gemerkterName, NSString *patientUID)
{
    if( patientUID.length == 0 || gemerkterName.length == 0 || searchString.length == 0)
        return nil;

    if( [searchString isEqualToString: gemerkterName] == NO)
        return nil;

    return [NSPredicate predicateWithFormat: @"patientUID ==[cd] %@", patientUID];
}

#endif
