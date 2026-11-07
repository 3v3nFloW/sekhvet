/*=========================================================================
 MPRController (SekhVet) — Umsetzung.
 Teil des SekhVet-Forks von Horos, LGPL-3.0.

 Stufe 6c des Reviews vom 12.09.2026: Diese Methoden standen bis zum
 14.09.2026 mitten in MPRController.m — zusammen rund 450 Zeilen fremder Code in
 Horos-eigenen Dateien. Als Kategorie stehen sie jetzt fuer sich; in
 MPRController.m bleiben nur die Haken, die sie rufen, und die
 Instanzvariablen (die kann eine Kategorie nicht tragen).
 ============================================================================*/

#import "SekhmetMPRKategorie.h"
#import "MPRDCMView.h"
#import "VRView.h"
#import "DCMPix.h"
#import "DCMView.h"
#import "ViewerController.h"
#import "Point3D.h"
#import "Camera.h"
#import "SekhmetOrientation.h"
#import "SekhmetSpine.h"
#import "SekhmetDisplayPanel.h"
#import "SekhmetTesthaken.h"   // SekhVet Paket EL: Versatz-Test
#import <objc/runtime.h>       // SekhVet Paket EL: Merkstand je Fenster

// In MPRController.m nicht oeffentlich deklariert, aber vorhanden.
@interface MPRController (SekhVetHorosPrivat)
- (void) delayedFullLODRendering:(id) sender;
@end

NSString* const SekhmetMPRDidChangeNotification = @"SekhmetMPRDidChangeNotification";
NSString* const SekhmetMPRWLWWDidChangeNotification = @"SekhmetMPRWLWWDidChangeNotification"; // SekhVet Paket EC
NSString* const SekhmetMPRLayoutDidChangeNotification = @"SekhmetMPRLayoutDidChangeNotification"; // SekhVet Paket EH
BOOL SekhmetMPRSyncing = NO;

// SekhVet Paket EL: MPR-Sync mit Versatz. 0 = absoluter Gleichlauf (oder aus); sonst die Runde, in der die
// beteiligten Fenster ihre Lage gemerkt haben (nur Fenster mit einem Merkstand dieser Runde koppeln).
static NSInteger SekhmetMPROffsetGeneration = 0;
static NSInteger SekhmetMPROffsetCounter = 0;
static char SekhmetELPoseKey;   // Merkstand je Fenster als Associated Object (eine Kategorie traegt keine Instanzvariablen)

// Lage eines MPR-Fensters in mm im Patientenraum (Weltkoordinaten / factor), dazu sein Achsenkreuz:
// M spaltenweise e0 e1 e2 = Normale Ansicht 1, Normale Ansicht 2 (orthogonalisiert), e0 x e1; C = Kameraposition
// von Ansicht 1 = Fadenkreuzpunkt (Horos legt alle drei Positionen dorthin, computeCrossReferenceLines:).
typedef struct { double P[3], F[3], U[3], nearC, farC, scale, amp, roll; } SekhmetELView;
typedef struct { NSInteger gen; double M[9], C[3]; SekhmetELView v[3]; } SekhmetELPose;

// 3x3 spaltenweise: M[ spalte*3 + zeile]
static double elDot( const double a[3], const double b[3]) { return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]; }
static void elCross( const double a[3], const double b[3], double o[3]) { double t[3] = { a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0] }; memcpy( o, t, sizeof t); }
static double elNormalize( double v[3]) { double l = sqrt( elDot( v, v)); if( l > 0) { v[0] /= l; v[1] /= l; v[2] /= l; } return l; }
static void elMulV( const double M[9], const double v[3], double o[3]) // o = M v
{
    double t[3]; for( int r = 0; r < 3; r++) t[r] = M[r]*v[0] + M[3+r]*v[1] + M[6+r]*v[2];
    memcpy( o, t, sizeof t);
}
static void elMulTV( const double M[9], const double v[3], double o[3]) // o = M^T v
{
    double t[3]; for( int c = 0; c < 3; c++) t[c] = M[c*3]*v[0] + M[c*3+1]*v[1] + M[c*3+2]*v[2];
    memcpy( o, t, sizeof t);
}
static void elRotate( const double v[3], const double axis[3], double ang, double o[3]) // Rodrigues, axis normiert
{
    double k[3], c = cos( ang), s = sin( ang), d = elDot( axis, v);
    elCross( axis, v, k);
    for( int i = 0; i < 3; i++) o[i] = v[i]*c + k[i]*s + axis[i]*d*(1-c);
}
static BOOL elFinite( const double *v, int n) { for( int i = 0; i < n; i++) if( !isfinite( v[i])) return NO; return YES; }

// Lage eines Fensters lesen. NO = keine Kamera, Ansichten parallel oder nicht endlich (dann wird nicht gekoppelt).
static BOOL sekhmetELRead( MPRController *c, SekhmetELPose *p)
{
    float f = [[[c sekhmetView: 0] vrView] factor];
    if( !(f > 0)) return NO;
    double n[3][3];
    for( int i = 0; i < 3; i++)
    {
        MPRDCMView *v = [c sekhmetView: i];
        Camera *cam = v.camera;
        if( cam == nil || cam.position == nil || cam.focalPoint == nil || cam.viewUp == nil) return NO;
        SekhmetELView *w = &p->v[i];
        w->P[0] = cam.position.x / f; w->P[1] = cam.position.y / f; w->P[2] = cam.position.z / f;
        w->F[0] = cam.focalPoint.x / f; w->F[1] = cam.focalPoint.y / f; w->F[2] = cam.focalPoint.z / f;
        w->U[0] = cam.viewUp.x; w->U[1] = cam.viewUp.y; w->U[2] = cam.viewUp.z;
        w->nearC = cam.clippingRangeNear / f; w->farC = cam.clippingRangeFar / f;
        w->scale = cam.parallelScale / f; w->amp = v.angleMPR; w->roll = cam.rollAngle;
        for( int k = 0; k < 3; k++) n[i][k] = w->F[k] - w->P[k];
        if( !(elNormalize( n[i]) > 0) || !(elNormalize( w->U) > 0)) return NO;
        if( !elFinite( w->P, 3) || !elFinite( w->F, 3) || !elFinite( w->U, 3) || !isfinite( w->scale) || !isfinite( w->amp)) return NO;
    }
    double e0[3] = { n[0][0], n[0][1], n[0][2] }, e1[3], e2[3];
    double d = elDot( n[1], e0);
    for( int k = 0; k < 3; k++) e1[k] = n[1][k] - d*e0[k];
    if( elNormalize( e1) < 0.1) return NO;   // Ansicht 1 und 2 (fast) parallel: kein Achsenkreuz
    elCross( e0, e1, e2);
    memcpy( p->M, e0, sizeof e0); memcpy( p->M + 3, e1, sizeof e1); memcpy( p->M + 6, e2, sizeof e2);
    memcpy( p->C, p->v[0].P, sizeof p->C);
    return YES;
}

// Neue Lage von Fenster A, wenn Fenster B von seinem Merkstand b0 nach b gegangen ist (a0 = Merkstand von A).
// Die Bewegung von B wird in B's eigenem Achsenkreuz gelesen und in A's Achsenkreuz wiederholt:
//   Drehung   M_A = M_A0 (M_B0^T M_B),  also Q = M_A0 M_B0^T M_B M_A0^T fuer jeden Vektor von A
//   Fadenkreuz C_A = C_A0 + M_A0 M_B0^T (C_B - C_B0)
// Je Ansicht dazu, was B innerhalb der Ansicht geaendert hat: Verschiebung gegenueber dem Fadenkreuz, Drehung in der
// Ebene (Aufwaertsvektor), Zoom (Faktor), Schichtdicke, Fadenkreuzwinkel angleMPR (Differenz). Spiegelung, Rotation
// der Anzeige und WL/WW bleiben, wie A sie hat. Die Abbildung ist symmetrisch: sendet A, folgt B nach derselben Regel.
static BOOL sekhmetELCompose( const SekhmetELPose *a0, const SekhmetELPose *b0, const SekhmetELPose *b, SekhmetELView out[3])
{
    double D[9], Q[9], T[9];
    // D = M_B0^T M_B (Bewegung von B im eigenen Achsenkreuz)
    for( int c = 0; c < 3; c++) elMulTV( b0->M, b->M + c*3, D + c*3);
    // Q = M_A0 D M_A0^T: zuerst T = D M_A0^T (Spalte c = D * Zeile c von M_A0), dann Q = M_A0 T
    for( int c = 0; c < 3; c++)
    {
        double row[3] = { a0->M[c], a0->M[3+c], a0->M[6+c] };
        elMulV( D, row, T + c*3);
    }
    for( int c = 0; c < 3; c++) elMulV( a0->M, T + c*3, Q + c*3);

    double dC[3], tmp[3], CA[3];
    for( int k = 0; k < 3; k++) dC[k] = b->C[k] - b0->C[k];
    elMulTV( b0->M, dC, tmp); elMulV( a0->M, tmp, dC);
    for( int k = 0; k < 3; k++) CA[k] = a0->C[k] + dC[k];

    for( int i = 0; i < 3; i++)
    {
        const SekhmetELView *va0 = &a0->v[i], *vb0 = &b0->v[i], *vb = &b->v[i];
        SekhmetELView *o = &out[i];
        // B's Punkt in B's Merkstand zurueckgerechnet: H_B^-1(y) = C_B0 + M_B0 M_B^T (y - C_B)
        double y[3], back[3], dl[3], x[3];
        for( int k = 0; k < 3; k++) y[k] = vb->P[k] - b->C[k];
        elMulTV( b->M, y, tmp); elMulV( b0->M, tmp, back);
        for( int k = 0; k < 3; k++) back[k] = back[k] + b0->C[k] - vb0->P[k];   // Aenderung innerhalb der Ansicht, Welt von B0
        elMulTV( b0->M, back, dl); elMulV( a0->M, dl, x);                         // ... in die Welt von A0
        for( int k = 0; k < 3; k++) x[k] = va0->P[k] + x[k] - a0->C[k];
        elMulV( Q, x, x);
        for( int k = 0; k < 3; k++) o->P[k] = CA[k] + x[k];                        // H_A
        // Blickrichtung: die von A0, mitgedreht
        double dir[3] = { va0->F[0]-va0->P[0], va0->F[1]-va0->P[1], va0->F[2]-va0->P[2] }, dirA[3];
        elMulV( Q, dir, dirA);
        for( int k = 0; k < 3; k++) o->F[k] = o->P[k] + dirA[k];
        // Drehung in der Ebene: Winkel von U_B0 nach (U_B zurueckgerechnet) um die Normale von B0, auf U_A0 anwenden
        double nB0[3] = { vb0->F[0]-vb0->P[0], vb0->F[1]-vb0->P[1], vb0->F[2]-vb0->P[2] }, nA0[3] = { dir[0], dir[1], dir[2] };
        if( !(elNormalize( nB0) > 0) || !(elNormalize( nA0) > 0)) return NO;
        double ub[3], u0[3], cr[3], ua[3];
        elMulTV( b->M, vb->U, tmp); elMulV( b0->M, tmp, ub);
        double p0 = elDot( vb0->U, nB0), p1 = elDot( ub, nB0);
        for( int k = 0; k < 3; k++) { u0[k] = vb0->U[k] - p0*nB0[k]; ub[k] -= p1*nB0[k]; }
        double psi = 0;
        if( elNormalize( u0) > 1e-6 && elNormalize( ub) > 1e-6) { elCross( u0, ub, cr); psi = atan2( elDot( nB0, cr), elDot( u0, ub)); }
        elRotate( va0->U, nA0, psi, ua);
        elMulV( Q, ua, o->U);
        if( elNormalize( o->U) <= 0) return NO;
        o->scale = vb0->scale > 0 ? va0->scale * (vb->scale / vb0->scale) : va0->scale;
        o->nearC = va0->nearC + (vb->nearC - vb0->nearC);
        o->farC = va0->farC + (vb->farC - vb0->farC);
        o->amp = va0->amp + (vb->amp - vb0->amp);
        o->roll = va0->roll + (vb->roll - vb0->roll);
        if( !elFinite( o->P, 3) || !elFinite( o->F, 3) || !elFinite( o->U, 3) || !isfinite( o->scale) || !(o->scale > 0)) return NO;
    }
    return YES;
}

