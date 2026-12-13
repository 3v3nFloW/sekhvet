//
//  SekhmetToolbarMore.m
//  SekhVet Paket EP - see the header.
//
//  How it works: NSToolbar has no second row; what does not fit goes into the ">>" menu, where popups, sliders and
//  segmented controls cannot be used. The strip shows exactly the items that NSToolbar hides ([toolbar items] minus
//  [toolbar visibleItems]) in a borderless panel directly below the toolbar, in as many rows as needed:
//  - an item with a view (popup, slider, segmented control ...) lends that very view to the strip, so it works as in
//    the toolbar (same target, bindings and state); on closing it goes back through -[NSToolbarItem setView:].
//  - an item without a view becomes a button that sends the item's action with the item as sender, like the toolbar.
//  The strip never becomes key (becomesKeyOnlyIfNeeded): the viewer or MPR window stays key, so actions without a
//  target still reach it. It closes on Esc, on a click outside the strip and outside the toolbar, on the "More" button,
//  and when its window moves, resizes, closes or the app goes to the background - a lent view never stays away.
//

#import "SekhmetToolbarMore.h"
#import "ViewerController.h"
#import "ToolbarPanel.h"
#import "MPRController.h"
#import "SekhmetTesthaken.h"

NSString* const SekhmetToolbarMoreItemIdentifier = @"SekhmetToolbarMore";

@interface SekhmetToolbarMoreStripPanel : NSPanel
@end
@implementation SekhmetToolbarMoreStripPanel
- (BOOL) canBecomeKeyWindow { return YES; }   // only if a control needs it (becomesKeyOnlyIfNeeded), e.g. a text field
- (BOOL) canBecomeMainWindow { return NO; }
@end

static SekhmetToolbarMoreStripPanel *sekhmetStrip = nil;
static NSWindow *sekhmetStripOwner = nil;          // the window carrying the toolbar (ToolbarPanel or MPR window)
static NSMutableArray *sekhmetLent = nil;          // {item, view, size} of the views lent to the strip
static NSMutableArray *sekhmetButtonItems = nil;   // NSToolbarItem per strip button (tag = index)
static id sekhmetMonitor = nil;

@implementation SekhmetToolbarMore

+ (void) configureToolbarItem:(NSToolbarItem*) item
{
    [item setLabel: NSLocalizedString( @"More", nil)];
    [item setPaletteLabel: NSLocalizedString( @"More (buttons that do not fit) (SekhVet)", nil)];
    [item setToolTip: NSLocalizedString( @"Show the toolbar buttons that do not fit, below the toolbar (Option-Cmd-T). Esc or a click into the image closes.", nil)];
    NSImage *im = nil;
    if( [NSImage respondsToSelector: @selector(imageWithSystemSymbolName:accessibilityDescription:)])
        im = [NSImage imageWithSystemSymbolName: @"chevron.down.circle" accessibilityDescription: NSLocalizedString( @"More", nil)];
    if( im == nil) im = [NSImage imageNamed: NSImageNameGoRightTemplate];
    [item setImage: im];
    [item setTarget: self];
    [item setAction: @selector(sekhmetToolbarMoreClicked:)];
}

// Like the other SekhVet buttons (Paket V): a saved toolbar keeps its arrangement, so the button is inserted once,
// at the left end where it is never pushed into the overflow itself. Removed by the user, it stays away.
+ (void) ensureItemInToolbar:(NSToolbar*) toolbar defaultsKey:(NSString*) key
{
    if( toolbar == nil) return;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if( [ud boolForKey: key]) return;
    BOOL present = NO;
    for( NSToolbarItem *it in [toolbar items]) if( [[it itemIdentifier] isEqualToString: SekhmetToolbarMoreItemIdentifier]) present = YES;
    if( present == NO) [toolbar insertItemWithItemIdentifier: SekhmetToolbarMoreItemIdentifier atIndex: 0];
    [ud setBool: YES forKey: key];
}

+ (NSWindow*) windowOfToolbar:(NSToolbar*) tb
{
    for( NSWindow *w in [NSApp windows]) if( [w toolbar] == tb) return w;
    return nil;
}

