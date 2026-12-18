// SekhVet Paket GN (16.12.2026): which window a CT/MR series opens in -- the decision without the app, so
// SekhVet/test/fenster-regel-test.sh can run it. The same rule as SekhVet To-Go (WindowPresets.swift): one rule set for
// the SekhVet Family (owner's decision 16.12.2026).
//
//   - The first matching rule from the top wins; a rule without keywords is the default of its modality.
//   - With a convolution kernel (0018,1210) only the kernel is compared, otherwise the description (study name, series
//     name, body part).
//   - Lung window only for a series NAMED lung (owner's decision: a lung kernel alone opens in the bone window). A rule
//     with a window level below -200 counts as a lung rule. If it matches the KERNEL of a series whose name does not say
//     lung, the first bone rule of the modality (window level 300 or more) applies -- so a saved rule list whose bone rule
//     does not know the lung kernels still gives bone, not soft tissue. Matched on the description only (no kernel), it
//     is skipped and the rules below decide.
//   - seriesName nil = the classification of the opening protocols: the kernel alone decides as before (a Bl64 series
//     still fills the "Lung" position of a thorax protocol; only the window it opens in follows the name).
// Foundation only.

#ifndef SEKHMET_FENSTER_REGEL_H
#define SEKHMET_FENSTER_REGEL_H

#import <Foundation/Foundation.h>

// "Lunge", "Lung", "Thorax-Lunge", "Pulmo", "pulmonary", "polmone", "poumon" -- at the start of a word only, so that
// "Schwellung", "Behandlung" or "Wiederholung" do not count.
static inline BOOL sekhmetSeriesNamedLung( NSString *name)
{
    if( name.length == 0) return NO;
    return [name rangeOfString: @"(^|[^\\p{L}])(lung|pulm|polmon|poumon)"
                       options: NSRegularExpressionSearch | NSCaseInsensitiveSearch].location != NSNotFound;
}

static inline BOOL sekhmetTextHasKeyword( NSString *text, NSString *keywords)
{
    for( NSString *k in [keywords componentsSeparatedByString: @"|"])
    {
        NSString *t = [k stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceCharacterSet]];
        if( t.length && [text rangeOfString: t options: NSCaseInsensitiveSearch].location != NSNotFound) return YES;
    }
    return NO;
}

static inline BOOL sekhmetRuleFitsModality( NSDictionary *r, NSString *modality)
{
    NSString *rm = [[r objectForKey: @"modality"] uppercaseString];
    return rm.length == 0 || [modality rangeOfString: rm].location != NSNotFound;
}

static inline NSDictionary* sekhmetWindowRule( NSArray *rules, NSString *modality, NSString *kernel, NSString *description, NSString *seriesName)
{
    modality = [modality uppercaseString];
    if( modality.length == 0) return nil;
    if( description == nil) description = @"";
    kernel = [kernel stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceCharacterSet]];
    NSString *text = kernel.length ? kernel : description;
    for( NSDictionary *r in rules)
    {
        if( ![r isKindOfClass: [NSDictionary class]] || !sekhmetRuleFitsModality( r, modality)) continue;
        NSString *kw = [r objectForKey: @"keywords"];
        if( kw.length && !sekhmetTextHasKeyword( text, kw)) continue;
        if( seriesName && [[r objectForKey: @"wl"] floatValue] < -200 && !sekhmetSeriesNamedLung( seriesName))
        {
            if( kernel.length)
                for( NSDictionary *b in rules)
                    if( [b isKindOfClass: [NSDictionary class]] && sekhmetRuleFitsModality( b, modality) && [[b objectForKey: @"wl"] floatValue] >= 300) return b;
            continue;
        }
        return r;
    }
    return nil;
}

#endif