@interface MPRController (SekhVetEL)
- (BOOL) sekhmetOffsetPose:(SekhmetELPose*) p;   // NO = dieses Fenster gehoert nicht zur laufenden Versatz-Runde
- (BOOL) sekhmetTakeOffsetSnapshot:(NSInteger) gen;
- (NSArray*) sekhmetOffsetGroup;
- (void) sekhmetStartOffsetSync;
- (void) sekhmetApplyOffsetFrom:(const SekhmetELPose*) b withSnapshot:(const SekhmetELPose*) b0 ownSnapshot:(const SekhmetELPose*) a0;
+ (void) sekhmetRetakeOffsetSnapshots;
@end

@implementation MPRController (SekhVet)

// ---- Sekhmet: Faltung im MPR, Gleichlauf, Kachelung ----
- (DCMPix*) sekhmetFirstPix
{
    if( pixList[ 0].count) return [pixList[ 0] objectAtIndex: 0];
    return nil;
}

- (MPRDCMView*) sekhmetView:(int) i
{
    if( i == 0) return mprView1;
    if( i == 1) return mprView2;
    return mprView3;
}

- (void) sekhmetApplyConvolutionToPix:(DCMPix*) pix
{
    if( pix == nil) return;
    NSDictionary *aConv = sekhmetConvName ? [[[NSUserDefaults standardUserDefaults] dictionaryForKey: @"Convolution"] objectForKey: sekhmetConvName] : nil;
    if( aConv == nil)
    {
        [pix setConvolutionKernel: nil :0 :0];
        return;
    }
    float vals[ 25];
    short size = [[aConv objectForKey: @"Size"] intValue];
    if( size != 3 && size != 5) return;
    NSArray *m = [aConv objectForKey: @"Matrix"];
    if( m.count < size*size) return;
    for( int i = 0; i < size*size; i++) vals[ i] = [[m objectAtIndex: i] floatValue];
    float norm = [[aConv objectForKey: @"Normalization"] floatValue];
    if( norm == 0) norm = 1;
    [pix setConvolutionKernel: vals :size :norm];
}

- (IBAction) sekhmetConvChanged:(id) sender
{
    NSString *name = [[sender selectedItem] title];
    [sekhmetConvName release];
    sekhmetConvName = ([sender indexOfSelectedItem] == 0) ? nil : [name retain];
    // updateViewMPR rendert mit der Kamera, die gerade in der gemeinsamen VRView steht: ohne restoreCamera bekaemen
    // Ansicht 2 und 3 die Kamera von Ansicht 1 (gemeldet: "neue Orientierung der Viewports" nach Filterwechsel)
    [mprView1 restoreCamera]; [mprView1 updateViewMPR];
    [mprView2 restoreCamera]; [mprView2 updateViewMPR];
    [mprView3 restoreCamera]; [mprView3 updateViewMPR];
}

- (IBAction) sekhmetSpineTool:(id) sender
{
    [[SekhmetSpine shared] toggleWithWindowController: self];
}

- (void) sekhmetApplyHangingProtocol
{
    if( windowWillClose) return;
    [SekhmetOrientation applyToMPR: self];   // SekhVet Paket CS: writes its result into the window title (review finding 3)
    if( [self sekhmetRestoreViewState]) // SekhVet Paket AH: zuletzt gerade gerichtete Lage dieser Serie (gleiches Preset) wieder herstellen
    {
        // SekhVet Paket CS: the remembered state replaces whatever applyToMPR reached, so a "not applied" note from
        // above no longer describes the window. The state was saved under this protocol with these rules.
        NSInteger preset = [SekhmetOrientation presetForMPR: self];
        [SekhmetOrientation setBadge: preset == SekhmetPresetOff ? nil : [NSString stringWithFormat: @"HP: %@", [SekhmetOrientation nameForPreset: preset]]
                     inTitleOfWindow: [self window]];
    }
    sekhmetHPApplied = YES; // SekhVet Paket O: ab jetzt darf dieses Fenster seinen Stand senden
    // Gleichlauf an: ein bereits offenes MPR derselben Studie gibt seinen Stand vor, damit nicht zwei Fenster mit verschiedener Lage starten
    // SekhVet Paket EL: nicht im Versatz-Modus - ein spaeter geoeffnetes Fenster bleibt dort frei, bis man erneut mit Versatz koppelt
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey] && SekhmetMPROffsetGeneration == 0)
    {
        for( NSWindow *w in [NSApp orderedWindows])
        {
            id wc = [w windowController];
            if( wc != self && [wc isKindOfClass: [MPRController class]] && [(MPRController*) wc windowWillClose] == NO && [(MPRController*) wc sekhmetHPApplied]) // Paket O: nur ein Fenster mit HP gibt vor
            {
                DCMPix *sp = [(MPRController*) wc sekhmetFirstPix], *mp = [self sekhmetFirstPix];
                if( sp && mp && [[self sekhmetFoRForPix: sp] isEqualToString: [self sekhmetFoRForPix: mp]]) { [(MPRController*) wc sekhmetBroadcastSync]; break; }
            }
        }
    }
    // SekhVet Paket EC: WL/WW-Gleichlauf an: ein offenes MPR derselben Modalitaet gibt das Fenster vor
    sekhmetLastWL = [mprView1 curWL]; sekhmetLastWW = [mprView1 curWW];   // eigener Stand gilt als bekannt: erstes Messen/Scrollen sendet nichts
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncWLWWKey])
    {
        for( NSWindow *w in [NSApp orderedWindows])
        {
            id wc = [w windowController];
            if( wc != self && [wc isKindOfClass: [MPRController class]] && [(MPRController*) wc windowWillClose] == NO && [(MPRController*) wc sekhmetHPApplied]
               && [self sekhmetTakeWLWWFrom: (MPRController*) wc]) break;
        }
    }
    // SekhVet Paket EH: Ansichtsgroessen-Gleichlauf an: ein offenes MPR gibt die Teiler vor
    sekhmetLastLayoutH = [self sekhmetLayoutFraction: horizontalSplit]; sekhmetLastLayoutV = [self sekhmetLayoutFraction: verticalSplit];
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncLayoutKey])
    {
        for( NSWindow *w in [NSApp orderedWindows])
        {
            id wc = [w windowController];
            if( wc != self && [wc isKindOfClass: [MPRController class]] && [(MPRController*) wc windowWillClose] == NO && [(MPRController*) wc sekhmetHPApplied]
               && [self sekhmetTakeLayoutFrom: (MPRController*) wc]) break;
        }
    }
}

// SekhVet Paket CS (review finding 4): the protocol was applied while a view was zoomed by double-click, so the two
// collapsed views could not be set. MPRDCMView calls this when the three views are back (second pass after un-zoom).
- (void) sekhmetApplyPendingHangingProtocol
{
    if( windowWillClose || self.sekhmetHPPending == NO || self.sekhmetFrameZoomed) return;
    self.sekhmetHPPending = NO;
    BOOL was = SekhmetMPRSyncing;
    SekhmetMPRSyncing = YES;   // like a protocol change: no sync message while the planes are laid out
    @try { [SekhmetOrientation applyToMPR: self straighten: YES]; }
    @catch (NSException *e) { NSLog( @"SekhVet Hanging Protocol MPR after un-zoom: %@", e); }
    @finally { SekhmetMPRSyncing = was; }
    [self sekhmetSettleAfterHP];
}

// SekhVet Paket CS (dead code): this was a copy of +updatePresetToolbarItemInWindow:viewer:.
- (void) sekhmetPresetDidChange:(NSNotification*) n
{
    [SekhmetOrientation updatePresetToolbarItemInWindow: [self window] viewer: [self viewer]];
}

- (IBAction) sekhmetPresetChanged:(id) sender
{
    [SekhmetOrientation presetPopupChanged: sender viewer: [self viewer]];   // 2D-Viewer und alle MPR-Fenster der Studie, inkl. diesem
}

// SekhVet Paket CS (review finding 18): the switch is global, so every open MPR window and the Display panel follow -
// the notification is posted here and by the panel's checkbox; before, only the clicked toolbar item changed.
- (IBAction) sekhmetToggleSync:(id) sender
{
    // SekhVet Paket EL: Option-Klick = mit Versatz koppeln (jedes Fenster behaelt seine jetzige Lage)
    NSEvent *ev = [NSApp currentEvent];
    [self sekhmetToggleSyncWithOffset: ev != nil && ([ev modifierFlags] & NSEventModifierFlagOption) != 0];
}

