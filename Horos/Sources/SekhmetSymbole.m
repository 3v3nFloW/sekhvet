/*=========================================================================
 SekhVet — colour toolbar symbols (see SekhmetSymbole.h). Part of the SekhVet fork of Horos, LGPL-3.0.
 MRC (no ARC) like the rest of the project. Coordinates: 32 x 32 points, origin bottom left.
 ============================================================================*/

#import "SekhmetSymbole.h"

static NSColor *rgb( CGFloat r, CGFloat g, CGFloat b) { return [NSColor colorWithSRGBRed: r/255.0 green: g/255.0 blue: b/255.0 alpha: 1]; }
static NSColor *rgba( CGFloat r, CGFloat g, CGFloat b, CGFloat a) { return [NSColor colorWithSRGBRed: r/255.0 green: g/255.0 blue: b/255.0 alpha: a]; }

// Soft drop shadow under a shape: fill it once with shadow, the gradient goes on top.
static void schatten( NSBezierPath *p)
{
    [NSGraphicsContext saveGraphicsState];
    NSShadow *s = [[[NSShadow alloc] init] autorelease];
    [s setShadowOffset: NSMakeSize( 0, -0.8)];
    [s setShadowBlurRadius: 1.4];
    [s setShadowColor: [NSColor colorWithCalibratedWhite: 0 alpha: 0.45]];
    [s set];
    [[NSColor colorWithCalibratedWhite: 0.5 alpha: 1] setFill];
    [p fill];
    [NSGraphicsContext restoreGraphicsState];
}

// Glossy fill: vertical gradient (hell on top, dunkel below), a highlight on the upper half, a darker outline.
static void plastisch( NSBezierPath *p, NSColor *hell, NSColor *dunkel, BOOL mitSchatten)
{
    if( mitSchatten) schatten( p);
    NSGradient *g = [[[NSGradient alloc] initWithStartingColor: hell endingColor: dunkel] autorelease];
    [g drawInBezierPath: p angle: -90];
    NSRect r = [p bounds];
    [NSGraphicsContext saveGraphicsState];
    [p addClip];
    NSBezierPath *glanz = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( NSMinX( r) - r.size.width * 0.25, NSMidY( r) - r.size.height * 0.05,
                                                                              r.size.width * 1.5, r.size.height * 1.1)];
    NSGradient *gg = [[[NSGradient alloc] initWithStartingColor: [NSColor colorWithCalibratedWhite: 1 alpha: 0.55]
                                                    endingColor: [NSColor colorWithCalibratedWhite: 1 alpha: 0.05]] autorelease];
    [gg drawInBezierPath: glanz angle: -90];
    [NSGraphicsContext restoreGraphicsState];
    [[dunkel shadowWithLevel: 0.35] setStroke];
    [p setLineWidth: 0.6];
    [p setLineJoinStyle: NSLineJoinStyleRound];
    [p stroke];
}

// White sheet with page curl at the top right (the Horos "Export"/"Import" sheet).
static void blatt( NSRect r, BOOL zeilen)
{
    CGFloat k = r.size.width * 0.3;
    NSBezierPath *p = [NSBezierPath bezierPath];
    [p moveToPoint: NSMakePoint( NSMinX( r), NSMinY( r))];
    [p lineToPoint: NSMakePoint( NSMaxX( r), NSMinY( r))];
    [p lineToPoint: NSMakePoint( NSMaxX( r), NSMaxY( r) - k)];
    [p lineToPoint: NSMakePoint( NSMaxX( r) - k, NSMaxY( r))];
    [p lineToPoint: NSMakePoint( NSMinX( r), NSMaxY( r))];
    [p closePath];
    schatten( p);
    NSGradient *g = [[[NSGradient alloc] initWithStartingColor: rgb( 255, 255, 255) endingColor: rgb( 226, 228, 232)] autorelease];
    [g drawInBezierPath: p angle: -90];
    [rgb( 150, 154, 160) setStroke];
    [p setLineWidth: 0.5];
    [p stroke];
    NSBezierPath *ecke = [NSBezierPath bezierPath];
    [ecke moveToPoint: NSMakePoint( NSMaxX( r) - k, NSMaxY( r))];
    [ecke lineToPoint: NSMakePoint( NSMaxX( r) - k, NSMaxY( r) - k)];
    [ecke lineToPoint: NSMakePoint( NSMaxX( r), NSMaxY( r) - k)];
    [ecke closePath];
    NSGradient *ge = [[[NSGradient alloc] initWithStartingColor: rgb( 250, 250, 250) endingColor: rgb( 190, 194, 200)] autorelease];
    [ge drawInBezierPath: ecke angle: -45];
    [rgb( 150, 154, 160) setStroke];
    [ecke setLineWidth: 0.5];
    [ecke stroke];
    if( zeilen)
    {
        [rgb( 160, 170, 185) setStroke];
        CGFloat y = NSMaxY( r) - k - 2.2;
        for( int i = 0; y > NSMinY( r) + 2; i++, y -= 2.6)
        {
            NSBezierPath *z = [NSBezierPath bezierPath];
            CGFloat ende = (i % 3 == 2) ? NSMaxX( r) - r.size.width * 0.35 : NSMaxX( r) - 2.2;
            [z moveToPoint: NSMakePoint( NSMinX( r) + 2.2, y)];
            [z lineToPoint: NSMakePoint( ende, y)];
            [z setLineWidth: 0.9];
            [z stroke];
        }
    }
}