+ (void) sekhmetToolbarMoreClicked:(id) sender
{
    NSToolbar *tb = [sender isKindOfClass: [NSToolbarItem class]] ? [(NSToolbarItem*) sender toolbar] : nil;
    NSWindow *w = tb ? [self windowOfToolbar: tb] : nil;
    if( w) [self toggleForWindow: w];
    else [self toggleForKeyWindow];
}

+ (void) toggleForKeyWindow
{
    NSWindow *w = [NSApp keyWindow] ?: [NSApp mainWindow];
    id wc = [w windowController];
    if( [wc isKindOfClass: [ViewerController class]]) w = [[(ViewerController*) wc toolbarPanel] window];   // the 2D toolbar sits in its own panel
    if( [w toolbar] == nil) { NSBeep(); return; }
    [self toggleForWindow: w];
}

+ (BOOL) isOpen { return sekhmetStrip != nil; }

+ (NSArray*) hiddenItemsOfToolbar:(NSToolbar*) tb
{
    NSArray *visible = [tb visibleItems];
    NSMutableArray *out = [NSMutableArray array];
    for( NSToolbarItem *it in [tb items])
    {
        NSString *ident = [it itemIdentifier];
        if( [visible containsObject: it]) continue;
        if( [ident isEqualToString: NSToolbarFlexibleSpaceItemIdentifier] || [ident isEqualToString: NSToolbarSpaceItemIdentifier] ||
            [ident isEqualToString: @"NSToolbarSeparatorItem"] || [ident isEqualToString: SekhmetToolbarMoreItemIdentifier]) continue;
        [out addObject: it];
    }
    return out;
}

// bottom edge of the toolbar in screen coordinates
+ (CGFloat) toolbarBottomOfWindow:(NSWindow*) w
{
    return NSMinY( [w frame]) + NSMaxY( [w contentLayoutRect]);
}