- (void) sekhmetToggleSyncWithOffset:(BOOL) offset // SekhVet Paket EL
{
    if( offset) { [self sekhmetStartOffsetSync]; return; }
    BOOL on = ![[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey];
    if( SekhmetMPROffsetGeneration) on = NO;   // Paket EL: ein normaler Klick beendet die Versatz-Kopplung (aus), der naechste koppelt absolut
    [[NSUserDefaults standardUserDefaults] setBool: on forKey: SekhmetMPRSyncKey];
    [[NSNotificationCenter defaultCenter] postNotificationName: SekhmetMPRSyncSettingDidChangeNotification object: self];
    if( on)
    {
        // SekhVet Paket EL (Fund im Test): stand dieses Fenster noch auf seinem zuletzt empfangenen Stand, hielt die
        // Echo-Sperre (Paket R) das Einschalten fuer ein Echo und schickte nichts - das andere Fenster blieb verschoben.
        [sekhmetLastSyncFingerprint release]; sekhmetLastSyncFingerprint = nil;
        [self sekhmetScheduleSyncBroadcast];
    }
}

- (void) sekhmetSyncSettingDidChange:(NSNotification*) n
{
    // SekhVet Paket EL: jede Aenderung ausser dem Start der Versatz-Kopplung (Toolbar-Klick, Haken in Vet Tools > Display)
    // beendet den Versatz-Modus; danach gilt wieder der absolute Gleichlauf, sofern der Schalter an ist.
    if( [[n userInfo] objectForKey: @"offset"] == nil) SekhmetMPROffsetGeneration = 0;
    BOOL on = [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey];
    BOOL offset = on && [self sekhmetOffsetPose: NULL];
    for( NSToolbarItem *item in [[[self window] toolbar] items])
        if( [[item itemIdentifier] isEqualToString: @"SekhmetMPRSync"])
        {
            [item setImage: [NSImage imageNamed: on ? @"SyncLock.pdf" : @"Sync.pdf"]];
            [item setLabel: offset ? NSLocalizedString( @"Offset Sync", nil) : NSLocalizedString( @"MPR-Sync", nil)];
        }
}

- (BOOL) sekhmetHPApplied { return sekhmetHPApplied; } // SekhVet Paket O

+ (void) sekhmetSetSyncSuppressed:(BOOL) on { SekhmetMPRSyncing = on; } // SekhVet Paket AF

- (void) sekhmetSettleAfterHP // SekhVet Paket AF
{
    [NSObject cancelPreviousPerformRequestsWithTarget: self selector: @selector(sekhmetBroadcastSync) object: nil];
    sekhmetSyncPending = NO;
    [sekhmetLastSyncFingerprint release]; sekhmetLastSyncFingerprint = [[self sekhmetCameraFingerprint] retain];
    // SekhVet Paket EL: Hanging Protocol, gemerkte Lage oder Overlay-Neuaufbau haben dieses Fenster ohne Gleichlauf
    // bewegt. Die Merkstaende aller gekoppelten Fenster neu nehmen, sonst springen die anderen beim naechsten Scrollen.
    if( [self sekhmetOffsetPose: NULL]) [MPRController sekhmetRetakeOffsetSnapshots];
}

- (void) sekhmetScheduleSyncBroadcast
{
    if( SekhmetMPRSyncing || windowWillClose) return;
    if( sekhmetHPApplied == NO) return; // SekhVet Paket O: Ladephase eines neuen Fensters nicht an die anderen senden
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey] == NO) return;
    if( sekhmetSyncPending) return;   // Drossel: waehrend des Ziehens alle 30 ms senden, nicht erst nach dem Loslassen
    sekhmetSyncPending = YES;
    [self performSelector: @selector(sekhmetBroadcastSync) withObject: nil afterDelay: 0.03 inModes: [NSArray arrayWithObject: NSRunLoopCommonModes]]; // feuert auch im Event-Tracking
}

- (void) sekhmetBroadcastSync
{
    sekhmetSyncPending = NO;
    if( windowWillClose) return;
    if( sekhmetLastSyncFingerprint && [[self sekhmetCameraFingerprint] isEqualToString: sekhmetLastSyncFingerprint]) return; // SekhVet Paket R: unveraendert seit dem Empfang = Echo, nicht senden
    [[NSNotificationCenter defaultCenter] postNotificationName: SekhmetMPRDidChangeNotification object: self];
}

#pragma mark - SekhVet Paket EC: WL/WW zwischen MPR-Fenstern

// 20.10.2026: Schalter fuer WL/WW im Double MPR. Eigener Schalter neben MPR-Sync, weil Praemisse 23
// ("WL eigen") fuer Knochen-/Weichteilkern derselben Studie weiter gilt. Gekoppelt wird ueber die Modalitaet,
// nicht den FoR: Voruntersuchung und Kontrolle derselben Modalitaet sollen dasselbe Fenster zeigen.
static NSString* sekhmetModality( DCMPix *pix)
{
    NSString *m = nil;
    @try { m = [pix.imageObj valueForKeyPath: @"series.modality"]; } @catch (NSException *e) { m = nil; }
    return [m isKindOfClass: [NSString class]] && m.length ? m : nil;
}

- (IBAction) sekhmetToggleWLWWSync:(id) sender
{
    // the binding has already written the default; switched on here = this window gives the window level
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncWLWWKey] == NO) return;
    sekhmetLastWW = -1;   // kein echtes Fenster hat WW < 0: der naechste Stand geht sicher raus (NAN ist unter -ffast-math undefiniert)
    [self sekhmetScheduleWLWWBroadcast];
}

- (void) sekhmetScheduleWLWWBroadcast
{
    if( SekhmetMPRSyncing || windowWillClose || sekhmetHPApplied == NO) return; // Ladephase und Empfang senden nicht
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncWLWWKey] == NO) return;
    if( sekhmetWLWWPending) return;   // Drossel wie beim Kamerastand: waehrend des Ziehens alle 30 ms
    sekhmetWLWWPending = YES;
    [self performSelector: @selector(sekhmetBroadcastWLWW) withObject: nil afterDelay: 0.03 inModes: [NSArray arrayWithObject: NSRunLoopCommonModes]];
}

- (void) sekhmetBroadcastWLWW
{
    sekhmetWLWWPending = NO;
    if( windowWillClose) return;
    float wl = [mprView1 curWL], ww = [mprView1 curWW];
    if( wl == sekhmetLastWL && ww == sekhmetLastWW) return; // unveraendert: Echo oder ein anderes 2D-Werkzeug (propagateWLWW: kommt bei jedem Ziehen)
    sekhmetLastWL = wl; sekhmetLastWW = ww;
    [[NSNotificationCenter defaultCenter] postNotificationName: SekhmetMPRWLWWDidChangeNotification object: self];
}

- (void) sekhmetWLWWFromNotification:(NSNotification*) n
{
    MPRController *src = [n object];
    if( src == self || src == nil || windowWillClose) return;
    [self sekhmetTakeWLWWFrom: src];
}

- (BOOL) sekhmetTakeWLWWFrom:(MPRController*) src
{
    if( windowWillClose || [src sekhmetHPApplied] == NO) return NO;
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncWLWWKey] == NO) return NO;
    NSString *sm = sekhmetModality( [src sekhmetFirstPix]), *mm = sekhmetModality( [self sekhmetFirstPix]);
    if( sm == nil || [sm isEqualToString: mm] == NO) return NO;   // CT-Fenster nie auf ein MR (Hounsfield vs. beliebige Skala)
    MPRDCMView *sv = [src sekhmetView: 0];
    float wl = [sv curWL], ww = [sv curWW];
    if( !(ww > 0)) return NO;
    BOOL was = SekhmetMPRSyncing;
    SekhmetMPRSyncing = YES;
    @try
    {
        // wie Horos' propagateWLWW: innerhalb eines Fensters: Ansicht und Kamera (die Kamera gibt das WL beim naechsten restoreCamera zurueck)
        for( int i = 0; i < 3; i++)
        {
            MPRDCMView *v = [self sekhmetView: i];
            [v setWLWW: wl :ww];
            v.camera.wl = wl; v.camera.ww = ww;
        }
    }
    @catch (NSException *e) { NSLog( @"SekhVet MPR WL/WW sync: %@", e); }
    SekhmetMPRSyncing = was;
    sekhmetLastWL = wl; sekhmetLastWW = ww;   // Echo: der eigene Haken in propagateWLWW: sendet diesen Stand nicht zurueck
    return YES;
}

#pragma mark - SekhVet Paket EH: Ansichtsgroessen zwischen MPR-Fenstern

// 23.10.2026 (Wunsch aus dem Praxisbetrieb: "bei einer Double MPR auch die Groesse der Viewports synchronisieren (optional)"; Doppelklick-Zoom
// ausdruecklich NICHT: "das wird zu viel"). Uebertragen werden Anteile statt Punkte - die Fenster duerfen verschieden gross
// sein und auf verschiedenen Monitoren stehen. Ein gezoomtes Fenster sendet nichts; empfaengt es, merkt es sich den Stand
// fuer das Zurueckstellen (sekhmetSplitH/V), damit es danach nicht seinen alten Stand an alle zurueckschickt.
#define SEKHMET_LAYOUT_REST 2       // wie SEKHMET_SPLIT_REST in MPRDCMView.m: keine Ansicht auf 0 Punkte (Paket BK, macOS 27)
#define SEKHMET_LAYOUT_ECHO 0.005f  // kleinere Aenderung = Rundung beim Setzen, kein neuer Stand

static CGFloat sekhmetSplitUsable( NSSplitView *sv)
{
    CGFloat len = [sv isVertical] ? NSWidth( [sv bounds]) : NSHeight( [sv bounds]);
    return len - [sv dividerThickness];
}

- (float) sekhmetLayoutFraction:(NSSplitView*) sv
{
    NSArray *sub = [sv subviews];
    CGFloat len = sekhmetSplitUsable( sv);
    if( sub.count < 2 || len < 10) return -1;
    NSRect f = [[sub objectAtIndex: 0] frame];
    return (float) (([sv isVertical] ? f.size.width : f.size.height) / len);
}

static void sekhmetSetSplitFraction( NSSplitView *sv, float fr)
{
    CGFloat lo = [sv minPossiblePositionOfDividerAtIndex: 0] + SEKHMET_LAYOUT_REST, hi = [sv maxPossiblePositionOfDividerAtIndex: 0] - SEKHMET_LAYOUT_REST;
    if( hi <= lo) return;
    CGFloat p = round( fr * sekhmetSplitUsable( sv));
    [sv setPosition: MIN( hi, MAX( lo, p)) ofDividerAtIndex: 0];
}

- (void) sekhmetScheduleLayoutBroadcast
{
    if( SekhmetMPRSyncing || windowWillClose || sekhmetHPApplied == NO || self.sekhmetFrameZoomed) return; // Ladephase, Empfang und Doppelklick-Zoom senden nicht
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncLayoutKey] == NO) return;
    if( sekhmetLayoutPending) return;   // Drossel wie bei WL/WW: waehrend des Ziehens alle 30 ms
    sekhmetLayoutPending = YES;
    [self performSelector: @selector(sekhmetBroadcastLayout) withObject: nil afterDelay: 0.03 inModes: [NSArray arrayWithObject: NSRunLoopCommonModes]];
}