// Black glossy mortarboard with a gold tassel; c = centre of the board, b = half its width.
static void doktorhut( NSPoint c, CGFloat b)
{
    CGFloat h = b * 0.42;
    // cap below the board
    NSBezierPath *kappe = [NSBezierPath bezierPath];
    [kappe moveToPoint: NSMakePoint( c.x - b * 0.58, c.y - h * 0.15)];
    [kappe lineToPoint: NSMakePoint( c.x - b * 0.58, c.y - h * 1.35)];
    [kappe curveToPoint: NSMakePoint( c.x + b * 0.58, c.y - h * 1.35) controlPoint1: NSMakePoint( c.x - b * 0.3, c.y - h * 1.95)
          controlPoint2: NSMakePoint( c.x + b * 0.3, c.y - h * 1.95)];
    [kappe lineToPoint: NSMakePoint( c.x + b * 0.58, c.y - h * 0.15)];
    [kappe closePath];
    plastisch( kappe, rgb( 78, 84, 96), rgb( 18, 20, 26), YES);
    // board (rhombus)
    NSBezierPath *brett = [NSBezierPath bezierPath];
    [brett moveToPoint: NSMakePoint( c.x - b, c.y)];
    [brett lineToPoint: NSMakePoint( c.x, c.y + h)];
    [brett lineToPoint: NSMakePoint( c.x + b, c.y)];
    [brett lineToPoint: NSMakePoint( c.x, c.y - h)];
    [brett closePath];
    plastisch( brett, rgb( 96, 104, 120), rgb( 22, 24, 30), YES);
    // tassel: cord from the button to the right corner, hanging down, gold
    NSBezierPath *schnur = [NSBezierPath bezierPath];
    [schnur moveToPoint: c];
    [schnur curveToPoint: NSMakePoint( c.x + b * 0.78, c.y - h * 0.1) controlPoint1: NSMakePoint( c.x + b * 0.4, c.y + h * 0.2)
           controlPoint2: NSMakePoint( c.x + b * 0.7, c.y + h * 0.1)];
    [schnur lineToPoint: NSMakePoint( c.x + b * 0.8, c.y - h * 1.5)];
    [schnur setLineWidth: MAX( 0.9, b * 0.07)];
    [schnur setLineCapStyle: NSLineCapStyleRound];
    [rgb( 214, 160, 30) setStroke];
    [schnur stroke];
    NSBezierPath *quaste = [NSBezierPath bezierPath];
    CGFloat qx = c.x + b * 0.8, qy = c.y - h * 1.5;
    [quaste moveToPoint: NSMakePoint( qx, qy + 0.4)];
    [quaste lineToPoint: NSMakePoint( qx - b * 0.13, qy - h * 0.75)];
    [quaste lineToPoint: NSMakePoint( qx + b * 0.13, qy - h * 0.75)];
    [quaste closePath];
    plastisch( quaste, rgb( 255, 214, 90), rgb( 196, 128, 10), NO);
    NSBezierPath *knopf = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( c.x - b * 0.09, c.y - b * 0.07, b * 0.18, b * 0.14)];
    plastisch( knopf, rgb( 255, 214, 90), rgb( 196, 128, 10), NO);
}

