// Teil des SekhVet-Forks von Horos, LGPL-3.0.
// SekhVet Paket FX (05.12.2026): snap zones when an MPR/3D window is dragged to the screen edge, like Magnet,
// for Macs without such an app (owner: "es muss optional bleiben, falls Radiologen schon eine entsprechende App haben").
//
// Bottom edge, inside the viewer area (Vet Tools > Display, e.g. "Left 2/3"):
//   middle (with some room around the seam of Double MPR)  -> the whole viewer area
//   left / right of it                                     -> left / right half of the area = the Double MPR places
// Top edge -> the whole screen; left / right edge -> half of the screen.
// Top and sides are left to macOS when its own edge tiling is on (macOS 15+), the corners then too (macOS quarters).
//
// Pure geometry, no AppKit state: the unit test SekhVet/test/einrasten-test.m checks it without the app.

#ifndef SEKHMET_EINRASTEN_H
#define SEKHMET_EINRASTEN_H

#import <Foundation/Foundation.h>

typedef NS_ENUM( NSInteger, SekhmetEinrastZone)
{
    SekhmetZoneKeine = 0,
    SekhmetZoneFlaeche = 1,           // bottom middle: whole viewer area
    SekhmetZoneFlaecheLinks = 2,      // bottom left: left half of the viewer area
    SekhmetZoneFlaecheRechts = 3,     // bottom right: right half of the viewer area
    SekhmetZoneBildschirm = 4,        // top: whole screen (visible frame)
    SekhmetZoneBildschirmLinks = 5,   // left edge: left half of the screen
    SekhmetZoneBildschirmRechts = 6   // right edge: right half of the screen
};

#define SEKHMET_EINRAST_RAND 6.        // pt from the screen edge that count as "at the edge"
#define SEKHMET_EINRAST_ECKE 60.       // pt from a side that macOS keeps for its corner quarters
#define SEKHMET_EINRAST_MITTE 0.12     // half width of the middle zone, as part of the viewer area width ...
#define SEKHMET_EINRAST_MITTE_MIN 80.  // ... but at least this many pt to each side of the seam

static inline NSString *sekhmetEinrastZoneName( SekhmetEinrastZone z)
{
    switch( z)
    {
        case SekhmetZoneFlaeche:          return @"area";
        case SekhmetZoneFlaecheLinks:     return @"area-left";
        case SekhmetZoneFlaecheRechts:    return @"area-right";
        case SekhmetZoneBildschirm:       return @"screen";
        case SekhmetZoneBildschirmLinks:  return @"screen-left";
        case SekhmetZoneBildschirmRechts: return @"screen-right";
        default:                          return @"none";
    }
}

// m = mouse in screen coordinates, schirm = frame of the screen under the mouse, flaeche = viewer area on that screen
// (usefullRectForScreen:showFloatingWindows:NO). macOSOben / macOSSeiten: macOS edge tiling owns the top / the sides.
static inline SekhmetEinrastZone sekhmetEinrastZone( NSPoint m, NSRect schirm, NSRect flaeche, BOOL macOSOben, BOOL macOSSeiten)
{
    if( NSIsEmptyRect( schirm) || NSIsEmptyRect( flaeche)) return SekhmetZoneKeine;
    if( m.x < NSMinX( schirm) - 1 || m.x > NSMaxX( schirm) + 1 || m.y < NSMinY( schirm) - 1 || m.y > NSMaxY( schirm) + 1) return SekhmetZoneKeine;

    BOOL unten = m.y <= NSMinY( schirm) + SEKHMET_EINRAST_RAND;
    BOOL oben = m.y >= NSMaxY( schirm) - SEKHMET_EINRAST_RAND;
    BOOL links = m.x <= NSMinX( schirm) + SEKHMET_EINRAST_RAND;
    BOOL rechts = m.x >= NSMaxX( schirm) - SEKHMET_EINRAST_RAND;

    if( unten)
    {
        // macOS edge tiling: a corner is its quarter, not ours
        if( macOSSeiten && ( m.x <= NSMinX( schirm) + SEKHMET_EINRAST_ECKE || m.x >= NSMaxX( schirm) - SEKHMET_EINRAST_ECKE)) return SekhmetZoneKeine;
        // the bottom zones belong to the viewer area; under the database part of the screen there is none
        if( m.x < NSMinX( flaeche) - SEKHMET_EINRAST_RAND || m.x > NSMaxX( flaeche) + SEKHMET_EINRAST_RAND) return SekhmetZoneKeine;
        double halb = MAX( SEKHMET_EINRAST_MITTE_MIN, flaeche.size.width * SEKHMET_EINRAST_MITTE);
        if( fabs( m.x - NSMidX( flaeche)) <= halb) return SekhmetZoneFlaeche;
        return m.x < NSMidX( flaeche) ? SekhmetZoneFlaecheLinks : SekhmetZoneFlaecheRechts;
    }
    if( oben) return macOSOben ? SekhmetZoneKeine : SekhmetZoneBildschirm;
    if( links) return macOSSeiten ? SekhmetZoneKeine : SekhmetZoneBildschirmLinks;
    if( rechts) return macOSSeiten ? SekhmetZoneKeine : SekhmetZoneBildschirmRechts;
    return SekhmetZoneKeine;
}

// sichtbar = visibleFrame of the screen (without menu bar and Dock); the halves of the area are exactly what the
// tiling gives two 3D windows on one screen (frame.size.width /= 2), so a snapped window and Shift-Cmd-T agree.
static inline NSRect sekhmetEinrastZiel( SekhmetEinrastZone z, NSRect sichtbar, NSRect flaeche)
{
    NSRect r = NSZeroRect;
    switch( z)
    {
        case SekhmetZoneFlaeche:          r = flaeche; break;
        case SekhmetZoneFlaecheLinks:     r = flaeche; r.size.width /= 2.; break;
        case SekhmetZoneFlaecheRechts:    r = flaeche; r.size.width /= 2.; r.origin.x += r.size.width; break;
        case SekhmetZoneBildschirm:       r = sichtbar; break;
        case SekhmetZoneBildschirmLinks:  r = sichtbar; r.size.width /= 2.; break;
        case SekhmetZoneBildschirmRechts: r = sichtbar; r.size.width /= 2.; r.origin.x += r.size.width; break;
        default: break;
    }
    return r;
}

// the other half for a swap: dropping onto the place of the other MPR window sends that one to the free half
static inline SekhmetEinrastZone sekhmetEinrastGegenueber( SekhmetEinrastZone z)
{
    switch( z)
    {
        case SekhmetZoneFlaecheLinks:     return SekhmetZoneFlaecheRechts;
        case SekhmetZoneFlaecheRechts:    return SekhmetZoneFlaecheLinks;
        case SekhmetZoneBildschirmLinks:  return SekhmetZoneBildschirmRechts;
        case SekhmetZoneBildschirmRechts: return SekhmetZoneBildschirmLinks;
        default:                          return SekhmetZoneKeine;
    }
}

static inline BOOL sekhmetEinrastGleich( NSRect a, NSRect b)
{
    return fabs( NSMinX( a) - NSMinX( b)) <= 2 && fabs( NSMinY( a) - NSMinY( b)) <= 2 && fabs( a.size.width - b.size.width) <= 2 && fabs( a.size.height - b.size.height) <= 2;
}

#endif