- (void) sekhmetBroadcastLayout
{
    sekhmetLayoutPending = NO;
    if( windowWillClose || self.sekhmetFrameZoomed) return;
    float h = [self sekhmetLayoutFraction: horizontalSplit], v = [self sekhmetLayoutFraction: verticalSplit];
    if( h < 0 || v < 0) return;
    if( fabsf( h - sekhmetLastLayoutH) < SEKHMET_LAYOUT_ECHO && fabsf( v - sekhmetLastLayoutV) < SEKHMET_LAYOUT_ECHO) return; // Echo oder nur die Fenstergroesse
    sekhmetLastLayoutH = h; sekhmetLastLayoutV = v;
    [[NSNotificationCenter defaultCenter] postNotificationName: SekhmetMPRLayoutDidChangeNotification object: self];
}

- (void) sekhmetLayoutFromNotification:(NSNotification*) n
{
    MPRController *src = [n object];
    if( src == self || src == nil || windowWillClose) return;
    [self sekhmetTakeLayoutFrom: src];
}

- (BOOL) sekhmetTakeLayoutFrom:(MPRController*) src
{
    if( windowWillClose || [src sekhmetHPApplied] == NO || src.sekhmetFrameZoomed) return NO;
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncLayoutKey] == NO) return NO;
    // Hoch- und Querformat ordnen die Ansichten anders an (applyViewsPosition) - dann bedeuten die Anteile etwas anderes
    if( [horizontalSplit isVertical] != [src.horizontalSplit isVertical] || [verticalSplit isVertical] != [src.verticalSplit isVertical]) return NO;
    float h = [src sekhmetLayoutFraction: src.horizontalSplit], v = [src sekhmetLayoutFraction: src.verticalSplit];
    if( h < 0 || v < 0) return NO;
    BOOL was = SekhmetMPRSyncing;
    SekhmetMPRSyncing = YES;
    @try
    {
        if( self.sekhmetFrameZoomed)
        {
            // eine Ansicht ist hier per Doppelklick gross: so lassen, der Stand gilt beim Zurueckstellen (MPRDCMView mouseDown:)
            self.sekhmetSplitH = (int) lround( h * sekhmetSplitUsable( horizontalSplit) + [horizontalSplit dividerThickness]);
            self.sekhmetSplitV = (int) lround( v * sekhmetSplitUsable( verticalSplit) + [verticalSplit dividerThickness]);
        }
        else
        {
            sekhmetSetSplitFraction( verticalSplit, v);     // Reihenfolge wie beim Zurueckstellen des Zooms
            sekhmetSetSplitFraction( horizontalSplit, h);
            // Paket AV: erst im naechsten Runloop-Durchgang rendern, dann hat der gemeinsame vrView die neuen Groessen
            SEL fertig = NSSelectorFromString( @"sekhmetFinishZoom");   // MPRDCMView, nicht oeffentlich: rendert sichtbare Ansichten + zweiter Durchgang
            if( [mprView1 respondsToSelector: fertig])
            {
                [NSObject cancelPreviousPerformRequestsWithTarget: mprView1 selector: fertig object: nil];
                [mprView1 performSelector: fertig withObject: nil afterDelay: 0 inModes: [NSArray arrayWithObject: NSRunLoopCommonModes]];
            }
        }
    }
    @catch (NSException *e) { NSLog( @"SekhVet MPR layout sync: %@", e); }
    SekhmetMPRSyncing = was;
    sekhmetLastLayoutH = h; sekhmetLastLayoutV = v;   // Echo: der eigene Haken in splitViewDidResizeSubviews: sendet diesen Stand nicht zurueck
    return YES;
}

+ (void) sekhmetLayoutSyncSwitchedOn
{
    for( NSWindow *w in [NSApp orderedWindows])
    {
        id wc = [w windowController];
        if( [wc isKindOfClass: [MPRController class]] && [(MPRController*) wc windowWillClose] == NO && [(MPRController*) wc sekhmetHPApplied]
           && [(MPRController*) wc sekhmetFrameZoomed] == NO)
        {
            MPRController *c = (MPRController*) wc;
            c->sekhmetLastLayoutH = -1; c->sekhmetLastLayoutV = -1;   // der naechste Stand geht sicher raus
            [c sekhmetBroadcastLayout];
            return;
        }
    }
}

#pragma mark - SekhVet Paket AH: MPR-Lage je Serie merken

static NSString* const SekhmetMPRLastStateKey = @"SekhmetMPRLastState"; // seriesUID -> {preset, date, views: [ {pos, focal, up, scale, angle, roll, near, far, xf, yf, rot} x3 ]}
#define SEKHMET_MPR_STATE_MAX 200

// SekhVet Paket CS (review, unconfirmed "state saved under the wrong series"): the series of the volume THIS window
// shows, read from its own first image. The 2D viewer's current series was asked before; when the viewer had already
// switched to another series while this window closed, the state landed under the new series. The viewer is only
// the fallback now.
- (NSString*) sekhmetStateSeriesUID
{
    NSString *uid = nil;
    DCMPix *p = [self sekhmetFirstPix];
    @try { uid = [(id) [p seriesObj] valueForKey: @"seriesInstanceUID"]; } @catch (NSException *e) { uid = nil; }
    if( uid.length == 0)
    {
        @try { uid = [[[self viewer] currentSeries] valueForKey: @"seriesInstanceUID"]; } @catch (NSException *e) { uid = nil; }
    }
    if( uid.length == 0 && p) uid = [self sekhmetFoRForPix: p];
    return uid.length ? uid : nil;
}

static NSArray* sekhmetPoint( Point3D *p) { return [NSArray arrayWithObjects: [NSNumber numberWithFloat: p.x], [NSNumber numberWithFloat: p.y], [NSNumber numberWithFloat: p.z], nil]; }
static Point3D* sekhmetPointFrom( NSArray *a) { return [Point3D pointWithX: [[a objectAtIndex: 0] floatValue] y: [[a objectAtIndex: 1] floatValue] z: [[a objectAtIndex: 2] floatValue]]; }

// SekhVet Paket AX: ein gespeicherter Stand taugt nur, wenn jede Kamera endlich ist, eine Blickrichtung und einen
// Aufwaertsvektor quer dazu hat und die drei Ebenen verschieden sind. Ein einziger kaputter Stand (NaN nach einem
// Renderziel ohne Flaeche) wurde sonst bei jedem Oeffnen der Serie wieder eingespielt (gemessen 16.09.2026).
// Alte Eintraege ohne Fadenkreuzwinkel ("amp") nur in Horos' Grundbelegung (Normalen x/z/y): mit gedrehtem
// Fadenkreuz passen sie nicht zu Horos' Kopplung, und beim ersten Scrollen springen zwei Ebenen.
static BOOL sekhmetViewStateUsable( NSArray *views)
{
    if( ![views isKindOfClass: [NSArray class]] || views.count != 3) return NO;   // SekhVet Paket CS: type checks against damaged defaults
    float nrm[3][3];
    static const int defaultAxis[3] = { 0, 2, 1 };
    for( int i = 0; i < 3; i++)
    {
        NSDictionary *d = [views objectAtIndex: i];
        if( ![d isKindOfClass: [NSDictionary class]]) return NO;
        NSArray *pos = [d objectForKey: @"pos"], *focal = [d objectForKey: @"focal"], *up = [d objectForKey: @"up"];
        if( ![pos isKindOfClass: [NSArray class]] || ![focal isKindOfClass: [NSArray class]] || ![up isKindOfClass: [NSArray class]]) return NO;
        if( pos.count != 3 || focal.count != 3 || up.count != 3) return NO;
        float n[3], u[3];
        for( int k = 0; k < 3; k++)
        {
            n[k] = [[pos objectAtIndex: k] floatValue] - [[focal objectAtIndex: k] floatValue];
            u[k] = [[up objectAtIndex: k] floatValue];
            if( !isfinite( n[k]) || !isfinite( u[k])) return NO;
        }
        float ln = sqrtf( n[0]*n[0] + n[1]*n[1] + n[2]*n[2]), lu = sqrtf( u[0]*u[0] + u[1]*u[1] + u[2]*u[2]);
        if( !(ln > 0) || !(lu > 0)) return NO;
        if( fabsf( n[0]*u[0] + n[1]*u[1] + n[2]*u[2]) / (ln * lu) > 0.9f) return NO;
        for( int k = 0; k < 3; k++) nrm[i][k] = n[k] / ln;
        if( [d objectForKey: @"amp"] == nil && fabsf( nrm[i][ defaultAxis[i]]) < 0.9f) return NO;
    }
    for( int a = 0; a < 3; a++)
        for( int b = a + 1; b < 3; b++)
            if( fabsf( nrm[a][0]*nrm[b][0] + nrm[a][1]*nrm[b][1] + nrm[a][2]*nrm[b][2]) > 0.9f) return NO;
    return YES;
}

- (void) sekhmetSaveViewState
{
    if( windowWillClose || sekhmetHPApplied == NO) return; // ohne HP ist die Lage noch nicht die des Betrachters
    NSString *uid = [self sekhmetStateSeriesUID];
    if( uid == nil) return;
    NSArray *views = [self sekhmetCurrentViews];   // SekhVet Paket DA: shared with the overlay's MPR rebuild
    if( views == nil) return;
    // SekhVet Paket CS (review finding 21): no series UID in the release log.
    if( !sekhmetViewStateUsable( views)) { NSLog( @"SekhVet MPR state NOT saved (unusable camera)"); return; }
    NSInteger preset = [SekhmetOrientation presetForMPR: self];
    NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetMPRLastStateKey]];
    // SekhVet Paket CS (review finding 5): "rules" = rules and MPR layout of the protocol at the time of saving.
    [all setObject: [NSDictionary dictionaryWithObjectsAndKeys: views, @"views", [NSNumber numberWithInteger: preset], @"preset",
                     [SekhmetOrientation stateSignatureForPreset: preset], @"rules",
                     [NSNumber numberWithDouble: [NSDate timeIntervalSinceReferenceDate]], @"date", nil] forKey: uid];
    if( all.count > SEKHMET_MPR_STATE_MAX) // aelteste Eintraege verwerfen
    {
        NSArray *sorted = [[all allKeys] sortedArrayUsingComparator: ^NSComparisonResult(id a, id b) {
            return [[[all objectForKey: a] objectForKey: @"date"] compare: [[all objectForKey: b] objectForKey: @"date"]]; }];
        for( NSUInteger i = 0; i + SEKHMET_MPR_STATE_MAX < sorted.count; i++) [all removeObjectForKey: [sorted objectAtIndex: i]];
    }
    [[NSUserDefaults standardUserDefaults] setObject: all forKey: SekhmetMPRLastStateKey];
    NSLog( @"SekhVet MPR state saved (preset %d)", (int) preset);
}

