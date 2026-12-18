// SVMenueSonde — Testsonde (nur Studio): schreibt das Menü "Vet Tools" als Baum und als flache Liste nach $SVMENU_AUS.
// Gleiches Instrument für die App vor (1.2 Build 300) und nach dem Umbau (Paket GV). Greift nichts an.
#import <Cocoa/Cocoa.h>

@interface SVMenueSonde : NSObject
@end

static NSString *svMaske(NSEventModifierFlags m) {
    NSMutableString *s = [NSMutableString string];
    if (m & NSEventModifierFlagControl) [s appendString:@"ctrl+"];
    if (m & NSEventModifierFlagOption) [s appendString:@"opt+"];
    if (m & NSEventModifierFlagShift) [s appendString:@"shift+"];
    if (m & NSEventModifierFlagCommand) [s appendString:@"cmd+"];
    return s;
}

static void svWalk(NSMenu *m, NSString *pfad, int tiefe, NSMutableString *baum, NSMutableArray *flach) {
    [m update];
    for (NSMenuItem *it in m.itemArray) {
        NSString *ein = [@"" stringByPaddingToLength:tiefe * 2 withString:@" " startingAtIndex:0];
        if (it.isSeparatorItem) { [baum appendFormat:@"%@----\n", ein]; continue; }
        BOOL kopf = NO;
        if (@available(macOS 14.0, *)) kopf = it.isSectionHeader;
        if (!kopf && !it.action && !it.submenu && !it.isEnabled) kopf = YES;   // Ueberschrift alter Art
        NSString *key = it.keyEquivalent.length ? [svMaske(it.keyEquivalentModifierMask) stringByAppendingString:it.keyEquivalent] : @"";
        NSString *ziel = it.target ? NSStringFromClass([it.target class]) : @"-";
        NSString *act = it.action ? NSStringFromSelector(it.action) : @"-";
        [baum appendFormat:@"%@%@%@%@%@%@\n", ein, kopf ? @"## " : @"", it.title, it.submenu ? @" ▸" : @"",
            key.length ? [NSString stringWithFormat:@"   [%@]", key] : @"", it.isEnabled || kopf || it.submenu ? @"" : @"   (grau)"];
        if (!kopf)
            [flach addObject:[NSString stringWithFormat:@"%@\t%@\t%@\t%@\t%ld\t%@\t%@\t%ld",
                it.title, act, ziel, key, (long)it.tag, it.submenu ? @"UNTERMENUE" : @"", it.isEnabled ? @"an" : @"aus", (long)it.state]];
        else
            [flach addObject:[NSString stringWithFormat:@"#KOPF\t%@", it.title]];
        if (it.submenu && it.submenu.delegate == nil)   // Knotenliste (Delegate) wird erst beim Öffnen gebaut
            svWalk(it.submenu, [pfad stringByAppendingFormat:@" > %@", it.title], tiefe + 1, baum, flach);
    }
}

@implementation SVMenueSonde
+ (void)load {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NSString *aus = NSProcessInfo.processInfo.environment[@"SVMENU_AUS"];
        NSMenuItem *vt = nil;
        for (NSMenuItem *t in NSApp.mainMenu.itemArray) if ([t.title isEqualToString:@"Vet Tools"]) vt = t;
        NSMutableString *baum = [NSMutableString string]; NSMutableArray *flach = [NSMutableArray array];
        if (vt.submenu) svWalk(vt.submenu, @"Vet Tools", 0, baum, flach);
        NSUInteger oben = 0;
        for (NSMenuItem *it in vt.submenu.itemArray) if (!it.isSeparatorItem) oben++;
        [baum appendFormat:@"\n# oberste Ebene: %lu Zeilen (ohne Trennlinien)\n", (unsigned long)oben];
        [baum writeToFile:[aus stringByAppendingString:@"-baum.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        [[flach componentsJoinedByString:@"\n"] writeToFile:[aus stringByAppendingString:@"-flach.tsv"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        NSString *foto = NSProcessInfo.processInfo.environment[@"SVMENU_FOTO"];   // "aqua" oder "dark"
        if (foto.length && vt.submenu) {
            NSMenu *m = [vt.submenu copy];
            NSApp.appearance = [NSAppearance appearanceNamed:[foto isEqualToString:@"dark"] ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
            NSTimer *t = [NSTimer timerWithTimeInterval:1.5 repeats:NO block:^(NSTimer *x) {
                int n = 0;
                for (NSWindow *w in NSApp.windows) {
                    NSString *k = NSStringFromClass(w.class);
                    NSLog(@"SVMenueSonde Fenster %@ sichtbar %d %@", k, w.isVisible, NSStringFromRect(w.frame));
                    if (!w.isVisible || ![k.lowercaseString containsString:@"menu"]) continue;
                    NSView *v = w.contentView.superview ?: w.contentView;
                    NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
                    [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
                    NSImage *bild = [[NSImage alloc] initWithSize:v.bounds.size];
                    [bild lockFocus];
                    [w.appearance ?: NSApp.effectiveAppearance performAsCurrentDrawingAppearance:^{ [NSColor.windowBackgroundColor setFill]; }];
                    NSRectFill((NSRect){NSZeroPoint, v.bounds.size});
                    [rep drawInRect:(NSRect){NSZeroPoint, v.bounds.size}];
                    [bild unlockFocus];
                    NSBitmapImageRep *aus2 = [NSBitmapImageRep imageRepWithData:bild.TIFFRepresentation];
                    NSString *ziel = [NSString stringWithFormat:@"%@-menue-%@-%d.png", aus, foto, n++];
                    [[aus2 representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:ziel atomically:YES];
                    NSLog(@"SVMenueSonde Foto %@", ziel);
                }
                [m cancelTracking];
            }];
            [[NSRunLoop mainRunLoop] addTimer:t forMode:NSRunLoopCommonModes];
            [m popUpMenuPositioningItem:nil atLocation:NSMakePoint(300, 1200) inView:nil];
        }
        NSLog(@"SVMenueSonde fertig: %lu Eintraege", (unsigned long)flach.count);
    });
}
@end