// Magnifying glass: lens centre m, radius r; the handle points to the bottom right.
static void lupe( NSPoint m, CGFloat r)
{
    CGFloat d = r * 0.7071;
    NSBezierPath *griff = [NSBezierPath bezierPath];
    [griff moveToPoint: NSMakePoint( m.x + d * 1.05, m.y - d * 1.05)];
    [griff lineToPoint: NSMakePoint( m.x + d * 2.25, m.y - d * 2.25)];
    [griff setLineWidth: r * 0.55];
    [griff setLineCapStyle: NSLineCapStyleRound];
    [NSGraphicsContext saveGraphicsState];
    NSShadow *s = [[[NSShadow alloc] init] autorelease];
    [s setShadowOffset: NSMakeSize( 0, -0.8)]; [s setShadowBlurRadius: 1.2]; [s setShadowColor: [NSColor colorWithCalibratedWhite: 0 alpha: 0.45]];
    [s set];
    [rgb( 120, 62, 24) setStroke];
    [griff stroke];
    [NSGraphicsContext restoreGraphicsState];
    NSBezierPath *griffGlanz = [NSBezierPath bezierPath];
    [griffGlanz moveToPoint: NSMakePoint( m.x + d * 1.15 - r * 0.08, m.y - d * 1.15 + r * 0.08)];
    [griffGlanz lineToPoint: NSMakePoint( m.x + d * 2.15 - r * 0.08, m.y - d * 2.15 + r * 0.08)];
    [griffGlanz setLineWidth: r * 0.16];
    [griffGlanz setLineCapStyle: NSLineCapStyleRound];
    [rgba( 230, 170, 120, 0.8) setStroke];
    [griffGlanz stroke];
    // rim
    NSBezierPath *rand = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( m.x - r, m.y - r, 2 * r, 2 * r)];
    plastisch( rand, rgb( 236, 238, 242), rgb( 120, 126, 136), YES);
    // glass
    CGFloat ri = r * 0.78;
    NSBezierPath *glas = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( m.x - ri, m.y - ri, 2 * ri, 2 * ri)];
    NSGradient *g = [[[NSGradient alloc] initWithStartingColor: rgba( 210, 238, 255, 0.95) endingColor: rgba( 70, 150, 220, 0.9)] autorelease];
    [g drawInBezierPath: glas relativeCenterPosition: NSMakePoint( -0.35, 0.4)];
    NSBezierPath *funkeln = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( m.x - ri * 0.65, m.y + ri * 0.1, ri * 0.75, ri * 0.5)];
    [[NSColor colorWithCalibratedWhite: 1 alpha: 0.7] setFill];
    [funkeln fill];
}

// Small blue globe (badge for the DICOMweb items).
static void globus( NSPoint m, CGFloat r)
{
    NSBezierPath *k = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( m.x - r, m.y - r, 2 * r, 2 * r)];
    schatten( k);
    NSGradient *g = [[[NSGradient alloc] initWithStartingColor: rgb( 150, 220, 255) endingColor: rgb( 18, 92, 190)] autorelease];
    [g drawInBezierPath: k relativeCenterPosition: NSMakePoint( -0.3, 0.35)];
    [NSGraphicsContext saveGraphicsState];
    [k addClip];
    [[NSColor colorWithCalibratedWhite: 1 alpha: 0.85] setStroke];
    NSBezierPath *l = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( m.x - r * 0.42, m.y - r, r * 0.84, 2 * r)];
    [l setLineWidth: 0.6]; [l stroke];
    NSBezierPath *q = [NSBezierPath bezierPath];
    [q moveToPoint: NSMakePoint( m.x - r, m.y)]; [q lineToPoint: NSMakePoint( m.x + r, m.y)];
    [q moveToPoint: NSMakePoint( m.x, m.y - r)]; [q lineToPoint: NSMakePoint( m.x, m.y + r)];
    [q moveToPoint: NSMakePoint( m.x - r, m.y + r * 0.5)]; [q lineToPoint: NSMakePoint( m.x + r, m.y + r * 0.5)];
    [q moveToPoint: NSMakePoint( m.x - r, m.y - r * 0.5)]; [q lineToPoint: NSMakePoint( m.x + r, m.y - r * 0.5)];
    [q setLineWidth: 0.6]; [q stroke];
    [NSGraphicsContext restoreGraphicsState];
    [rgb( 12, 60, 130) setStroke];
    [k setLineWidth: 0.6];
    [k stroke];
}