- (BOOL) sekhmetRestoreViewState
{
    if( windowWillClose) return NO;
    NSString *uid = [self sekhmetStateSeriesUID];
    if( uid == nil) return NO;
    NSDictionary *st = [[[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetMPRLastStateKey] objectForKey: uid];
    if( ![st isKindOfClass: [NSDictionary class]]) return NO;
    NSArray *views = [st objectForKey: @"views"];
    if( ![views isKindOfClass: [NSArray class]] || views.count != 3) return NO;
    NSInteger preset = [SekhmetOrientation presetForMPR: self];
    if( [[st objectForKey: @"preset"] integerValue] != preset) return NO; // Preset gewechselt -> HP gilt
    // SekhVet Paket CS (review finding 5): the state belongs to the rules and the MPR layout it was saved under. After
    // an edit of the rules or "Take from screen" the old camera and flips must not come back - the protocol applies.
    // States saved before this package carry no signature and are dropped once for the same reason.
    NSString *signature = [st objectForKey: @"rules"];
    if( ![signature isKindOfClass: [NSString class]] || ![signature isEqualToString: [SekhmetOrientation stateSignatureForPreset: preset]])
    {
        NSLog( @"SekhVet MPR state ignored (rules or layout of the protocol changed since it was saved)");
        return NO;
    }
    if( !sekhmetViewStateUsable( views)) { NSLog( @"SekhVet MPR state ignored (unusable or rotated without angles)"); return NO; }
    [self sekhmetApplyViews: views];   // SekhVet Paket DA
    NSLog( @"SekhVet MPR state restored");
    return YES;
}

// SekhVet Paket DA: the camera part of sekhmetSaveViewState / sekhmetRestoreViewState, also used when the overlay
// closes and reopens an MPR to stack more series (same position afterwards).
- (NSArray*) sekhmetCurrentViews
{
    NSMutableArray *views = [NSMutableArray array];
    for( int i = 0; i < 3; i++)
    {
        MPRDCMView *v = [self sekhmetView: i];
        Camera *c = v.camera;
        if( c == nil || c.position == nil || c.focalPoint == nil || c.viewUp == nil) return nil;
        [views addObject: [NSDictionary dictionaryWithObjectsAndKeys:
                           sekhmetPoint( c.position), @"pos", sekhmetPoint( c.focalPoint), @"focal", sekhmetPoint( c.viewUp), @"up",
                           [NSNumber numberWithFloat: c.parallelScale], @"scale", [NSNumber numberWithFloat: c.viewAngle], @"angle",
                           [NSNumber numberWithFloat: c.rollAngle], @"roll", [NSNumber numberWithFloat: c.clippingRangeNear], @"near",
                           [NSNumber numberWithFloat: c.clippingRangeFar], @"far", [NSNumber numberWithBool: v.xFlipped], @"xf",
                           [NSNumber numberWithBool: v.yFlipped], @"yf", [NSNumber numberWithFloat: v.rotation], @"rot",
                           [NSNumber numberWithFloat: v.angleMPR], @"amp", nil]];   // SekhVet Paket AX: Fadenkreuzwinkel
    }
    return views;
}

- (BOOL) sekhmetApplyViews:(NSArray*) views
{
    if( windowWillClose || !sekhmetViewStateUsable( views)) return NO;
    for( int i = 0; i < 3; i++)   // SekhVet Paket AX: Fadenkreuzwinkel zuerst, die Kopplung beim Update rechnet damit
        [self sekhmetView: i].angleMPR = [[[views objectAtIndex: i] objectForKey: @"amp"] floatValue];
    SekhmetMPRSyncing = YES;
    @try
    {
        for( int i = 0; i < 3; i++)
        {
            NSDictionary *d = [views objectAtIndex: i];
            MPRDCMView *v = [self sekhmetView: i];
            Camera *c = v.camera;
            if( c == nil) continue;
            float wl = c.wl, ww = c.ww;
            c.position = sekhmetPointFrom( [d objectForKey: @"pos"]);
            c.focalPoint = sekhmetPointFrom( [d objectForKey: @"focal"]);
            c.viewUp = sekhmetPointFrom( [d objectForKey: @"up"]);
            c.parallelScale = [[d objectForKey: @"scale"] floatValue];
            c.viewAngle = [[d objectForKey: @"angle"] floatValue];
            c.rollAngle = [[d objectForKey: @"roll"] floatValue];
            c.clippingRangeNear = [[d objectForKey: @"near"] floatValue];
            c.clippingRangeFar = [[d objectForKey: @"far"] floatValue];
            [c setWLWW: wl :ww];
            c.forceUpdate = YES;
            if( v.xFlipped != [[d objectForKey: @"xf"] boolValue]) v.xFlipped = [[d objectForKey: @"xf"] boolValue];
            if( v.yFlipped != [[d objectForKey: @"yf"] boolValue]) v.yFlipped = [[d objectForKey: @"yf"] boolValue];
            if( v.rotation != [[d objectForKey: @"rot"] floatValue]) v.rotation = [[d objectForKey: @"rot"] floatValue];
            [v restoreCamera];
            [v updateViewMPR];
        }
    }
    @catch (NSException *e) { NSLog( @"SekhVet MPR state restore: %@", e); }
    SekhmetMPRSyncing = NO;
    [self sekhmetSettleAfterHP];
    return YES;
}

- (IBAction) sekhmetResetView:(id) sender
{
    NSString *uid = [self sekhmetStateSeriesUID];
    if( uid)
    {
        NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary: [[NSUserDefaults standardUserDefaults] dictionaryForKey: SekhmetMPRLastStateKey]];
        [all removeObjectForKey: uid];
        [[NSUserDefaults standardUserDefaults] setObject: all forKey: SekhmetMPRLastStateKey];
    }
    [self showWindow: sender];
}

- (NSString*) sekhmetCameraFingerprint // SekhVet Paket R: Kamerastand der drei Ansichten, gerundet (Echo-Erkennung)
{
    NSMutableString *s = [NSMutableString string];
    for( int i = 0; i < 3; i++)
    {
        Camera *c = [self sekhmetView: i].camera;
        if( c == nil) { [s appendString: @"-|"]; continue; }
        [s appendFormat: @"%.2f %.2f %.2f %.2f %.2f %.2f %.3f %.3f %.3f %.3f|", c.position.x, c.position.y, c.position.z,
         c.focalPoint.x, c.focalPoint.y, c.focalPoint.z, c.viewUp.x, c.viewUp.y, c.viewUp.z, c.parallelScale];
    }
    return s;
}

- (void) sekhmetDelayedFullLODRendering // SekhVet Paket R: scharf nachrendern als Folge eines Empfangs -> nichts zuruecksenden
{
    if( windowWillClose) return;
    BOOL was = SekhmetMPRSyncing;
    SekhmetMPRSyncing = YES;
    @try { [self delayedFullLODRendering: nil]; }
    @catch (NSException *e) { NSLog( @"SekhVet MPR sync LOD: %@", e); }
    SekhmetMPRSyncing = was;
}

- (NSString*) sekhmetFoRForPix:(DCMPix*) pix
{
    // DICOM Frame of Reference = gleicher Patientenraum. Ohne FoR-UID Rueckfall: gleiche Studie + gleiche Bildorientierung
    if( pix.frameofReferenceUID.length) return [@"FoR:" stringByAppendingString: pix.frameofReferenceUID];
    NSString *study = nil;
    @try { study = [pix.imageObj valueForKeyPath: @"series.study.studyInstanceUID"]; } @catch (NSException *e) { study = nil; }
    // SekhVet Paket CS (review finding 14): without a study UID the key was "(null)|orientation" - the same for every
    // such series, so MPR windows of different patients could sync. No frame of reference known = nil; every caller
    // compares with isEqualToString:, which is NO for nil on either side, so such a window never syncs.
    if( study.length == 0) return nil;
    float o[ 9]; [pix orientation: o];
    return [NSString stringWithFormat: @"%@|%.2f %.2f %.2f %.2f %.2f %.2f", study, o[0], o[1], o[2], o[3], o[4], o[5]];
}

- (void) sekhmetSyncFromNotification:(NSNotification*) n
{
    MPRController *src = [n object];
    if( src == self || src == nil || windowWillClose || SekhmetMPRSyncing) return;
    if( [src sekhmetHPApplied] == NO) return; // SekhVet Paket O: Stand eines Fensters ohne HP nie uebernehmen
    if( [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey] == NO) return;

    DCMPix *sp = [src sekhmetFirstPix], *mp = [self sekhmetFirstPix];
    if( sp == nil || mp == nil) return;
    if( [[self sekhmetFoRForPix: sp] isEqualToString: [self sekhmetFoRForPix: mp]] == NO) return;

    // SekhVet Paket EL: im Versatz-Modus koppeln nur Fenster, die beim Option-Klick ihre Lage gemerkt haben
    SekhmetELPose a0, b0, b;
    BOOL offset = SekhmetMPROffsetGeneration != 0;
    if( offset && ( ![self sekhmetOffsetPose: &a0] || ![src sekhmetOffsetPose: &b0] || !sekhmetELRead( src, &b))) return;

    SekhmetMPRSyncing = YES;
    BOOL srcLow = src.lowLOD; // Paket Q: waehrend des Ziehens im Absender auch hier grob rendern, sonst ruckelt der Mitlauf
    if( srcLow) lowLOD = YES;
    @try
    {
        if( offset) [self sekhmetApplyOffsetFrom: &b withSnapshot: &b0 ownSnapshot: &a0];
        else
        {
        // VRView legt das Volumen im Patientenraum ab (setPixSource: SetUserMatrix mit den Richtungskosinus,
        // SetPosition mit dem Ursprung), skaliert mit factor = superSampling / pixelSpacingX. Die Kameras zweier
        // Serien desselben FoR sind also direkt vergleichbar; nur der Massstab ist umzurechnen, wenn die
        // Pixelgroesse der Serien verschieden ist. Ein Ursprungs-Delta waere doppelt gerechnet.
        float fs = [[[src sekhmetView: 0] vrView] factor], fd = [[mprView1 vrView] factor];
        float ratio = (fs > 0 && fd > 0) ? fd / fs : 1;

        // SekhVet Paket AX: Fadenkreuzwinkel mit uebernehmen, und zwar vor dem ersten Update — Horos' Kopplung
        // leitet daraus die anderen Ebenen ab, sobald hier jemand scrollt. Ohne sie sprangen zwei Ebenen.
        for( int i = 0; i < 3; i++) [self sekhmetView: i].angleMPR = [src sekhmetView: i].angleMPR;

        for( int i = 0; i < 3; i++)
        {
            MPRDCMView *sv = [src sekhmetView: i], *dv = [self sekhmetView: i];
            Camera *sc = sv.camera, *dc = dv.camera;
            if( sc == nil || dc == nil) continue;

            float wl = dc.wl, ww = dc.ww;
            dc.position = [Point3D pointWithX: sc.position.x * ratio y: sc.position.y * ratio z: sc.position.z * ratio];
            dc.focalPoint = [Point3D pointWithX: sc.focalPoint.x * ratio y: sc.focalPoint.y * ratio z: sc.focalPoint.z * ratio];
            dc.viewUp = sc.viewUp;
            dc.parallelScale = sc.parallelScale * ratio; // Paket Q: Massstab je Ansicht immer mit (sagittal <-> sagittal)
            dc.viewAngle = sc.viewAngle;
            dc.rollAngle = sc.rollAngle;
            dc.clippingRangeNear = sc.clippingRangeNear * ratio;
            dc.clippingRangeFar = sc.clippingRangeFar * ratio;
            [dc setWLWW: wl :ww];
            dc.forceUpdate = YES;
            if( dv.xFlipped != sv.xFlipped) dv.xFlipped = sv.xFlipped;   // gleiche Kamera + gleiche Anzeige-Flips = gleiches Bild
            if( dv.yFlipped != sv.yFlipped) dv.yFlipped = sv.yFlipped;
            if( dv.rotation != sv.rotation) dv.rotation = sv.rotation;
            [dv restoreCamera];
            [dv updateViewMPR];
        }
        }
    }
    @catch (NSException *e) { NSLog( @"SekhVet MPR sync: %@", e); }
    SekhmetMPRSyncing = NO;
    [sekhmetLastSyncFingerprint release]; sekhmetLastSyncFingerprint = [[self sekhmetCameraFingerprint] retain]; // Paket R
    [NSObject cancelPreviousPerformRequestsWithTarget: self selector: @selector(sekhmetBroadcastSync) object: nil]; sekhmetSyncPending = NO; // Paket R: kein Echo aus der Warteschlange
    if( srcLow) // Paket Q: scharf nachziehen wie der Absender; Paket R: ohne Rueckmeldung (Horos laesst lowLOD nach dem Rendern auf YES -> sonst Ping-Pong alle 0,4 s)
    {
        [NSObject cancelPreviousPerformRequestsWithTarget: self selector: @selector(sekhmetDelayedFullLODRendering) object: nil];
        [self performSelector: @selector(sekhmetDelayedFullLODRendering) withObject: nil afterDelay: 0.4];
    }
}