+ (void) toggleForWindow:(NSWindow*) w
{
    if( sekhmetStrip) { BOOL same = (w == sekhmetStripOwner); [self close]; if( same) return; }
    NSToolbar *tb = [w toolbar];
    if( tb == nil || ![tb isVisible]) { NSBeep(); return; }
    NSArray *hidden = [self hiddenItemsOfToolbar: tb];
    if( hidden.count == 0) { NSBeep(); NSLog( @"SekhVet Toolbar More: all buttons are visible"); return; }

    sekhmetLent = [[NSMutableArray alloc] init];
    sekhmetButtonItems = [[NSMutableArray alloc] init];
    const CGFloat pad = 8, gapX = 10, labelH = 14, gapY = 6;
    CGFloat maxW = MAX( 200, NSWidth( [w frame]) - 16);

    // cells: control (lent view or new button) + label below
    NSMutableArray *cells = [NSMutableArray array];
    for( NSToolbarItem *it in hidden)
    {
        NSView *control = nil;
        NSSize size;
        if( [it view])
        {
            control = [it view];
            size = [control frame].size;
            if( size.width < 4 || size.height < 4) size = [it minSize];
            if( size.width < 4 || size.height < 4) size = [control fittingSize];
            [sekhmetLent addObject: @{ @"item": it, @"view": control, @"size": [NSValue valueWithSize: [control frame].size] }];
        }
        else
        {
            NSButton *b = [[[NSButton alloc] initWithFrame: NSMakeRect( 0, 0, 36, 32)] autorelease];
            [b setImage: [it image]];
            [b setImageScaling: NSImageScaleProportionallyDown];
            [b setBordered: NO];
            [b setButtonType: NSButtonTypeMomentaryChange];
            [b setTag: sekhmetButtonItems.count];
            [b setTarget: self];
            [b setAction: @selector(sekhmetStripButton:)];
            [b setEnabled: [it isEnabled]];
            [b setToolTip: [it toolTip]];
            [sekhmetButtonItems addObject: it];
            control = b;
            size = NSMakeSize( 36, 32);
        }
        NSTextField *label = [NSTextField labelWithString: [it label] ?: @""];
        [label setFont: [NSFont systemFontOfSize: 10]];
        [label setAlignment: NSTextAlignmentCenter];
        [label setTextColor: [NSColor secondaryLabelColor]];
        CGFloat cw = MIN( maxW - 2 * pad, MAX( size.width, [label fittingSize].width));
        [cells addObject: @{ @"control": control, @"label": label, @"size": [NSValue valueWithSize: size], @"w": @(cw) }];
    }

    // flow layout, rows top to bottom
    NSMutableArray *rows = [NSMutableArray array];
    NSMutableArray *row = [NSMutableArray array];
    CGFloat x = pad, widest = 0;
    for( NSDictionary *c in cells)
    {
        CGFloat cw = [[c objectForKey: @"w"] doubleValue];
        if( row.count && x + cw + pad > maxW) { [rows addObject: row]; row = [NSMutableArray array]; x = pad; }
        [row addObject: c]; x += cw + gapX; widest = MAX( widest, x - gapX + pad);
    }
    if( row.count) [rows addObject: row];
    CGFloat totalH = pad;
    NSMutableArray *rowH = [NSMutableArray array];
    for( NSArray *r in rows)
    {
        CGFloat h = 0;
        for( NSDictionary *c in r) h = MAX( h, [[c objectForKey: @"size"] sizeValue].height);
        [rowH addObject: @(h)]; totalH += h + labelH + gapY;
    }
    totalH += pad - gapY;

    CGFloat bottom = [self toolbarBottomOfWindow: w];
    NSRect frame = NSMakeRect( NSMinX( [w frame]) + 4, bottom - totalH, widest, totalH);
    sekhmetStrip = [[SekhmetToolbarMoreStripPanel alloc] initWithContentRect: frame styleMask: NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                                                     backing: NSBackingStoreBuffered defer: NO];
    [sekhmetStrip setBecomesKeyOnlyIfNeeded: YES];
    [sekhmetStrip setHidesOnDeactivate: YES];
    [sekhmetStrip setLevel: NSFloatingWindowLevel];
    [sekhmetStrip setHasShadow: YES];
    [sekhmetStrip setOpaque: NO];
    [sekhmetStrip setBackgroundColor: [NSColor clearColor]];
    [sekhmetStrip setReleasedWhenClosed: NO];
    [sekhmetStrip setAppearance: [w effectiveAppearance]];
    NSVisualEffectView *bg = [[[NSVisualEffectView alloc] initWithFrame: NSMakeRect( 0, 0, NSWidth( frame), NSHeight( frame))] autorelease];
    [bg setMaterial: NSVisualEffectMaterialMenu];
    [bg setState: NSVisualEffectStateActive];
    [bg setWantsLayer: YES];
    [[bg layer] setCornerRadius: 8];
    [[bg layer] setMasksToBounds: YES];
    [sekhmetStrip setContentView: bg];

    CGFloat y = totalH - pad;
    for( NSUInteger r = 0; r < rows.count; r++)
    {
        CGFloat h = [[rowH objectAtIndex: r] doubleValue];
        x = pad;
        for( NSDictionary *c in [rows objectAtIndex: r])
        {
            CGFloat cw = [[c objectForKey: @"w"] doubleValue];
            NSSize s = [[c objectForKey: @"size"] sizeValue];
            s.width = MIN( s.width, cw);
            NSView *control = [c objectForKey: @"control"];
            [control removeFromSuperview];
            [control setTranslatesAutoresizingMaskIntoConstraints: YES];
            [control setFrame: NSMakeRect( round( x + (cw - s.width) / 2), round( y - h + (h - s.height) / 2), s.width, s.height)];
            [control setHidden: NO];
            [bg addSubview: control];
            NSTextField *label = [c objectForKey: @"label"];
            [label setFrame: NSMakeRect( x - 4, y - h - labelH, cw + 8, labelH)];
            [bg addSubview: label];
            x += cw + gapX;
        }
        y -= h + labelH + gapY;
    }

    sekhmetStripOwner = [w retain];
    // Rueckmeldung 06.11.2026 (Overlay-Chips im Streifen nicht waehlbar): Knoepfe finden ihren Viewer ueber
    // [[knopf window] windowController] (z. B. SekhmetUeberlagerung viewerFuerToolbarFenster:). Fuer die Dauer des Streifens
    // gehoert das Panel deshalb dem Controller des Leisten-Fensters (ToolbarPanel- bzw. MPR-Controller); beim Schliessen zurueck.
    [sekhmetStrip setWindowController: [w windowController]];
    [sekhmetStrip orderFront: nil];
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    for( NSString *name in @[ NSWindowDidMoveNotification, NSWindowDidResizeNotification, NSWindowWillCloseNotification, NSWindowDidMiniaturizeNotification])
        [nc addObserver: self selector: @selector(sekhmetOwnerChanged:) name: name object: w];
    [nc addObserver: self selector: @selector(sekhmetOwnerChanged:) name: NSApplicationDidResignActiveNotification object: NSApp];

    sekhmetMonitor = [[NSEvent addLocalMonitorForEventsMatchingMask: NSEventMaskKeyDown | NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown | NSEventMaskOtherMouseDown
                                                            handler: ^NSEvent* ( NSEvent *e) {
        if( sekhmetStrip == nil) return e;
        if( [e type] == NSEventTypeKeyDown)
        {
            if( [e keyCode] == 53) { [SekhmetToolbarMore close]; return nil; }   // Esc
            return e;
        }
        if( [e window] == sekhmetStrip) return e;
        // SekhVet Paket FU: a window hanging on the strip (the overlay picker under ▾) counts as the strip — otherwise the
        // click into it closes the strip, the picker vanishes with it and the click never reaches its checkbox
        if( sekhvetTesthaken( "SEKHVET_FU_KNOCKOUT") == NULL)
            for( NSWindow *p = [[e window] parentWindow]; p; p = [p parentWindow]) if( p == sekhmetStrip) return e;
        // a click into the toolbar itself (e.g. on "More" again, or on a visible button) leaves the strip alone
        if( [e window] == sekhmetStripOwner && [e locationInWindow].y >= NSMaxY( [sekhmetStripOwner contentLayoutRect])) return e;
        [SekhmetToolbarMore close];   // click into the image or anywhere else: close, and the click still does its job
        return e;
    }] retain];

    NSMutableArray *names = [NSMutableArray array];
    for( NSToolbarItem *it in hidden) [names addObject: [it itemIdentifier]];
    NSLog( @"SekhVet Toolbar More: opened below [%@] with %d hidden buttons in %d rows (%@)", [w title], (int) hidden.count, (int) rows.count, [names componentsJoinedByString: @", "]);
}