static void zeichne( NSString *name)
{
    if( [name isEqualToString: @"teachingcase"])
    {
        // red book with cream pages, mortarboard on top
        NSBezierPath *seiten = [NSBezierPath bezierPathWithRoundedRect: NSMakeRect( 5.5, 3.2, 22, 4.2) xRadius: 1 yRadius: 1];
        plastisch( seiten, rgb( 255, 250, 236), rgb( 214, 204, 180), YES);
        [rgba( 180, 168, 140, 0.9) setStroke];
        for( CGFloat y = 4.2; y < 7; y += 1)
        {
            NSBezierPath *z = [NSBezierPath bezierPath];
            [z moveToPoint: NSMakePoint( 7, y)]; [z lineToPoint: NSMakePoint( 26.5, y)];
            [z setLineWidth: 0.35]; [z stroke];
        }
        NSBezierPath *deckel = [NSBezierPath bezierPathWithRoundedRect: NSMakeRect( 4, 6.6, 24.5, 6.4) xRadius: 1.4 yRadius: 1.4];
        plastisch( deckel, rgb( 236, 84, 72), rgb( 150, 22, 22), YES);
        NSBezierPath *band = [NSBezierPath bezierPathWithRect: NSMakeRect( 7, 6.6, 2.2, 6.4)];
        [rgba( 255, 214, 90, 0.95) setFill];
        [band fill];
        doktorhut( NSMakePoint( 16, 21.5), 13);
    }
    else if( [name isEqualToString: @"teachingcasebrowser"])
    {
        doktorhut( NSMakePoint( 13.5, 23), 11.5);
        lupe( NSMakePoint( 18.5, 12.5), 7.2);
    }
    else if( [name isEqualToString: @"dicomexport"])
    {
        // blue folder, a sheet in it, a yellow name tag in front (own file names)
        NSBezierPath *hinten = [NSBezierPath bezierPath];
        [hinten moveToPoint: NSMakePoint( 2.5, 4)];
        [hinten lineToPoint: NSMakePoint( 2.5, 25)];
        [hinten lineToPoint: NSMakePoint( 11, 25)];
        [hinten lineToPoint: NSMakePoint( 13, 22.5)];
        [hinten lineToPoint: NSMakePoint( 29.5, 22.5)];
        [hinten lineToPoint: NSMakePoint( 29.5, 4)];
        [hinten closePath];
        plastisch( hinten, rgb( 120, 190, 245), rgb( 40, 112, 200), YES);
        blatt( NSMakeRect( 7, 11, 18, 15), YES);
        NSBezierPath *vorne = [NSBezierPath bezierPathWithRoundedRect: NSMakeRect( 2.5, 4, 27, 15) xRadius: 1.2 yRadius: 1.2];
        plastisch( vorne, rgb( 130, 200, 250), rgb( 36, 106, 196), YES);
        NSBezierPath *etikett = [NSBezierPath bezierPathWithRoundedRect: NSMakeRect( 8, 7.5, 16, 6.5) xRadius: 1.6 yRadius: 1.6];
        plastisch( etikett, rgb( 255, 236, 140), rgb( 236, 170, 30), YES);
        NSDictionary *a = @{ NSFontAttributeName: [NSFont boldSystemFontOfSize: 5.2], NSForegroundColorAttributeName: rgb( 90, 60, 10) };
        NSString *t = @"DCM";
        NSSize ts = [t sizeWithAttributes: a];
        [t drawAtPoint: NSMakePoint( 16 - ts.width / 2, 10.75 - ts.height / 2) withAttributes: a];
    }
    else if( [name isEqualToString: @"sendreport"])
    {
        // report sheet with a red PDF band, blue paper plane flying off
        blatt( NSMakeRect( 3, 2.5, 17, 23), YES);
        NSBezierPath *pdf = [NSBezierPath bezierPathWithRoundedRect: NSMakeRect( 1.5, 5, 13, 6) xRadius: 1 yRadius: 1];
        plastisch( pdf, rgb( 240, 80, 70), rgb( 170, 20, 20), YES);
        NSDictionary *a = @{ NSFontAttributeName: [NSFont boldSystemFontOfSize: 4.6], NSForegroundColorAttributeName: [NSColor whiteColor] };
        NSSize ts = [@"PDF" sizeWithAttributes: a];
        [@"PDF" drawAtPoint: NSMakePoint( 8 - ts.width / 2, 8 - ts.height / 2) withAttributes: a];
        NSBezierPath *flieger = [NSBezierPath bezierPath];
        [flieger moveToPoint: NSMakePoint( 30.5, 28)];
        [flieger lineToPoint: NSMakePoint( 13.5, 19.5)];
        [flieger lineToPoint: NSMakePoint( 19.5, 17.2)];
        [flieger lineToPoint: NSMakePoint( 21.5, 11.5)];
        [flieger closePath];
        plastisch( flieger, rgb( 120, 196, 255), rgb( 22, 96, 196), YES);
        NSBezierPath *falz = [NSBezierPath bezierPath];
        [falz moveToPoint: NSMakePoint( 30.5, 28)];
        [falz lineToPoint: NSMakePoint( 19.5, 17.2)];
        [falz setLineWidth: 0.7];
        [rgba( 10, 60, 140, 0.9) setStroke];
        [falz stroke];
    }
    else if( [name isEqualToString: @"billing"]) // Paket FS: invoice sheet with a stack of gold coins in front
    {
        blatt( NSMakeRect( 3, 6, 19, 23), YES);
        for( int i = 0; i < 3; i++)
        {
            CGFloat y = 2.2 + i * 3.3, x = 13.5, b = 16.5, h = 6.2;
            // the coin's edge: a band from the lower half ellipse up by the coin's thickness
            NSBezierPath *rand = [NSBezierPath bezierPath];
            [rand appendBezierPathWithOvalInRect: NSMakeRect( x, y, b, h)];
            [rand appendBezierPathWithRect: NSMakeRect( x, y + h / 2, b, 2.6)];
            [rand appendBezierPathWithOvalInRect: NSMakeRect( x, y + 2.6, b, h)];
            [rand setWindingRule: NSWindingRuleNonZero];
            plastisch( rand, rgb( 214, 150, 20), rgb( 150, 92, 8), YES);
            NSBezierPath *flaeche = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( x, y + 2.6, b, h)];
            plastisch( flaeche, rgb( 255, 228, 110), rgb( 226, 160, 24), NO);
            if( i == 2)
            {
                NSBezierPath *ring = [NSBezierPath bezierPathWithOvalInRect: NSMakeRect( x + 2.6, y + 3.5, b - 5.2, h - 1.8)];
                [ring setLineWidth: 0.7];
                [rgba( 170, 110, 10, 0.9) setStroke];
                [ring stroke];
            }
        }
    }
    else if( [name isEqualToString: @"dicomweb"] || [name isEqualToString: @"dicomwebsend"])
    {
        NSImage *basis = [NSImage imageNamed: [name isEqualToString: @"dicomweb"] ? @"QueryRetrieve.pdf" : @"Send.pdf"];
        [basis drawInRect: NSMakeRect( 0, 0, 32, 32) fromRect: NSZeroRect operation: NSCompositingOperationSourceOver fraction: 1];
        globus( NSMakePoint( 24.5, 7.5), 6.2);
    }
}

@implementation SekhmetSymbole

+ (NSArray*) namen
{
    return @[ @"teachingcase", @"teachingcasebrowser", @"dicomexport", @"sendreport", @"dicomweb", @"dicomwebsend", @"billing"];
}

+ (NSImage*) symbol:(NSString*) name
{
    static NSMutableDictionary *ablage = nil;
    if( name == nil || [[self namen] containsObject: name] == NO) return nil;
    if( ablage == nil) ablage = [[NSMutableDictionary alloc] init];
    NSImage *i = [ablage objectForKey: name];
    if( i) return i;
    NSString *n = [[name copy] autorelease];
    i = [NSImage imageWithSize: NSMakeSize( 32, 32) flipped: NO drawingHandler: ^BOOL( NSRect r) { zeichne( n); return YES; }];
    [i setAccessibilityDescription: name];
    [ablage setObject: i forKey: name];
    return i;
}

@end