@end

#pragma mark - SekhVet Paket EL: MPR-Sync mit Versatz

// 03.11.2026, am Patienten: Wirbelsaeule gebeugt und gestreckt als zwei Serien derselben Studie. Der absolute
// Gleichlauf legt beide Fenster auf denselben Raumpunkt - bei verschiedener Lagerung zeigt der zwei verschiedene Wirbel.
// Option-Klick auf "MPR-Sync": jedes Fenster merkt sich seine jetzige Lage, danach folgt jedes der Bewegung des anderen,
// gelesen in dessen Achsen (sekhmetELCompose). Ein normaler Klick schaltet aus, der naechste koppelt wieder absolut.
@implementation MPRController (SekhVetEL)

- (BOOL) sekhmetOffsetPose:(SekhmetELPose*) p
{
    if( SekhmetMPROffsetGeneration == 0 || windowWillClose) return NO;
    NSData *d = objc_getAssociatedObject( self, &SekhmetELPoseKey);
    if( d.length != sizeof( SekhmetELPose)) return NO;
    const SekhmetELPose *s = (const SekhmetELPose*) [d bytes];
    if( s->gen != SekhmetMPROffsetGeneration) return NO;
    if( p) memcpy( p, s, sizeof( SekhmetELPose));
    return YES;
}

- (BOOL) sekhmetTakeOffsetSnapshot:(NSInteger) gen
{
    SekhmetELPose p;
    memset( &p, 0, sizeof p);
    BOOL ok = sekhmetELRead( self, &p);
    p.gen = gen;
    objc_setAssociatedObject( self, &SekhmetELPoseKey, ok ? [NSData dataWithBytes: &p length: sizeof p] : nil, OBJC_ASSOCIATION_RETAIN);
    return ok;
}

- (NSArray*) sekhmetOffsetGroup   // dieses Fenster + alle MPR-Fenster mit gleichem Frame of Reference (wie beim absoluten Gleichlauf)
{
    NSMutableArray *a = [NSMutableArray arrayWithObject: self];
    NSString *mine = [self sekhmetFoRForPix: [self sekhmetFirstPix]];
    for( NSWindow *w in [NSApp windows])
    {
        id wc = [w windowController];
        if( wc == self || [wc isKindOfClass: [MPRController class]] == NO) continue;
        MPRController *c = (MPRController*) wc;
        if( [c windowWillClose] || [c sekhmetHPApplied] == NO || [a containsObject: c]) continue;
        if( [[c sekhmetFoRForPix: [c sekhmetFirstPix]] isEqualToString: mine]) [a addObject: c];
    }
    return a;
}

- (void) sekhmetStartOffsetSync
{
    if( windowWillClose) return;
    NSArray *group = [self sekhmetOffsetGroup];
    if( group.count < 2)
    {
        NSBeep();
        NSLog( @"SekhVet MPR offset sync: no second MPR window of the same frame of reference - nothing to couple");
        return;
    }
    NSInteger gen = ++SekhmetMPROffsetCounter;
    for( MPRController *c in group)
    {
        // eine noch wartende Meldung eines Fensters ist harmlos: unveraendert seit dem Merkstand = Versatz 0
        if( [c sekhmetTakeOffsetSnapshot: gen] == NO)
        {
            NSBeep();
            NSLog( @"SekhVet MPR offset sync: camera of [%@] unusable - sync switched off", [[c window] title]);
            SekhmetMPROffsetGeneration = 0;
            [[NSUserDefaults standardUserDefaults] setBool: NO forKey: SekhmetMPRSyncKey];
            [[NSNotificationCenter defaultCenter] postNotificationName: SekhmetMPRSyncSettingDidChangeNotification object: self];
            return;
        }
    }
    SekhmetMPROffsetGeneration = gen;
    [[NSUserDefaults standardUserDefaults] setBool: YES forKey: SekhmetMPRSyncKey];
    [[NSNotificationCenter defaultCenter] postNotificationName: SekhmetMPRSyncSettingDidChangeNotification object: self
                                                      userInfo: [NSDictionary dictionaryWithObject: [NSNumber numberWithBool: YES] forKey: @"offset"]];
    NSLog( @"SekhVet MPR offset sync: %lu windows coupled with their current offset", (unsigned long) group.count);
}

+ (void) sekhmetRetakeOffsetSnapshots
{
    NSInteger gen = SekhmetMPROffsetGeneration;
    if( gen == 0) return;
    for( NSWindow *w in [NSApp windows])
    {
        id wc = [w windowController];
        if( [wc isKindOfClass: [MPRController class]] == NO || [(MPRController*) wc sekhmetOffsetPose: NULL] == NO) continue;
        if( [(MPRController*) wc sekhmetTakeOffsetSnapshot: gen] == NO) NSLog( @"SekhVet MPR offset sync: [%@] left the coupling (camera unusable)", [w title]);
    }
}

- (void) sekhmetApplyOffsetFrom:(const SekhmetELPose*) b withSnapshot:(const SekhmetELPose*) b0 ownSnapshot:(const SekhmetELPose*) a0
{
    SekhmetELView out[3];
    if( !sekhmetELCompose( a0, b0, b, out)) { NSLog( @"SekhVet MPR offset sync: no usable result - this step not taken"); return; }
    float fd = [[mprView1 vrView] factor];
    if( !(fd > 0)) return;
    for( int i = 0; i < 3; i++) [self sekhmetView: i].angleMPR = out[i].amp;   // Paket AX: Fadenkreuzwinkel vor dem ersten Update
    for( int i = 0; i < 3; i++)
    {
        MPRDCMView *dv = [self sekhmetView: i];
        Camera *dc = dv.camera;
        if( dc == nil) continue;
        float wl = dc.wl, ww = dc.ww;
        dc.position = [Point3D pointWithX: out[i].P[0] * fd y: out[i].P[1] * fd z: out[i].P[2] * fd];
        dc.focalPoint = [Point3D pointWithX: out[i].F[0] * fd y: out[i].F[1] * fd z: out[i].F[2] * fd];
        dc.viewUp = [Point3D pointWithX: out[i].U[0] y: out[i].U[1] z: out[i].U[2]];
        dc.parallelScale = out[i].scale * fd;
        dc.rollAngle = out[i].roll;
        dc.clippingRangeNear = out[i].nearC * fd;
        dc.clippingRangeFar = out[i].farC * fd;
        [dc setWLWW: wl :ww];
        dc.forceUpdate = YES;
        [dv restoreCamera];
        [dv updateViewMPR];
    }
}

@end

#if SEKHVET_TESTHAKEN
#pragma mark - SekhVet Paket EL: Testhaken SEKHVET_MPR_OFFSET_TEST=1 (zusammen mit SEKHVET_MPR_TEST=all)

// Zwei MPR-Fenster derselben Studie. Ablauf: absolut koppeln, aus, in A Fadenkreuz drehen + verschieben (B darf nicht
// folgen), Option-Klick (nichts springt), in B scrollen, in B drehen, in A scrollen, Kopplungsprobe, in B zoomen
// (A folgt jeweils mit Versatz), Preset-Wechsel (Merkstand neu, weiter gekoppelt), in B scrollen, normaler Klick = aus
// (A bleibt), normaler Klick = absolut (A springt auf B).
// Gemessen wird die Beziehung der Lagen in mm, nicht das Bild: Drehung M_A M_B^T, Fadenkreuz-Verschiebung im
// eigenen Achsenkreuz, Winkel- und Zoomdifferenz je Ansicht, dazu der Pixelabstand (Leitsatz 1: Messung stimmt).
static NSArray *elCtl = nil;
static int elStep = 0, elOK = 0, elRun = 0;
static BOOL elWasOn = NO;
static SekhmetELPose elA0, elB0, elRefA, elRefB;

static double elMaxDiff( const double *a, const double *b, int n) { double m = 0; for( int i = 0; i < n; i++) m = MAX( m, fabs( a[i] - b[i])); return m; }
static double elAngleDiff( double d) { d = fmod( d, 360.); if( d > 180) d -= 360; if( d < -180) d += 360; return fabs( d); } // Horos rechnet angleMPR mal als 375, mal als 15 Grad
static double elTurn( const SekhmetELPose *p0, const SekhmetELPose *p) // Drehwinkel seit dem Merkstand in Grad (Spur von M0^T M)
{
    double tr = 0; for( int c = 0; c < 3; c++) tr += elDot( p0->M + c*3, p->M + c*3);
    return acos( MAX( -1., MIN( 1., (tr - 1) / 2))) * 180. / M_PI;
}

static void elRel( const SekhmetELPose *a, const SekhmetELPose *b, double R[9]) // R = M_A M_B^T
{
    for( int c = 0; c < 3; c++) { double col[3] = { b->M[c], b->M[3+c], b->M[6+c] }; elMulV( a->M, col, R + c*3); }
}

@implementation MPRController (SekhVetELTest)