+ (void) sekhmetStripButton:(NSButton*) b
{
    if( [b tag] < 0 || [b tag] >= (NSInteger) sekhmetButtonItems.count) return;
    NSToolbarItem *it = [sekhmetButtonItems objectAtIndex: [b tag]];
    if( [it action]) [NSApp sendAction: [it action] to: [it target] from: it];
    else
    {
        NSMenu *m = [[it menuFormRepresentation] submenu];
        if( m) [m popUpMenuPositioningItem: nil atLocation: NSMakePoint( 0, -2) inView: b];
    }
}

+ (void) sekhmetOwnerChanged:(NSNotification*) n
{
    [self close];
}

+ (void) close
{
    if( sekhmetStrip == nil) return;
    if( sekhmetMonitor) { [NSEvent removeMonitor: sekhmetMonitor]; [sekhmetMonitor release]; sekhmetMonitor = nil; }
    [[NSNotificationCenter defaultCenter] removeObserver: self];
    // lent views back to their toolbar items: setView: hands them to the toolbar again, which lays them out itself
    for( NSDictionary *d in sekhmetLent)
    {
        NSToolbarItem *it = [d objectForKey: @"item"];
        NSView *v = [d objectForKey: @"view"];
        [v retain];
        [v removeFromSuperview];
        NSSize s = [[d objectForKey: @"size"] sizeValue];
        if( s.width >= 4 && s.height >= 4) [v setFrameSize: s];
        [it setView: nil];
        [it setView: v];
        [v release];
    }
    [sekhmetLent release]; sekhmetLent = nil;
    [sekhmetButtonItems release]; sekhmetButtonItems = nil;
    [sekhmetStrip setWindowController: nil];
    [sekhmetStrip orderOut: nil];
    [sekhmetStrip close];
    [sekhmetStrip release]; sekhmetStrip = nil;
    [[sekhmetStripOwner toolbar] validateVisibleItems];
    NSLog( @"SekhVet Toolbar More: closed ([%@])", [sekhmetStripOwner title]);
    [sekhmetStripOwner release]; sekhmetStripOwner = nil;
}

