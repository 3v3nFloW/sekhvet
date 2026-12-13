// SekhVet Paket FX: unit test of the snap zones (SekhmetEinrasten.h), without the app.
// The owner's case of 05.12.2026: viewer area "Left 2/3", Double MPR in two thirds, the database in the right third.
#import <Foundation/Foundation.h>
#import "SekhmetEinrasten.h"

static int ok = 0, bad = 0;
static void check( const char *what, NSString *got, NSString *want)
{
    if( [got isEqualToString: want]) { ok++; printf( "ok   %-62s %s\n", what, [got UTF8String]); }
    else { bad++; printf( "FAIL %-62s %s (expected %s)\n", what, [got UTF8String], [want UTF8String]); }
}
static NSString *zone( NSPoint m, NSRect s, NSRect fl, BOOL oben, BOOL seiten) { return sekhmetEinrastZoneName( sekhmetEinrastZone( m, s, fl, oben, seiten)); }

int main( void)
{
    @autoreleasepool
    {
        // 49-inch 5120 x 1440, menu bar 25, Dock hidden: visible 5120 x 1415; Left 2/3 = 3413.33 wide
        NSRect s = NSMakeRect( 0, 0, 5120, 1440), v = NSMakeRect( 0, 0, 5120, 1415);
        NSRect fl = NSMakeRect( 0, 0, 5120. * 2. / 3., 1415);
        double mitte = NSMidX( fl);   // 1706.67, the seam between the two MPR windows

        check( "1 bottom, on the seam: whole viewer area", zone( NSMakePoint( mitte, 2), s, fl, NO, NO), @"area");
        check( "2 bottom, a little left of the seam: still whole area", zone( NSMakePoint( mitte - 300, 2), s, fl, NO, NO), @"area");
        check( "3 bottom, a little right of the seam: still whole area", zone( NSMakePoint( mitte + 300, 2), s, fl, NO, NO), @"area");
        check( "4 bottom, left third: left half of the area", zone( NSMakePoint( 600, 2), s, fl, NO, NO), @"area-left");
        check( "5 bottom, right part of the area: right half", zone( NSMakePoint( 3000, 2), s, fl, NO, NO), @"area-right");
        check( "6 bottom, under the database third: nothing", zone( NSMakePoint( 4500, 2), s, fl, NO, NO), @"none");
        check( "7 bottom-left corner: left half of the area", zone( NSMakePoint( 0, 0), s, fl, NO, NO), @"area-left");
        check( "8 top: whole screen", zone( NSMakePoint( 2000, 1439), s, fl, NO, NO), @"screen");
        check( "9 left edge: left half of the screen", zone( NSMakePoint( 0, 700), s, fl, NO, NO), @"screen-left");
        check( "10 right edge: right half of the screen", zone( NSMakePoint( 5119, 700), s, fl, NO, NO), @"screen-right");
        check( "11 middle of the screen: nothing", zone( NSMakePoint( 2500, 700), s, fl, NO, NO), @"none");
        check( "12 8 pt above the bottom: nothing", zone( NSMakePoint( mitte, 8), s, fl, NO, NO), @"none");
        // macOS edge tiling on: top, sides and corners stay with macOS, the bottom zones stay ours
        check( "13 macOS tiles: top is not ours", zone( NSMakePoint( 2000, 1439), s, fl, YES, YES), @"none");
        check( "14 macOS tiles: left edge is not ours", zone( NSMakePoint( 0, 700), s, fl, YES, YES), @"none");
        check( "15 macOS tiles: bottom-left corner is its quarter", zone( NSMakePoint( 10, 2), s, fl, YES, YES), @"none");
        check( "16 macOS tiles: bottom middle still the whole area", zone( NSMakePoint( mitte, 2), s, fl, YES, YES), @"area");
        check( "17 macOS tiles: bottom left still the left half", zone( NSMakePoint( 600, 2), s, fl, YES, YES), @"area-left");

        // targets: the halves are exactly what Shift-Cmd-T gives two 3D windows (width / 2)
        check( "18 target whole area", NSStringFromRect( sekhmetEinrastZiel( SekhmetZoneFlaeche, v, fl)), NSStringFromRect( fl));
        NSRect links = fl; links.size.width /= 2.;
        NSRect rechts = links; rechts.origin.x += links.size.width;
        check( "19 target left half = left tile", NSStringFromRect( sekhmetEinrastZiel( SekhmetZoneFlaecheLinks, v, fl)), NSStringFromRect( links));
        check( "20 target right half = right tile", NSStringFromRect( sekhmetEinrastZiel( SekhmetZoneFlaecheRechts, v, fl)), NSStringFromRect( rechts));
        check( "21 target screen = visible frame", NSStringFromRect( sekhmetEinrastZiel( SekhmetZoneBildschirm, v, fl)), NSStringFromRect( v));
        check( "22 target right screen half", NSStringFromRect( sekhmetEinrastZiel( SekhmetZoneBildschirmRechts, v, fl)), @"{{2560, 0}, {2560, 1415}}");
        check( "23 swap partner of the left half", sekhmetEinrastZoneName( sekhmetEinrastGegenueber( SekhmetZoneFlaecheLinks)), @"area-right");
        check( "24 no swap for the whole area", sekhmetEinrastZoneName( sekhmetEinrastGegenueber( SekhmetZoneFlaeche)), @"none");

        // second screen to the right (x 5120..7680), area full: zones relative to that screen
        NSRect s2 = NSMakeRect( 5120, 0, 2560, 1440), fl2 = NSMakeRect( 5120, 0, 2560, 1415);
        check( "25 second screen, bottom middle: its whole area", zone( NSMakePoint( 6400, 1), s2, fl2, NO, NO), @"area");
        check( "26 second screen, bottom left: its left half", zone( NSMakePoint( 5300, 1), s2, fl2, NO, NO), @"area-left");
        check( "27 point on the other screen: nothing", zone( NSMakePoint( 2000, 1), s2, fl2, NO, NO), @"none");
        // small area (13-inch, area full 1470 wide): middle zone at least 80 pt to each side
        NSRect s3 = NSMakeRect( 0, 0, 600, 900), fl3 = NSMakeRect( 0, 0, 600, 875);
        check( "28 narrow area: 75 pt beside the seam still whole area", zone( NSMakePoint( 375, 1), s3, fl3, NO, NO), @"area");
        check( "29 narrow area: 100 pt beside the seam is the half", zone( NSMakePoint( 400, 1), s3, fl3, NO, NO), @"area-right");
        check( "30 equal frames within 2 pt", sekhmetEinrastGleich( NSMakeRect( 0, 0, 100, 100), NSMakeRect( 1.5, 0, 100, 101)) ? @"yes" : @"no", @"yes");

        printf( "\n%d ok, %d failed\n", ok, bad);
    }
    return bad ? 1 : 0;
}