+ (MPRController*) elC:(int) i { return [elCtl objectAtIndex: i]; }

+ (BOOL) elPose:(int) i into:(SekhmetELPose*) p
{
    memset( p, 0, sizeof *p);
    return sekhmetELRead( [self elC: i], p);
}

+ (void) elCheck:(NSString*) what ok:(BOOL) ok detail:(NSString*) detail
{
    elRun++; if( ok) elOK++;
    NSLog( @"SekhVet Offset-Sync Schritt %d: %@ (%@) -> %@", elStep, what, detail, ok ? @"OK" : @"FEHLER");
}

+ (NSString*) elLabel:(int) i
{
    for( NSToolbarItem *item in [[[[self elC: i] window] toolbar] items])
        if( [[item itemIdentifier] isEqualToString: @"SekhmetMPRSync"]) return [item label];
    return @"(kein Knopf)";
}

// Gekoppelt mit Versatz = dieselbe Beziehung wie im Merkstand. Liefert die Abweichungen als Text, ok per Zeiger.
+ (NSString*) elRelationOK:(BOOL*) ok
{
    SekhmetELPose a, b;
    if( ![self elPose: 0 into: &a] || ![self elPose: 1 into: &b]) { *ok = NO; return @"Kamera nicht lesbar / NaN"; }
    double R0[9], R1[9];
    elRel( &elA0, &elB0, R0); elRel( &a, &b, R1);
    double dR = elMaxDiff( R0, R1, 9);
    double dB[3], dBl[3], dBA[3], dA[3];
    for( int k = 0; k < 3; k++) { dB[k] = b.C[k] - elB0.C[k]; dA[k] = a.C[k] - elA0.C[k]; }
    elMulTV( elB0.M, dB, dBl); elMulV( elA0.M, dBl, dBA);
    double dC = elMaxDiff( dA, dBA, 3);
    double dAmp = 0, dZoom = 0;
    for( int i = 0; i < 3; i++)
    {
        dAmp = MAX( dAmp, elAngleDiff( (a.v[i].amp - b.v[i].amp) - (elA0.v[i].amp - elB0.v[i].amp)));
        dZoom = MAX( dZoom, fabs( (a.v[i].scale / b.v[i].scale) / (elA0.v[i].scale / elB0.v[i].scale) - 1));
    }
    *ok = dR < 1e-3 && dC < 0.05 && dAmp < 0.01 && dZoom < 1e-3;
    return [NSString stringWithFormat: @"Weg B %.2f mm, Weg A %.2f mm, gedreht B %.2f / A %.2f Grad, Abw. Drehung %.5f, Fadenkreuz %.3f mm, Winkel %.3f Grad, Zoom %.4f",
            sqrt( elDot( dB, dB)), sqrt( elDot( dA, dA)), elTurn( &elB0, &b), elTurn( &elA0, &a), dR, dC, dAmp, dZoom];
}

+ (BOOL) elSame:(const SekhmetELPose*) p as:(const SekhmetELPose*) q detail:(NSString**) detail
{
    double d = 0, u = 0;
    for( int i = 0; i < 3; i++) { d = MAX( d, elMaxDiff( p->v[i].P, q->v[i].P, 3)); u = MAX( u, elMaxDiff( p->v[i].U, q->v[i].U, 3)); }
    *detail = [NSString stringWithFormat: @"Position %.4f mm, Aufwaerts %.5f", d, u];
    return d < 0.01 && u < 1e-4;
}

+ (void) elPixLog:(NSString*) phase
{
    for( int i = 0; i < 2; i++)
    {
        MPRDCMView *v = [[self elC: i] sekhmetView: 0];
        DCMPix *p = [v curDCM];
        NSLog( @"SekhVet Offset-Sync %@ [%@]: Pixelabstand %.4f x %.4f mm, Schichtdicke %.3f mm", phase, i ? @"B" : @"A",
              [p pixelSpacingX], [p pixelSpacingY], [p sliceThickness]);
    }
}

+ (void) elScroll:(int) i view:(int) vi lines:(int) lines
{
    MPRDCMView *v = [[self elC: i] sekhmetView: vi];
    [[v window] makeFirstResponder: v];
    CGEventRef ce = CGEventCreateScrollWheelEvent( NULL, kCGScrollEventUnitLine, 1, lines);
    NSEvent *ev = ce ? [NSEvent eventWithCGEvent: ce] : nil;
    if( ev) [v scrollWheel: ev]; else NSLog( @"SekhVet Offset-Sync: SCROLLEN GRIFF NICHT (kein Ereignis)");
    if( ce) CFRelease( ce);
}

+ (void) elRotate:(int) i view:(int) vi degrees:(float) deg
{
    MPRDCMView *pv = [[self elC: i] sekhmetView: vi];
    NSWindow *w = [pv window];
    [w makeFirstResponder: pv];
    int steps = MAX( 1, (int) ceil( fabs( deg) / 5.));   // wie Horos beim Ziehen: kleine Schritte (Paket AX, sonst NaN)
    for( int st = 0; st < steps; st++) { [pv restoreCamera]; pv.angleMPR += deg / steps; [pv updateViewMPR]; }
}

+ (void) elNext { elStep++; [self performSelector: @selector(elStepNow) withObject: nil afterDelay: 2.5 inModes: [NSArray arrayWithObject: NSRunLoopCommonModes]]; }

+ (void) sekhmetDebugOffsetSync
{
    NSMutableArray *a = [NSMutableArray array];
    for( NSWindow *w in [NSApp windows])
    {
        id wc = [w windowController];
        if( [wc isKindOfClass: [MPRController class]] && [(MPRController*) wc windowWillClose] == NO) [a addObject: wc];
    }
    if( a.count < 2) { NSLog( @"SekhVet Offset-Sync: nur %lu MPR-Fenster - der Test braucht zwei (SEKHVET_MPR_TEST=all)", (unsigned long) a.count); return; }
    elCtl = [[a subarrayWithRange: NSMakeRange( 0, 2)] retain];
    MPRController *A = [self elC: 0], *B = [self elC: 1];
    if( ![[A sekhmetFoRForPix: [A sekhmetFirstPix]] isEqualToString: [B sekhmetFoRForPix: [B sekhmetFirstPix]]])
    { NSLog( @"SekhVet Offset-Sync: A und B haben verschiedenen Frame of Reference - Test braucht zwei Serien derselben Studie"); return; }
    elWasOn = [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey];
    NSLog( @"SekhVet Offset-Sync: A = [%@], B = [%@], Schalter war %d", [[A window] title], [[B window] title], elWasOn);
    // Ausgangslage: absolut gekoppelt, A uebernimmt B direkt
    SekhmetMPROffsetGeneration = 0;
    [[NSUserDefaults standardUserDefaults] setBool: YES forKey: SekhmetMPRSyncKey];
    [[NSNotificationCenter defaultCenter] postNotificationName: SekhmetMPRSyncSettingDidChangeNotification object: B];
    [A sekhmetSyncFromNotification: [NSNotification notificationWithName: SekhmetMPRDidChangeNotification object: B]];
    elStep = 0; elOK = 0; elRun = 0;
    [self elPixLog: @"Ausgangslage"];
    [self elNext];
}

