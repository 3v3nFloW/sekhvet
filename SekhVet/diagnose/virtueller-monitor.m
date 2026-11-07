// SekhVet Paket EK: a second, virtual monitor for tests that need a real second NSScreen (private CoreGraphics API, diagnosis only).
// Build: clang -fobjc-arc -framework Foundation -framework CoreGraphics virtueller-monitor.m -o /tmp/virtueller-monitor
// Call:  virtueller-monitor <seconds> [serial]
// The monitor does NOT end with the process (macOS 26, seen 01.11.2026): it stays online until the next login, and
// disabling it has no effect. Mirror it onto another one to get back to a single NSScreen (CGConfigureDisplayMirrorOfDisplay).
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@interface CGVirtualDisplayDescriptor : NSObject
@property (retain, nonatomic) NSString *name;
@property (nonatomic) unsigned int maxPixelsHigh, maxPixelsWide, serialNum, productID, vendorID;
@property (nonatomic) CGSize sizeInMillimeters;
@property (nonatomic) CGPoint whitePoint, redPrimary, greenPrimary, bluePrimary;
- (void) setDispatchQueue:(dispatch_queue_t) q;
@end
@interface CGVirtualDisplayMode : NSObject
- (instancetype) initWithWidth:(unsigned int) w height:(unsigned int) h refreshRate:(double) r;
@end
@interface CGVirtualDisplaySettings : NSObject
@property (nonatomic) unsigned int hiDPI;
@property (retain, nonatomic) NSArray *modes;
@end
@interface CGVirtualDisplay : NSObject
- (instancetype) initWithDescriptor:(CGVirtualDisplayDescriptor*) d;
- (BOOL) applySettings:(CGVirtualDisplaySettings*) s;
@property (readonly, nonatomic) unsigned int displayID;
@end

int main( int argc, char **argv)
{
    @autoreleasepool
    {
        int sekunden = argc > 1 ? atoi( argv[ 1]) : 60;
        CGVirtualDisplayDescriptor *d = [[NSClassFromString( @"CGVirtualDisplayDescriptor") alloc] init];
        [d setDispatchQueue: dispatch_get_main_queue()];
        d.name = @"SekhVet Test";
        d.maxPixelsWide = 1920; d.maxPixelsHigh = 1080;
        d.sizeInMillimeters = CGSizeMake( 600, 340);
        d.vendorID = 0x5356; d.productID = 0x0001; d.serialNum = argc > 2 ? atoi( argv[ 2]) : 4711;   // a Mac without a monitor: the first one only replaces the headless screen, start a second with another serial
        d.whitePoint = CGPointMake( 0.3125, 0.3291); d.redPrimary = CGPointMake( 0.64, 0.33);
        d.greenPrimary = CGPointMake( 0.30, 0.60); d.bluePrimary = CGPointMake( 0.15, 0.06);
        CGVirtualDisplay *m = [[NSClassFromString( @"CGVirtualDisplay") alloc] initWithDescriptor: d];
        CGVirtualDisplaySettings *s = [[NSClassFromString( @"CGVirtualDisplaySettings") alloc] init];
        s.hiDPI = 0;
        s.modes = @[ [[NSClassFromString( @"CGVirtualDisplayMode") alloc] initWithWidth: 1920 height: 1080 refreshRate: 60]];
        BOOL ok = [m applySettings: s];
        printf( "virtual display id %u, settings %d, online displays follow\n", [m displayID], (int) ok);
        fflush( stdout);
        [[NSRunLoop mainRunLoop] runUntilDate: [NSDate dateWithTimeIntervalSinceNow: sekunden]];
    }
    return 0;
}
