//
//  SekhmetToolbarMore.h
//  SekhVet Paket EP (06.11.2026): the toolbar buttons that do not fit (small screen, Double MPR) open as a strip below
//  the toolbar - fully usable, not only the ">>" menu to the right. Button "More" at the left end of the 2D viewer and
//  MPR toolbars, Vet Tools > Show Hidden Toolbar Buttons (Option-Cmd-T). Closes on a click into the image, Esc, or
//  the button again.
//

#import <Cocoa/Cocoa.h>

extern NSString* const SekhmetToolbarMoreItemIdentifier;   // "SekhmetToolbarMore"

@interface SekhmetToolbarMore : NSObject

+ (void) configureToolbarItem:(NSToolbarItem*) item;                       // label, picture, action
+ (void) ensureItemInToolbar:(NSToolbar*) toolbar defaultsKey:(NSString*) key; // once at the left end of a saved toolbar
+ (void) toggleForWindow:(NSWindow*) window;                               // window = the one that carries the toolbar
+ (void) toggleForKeyWindow;                                              // menu / shortcut: toolbar of the front viewer or MPR
+ (BOOL) isOpen;
+ (void) close;

#if SEKHVET_TESTHAKEN
+ (void) debugFromEnvironment;   // SEKHVET_TOOLBAR_MORE_TEST=<s>
#endif
@end