+ (void) elStepNow
{
    MPRController *A = [self elC: 0], *B = [self elC: 1];
    SekhmetELPose a, b;
    NSString *t = nil;
    BOOL ok = NO;
    switch( elStep)
    {
        case 1:   // absolut gekoppelt
        {
            [self elPose: 0 into: &a]; [self elPose: 1 into: &b];
            double dC = elMaxDiff( a.C, b.C, 3), dM = elMaxDiff( a.M, b.M, 9);
            [self elCheck: @"absoluter Gleichlauf: A liegt wie B" ok: dC < 0.05 && dM < 1e-3 detail: [NSString stringWithFormat: @"Fadenkreuz %.3f mm, Achsen %.5f", dC, dM]];
            [A sekhmetToggleSyncWithOffset: NO];   // normaler Klick: aus
            [self elPose: 1 into: &elRefB];
            [self elRotate: 0 view: 0 degrees: 20];
            [self elScroll: 0 view: 0 lines: -4];
            break;
        }
        case 2:   // aus: B folgt nicht
        {
            [self elPose: 1 into: &b];
            BOOL off = ![[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey];
            BOOL same = [self elSame: &b as: &elRefB detail: &t];
            [self elCheck: @"Sync aus, A gedreht + gescrollt, B bleibt stehen" ok: off && same detail: [NSString stringWithFormat: @"Schalter aus %d, B: %@", off, t]];
            [self elPose: 0 into: &a];
            double R[9]; elRel( &a, &b, R);
            NSLog( @"SekhVet Offset-Sync: Versatz A-B jetzt: Fadenkreuz %.2f mm, Drehung Spur %.4f (3 = gleich)", sqrt( pow( a.C[0]-b.C[0], 2) + pow( a.C[1]-b.C[1], 2) + pow( a.C[2]-b.C[2], 2)), R[0] + R[4] + R[8]);
            [self elPose: 0 into: &elRefA]; [self elPose: 1 into: &elRefB];
            [B sekhmetToggleSyncWithOffset: YES];   // Option-Klick in B
            break;
        }
        case 3:   // Option-Klick: nichts springt, beide gekoppelt
        {
            [self elPose: 0 into: &a]; [self elPose: 1 into: &b];
            NSString *ta = nil, *tb = nil;
            BOOL sa = [self elSame: &a as: &elRefA detail: &ta], sb = [self elSame: &b as: &elRefB detail: &tb];
            BOOL coupled = [A sekhmetOffsetPose: &elA0] && [B sekhmetOffsetPose: &elB0];
            BOOL on = [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey];
            NSString *la = [self elLabel: 0], *lb = [self elLabel: 1];
            [self elCheck: @"Option-Klick: beide gekoppelt, nichts springt" ok: sa && sb && coupled && on
                   detail: [NSString stringWithFormat: @"A %@; B %@; gekoppelt %d, Schalter %d, Knopf A \"%@\" B \"%@\"", ta, tb, coupled, on, la, lb]];
            [self elPixLog: @"vor dem Scrollen"];
            [self elScroll: 1 view: 0 lines: -5];
            break;
        }
        case 4: case 5: case 6: case 7:
        {
            NSString *what[] = { @"in B Ansicht 1 gescrollt, A folgt mit Versatz", @"in B Fadenkreuz Ansicht 2 um 15 Grad gedreht, A folgt",
                                 @"in A Ansicht 3 gescrollt, B folgt", @"Kopplungsprobe (jede Ansicht beider Fenster aktiv), Beziehung haelt" };
            t = [self elRelationOK: &ok];
            if( elStep == 4) [self elPixLog: @"nach dem Scrollen"];
            [self elCheck: what[ elStep - 4] ok: ok detail: t];
            if( elStep == 4) [self elRotate: 1 view: 1 degrees: 15];
            if( elStep == 5) [self elScroll: 0 view: 2 lines: 3];
            if( elStep == 6)
                for( int i = 0; i < 2; i++)
                    for( int v = 0; v < 3; v++)
                    {
                        MPRDCMView *mv = [[self elC: i] sekhmetView: v];
                        [[mv window] makeFirstResponder: mv]; [mv restoreCamera]; [mv updateViewMPR];
                    }
            if( elStep == 7)
            {
                MPRDCMView *mv = [B sekhmetView: 0];
                [[mv window] makeFirstResponder: mv];
                [mv restoreCamera];
                mv.camera.parallelScale *= 0.8f;   // Zoom in B Ansicht 1
                mv.camera.forceUpdate = YES;
                [mv restoreCamera]; [mv updateViewMPR];
            }
            break;
        }
        case 8:
        {
            t = [self elRelationOK: &ok];
            [self elCheck: @"in B Ansicht 1 gezoomt, A zoomt im selben Verhaeltnis" ok: ok detail: t];
            // Preset-Wechsel richtet beide Fenster ohne Gleichlauf neu aus: danach gilt die neue Lage als Versatz
            [self elPose: 0 into: &elRefA]; [self elPose: 1 into: &elRefB];
            NSString *uid = [[A viewer] studyInstanceUID];
            NSInteger preset = [SekhmetOrientation presetForMPR: A] == 1 ? 2 : 1;
            NSLog( @"SekhVet Offset-Sync: Preset %d -> %d", (int) [SekhmetOrientation presetForMPR: A], (int) preset);
            [SekhmetOrientation setPresetOverride: preset forStudyUID: uid];
            [SekhmetOrientation applyToAllViewersOfStudyUID: uid];
            break;
        }
        case 9:
        {
            SekhmetELPose sa, sb;
            [self elPose: 0 into: &a]; [self elPose: 1 into: &b];
            BOOL coupled = [A sekhmetOffsetPose: &sa] && [B sekhmetOffsetPose: &sb];
            NSString *ta = nil, *tb = nil, *ma = nil;
            BOOL fa = coupled && [self elSame: &sa as: &a detail: &ta], fb = coupled && [self elSame: &sb as: &b detail: &tb];
            BOOL moved = ![self elSame: &a as: &elRefA detail: &ma];
            [self elCheck: @"Preset gewechselt: Fenster neu ausgerichtet, Merkstand neu genommen, weiter gekoppelt" ok: coupled && fa && fb && moved
                   detail: [NSString stringWithFormat: @"gekoppelt %d, A bewegt (%@), Merkstand=Lage A %@ / B %@, Knopf \"%@\"", coupled, ma, ta, tb, [self elLabel: 0]]];
            if( coupled) { elA0 = sa; elB0 = sb; }
            [self elScroll: 1 view: 0 lines: -4];
            break;
        }
        case 10:
        {
            t = [self elRelationOK: &ok];
            [self elCheck: @"nach dem Preset-Wechsel in B gescrollt, A folgt mit dem neuen Versatz" ok: ok detail: t];
            [B sekhmetToggleSyncWithOffset: NO];   // normaler Klick: aus
            [self elPose: 0 into: &elRefA];
            [self elScroll: 1 view: 0 lines: 4];
            break;
        }
        case 11:
        {
            [self elPose: 0 into: &a];
            BOOL off = ![[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey] && ![A sekhmetOffsetPose: NULL];
            BOOL same = [self elSame: &a as: &elRefA detail: &t];
            [self elCheck: @"normaler Klick: aus, B gescrollt, A bleibt" ok: off && same detail: [NSString stringWithFormat: @"aus %d, A: %@, Knopf A \"%@\"", off, t, [self elLabel: 0]]];
            [B sekhmetToggleSyncWithOffset: NO];   // normaler Klick: absolut an, B gibt vor
            break;
        }
        case 12:
        {
            [self elPose: 0 into: &a]; [self elPose: 1 into: &b];
            double dC = elMaxDiff( a.C, b.C, 3), dM = elMaxDiff( a.M, b.M, 9);
            BOOL on = [[NSUserDefaults standardUserDefaults] boolForKey: SekhmetMPRSyncKey] && ![A sekhmetOffsetPose: NULL];
            [self elCheck: @"normaler Klick: wieder absolut, A springt auf B" ok: on && dC < 0.05 && dM < 1e-3
                   detail: [NSString stringWithFormat: @"an %d, Fadenkreuz %.3f mm, Achsen %.5f, Knopf \"%@\"", on, dC, dM, [self elLabel: 0]]];
            [self elPixLog: @"Ende"];
            [[NSUserDefaults standardUserDefaults] setBool: elWasOn forKey: SekhmetMPRSyncKey];
            NSLog( @"SekhVet Offset-Sync ERGEBNIS %d/%d", elOK, elRun);
            [elCtl release]; elCtl = nil;
            return;
        }
    }
    [self elNext];
}

@end
#endif

#pragma mark - SekhVet Paket CH: Curved MPR und Orthogonal MPR

@implementation CPRController (SekhVet)

- (void) sekhmetConfigurePresetItem:(NSToolbarItem*) toolbarItem
{
    [SekhmetOrientation configurePresetToolbarItem: toolbarItem viewer: [self viewer] target: self];
}

- (void) sekhmetApplyHangingProtocol
{
    if( [self windowWillClose]) return;   // SekhVet Paket CS (fork review 15): scheduled 0.5 s after showWindow:, the window may be gone
    [SekhmetOrientation applyToCPR: self];
}

- (void) sekhmetPresetDidChange:(NSNotification*) n
{
    [SekhmetOrientation updatePresetToolbarItemInWindow: [self window] viewer: [self viewer]];
}

- (IBAction) sekhmetPresetChanged:(id) sender
{
    [SekhmetOrientation presetPopupChanged: sender viewer: [self viewer]];
}

@end

@implementation OrthogonalMPRViewer (SekhVet)

- (void) sekhmetConfigurePresetItem:(NSToolbarItem*) toolbarItem
{
    [SekhmetOrientation configurePresetToolbarItem: toolbarItem viewer: [self viewer] target: self];
}

- (void) sekhmetApplyHangingProtocol
{
    if( [self windowWillClose] || [self window] == nil) return;   // SekhVet Paket CS (fork review 15): scheduled 0.5 s after showWindow:; windowWillClose: also cancels it
    [SekhmetOrientation applyToOrthogonalMPR: self];
}

- (void) sekhmetPresetDidChange:(NSNotification*) n
{
    [SekhmetOrientation updatePresetToolbarItemInWindow: [self window] viewer: [self viewer]];
}

- (IBAction) sekhmetPresetChanged:(id) sender
{
    [SekhmetOrientation presetPopupChanged: sender viewer: [self viewer]];
}

@end

// SekhVet Paket CV: the MPR views hand the right mouse button to the VR view (zoom while dragging); a right click WITHOUT
// drag did nothing. It now opens a menu at the pointer with the tools of the MPR tool palette and the ROI tools; the
// choice becomes the tool of the left mouse button, exactly as a click into the palette (setTool:).
@implementation MPRController (SekhVetToolsMenu)

static NSString* sekhmetToolTitle( long tag)
{
    switch( tag)
    {
        case tWL:        return NSLocalizedString( @"Contrast", nil);
        case tTranslate: return NSLocalizedString( @"Move", nil);
        case tZoom:      return NSLocalizedString( @"Magnify", nil);
        case tRotate:    return NSLocalizedString( @"Rotate", nil);
        case tNext:      return NSLocalizedString( @"Scroll", nil);
        case tCamera3D:  return NSLocalizedString( @"3D Rotate", nil); // SekhVet Paket DQ: was missing, the way back to it led only through the palette
        default:         return nil;
    }
}

- (NSMenu*) sekhmetToolsMenu
{
    NSMenu *menu = [[[NSMenu alloc] initWithTitle: NSLocalizedString( @"Tools", nil)] autorelease];
    long current = [[toolsMatrix selectedCell] tag];
    NSButtonCell *roiCell = ([toolsMatrix numberOfColumns] > 6) ? [toolsMatrix cellAtRow: 0 column: 6] : nil;

    for( NSButtonCell *cell in [toolsMatrix cells])
    {
        if( cell == roiCell || [cell isEnabled] == NO) continue;
        NSString *title = sekhmetToolTitle( [cell tag]);
        if( title == nil) continue;
        NSMenuItem *item = [[[NSMenuItem alloc] initWithTitle: title action: @selector(sekhmetToolFromMenu:) keyEquivalent: @""] autorelease];
        [item setTarget: self];
        [item setTag: [cell tag]];
        NSImage *im = [[[cell image] copy] autorelease];
        if( im) { [im setSize: NSMakeSize( 16, 16)]; [item setImage: im]; }
        if( [cell tag] == current && [toolsMatrix selectedCell] != roiCell) [item setState: NSControlStateValueOn];
        [menu addItem: item];
    }

    NSMenu *sub = [[[NSMenu alloc] initWithTitle: NSLocalizedString( @"ROI", nil)] autorelease];
    for( NSMenuItem *pi in [popupRoi itemArray])
    {
        if( [pi isSeparatorItem]) { if( [sub numberOfItems]) [sub addItem: [NSMenuItem separatorItem]]; continue; }
        if( [pi tag] <= 0 || [self imageForROI: (ToolMode) [pi tag]] == nil) continue;   // first item = the popup itself
        NSMenuItem *item = [[[NSMenuItem alloc] initWithTitle: [pi title] action: @selector(sekhmetToolFromMenu:) keyEquivalent: @""] autorelease];
        [item setTarget: self];
        [item setTag: [pi tag]];
        NSImage *im = [[[self imageForROI: (ToolMode) [pi tag]] copy] autorelease];
        if( im) { [im setSize: NSMakeSize( 16, 16)]; [item setImage: im]; }
        if( [toolsMatrix selectedCell] == roiCell && [pi tag] == current) [item setState: NSControlStateValueOn];
        [sub addItem: item];
    }
    if( [sub numberOfItems])
    {
        if( [menu numberOfItems]) [menu addItem: [NSMenuItem separatorItem]];
        NSMenuItem *roiItem = [[[NSMenuItem alloc] initWithTitle: NSLocalizedString( @"ROI", nil) action: nil keyEquivalent: @""] autorelease];
        [roiItem setSubmenu: sub];
        [menu addItem: roiItem];
    }
    return [menu numberOfItems] ? menu : nil;
}

- (IBAction) sekhmetToolFromMenu:(id) sender
{
    long tag = [sender tag];
    [toolsMatrix selectCellWithTag: tag];   // the palette follows; an ROI tool is put into the ROI cell by setROIToolTag:
    [self setTool: sender];                 // setToolIndex: + setROIToolTag: with the sender's tag
}

@end