#if SEKHVET_TESTHAKEN
// SEKHVET_TOOLBAR_MORE_TEST=<s>: needs an open MPR window (SEKHVET_MPR_TEST). Narrows the MPR window so the toolbar
// overflows, opens the strip, checks that every hidden item's view sits in the strip, presses Esc (posted key event),
// widens the window again and checks that every item's view is back in the toolbar window. PNGs per step in
// ~/Projects/sekhvet-toolbar-more-test/.
static NSWindow *sekhmetTestWindow = nil;
static NSRect sekhmetTestFrame;

+ (void) debugSnapshot:(NSString*) tag
{
    NSString *dir = [@"~/Projects/sekhvet-toolbar-more-test" stringByExpandingTildeInPath];
    [[NSFileManager defaultManager] createDirectoryAtPath: dir withIntermediateDirectories: YES attributes: nil error: NULL];
    NSMutableArray *ws = [NSMutableArray array];
    if( sekhmetStripOwner) [ws addObject: sekhmetStripOwner];
    for( NSWindow *w in [NSApp windows]) if( [[w windowController] isKindOfClass: [MPRController class]] && ![ws containsObject: w]) [ws addObject: w];
    if( sekhmetStrip) [ws addObject: sekhmetStrip];
    if( sekhmetTestWindow && ![ws containsObject: sekhmetTestWindow]) [ws insertObject: sekhmetTestWindow atIndex: 0];
    int k = 0;
    for( NSWindow *w in ws)
    {
        NSView *frame = [[w contentView] superview] ?: [w contentView];
        NSBitmapImageRep *rep = [frame bitmapImageRepForCachingDisplayInRect: [frame bounds]];
        if( rep == nil) continue;
        [frame cacheDisplayInRect: [frame bounds] toBitmapImageRep: rep];
        [[rep representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: [dir stringByAppendingFormat: @"/%@-%d-%@.png", tag, k++, w == sekhmetStrip ? @"strip" : NSStringFromClass( [[w windowController] class])] atomically: YES];
    }
}

+ (void) debugFromEnvironment
{
    NSWindow *w = nil;
    for( NSWindow *x in [NSApp windows]) if( [[x windowController] isKindOfClass: [MPRController class]] && [x isVisible]) { w = x; break; }
    if( w == nil) { NSLog( @"SekhVet Toolbar-More-Test: kein MPR-Fenster"); return; }
    sekhmetTestWindow = [w retain];
    sekhmetTestFrame = [w frame];
    NSToolbar *tb = [w toolbar];
    BOOL haveMore = NO;
    for( NSToolbarItem *it in [tb items]) if( [[it itemIdentifier] isEqualToString: SekhmetToolbarMoreItemIdentifier]) haveMore = YES;
    NSLog( @"SekhVet Toolbar-More-Test 1 Knopf: More in der MPR-Leiste %@, Index 0 %@", haveMore ? @"ja" : @"NEIN",
          [[[[tb items] firstObject] itemIdentifier] isEqualToString: SekhmetToolbarMoreItemIdentifier] ? @"ja" : @"NEIN");
    [w setFrame: NSMakeRect( NSMinX( sekhmetTestFrame), NSMinY( sekhmetTestFrame), 640, NSHeight( sekhmetTestFrame)) display: YES];
    [self performSelector: @selector(debugStep2) withObject: nil afterDelay: 1.5];
}

+ (void) debugStep2
{
    NSToolbar *tb = [sekhmetTestWindow toolbar];
    NSArray *hidden = [self hiddenItemsOfToolbar: tb];
    NSLog( @"SekhVet Toolbar-More-Test 2 schmal: Fenster %.0f pt, %d von %d Knoepfen verdeckt", NSWidth( [sekhmetTestWindow frame]), (int) hidden.count, (int) [[tb items] count]);
    [self debugSnapshot: @"2-schmal"];
    [self toggleForWindow: sekhmetTestWindow];
    int inStrip = 0, views = 0;
    int sameController = 0;
    for( NSToolbarItem *it in hidden) if( [it view]) { views++; if( [[it view] window] == sekhmetStrip) inStrip++;
        if( [[[it view] window] windowController] == [sekhmetTestWindow windowController]) sameController++; }
    NSLog( @"SekhVet Toolbar-More-Test 3a Controller: %d von %d geliehenen Ansichten finden den Controller des Leisten-Fensters (%@)", sameController, views,
          NSStringFromClass( [[sekhmetTestWindow windowController] class]));
    NSRect sf = [sekhmetStrip frame];
    CGFloat bottom = [self toolbarBottomOfWindow: sekhmetTestWindow];
    NSLog( @"SekhVet Toolbar-More-Test 3 offen: Streifen %@, %d von %d geliehenen Ansichten im Streifen, Oberkante %.0f / Leistenunterkante %.0f, Breite %.0f <= Fenster %.0f",
          sekhmetStrip ? @"offen" : @"ZU", inStrip, views, NSMaxY( sf), bottom, NSWidth( sf), NSWidth( [sekhmetTestWindow frame]));
    [self performSelector: @selector(debugStep3) withObject: nil afterDelay: 1];
}

+ (void) debugStep3
{
    [self debugSnapshot: @"3-offen"];
    // a button of the strip: the first one without a view is pressed (its action goes to the MPR window like from the toolbar)
    NSEvent *esc = [NSEvent keyEventWithType: NSEventTypeKeyDown location: NSZeroPoint modifierFlags: 0 timestamp: 0
                                windowNumber: [sekhmetTestWindow windowNumber] context: nil characters: @"\x1b" charactersIgnoringModifiers: @"\x1b" isARepeat: NO keyCode: 53];
    [NSApp postEvent: esc atStart: NO];
    [self performSelector: @selector(debugStep4) withObject: nil afterDelay: 1];
}

+ (void) debugStep4
{
    NSToolbar *tb = [sekhmetTestWindow toolbar];
    int outside = 0;
    for( NSToolbarItem *it in [tb items]) if( [it view] && [[it view] window] != nil && [[it view] window] != sekhmetTestWindow) outside++;
    NSLog( @"SekhVet Toolbar-More-Test 4 Esc: Streifen %@, Ansichten ausserhalb der Leiste %d, Leisten-Fenster gehoert noch seinem Controller %@", sekhmetStrip ? @"NOCH OFFEN" : @"zu", outside,
          [[[sekhmetTestWindow windowController] window] isEqual: sekhmetTestWindow] ? @"ja" : @"NEIN");
    [sekhmetTestWindow setFrame: sekhmetTestFrame display: YES];
    [self performSelector: @selector(debugStep5) withObject: nil afterDelay: 1.5];
}

+ (void) debugStep5
{
    NSToolbar *tb = [sekhmetTestWindow toolbar];
    NSArray *hidden = [self hiddenItemsOfToolbar: tb];
    int back = 0, views = 0;
    for( NSToolbarItem *it in [tb items]) if( [it view] && ![hidden containsObject: it]) { views++; if( [[it view] window] == sekhmetTestWindow) back++; }
    NSLog( @"SekhVet Toolbar-More-Test 5 breit: %d verdeckt, %d von %d sichtbaren Ansichten in der Leiste", (int) hidden.count, back, views);
    [self debugSnapshot: @"5-breit"];
    // the strip again, then a click into the image (posted mouse event) must close it
    [sekhmetTestWindow setFrame: NSMakeRect( NSMinX( sekhmetTestFrame), NSMinY( sekhmetTestFrame), 640, NSHeight( sekhmetTestFrame)) display: YES];
    [self toggleForWindow: sekhmetTestWindow];
    NSPoint p = NSMakePoint( NSWidth( [sekhmetTestWindow frame]) / 2, NSMaxY( [sekhmetTestWindow contentLayoutRect]) / 2);
    NSEvent *click = [NSEvent mouseEventWithType: NSEventTypeLeftMouseDown location: p modifierFlags: 0 timestamp: 0 windowNumber: [sekhmetTestWindow windowNumber]
                                         context: nil eventNumber: 0 clickCount: 1 pressure: 1];
    NSEvent *up = [NSEvent mouseEventWithType: NSEventTypeLeftMouseUp location: p modifierFlags: 0 timestamp: 0 windowNumber: [sekhmetTestWindow windowNumber]
                                      context: nil eventNumber: 0 clickCount: 1 pressure: 0];
    [NSApp postEvent: click atStart: NO]; [NSApp postEvent: up atStart: NO];
    [self performSelector: @selector(debugStep6) withObject: nil afterDelay: 1];
}

+ (void) debugStep6
{
    NSLog( @"SekhVet Toolbar-More-Test 6 Klick ins Bild: Streifen %@", sekhmetStrip ? @"NOCH OFFEN" : @"zu");
    [sekhmetTestWindow setFrame: sekhmetTestFrame display: YES];
    [sekhmetTestWindow release]; sekhmetTestWindow = nil;
    [self performSelector: @selector(debugStep7) withObject: nil afterDelay: 1];
}

// 2D viewer: its toolbar sits in the ToolbarPanel - narrow that panel, open the strip there, close, widen again
static NSRect sekhmetTestPanelFrame;
+ (void) debugStep7
{
    ViewerController *v = [ViewerController frontMostDisplayed2DViewer];
    NSWindow *p = [[v toolbarPanel] window];
    if( p == nil) { NSLog( @"SekhVet Toolbar-More-Test 7 2D: kein Viewer"); return; }
    sekhmetTestWindow = [p retain];
    sekhmetTestPanelFrame = [p frame];
    BOOL first = [[[[[p toolbar] items] firstObject] itemIdentifier] isEqualToString: SekhmetToolbarMoreItemIdentifier];
    [p setFrame: NSMakeRect( NSMinX( sekhmetTestPanelFrame), NSMinY( sekhmetTestPanelFrame), 700, NSHeight( sekhmetTestPanelFrame)) display: YES];
    NSArray *hidden = [self hiddenItemsOfToolbar: [p toolbar]];
    [self toggleForWindow: p];
    int inStrip = 0, views = 0;
    int sameController = 0;
    for( NSToolbarItem *it in hidden) if( [it view]) { views++; if( [[it view] window] == sekhmetStrip) inStrip++;
        if( [[[it view] window] windowController] == [p windowController]) sameController++; }
    NSLog( @"SekhVet Toolbar-More-Test 7a 2D Controller: %d von %d geliehenen Ansichten finden den Controller des Leisten-Fensters (%@)", sameController, views,
          NSStringFromClass( [[p windowController] class]));
    NSLog( @"SekhVet Toolbar-More-Test 7 2D: More an Index 0 %@, %d verdeckt, Streifen %@, %d von %d geliehenen Ansichten im Streifen, Oberkante %.0f / Leistenunterkante %.0f",
          first ? @"ja" : @"NEIN", (int) hidden.count, sekhmetStrip ? @"offen" : @"ZU", inStrip, views, NSMaxY( [sekhmetStrip frame]), [self toolbarBottomOfWindow: p]);
    [self debugSnapshot: @"7-2d-offen"];
    [self performSelector: @selector(debugStep8) withObject: nil afterDelay: 1];
}

+ (void) debugStep8
{
    [self close];
    [sekhmetTestWindow setFrame: sekhmetTestPanelFrame display: YES];
    [self performSelector: @selector(debugStep9) withObject: nil afterDelay: 1.5];
}

+ (void) debugStep9
{
    NSToolbar *tb = [sekhmetTestWindow toolbar];
    NSArray *hidden = [self hiddenItemsOfToolbar: tb];
    int back = 0, views = 0;
    for( NSToolbarItem *it in [tb items]) if( [it view] && ![hidden containsObject: it]) { views++; if( [[it view] window] == sekhmetTestWindow) back++; }
    NSLog( @"SekhVet Toolbar-More-Test 8 2D zu + breit: Streifen %@, %d von %d sichtbaren Ansichten in der Leiste", sekhmetStrip ? @"NOCH OFFEN" : @"zu", back, views);
    [sekhmetTestWindow release]; sekhmetTestWindow = nil;
}
#endif

@end
