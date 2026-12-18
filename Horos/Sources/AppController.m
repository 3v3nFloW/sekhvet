/*=========================================================================
 This file is part of the Horos Project (www.horosproject.org)
 
 Horos is free software: you can redistribute it and/or modify
 it under the terms of the GNU Lesser General Public License as published by
 the Free Software Foundation,  version 3 of the License.
 
 The Horos Project was based originally upon the OsiriX Project which at the time of
 the code fork was licensed as a LGPL project.  However, not all of the the source-code
 was properly documented and file headers were not all updated with the appropriate
 license terms. The Horos Project, originally was licensed under the  GNU GPL license.
 However, contributors to the software since that time have agreed to modify the license
 to the GNU LGPL in order to be conform to the changes previously made to the
 OsiriX Project.
 
 Horos is distributed in the hope that it will be useful, but
 WITHOUT ANY WARRANTY EXPRESS OR IMPLIED, INCLUDING ANY WARRANTY OF
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE OR USE.  See the
 GNU Lesser General Public License for more details.
 
 You should have received a copy of the GNU Lesser General Public License
 along with Horos.  If not, see http://www.gnu.org/licenses/lgpl.html
 
 Prior versions of this file were published by the OsiriX team pursuant to
 the below notice and licensing protocol.
 ============================================================================
 Program:   OsiriX
  Copyright (c) OsiriX Team
  All rights reserved.
  Distributed under GNU - LGPL
  
  See http://www.osirix-viewer.com/copyright.html for details.
     This software is distributed WITHOUT ANY WARRANTY; without even
     the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR
     PURPOSE.
 ============================================================================*/

//diskutil erasevolume HFS+ "ramdisk" `hdiutil attach -nomount ram://1165430`
#import "SystemConfiguration/SCDynamicStoreCopySpecific.h"
#import "SekhmetTesthaken.h" // SekhVet: Testhaken nur mit Build-Flag SEKHVET_TESTHAKEN=1
#import "SekhmetUpdate.h" // SekhVet Paket CB: Update-Pruefung gegen GitHub
#import "SekhmetToolbarMore.h" // SekhVet Paket EP
#import "SekhmetDCMViewKategorie.h" // SekhVet Paket FR: Cmd-T text annotation
#import "MPRController.h" // SekhVet Paket GA
#import "SekhmetArchivExport.h" // SekhVet Paket ER: Archiv-Export
#import "Anonymization.h" // SekhVet Paket ES: Testhaken
#import "SekhmetUeberlagerung.h" // SekhVet Paket CJ: Ueberlagern
#include <CoreFoundation/CoreFoundation.h>
#include <ApplicationServices/ApplicationServices.h>

#import "ToolbarPanel.h"
#import "ThumbnailsListPanel.h"
#import "SekhmetOrientation.h" // Sekhmet
#import "SekhmetDisplayPanel.h" // Sekhmet
#import "SekhmetSpine.h" // Sekhmet
#import "SekhmetNorberg.h" // SekhVet Paket U
#import "SekhmetUSKalibrierung.h" // SekhVet Paket BH
#import "SekhmetDICOMweb.h" // Sekhmet
#import "SekhmetImport.h" // SekhVet Paket G
#import "SekhmetSettingsImport.h" // SekhVet Paket EI: Einstellungen aus Horos / OsiriX uebernehmen
#import "SekhmetStudienDB.h" // SekhVet Paket DR
#import "SekhmetEinstellungen.h" // SekhVet Paket DZ
#import "SekhmetBefundVersand.h" // SekhVet Paket EV
#import "SekhmetDICOMExport.h" // SekhVet Paket FF
#import "SekhmetTeachingCase.h" // SekhVet Paket FI
#import "SekhmetLehrfallBrowser.h" // SekhVet Paket FL
#import "SekhmetBefundFelder.h" // SekhVet Paket EW
#import "SekhmetOrientationPanel.h"
#import "SekhmetWindowing.h"
#import "SekhmetOpening.h"
#import "SekhmetRename.h" // SekhVet Paket BC // SekhVet Paket AE
#import "SekhmetScreenshot.h" // SekhVet Paket FV
#import "AppController.h"
#import "PreferencesWindowController.h"
#import "BrowserController.h"
#import "BrowserControllerDCMTKCategory.h"
#import "ViewerController.h"
#import "XMLController.h"
#import "NSFont_OpenGL.h"
#import "DicomFile.h"
#import "DCM.h"
#import "PluginManager.h"
#import "DCMTKQueryRetrieveSCP.h"
#import "BLAuthentication.h"
#import "AppControllerDCMTKCategory.h"
#import "DefaultsOsiriX.h"
#import "OrthogonalMPRViewer.h"
#import "OrthogonalMPRPETCTViewer.h"
#import "NavigatorView.h"
#import "WindowLayoutManager.h"
#import "QueryController.h"
#import "N2Shell.h"
#import "NSSplitViewSave.h"
#import "altivecFunctions.h"
#import "NSUserDefaultsController+OsiriX.h"
#import <N2Debug.h>
#import "NSFileManager+N2.h"
#import <objc/runtime.h>
#import "NSPanel+N2.h"
#ifndef OSIRIX_LIGHT
#import "BonjourPublisher.h"
#ifndef MACAPPSTORE
#import "Reports.h"
#import "VRView.h"
#endif
#endif
#import "PluginManagerController.h"
#import "OSIWindowController.h"
#import "Notifications.h"
#import "WaitRendering.h"
#import "WebPortal.h"
#import "DicomImage.h"
#import "ThreadsManager.h"
#import "NSThread+N2.h"
#import "DicomDatabase.h"
#import "N2MutableUInteger.h"
#import "Window3DController.h"
#import "N2Stuff.h"
#import "OSIGeneralPreferencePanePref.h"
#import "Security/Security.h"
#import "Security/SecRequirement.h"
#import "Security/SecCode.h"
#import "PFMoveApplication.h"
#import "OSIGeneralPreferencePanePref.h"
#import "NSArray+N2.h"
#import "DICOMTLS.h"
#import "DicomStudy.h"
#import "SRAnnotation.h"
#import "Reports.h"
#import "WebPortalDatabase.h"
#import "NSString+SymlinksAndAliases.h"
#include <OpenGL/OpenGL.h>

#include <kdu_OsiriXSupport.h>

#include <execinfo.h>
#include <libproc.h>
#include <stdio.h>
#include <stdlib.h>

#import "url.h"
#include <OpenJPEG/opj_config.h>
#define BUILTIN_DCMTK YES

#define MAXSCREENS 10

//ToolbarPanelController *toolbarPanel[ MAXSCREENS] = {nil, nil, nil, nil, nil, nil, nil, nil, nil, nil};
ThumbnailsListPanel *thumbnailsListPanel[ MAXSCREENS] = {nil, nil, nil, nil, nil, nil, nil, nil, nil, nil};

static NSMenu *mainMenuCLUTMenu = nil, *mainMenuWLWWMenu = nil, *mainMenuConvMenu = nil, *mainOpacityMenu = nil;
static NSDictionary *previousWLWWKeys = nil, *previousCLUTKeys = nil, *previousConvKeys = nil, *previousOpacityKeys = nil;
static BOOL checkForPreferencesUpdate = YES;
static PluginManager *pluginManager = nil;
static unsigned char *LUT12toRGB = nil;
static BOOL canDisplay12Bit = NO;
static NSInvocation *fill12BitBufferInvocation = nil;
//static NSString *appStartingDate = nil;

BOOL					NEEDTOREBUILD = NO;
BOOL					COMPLETEREBUILD = NO;
BOOL					USETOOLBARPANEL = NO;
//short					Altivec = 1;
short                   Use_kdu_IfAvailable = 0;
AppController			*appController = nil;
DCMTKQueryRetrieveSCP   *dcmtkQRSCP = nil, *dcmtkQRSCPTLS = nil;
NSRecursiveLock			*PapyrusLock = nil, *STORESCP = nil, *STORESCPTLS = nil;			// Papyrus is NOT thread-safe
NSMutableArray			*accumulateAnimationsArray = nil, *recentStudies = nil;
NSMutableDictionary     *recentStudiesAlbums = nil;
BOOL					accumulateAnimations = NO;

AppController* OsiriX = nil;

extern int delayedTileWindows;
extern NSString* getMacAddress(void);

enum	{kSuccess = 0,
        kCouldNotFindRequestedProcess = -1, 
        kInvalidArgumentsError = -2,
        kErrorGettingSizeOfBufferRequired = -3,
        kUnableToAllocateMemoryForBuffer = -4,
        kPIDBufferOverrunError = -5};

#include <sys/sysctl.h>

#include <netdb.h>
#include <unistd.h>
#include <netinet/in.h>
#include <arpa/inet.h>


#ifdef OSIRIX_LIGHT
void exitOsiriX(void)
{
	[NSException raise: @"JPEG error exception raised" format: @"JPEG error exception raised - See Console.app for error message"];
}
#endif

static char *privateIPstring = nil;

const char *GetPrivateIP()
{
	if( privateIPstring == nil)
	{
		struct			hostent *h;
		static char		hostname[ 100];
		
		gethostname(hostname, 99);
		
		if ((h=gethostbyname(hostname)) == NULL)
		{
			NSLog( @"**** Cannot GetPrivateIP -> will use hostname");
			
			privateIPstring = (char*) malloc( 100);
			strcpy( privateIPstring, hostname);
		}
		else
		{
			privateIPstring = (char*) malloc( 100);
			strcpy( privateIPstring, (char*) inet_ntoa(*((struct in_addr *)h->h_addr)));
		}
	}
	
	return privateIPstring;
}

// SekhVet Paket CT: YES if the process runs the same executable file as we do. Used before any signal is
// sent to another process, so that a Horos or OsiriX running next to SekhVet is never hit.
BOOL SekhVetPIDRunsOwnExecutable(pid_t pid);
BOOL SekhVetPIDRunsOwnExecutable(pid_t pid)
{
    static char ownPath[PROC_PIDPATHINFO_MAXSIZE] = {0};
    
    if (pid <= 0)
        return NO;
    
    if (ownPath[0] == 0 && proc_pidpath(getpid(), ownPath, sizeof(ownPath)) <= 0)
    {
        ownPath[0] = 0;
        return NO;
    }
    
    char otherPath[PROC_PIDPATHINFO_MAXSIZE] = {0};
    if (proc_pidpath(pid, otherPath, sizeof(otherPath)) <= 0)
        return NO;
    
    return strcmp(ownPath, otherPath) == 0;
}

// SekhVet Paket CT: replaces GetAllPIDsForProcessName / GetAllPIDsForProcessNameUsingLibproc, which matched by
// process NAME ("Horos") and therefore also found a real Horos.
static int GetAllPIDsForOwnExecutableUsingLibproc(pid_t returnedPIDs[],
                                                  const unsigned int returnedPIDsCapacity,
                                                  unsigned int* matchesFound,
                                                  int* processListError)
{
    if (returnedPIDs == NULL || returnedPIDsCapacity == 0 || matchesFound == NULL)
        return kInvalidArgumentsError;

    memset(returnedPIDs, 0, returnedPIDsCapacity * sizeof(pid_t));
    *matchesFound = 0;
    if (processListError != NULL)
        *processListError = 0;

    int pidCapacity = proc_listallpids(NULL, 0);
    if (pidCapacity <= 0)
    {
        if (processListError != NULL)
            *processListError = errno;
        return kErrorGettingSizeOfBufferRequired;
    }

    pidCapacity += 64; // Leave room for processes created between the sizing and retrieval calls.
    pid_t *pids = calloc(pidCapacity, sizeof(pid_t));
    if (pids == NULL)
    {
        if (processListError != NULL)
            *processListError = ENOMEM;
        return kUnableToAllocateMemoryForBuffer;
    }

    int pidCount = proc_listallpids(pids, pidCapacity * sizeof(pid_t));
    if (pidCount < 0)
    {
        if (processListError != NULL)
            *processListError = errno;
        free(pids);
        return kErrorGettingSizeOfBufferRequired;
    }

    for (int index = 0; index < pidCount; index++)
    {
        if (pids[index] <= 0)
            continue;

        if (SekhVetPIDRunsOwnExecutable(pids[index]))
        {
            if (*matchesFound >= returnedPIDsCapacity)
            {
                free(pids);
                return kPIDBufferOverrunError;
            }

            returnedPIDs[*matchesFound] = pids[index];
            (*matchesFound)++;
        }
    }

    free(pids);
    return *matchesFound == 0 ? kCouldNotFindRequestedProcess : kSuccess;
}

NSString* documentsDirectoryFor(int mode, NSString *url) { // __deprecated
	return [DicomDatabase baseDirPathForMode:mode path:url];
}

NSString* documentsDirectory() { // __deprecated
	return [DicomDatabase defaultBaseDirPath];
}

static volatile BOOL converting = NO;

NSString* filenameWithDate( NSString *inputfile)
{
	NSDictionary	*fattrs = [[NSFileManager defaultManager] attributesOfItemAtPath:inputfile error:NULL];
	NSDate			*createDate;
	NSNumber		*fileSize;
	
	createDate = [fattrs objectForKey:NSFileModificationDate];
	fileSize = [fattrs objectForKey:NSFileSize];
	
	if( createDate == nil) createDate = [NSDate date];
	
	return [[[[inputfile lastPathComponent] stringByDeletingPathExtension] stringByAppendingFormat:@"%@-%d-%@", [createDate descriptionWithCalendarFormat:@"%Y-%m-%d-%H-%M-%S" timeZone:nil locale:nil], [fileSize intValue], [[inputfile stringByDeletingLastPathComponent]lastPathComponent]] stringByAppendingString:@".dcm"];
}

NSString* convertDICOM( NSString *inputfile)
{
	if( inputfile == nil)
		return nil;
	
	NSString *outputfile = [[[DicomDatabase defaultDatabase] tempDirPath] stringByAppendingPathComponent:filenameWithDate(inputfile)];
	
	if ([[NSFileManager defaultManager] fileExistsAtPath:outputfile])
		return outputfile;
	
	converting = YES;
	NSLog(@"convertDICOM - FAILED to use current DICOM File Parser : %@", inputfile);
	#ifndef OSIRIX_LIGHT
	[[[BrowserController currentBrowser] database] decompressFilesAtPaths:@[inputfile] intoDirAtPath:[outputfile stringByDeletingLastPathComponent]];
	#endif
	return outputfile;
}

int dictSort(id num1, id num2, void *context)
{
    return [[num1 objectForKey:@"AETitle"] caseInsensitiveCompare: [num2 objectForKey:@"AETitle"]];
}

//#define kHasAltiVecMask    ( 1 << gestaltPowerPCHasVectorInstructions )  // used in  looking for a g4 
//
//short HasAltiVec ( )
//{
//	Boolean			hasAltiVec = 0;
//	OSErr			err;       
//	SInt32			ppcFeatures;
//	
//	err = Gestalt ( gestaltPowerPCProcessorFeatures, &ppcFeatures );       
//	if ( err == noErr)       
//	{             
//		if ( ( ppcFeatures & kHasAltiVecMask) != 0 )
//		{
//			hasAltiVec = 1;
//			NSLog(@"AltiVEC is available");
//		}
//	}       
//	return hasAltiVec;                   
//}

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

//SInt32 osVersion()
//{
//	OSErr						err;       
//	SInt32						osVersion;
//	
//	err = Gestalt ( gestaltSystemVersion, &osVersion );       
//	if ( err == noErr)       
//	{
//		return osVersion;
//	}
//	return 0;                   
//}

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

NSRect screenFrame()
{
	int i = 0;
	float height = 0.0;
	float width = 0.0;
	float singleWidth = 0.0;
	int screenCount = [[NSScreen screens] count];
	NSRect frame;
	NSRect screenRect;
	switch ([[NSUserDefaults standardUserDefaults] integerForKey: @"MULTIPLESCREENS"])
	{
		case 0:		// use main screen only
			screenRect    = [[[NSScreen screens] objectAtIndex:0] visibleFrame];
			screenRect = [SekhmetDisplayPanel areaForScreen: [[NSScreen screens] objectAtIndex:0] frame: screenRect]; // Sekhmet
		break;
		
		case 1:		// use second screen only
			if (screenCount == 2)
			{
				screenRect = [[[NSScreen screens] objectAtIndex: 1] visibleFrame];
			}
			else if ( screenCount > 2)
			{
				//multiple monitors. Need to span at least two monitors for viewing if they are the same size.
				height = [[[NSScreen screens] objectAtIndex:1] frame].size.height;
				singleWidth = width = [[[NSScreen screens] objectAtIndex:1] frame].size.width;
				for (i = 2; i < screenCount; i ++)
				{
					frame = [[[NSScreen screens] objectAtIndex:i] frame];
					if (frame.size.height == height && frame.size.width == singleWidth)
						width = frame.size.width;
				}	
				screenRect = NSMakeRect([[[NSScreen screens] objectAtIndex:1] frame].origin.x, 
										[[[NSScreen screens] objectAtIndex:1] frame].origin.y,
										width,
										height);	
			}
			else //only one screen
			{
				screenRect    = [[[NSScreen screens] objectAtIndex:0] visibleFrame];
			}
		break;
		
		case 2:		// use all screens
			height = [[[NSScreen screens] objectAtIndex:0] frame].size.height;
			singleWidth = width = [[[NSScreen screens] objectAtIndex:0] frame].size.width;
			for (i = 1; i < screenCount; i ++)
			{
				frame = [[[NSScreen screens] objectAtIndex:i] frame];
				if (frame.size.height == height && frame.size.width == singleWidth)
					width = frame.size.width;
			}
			screenRect = NSMakeRect([[[NSScreen screens] objectAtIndex:0] frame].origin.x, 
										[[[NSScreen screens] objectAtIndex:0] frame].origin.y,
										width,
										height);
			//screenRect    = [[[NSScreen screens] objectAtIndex:0] visibleFrame];
			
			
		break;
	}
	return screenRect;
}

/*#import <Foundation/Foundation.h>

// This function takes as parameter the data of the aliases  
// stored in the com.apple.LaunchServices.plist file.  
// It returns the resolved path as string.  
static NSString *getResolvedAliasPath(NSData* inData)  
{  
    NSString *outPath = nil;  
    if(inData != nil)  
    {  
        const void *theDataPtr = [inData bytes];  
        NSUInteger theDataLength = [inData length];  
        if(theDataPtr != nil && theDataLength > 0)  
        {  
            // Create an AliasHandle from the NSData  
            AliasHandle theAliasHandle;  
            theAliasHandle = (AliasHandle)NewHandle(theDataLength);  
            bcopy(theDataPtr, *theAliasHandle, theDataLength);  
			
            FSRef theRef;  
            Boolean wChang;  
            OSStatus err = noErr;  
            err = FSResolveAlias(NULL, theAliasHandle, &theRef, &wChang);  
            if(err == noErr)  
            {  
                // The path was resolved.  
                char path[1024];  
                err = FSRefMakePath(&theRef, (UInt8*)path, sizeof(path));  
                if(err == noErr)  
                    outPath = [NSString stringWithUTF8String:path];  
            }  
            else  
            {  
                // If we can't resolve the alias (file not found),  
                // we can still return the path.  
                CFStringRef tmpPath = NULL;  
                err = FSCopyAliasInfo(theAliasHandle, NULL, NULL,  
                                      &tmpPath, NULL, NULL);  
				
                if(err == noErr && tmpPath != NULL)  
                    outPath = [(NSString*)tmpPath autorelease];  
            }  
			
            DisposeHandle((Handle)theAliasHandle);  
        }  
    }  
	
    return outPath;  
}*/

void exceptionHandler(NSException *exception)
{
    N2LogExceptionWithStackTrace(exception);
}

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————


#import "JRSwizzle.h"

@implementation NSWindow (FFS)
- (BOOL) HOROS_showsFullScreenButton {
    return NO;
}
@end




@interface AppController (Dummy)

- (void)AddCurrentWLWW:(id)dummy;
- (void)ApplyConv:(id)dummy;
- (void)AddConv:(id)dummy;
- (void)addPreferencesFromURL:(id)dummy;
- (BOOL)showsFullScreenButton;

@end

@implementation AppController

@synthesize checkAllWindowsAreVisibleIsOff, filtersMenu, windowsTilingMenuRows, recentStudiesMenu, windowsTilingMenuColumns, isSessionInactive, dicomBonjourPublisher = BonjourDICOMService, XMLRPCServer;
@synthesize bonjourPublisher = _bonjourPublisher;

+ (NSOperatingSystemVersion)operatingSystemVersion {
    NSProcessInfo *info = [NSProcessInfo processInfo];
    if ([info respondsToSelector:@selector(operatingSystemVersion)])
        return [info operatingSystemVersion];
    
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    SInt32 major = 0, minor = 0, patch = 0;
    Gestalt(gestaltSystemVersionMajor, &major);
    Gestalt(gestaltSystemVersionMinor, &minor);
    Gestalt(gestaltSystemVersionBugFix, &patch);
#pragma clang diagnostic pop
    
    NSOperatingSystemVersion version = {major, minor, patch};
    return version;
}

+(BOOL) hasMacOSX1083
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion == 10 && v.minorVersion == 8 && v.patchVersion == 3);
}

+ (BOOL)hasMacOSXSierra
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion > 10 || v.minorVersion >= 12);
}

+(BOOL) hasMacOSXElCapitan
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion > 10 || v.minorVersion >= 11);
}

+(BOOL) hasMacOSXYosemite
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion > 10 || v.minorVersion >= 10);
}

+(BOOL) hasMacOSXMaverick
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion > 10 || v.minorVersion >= 9);
}

+(BOOL) hasMacOSXMountainLion
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion > 10 || v.minorVersion >= 8);
}

+(BOOL) hasMacOSXLion
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion > 10 || v.minorVersion >= 7);
}

+(BOOL) hasMacOSXSnowLeopard
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion > 10 || v.minorVersion >= 6);
}

+(BOOL) hasMacOSXLeopard
{
    NSOperatingSystemVersion v = [self.class operatingSystemVersion];
    return (v.majorVersion > 10 || v.minorVersion >= 5);
}

+ (void) createNoIndexDirectoryIfNecessary:(NSString*) path { // __deprecated
	[[NSFileManager defaultManager] confirmNoIndexDirectoryAtPath:path];
}

+ (void) pause
{
	[[AppController sharedAppController] performSelectorOnMainThread: @selector(pause) withObject: nil waitUntilDone: NO];
}

- (void)applicationDidChangeScreenParameters:(NSNotification *)aNotification {
    [self updateScreenParameters];
}

- (void)updateScreenParameters {
    NSMutableArray *screenParameters = [NSMutableArray array];
    for (NSScreen *screen in [NSScreen screens])
        [screenParameters addObject:@[screen.deviceDescription, @(screen.frame)]];
    
    static NSArray *previousScreenParameters = nil;
    if ([screenParameters isEqual:previousScreenParameters])
        return;
    
    [[AppController sharedAppController] closeAllViewers:self];

    [AppController resetThumbnailsList];
    
    previousScreenParameters = screenParameters;
}

+ (void) resetThumbnailsList
{
	int numberOfScreens = [[NSScreen screens] count] + 1; //Just in case, we connect a second monitor when using Horos.
	
	for( int i = 0; i < MAXSCREENS; i++)
    {
		thumbnailsListPanel[ i] = nil;
	}
    
	for( int i = 0; i < numberOfScreens; i++)
		thumbnailsListPanel[ i] = [[ThumbnailsListPanel alloc] initForScreen: i];
}

+ (void) resizeWindowWithAnimation:(NSWindow*) window newSize: (NSRect) newWindowFrame
{
	if( [[NSUserDefaults standardUserDefaults] boolForKey:@"NSWindowsSetFrameAnimate"])
	{
		@try
		{
			NSDictionary *windowResize = [NSDictionary dictionaryWithObjectsAndKeys:
                                          window, NSViewAnimationTargetKey,
                                          [NSValue valueWithRect: newWindowFrame],
                                          NSViewAnimationEndFrameKey,
                                          nil];
			
			if( accumulateAnimations)
			{
				if( accumulateAnimationsArray == nil) accumulateAnimationsArray = [NSMutableArray array];
				[accumulateAnimationsArray addObject: windowResize];
			}
			else
			{
				[OSIWindowController setDontEnterWindowDidChangeScreen: YES];
				
				NSViewAnimation * animation = [[NSViewAnimation alloc] initWithViewAnimations: [NSArray arrayWithObjects: windowResize, nil]];
				[animation setAnimationBlockingMode: NSAnimationBlocking];
				[animation setDuration: 0.15];
				[animation startAnimation];
                
				[OSIWindowController setDontEnterWindowDidChangeScreen: NO];
			}
		}
		@catch( NSException *e)
		{
			NSLog( @"resizeWindowWithAnimation exception: %@", e);
		}
	}
	else
	{
		[window setFrame: newWindowFrame display: YES];
	}
}

//+(ToolbarPanelController*)toolbarForScreen:(NSScreen*)screen
//{
//    NSArray* screens = [NSScreen screens];
//    NSUInteger i = [screens indexOfObject:screen];
//    
//    if( i == NSNotFound)
//        return nil;
//    
//    if( i>= MAXSCREENS)
//        return nil;
//    
//    return toolbarPanel[i];
//}

+ (ThumbnailsListPanel*)thumbnailsListPanelForScreen:(NSScreen*)screen
{
    NSArray* screens = [NSScreen screens];
    NSUInteger i = [screens indexOfObject:screen];
    
    if( i == NSNotFound)
        return nil;
    
    if( i>= MAXSCREENS)
        return nil;
    
    return thumbnailsListPanel[i];
}

#ifdef WITH_IMPORTANT_NOTICE
+ (void) displayImportantNotice:(id) sender
{
	
}
#endif

+ (BOOL) isKDUEngineAvailable
{
	return kdu_available();
}

+ (void) checkForPreferencesUpdate: (BOOL) b
{
	checkForPreferencesUpdate = b;
}

// SekhVet Paket CT: runs once per installation, before the defaults are registered.
// Since 1.0 the DICOM listener and its C-FIND / C-GET services are OFF on a fresh install. An installation that
// already existed (STARTCOUNT is written on every launch) and never stored these switches was running with the
// old default (on): that value is stored now, so existing setups keep receiving. Existing installations are also
// not asked the update question again.
+ (void) sekhvetMigrateDefaultsOnce
{
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSString *domain = [[NSBundle mainBundle] bundleIdentifier];
    NSDictionary *stored = domain ? [d persistentDomainForName: domain] : nil;
    
    if( [stored objectForKey: @"SekhVetDefaultsMigratedCT"]) return;
    
    if( [stored objectForKey: @"STARTCOUNT"]) // existing installation
    {
        for( NSString *key in @[@"STORESCP", @"activateCFINDSCP", @"activateCGETSCP"])
            if( [stored objectForKey: key] == nil)
                [d setBool: YES forKey: key];
        
        [d setBool: YES forKey: @"SekhVetUpdateConsentAsked"];
    }
    
    [d setBool: YES forKey: @"SekhVetDefaultsMigratedCT"];
}

// SekhVet Paket GD (07.12.2026, security review): the HTTP XML-RPC server (port 8080, no login, can delete studies),
// the web portal (3333) and Bonjour database sharing (8780, password not enforced) are inherited Horos servers without
// adequate protection. In a release build they cannot be switched on, and a value stored by an older version is reset
// at every start. A test build keeps them: the headless tests drive SekhVet over XML-RPC.
// Not affected: the DICOM listener and finding / announcing DICOM nodes over Bonjour.
+ (BOOL) sekhvetLegacyServersAllowed
{
#if SEKHVET_TESTHAKEN
    return sekhvetTesthaken( "SEKHVET_LEGACY_SERVERS_OFF") == NULL;   // SekhVet Paket GH: test build can behave like the release
#else
    return NO;
#endif
}

+ (void) sekhvetLegacyServersOff
{
    if( [AppController sekhvetLegacyServersAllowed]) return;

    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    for( NSString *key in @[@"httpXMLRPCServer", @"httpWebServer", @"bonjourSharing"])
    {
        if( [d boolForKey: key])
        {
            [d setBool: NO forKey: key];
            NSLog( @"SekhVet: %@ switched off, this server is not available in SekhVet", key);
        }
    }
}

+ (void) cleanOsiriXSubProcesses
{
	const int kPIDArrayLength = 100;
    
    pid_t MyArray [kPIDArrayLength];
    unsigned int NumberOfMatches;
    int Counter, Error;
	
    // SekhVet Paket CT: only processes that run OUR executable are stopped (forked listener children in the
    // multi-process listener mode). The old code matched by process name and could send SIGTERM to a Horos
    // running next to SekhVet; it also killed every process named "CrashReporter" (crash reporter removed).
    if( [[NSUserDefaults standardUserDefaults] boolForKey: @"SingleProcessMultiThreadedListener"] == NO)
    {
        Error = GetAllPIDsForOwnExecutableUsingLibproc( MyArray, kPIDArrayLength, &NumberOfMatches, NULL);
        
        if (Error == 0)
        {
            for (Counter = 0 ; Counter < NumberOfMatches ; Counter++)
            {
                if( MyArray[ Counter] != getpid())
                {
                    NSLog( @"Child Process to kill: %d (PID)", MyArray[ Counter]);
                    kill( MyArray[ Counter], 15);
                    
                    char dir[ 1024];
                    snprintf( dir, sizeof( dir), "%s-%d", "/tmp/lock_process", MyArray[ Counter]);
                    unlink( dir);
                }
            } 
        }
    }
}

// SekhVet Paket CT: a random identifier per installation. It replaces "<Mac serial number>|<login name>",
// which was broadcast to the local network in the Bonjour TXT records. It is only compared for equality
// (to recognise our own Bonjour service), so the format does not matter.
+(NSString*)UID
{
    static NSString *uid = nil;
    
    @synchronized( [AppController class])
    {
        if( uid == nil)
        {
            uid = [[NSUserDefaults standardUserDefaults] stringForKey: @"SekhVetInstallUUID"];
            
            if( uid.length == 0)
            {
                uid = [[NSUUID UUID] UUIDString];
                [[NSUserDefaults standardUserDefaults] setObject: uid forKey: @"SekhVetInstallUUID"];
            }
        }
    }
    
    return uid;
}

+ (void) setUSETOOLBARPANEL: (BOOL) b
{
	USETOOLBARPANEL = b;
}

+ (BOOL) USETOOLBARPANEL
{
	return USETOOLBARPANEL;
}

+ (AppController*) sharedAppController
{
	return appController;
}

+ (void) DNSResolve:(id) o
{
	NSLog( @"start DNSResolve");
	
	for( NSString *s in [[DefaultsOsiriX currentHost] names])
	{
		NSLog( @"%@", s);
	}
	
	NSLog( @"end DNSResolve");
}

+ (NSString*) printStackTrace: (NSException*) e
{
	NSMutableString *r = [NSMutableString string];
	
	@try 
	{
		NSArray * addresses = [e callStackReturnAddresses];
		if( [addresses count])
		{
			void * backtrace_frames[[addresses count]];
			int i = 0;
			for (NSNumber * address in addresses)
			{
				backtrace_frames[i] = (void *)[address unsignedLongValue];
				i++;
			}
			
			char **frameStrings = backtrace_symbols(&backtrace_frames[0], [addresses count]);
			
			if(frameStrings != NULL)
			{
				int x;
				for(x = 0; x < [addresses count]; x++)
				{
					NSString *frame_description = [NSString stringWithUTF8String:frameStrings[ x]];
					NSLog( @"------- %@", frame_description);
					[r appendFormat: @"%@\r", frame_description];
				}
				free( frameStrings);
				frameStrings = nil;
			}
		}
	}
	@catch (NSException * e) 
	{
		N2LogExceptionWithStackTrace(e);
	}
	
	return r;
}

+ (BOOL) willExecutePlugin
{
    return [self willExecutePlugin: nil];
}

+ (BOOL) willExecutePlugin:(id) filter;
{
	BOOL returnValue = YES;
	
	return returnValue;
}

- (void) pause
{ // __deprecated
	[[[BrowserController currentBrowser] database] lock]; // was checkIncomingLock
	sleep( 2);
	[[[BrowserController currentBrowser] database] unlock]; // was checkIncomingLock
}

// Plugins installation
- (void) installPlugins: (NSArray*) pluginsArray
{	
	NSMutableString *pluginNames = [NSMutableString string];
	NSMutableString *replacingPlugins = [NSMutableString string];
	
	NSString *replacing = NSLocalizedString(@" will be replaced by ", @"");
	NSString *strVersion = NSLocalizedString(@" version ", @"");
	
	
	for(NSString *path in pluginsArray)
	{
		[pluginNames appendFormat:@"%@, ", [[path lastPathComponent] stringByDeletingPathExtension]];
		
		NSString *pluginBundleName = [[path lastPathComponent] stringByDeletingPathExtension];
		
		NSURL *bundleURL = [NSURL fileURLWithPath:path.stringByResolvingAlias];
		CFDictionaryRef bundleInfoDict = CFBundleCopyInfoDictionaryInDirectory((CFURLRef)bundleURL);
		
		CFStringRef versionString = nil;
		if(bundleInfoDict != NULL)
        {
			versionString = CFDictionaryGetValue(bundleInfoDict, CFSTR("CFBundleVersion"));
		
            if( versionString == nil)
                versionString = CFDictionaryGetValue(bundleInfoDict, CFSTR("CFBundleShortVersionString"));
        }
        
		NSString *pluginBundleVersion = nil;
		if(versionString != NULL)
            pluginBundleVersion = (__bridge NSString*) versionString;
		else
			pluginBundleVersion = @"";
		
		if (bundleInfoDict != NULL)
			CFRelease(bundleInfoDict);
		
		for(NSDictionary *plug in [PluginManager pluginsList])
		{
			if([pluginBundleName isEqualToString: [plug objectForKey:@"name"]])
			{
				[replacingPlugins appendString: [plug objectForKey:@"name"]];
				[replacingPlugins appendString: strVersion];
				[replacingPlugins appendString: [plug objectForKey:@"version"]];
				[replacingPlugins appendString: replacing];
				[replacingPlugins appendString: pluginBundleName];
				[replacingPlugins appendString: strVersion];
				[replacingPlugins appendString: pluginBundleVersion];
				[replacingPlugins appendString: @".\n\n"];
			}
		}
		
		if( bundleInfoDict)
			CFRelease( bundleInfoDict);
	}
	
	pluginNames = [NSMutableString stringWithString: [pluginNames substringToIndex:[pluginNames length]-2]];
	if([replacingPlugins length]) replacingPlugins = [NSMutableString stringWithString:[replacingPlugins substringToIndex:[replacingPlugins length]-2]];
	
	NSString *msg;
	NSString *areYouSure = NSLocalizedString(@"Are you sure you want to install", @"");
	
	if( [pluginsArray count] == 1)
		msg = [NSString stringWithFormat:NSLocalizedString(@"%@ the plugin named : %@ ?", @""), areYouSure, pluginNames];
	else
		msg = [NSString stringWithFormat:NSLocalizedString(@"%@ the following plugins : %@ ?", @""), areYouSure, pluginNames];
	
	if( [replacingPlugins length])
		msg = [NSString stringWithFormat:@"%@\n\n%@", msg, replacingPlugins];
	
	NSInteger res = NSRunAlertPanel(NSLocalizedString(@"Plugins Installation", @""), @"%@", NSLocalizedString(@"OK", @""), NSLocalizedString(@"Cancel", @""), nil, msg);
	
	if( res)
	{
		for( NSString *path in pluginsArray)
            [PluginManager installPluginFromPath: path];
		
		[PluginManager setMenus: filtersMenu :roisMenu :othersMenu :dbMenu];
		
#ifndef OSIRIX_LIGHT
		// refresh the plugin manager window (if open)
		NSArray *winList = [NSApp windows];		
		for(NSWindow *window in winList)
		{
			if( [[window windowController] isKindOfClass:[PluginManagerController class]])
				[[window windowController] refreshPluginList];
		}
#endif
	}
}

- (NSString *)computerName
{
    return (id)CFBridgingRelease(SCDynamicStoreCopyComputerName(NULL, NULL));
}

- (NSString*) privateIP
{
	return [NSString stringWithUTF8String:GetPrivateIP()];
}

- (IBAction)cancelModal:(id)sender
{
    [NSApp abortModal];
}

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

- (IBAction)okModal:(id)sender
{
    [NSApp stopModal];
}

#ifndef OSIRIX_LIGHT
- (IBAction) autoQueryRefresh:(id)sender
{
	[[QueryController currentAutoQueryController] refreshAutoQR: sender];
}
#endif

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

#pragma mark-

-(IBAction)openHorosWebPage:(id)sender
{
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:URL_HOROS_WEB_PAGE]];
}

// SekhVet Paket CT: help:, openHorosSupport:, openCommunityPage: and sendEmail: (Horos support pages) are removed.
-(IBAction)openBugReportPage:(id)sender
{
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:URL_HOROS_BUG_REPORT_PAGE]];
}

-(IBAction) osirix64bit:(id)sender
{
    // SekhVet Paket CT: there is no "64-bit" download page any more; the callers still exist, so this opens the SekhVet project page.
    if( sender)
        [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:URL_HOROS_VIEWER]];
    else
    {
        NSArray* urls = [NSArray arrayWithObject: [NSURL URLWithString:URL_HOROS_VIEWER]];
        
        [[NSWorkspace sharedWorkspace] openURLs:urls withAppBundleIdentifier: nil options: NSWorkspaceLaunchWithoutActivation additionalEventParamDescriptor: nil launchIdentifiers: nil];
    }
}

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

#pragma mark-

- (void) waitForPID: (NSNumber*) pidNumber
{
	int pid = [pidNumber intValue];
	int rc, state;
	BOOL threadStateChanged = NO;
	NSString *path = [NSString stringWithFormat: @"/tmp/process_state-%d", pid]; 
	
	do
	{
		if( threadStateChanged == NO)
		{
			if( [[NSFileManager defaultManager] fileExistsAtPath: path] && [(NSString*)[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] length] > 0)
			{
				[NSThread currentThread].status = [[NSThread currentThread].status stringByAppendingFormat: NSLocalizedString( @" - %@", nil), [NSString stringWithContentsOfFile:path usedEncoding:NULL error:NULL]];
				[NSThread sleepForTimeInterval: 1];
				threadStateChanged = YES;
			}
		}
        
		rc = waitpid( pid, &state, WNOHANG);
		[NSThread sleepForTimeInterval: 0.1];
	}
	while( rc >= 0);
}


- (void) setAETitleToHostname
{
	char s[_POSIX_HOST_NAME_MAX+1];
	gethostname(s,_POSIX_HOST_NAME_MAX);
	NSString *c = [NSString stringWithUTF8String:s];
	NSRange range = [c rangeOfString: @"."];
	if( range.location != NSNotFound) c = [c substringToIndex: range.location];
	
	if( [c length] > 16)
		c = [c substringToIndex: 16];
	
    if( c.length == 0)
        c = @"SEKHVET"; // SekhVet Paket CT
    
	[[NSUserDefaults standardUserDefaults] setObject: c forKey:@"AETITLE"];
}

//- (void) checkForRestartStoreSCPOrder: (NSTimer*) t
//{
//	if( [[NSFileManager defaultManager] fileExistsAtPath: @"/tmp/RESTARTOSIRIXSTORESCP"])
//	{
//		[NSThread sleepForTimeInterval: 1];
//		[[NSFileManager defaultManager] removeItemAtPath: @"/tmp/RESTARTOSIRIXSTORESCP" error: nil];
//		
//		if ([[NSUserDefaults standardUserDefaults] boolForKey: @"hideListenerError"]) // Only for server mode
//		{
//			NSLog( @"******* RESTARTOSIRIXSTORESCP : killDICOMListenerWait");
//			[self killDICOMListenerWait: YES];
//			
//			[NSThread sleepForTimeInterval: 1];
//						
//			NSLog( @"******* RESTARTOSIRIXSTORESCP : restartSTORESCP");
//			[self restartSTORESCP];
//		}
//	}
//}

- (void) runPreferencesUpdateCheck:(NSTimer*) timer
{
	[updateTimer invalidate];
	updateTimer = nil;
	
	BOOL restartListener = NO;
	BOOL refreshDatabase = NO;
	BOOL refreshColumns = NO;
	BOOL recomputePETBlending = NO;
	BOOL refreshViewer = NO;
	BOOL revertViewer = NO;
	
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	
	if( [NSThread isMainThread] == NO) return;
	
	NSDictionary *dictionaryRepresentation = [defaults dictionaryRepresentation];
	
	if( [dictionaryRepresentation isEqualToDictionary: previousDefaults]) return;
	
    @try {
        if( [[previousDefaults valueForKey: @"SeriesListVisible"] intValue] != [defaults integerForKey: @"SeriesListVisible"])
        {
            if( [[NSUserDefaults standardUserDefaults] boolForKey: @"UseFloatingThumbnailsList"])
            {
                for( NSScreen *s in [NSScreen screens])
                {
                    ViewerController *v = [ViewerController frontMostDisplayed2DViewerForScreen: s];
                    [v.window makeKeyAndOrderFront: self];
                }
                [[AppController sharedAppController] tileWindows: nil];
            }
            else
            {
                NSDisableScreenUpdates();
                for( ViewerController *v in [ViewerController getDisplayed2DViewers])
                    [v setMatrixVisible: [defaults integerForKey: @"SeriesListVisible"]];
                NSEnableScreenUpdates();
            }
        }
            
        if( [[previousDefaults valueForKey: @"DisplayDICOMOverlays"] intValue] != [defaults integerForKey: @"DisplayDICOMOverlays"])
            revertViewer = YES;
        if( [[previousDefaults valueForKey: @"ROITEXTNAMEONLY"] intValue] != [defaults integerForKey: @"ROITEXTNAMEONLY"])
            refreshViewer = YES;
        if( [[previousDefaults valueForKey: @"ROITEXTIFSELECTED"] intValue] != [defaults integerForKey: @"ROITEXTIFSELECTED"])
            refreshViewer = YES;
        if( [[previousDefaults valueForKey: @"PET Blending CLUT"] isKindOfClass: [NSString class]])
        {
            if ([[previousDefaults valueForKey: @"PET Blending CLUT"] isEqualToString: [defaults stringForKey: @"PET Blending CLUT"]] == NO) 
                recomputePETBlending = YES;
        }
        else NSLog( @"*** isKindOfClass NSString");
        if( [[previousDefaults valueForKey: @"COPYSETTINGS"] intValue] != [defaults integerForKey: @"COPYSETTINGS"])
            refreshViewer = YES;
        if( [[previousDefaults valueForKey: @"DBDateFormat2"] isKindOfClass:[NSString class]])
        {
            if( [[previousDefaults valueForKey: @"DBDateFormat2"] isEqualToString: [defaults stringForKey: @"DBDateFormat2"]] == NO)
                refreshDatabase = YES;
        }
        else NSLog( @"*** isKindOfClass NSString");
        if( [[previousDefaults valueForKey: @"DBDateOfBirthFormat2"] isKindOfClass:[NSString class]])
        {
            if( [[previousDefaults valueForKey: @"DBDateOfBirthFormat2"] isEqualToString: [defaults stringForKey: @"DBDateOfBirthFormat2"]] == NO)
                refreshDatabase = YES;
        }
        else NSLog( @"*** isKindOfClass NSString");
        if ([[previousDefaults valueForKey: @"DICOMTimeout"] intValue] != [defaults integerForKey: @"DICOMTimeout"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"DICOMConnectionTimeout"] intValue] != [defaults integerForKey: @"DICOMConnectionTimeout"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"UseHostNameForAETitle"] intValue] != [defaults integerForKey: @"UseHostNameForAETitle"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"preferredSyntaxForIncoming"] intValue] != [defaults integerForKey: @"preferredSyntaxForIncoming"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"httpXMLRPCServer"] intValue] != [defaults integerForKey: @"httpXMLRPCServer"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"httpXMLRPCServerPort"] intValue] != [defaults integerForKey: @"httpXMLRPCServerPort"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"httpWebServer"] intValue] != [defaults integerForKey: @"httpWebServer"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"httpWebServerPort"] intValue] != [defaults integerForKey: @"httpWebServerPort"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"encryptedWebServer"] intValue] != [defaults integerForKey: @"encryptedWebServer"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"LISTENERCHECKINTERVAL"] intValue] != [defaults integerForKey: @"LISTENERCHECKINTERVAL"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"SingleProcessMultiThreadedListener"] intValue] != [defaults integerForKey: @"SingleProcessMultiThreadedListener"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"activateCGETSCP"] intValue] != [defaults integerForKey: @"activateCGETSCP"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"activateCFINDSCP"] intValue] != [defaults integerForKey: @"activateCFINDSCP"])
                restartListener = YES;
        
        if( [[previousDefaults valueForKey: @"AETITLE"] isKindOfClass:[NSString class]])
        {
            if ([[previousDefaults valueForKey: @"AETITLE"] isEqualToString: [defaults stringForKey: @"AETITLE"]] == NO)
                restartListener = YES;
        }
        else NSLog( @"*** isKindOfClass NSString");
        if( [[previousDefaults valueForKey: @"STORESCPEXTRA"] isKindOfClass:[NSString class]])
        {
            if ([[previousDefaults valueForKey: @"STORESCPEXTRA"] isEqualToString: [defaults stringForKey: @"STORESCPEXTRA"]] == NO)
                restartListener = YES;
        }
        else NSLog( @"*** isKindOfClass NSString");
        if ([[previousDefaults valueForKey: @"AEPORT"] intValue] != [defaults integerForKey: @"AEPORT"])
            restartListener = YES;
        if( [[previousDefaults valueForKey: @"AETransferSyntax"] isKindOfClass:[NSString class]])
        {
            if ([[previousDefaults valueForKey: @"AETransferSyntax"] isEqualToString: [defaults stringForKey: @"AETransferSyntax"]] == NO)
                restartListener = YES;
        }
        else NSLog( @"*** isKindOfClass NSString");
        if ([[previousDefaults valueForKey: OsirixCanActivateDefaultDatabaseOnlyDefaultsKey] intValue] !=	[defaults integerForKey: OsirixCanActivateDefaultDatabaseOnlyDefaultsKey])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"STORESCP"] intValue] != [defaults integerForKey: @"STORESCP"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"USESTORESCP"] intValue] != [defaults integerForKey: @"USESTORESCP"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"HIDEPATIENTNAME"] intValue] != [defaults integerForKey: @"HIDEPATIENTNAME"])
            refreshDatabase = YES;
        if ([[previousDefaults valueForKey: @"COLUMNSDATABASE"] isEqualToDictionary:[defaults objectForKey: @"COLUMNSDATABASE"]] == NO)
            refreshColumns = YES;	
        if ([[previousDefaults valueForKey: @"SERIESORDER"] intValue] != [defaults integerForKey: @"SERIESORDER"])
            refreshDatabase = YES;
        if ([[previousDefaults valueForKey: @"KeepStudiesOfSamePatientTogether"] intValue] != [defaults integerForKey: @"KeepStudiesOfSamePatientTogether"])
            refreshDatabase = YES;
        if ([[previousDefaults valueForKey: @"NOINTERPOLATION"] intValue] != [defaults integerForKey: @"NOINTERPOLATION"])
            refreshViewer = YES;
        if ([[previousDefaults valueForKey: @"SOFTWAREINTERPOLATION"] intValue] != [defaults integerForKey: @"SOFTWAREINTERPOLATION"])
            refreshViewer = YES;
        if ([[previousDefaults valueForKey: @"publishDICOMBonjour"] intValue] != [defaults integerForKey: @"publishDICOMBonjour"])
            restartListener = YES;
        if ([[previousDefaults valueForKey: @"STORESCPTLS"] intValue] != [defaults integerForKey: @"STORESCPTLS"])
            restartListener = YES;
        
        if( [defaults integerForKey: @"httpWebServer"] == 1 && [defaults integerForKey: @"httpWebServer"] != [[previousDefaults valueForKey: @"httpWebServer"] intValue])
        {
            if( [AppController hasMacOSXSnowLeopard] == NO)
                NSRunCriticalAlertPanel( NSLocalizedString( @"Unsupported", nil), NSLocalizedString( @"It is highly recommend to upgrade to MacOS 10.6 or higher to use the SekhVet Web Server.", nil), NSLocalizedString( @"OK", nil) , nil, nil);
        }
        
        previousDefaults = dictionaryRepresentation;
        
        if (refreshDatabase)
        {
            [[BrowserController currentBrowser] setDBDate];
            [[BrowserController currentBrowser] outlineViewRefresh];
        }
        
    //	if( [(NSString*) [defaults valueForKey:OsirixWebPortalAddressDefaultsKey] length] == 0)
    //		[defaults setValue: [[AppController sharedAppController] privateIP] forKey:OsirixWebPortalAddressDefaultsKey];
        
        if (restartListener)
        {
            NSString *c = [[NSUserDefaults standardUserDefaults] stringForKey:@"AETITLE"];
            if( [c length] > 16)
            {
                c = [c substringToIndex: 16];
                [[NSUserDefaults standardUserDefaults] setObject: c forKey:@"AETITLE"];
            }
            
            if( showRestartNeeded == YES)
            {
                showRestartNeeded = NO;
                NSRunAlertPanel( NSLocalizedString( @"DICOM Listener", nil), NSLocalizedString( @"Restart SekhVet to apply these changes.", nil), NSLocalizedString( @"OK", nil), nil, nil);
            }
        }
        
        if (refreshColumns)	
            [[BrowserController currentBrowser] refreshColumns];
        
        if( recomputePETBlending)
            [DCMView computePETBlendingCLUT];
        
        [DCMPix checkUserDefaults: YES];
        
        if( refreshViewer || revertViewer)
        {
            NSArray *windows = [ViewerController getDisplayed2DViewers];
            
            for(ViewerController *v in windows)
            {
                [v needsDisplayUpdate];
                if( revertViewer)
                    [v displayDICOMOverlays: self];
            }
            
            for(ViewerController *v in windows)
            {
                if([[v window] isMainWindow])
                    [v copySettingsToOthers: self];
            }
        }
        
        @try
        {
            {
                NSDictionary *defaultSettings = [[defaults arrayForKey: @"CompressionSettings"] objectAtIndex: 0];
                
                if( [[defaultSettings valueForKey: @"compression"] intValue] == 0 ||
                   [[defaultSettings valueForKey: @"modality"] isEqualToString: NSLocalizedString( @"default", nil)] == NO)
                {
                    NSMutableDictionary *d = [defaultSettings mutableCopy];
                    
                    if( [[defaultSettings valueForKey: @"compression"] intValue] == 0) // same as default
                        [d setObject: @"1" forKey: @"compression"];
                    
                    if( [[defaultSettings valueForKey: @"modality"] isEqualToString: NSLocalizedString( @"default", nil)] == NO) // item 0 IS default
                        [d setObject: NSLocalizedString( @"default", nil) forKey: @"modality"];
                    
                    NSMutableArray *a = [[[NSUserDefaults standardUserDefaults] arrayForKey: @"CompressionSettings"] mutableCopy];
                    
                    [a replaceObjectAtIndex: 0 withObject: d];
                    
                    [[NSUserDefaults standardUserDefaults] setObject: a forKey: @"CompressionSettings"];
                }
            }
            
            {
                NSDictionary *defaultSettings = [[defaults arrayForKey: @"CompressionSettingsLowRes"] objectAtIndex: 0];
                
                if( [[defaultSettings valueForKey: @"compression"] intValue] == 0 ||
                   [[defaultSettings valueForKey: @"modality"] isEqualToString: NSLocalizedString( @"default", nil)] == NO)
                {
                    NSMutableDictionary *d = [defaultSettings mutableCopy];
                    
                    if( [[defaultSettings valueForKey: @"compression"] intValue] == 0) // same as default
                        [d setObject: @"1" forKey: @"compression"];
                    
                    if( [[defaultSettings valueForKey: @"modality"] isEqualToString: NSLocalizedString( @"default", nil)] == NO) // item 0 IS default
                        [d setObject: NSLocalizedString( @"default", nil) forKey: @"modality"];
                    
                    NSMutableArray *a = [[[NSUserDefaults standardUserDefaults] arrayForKey: @"CompressionSettingsLowRes"] mutableCopy];
                    
                    [a replaceObjectAtIndex: 0 withObject: d];
                    
                    [[NSUserDefaults standardUserDefaults] setObject: a forKey: @"CompressionSettingsLowRes"];
                }
            }
            
            if( [[[NSUserDefaults standardUserDefaults] stringForKey: @"SupplementaryBurnPath"] length] == 0)
            {
                [[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"BurnSupplementaryFolder"];
                [[NSUserDefaults standardUserDefaults] setObject: nil forKey: @"SupplementaryBurnPath"];
            }
        }
        @catch (NSException *e) 
        {
            NSLog( @"%@", e);
        }
        
        Use_kdu_IfAvailable = [[NSUserDefaults standardUserDefaults] boolForKey:@"UseKDUForJPEG2000"];
        
        #ifndef OSIRIX_LIGHT
        [DCMPixelDataAttribute setUse_kdu_IfAvailable: Use_kdu_IfAvailable];
        #endif
        
        [[BrowserController currentBrowser] setNetworkLogs];
        [DicomFile resetDefaults];
        
        [DCMView setDefaults];
        [ROI loadDefaultSettings];
        
        if( restartListener)
        {
            if( [defaults boolForKey: @"UseHostNameForAETitle"])
            {
                [self setAETitleToHostname];
            }
        }
    }
    @catch( NSException *localException) {
		NSLog(@"Exception updating prefs: %@", [localException description]);
	}
}

- (void) preferencesUpdated: (NSNotification*) note
{
	if( [NSThread isMainThread] == NO) return;
	if( checkForPreferencesUpdate == NO) return;
	
	if( updateTimer)
    {
		[updateTimer invalidate];
        updateTimer = nil;
	
    }
    
	updateTimer = [NSTimer scheduledTimerWithTimeInterval: 0.5 target: self selector:@selector(runPreferencesUpdateCheck:) userInfo:nil repeats: NO];
}

- (void) testMenus
{
#ifdef NDEBUG
#else
	NSLog( @"Testing localization for menus");
	
	if( [self viewerMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! viewerMenu");
    
	if( [self fileMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! fileMenu");
	
	if( [self wlwwMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! wlwwMenu");
    
	if( [self imageTilingMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! imageTilingMenu");
    
	if( [self orientationMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! orientationMenu");
    
	if( [self opacityMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! opacityMenu");
    
	if( [self convMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! convMenu");
    
	if( [self clutMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! clutMenu");
    
    if( [self workspaceMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! workspaceMenu");
	
	if( [self exportMenu] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! exportMenu");

    
    if( [self viewerMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! viewerMenu Localized");
    
	if( [self fileMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! fileMenu Localized");
	
	if( [self wlwwMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! wlwwMenu Localized");
    
	if( [self imageTilingMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! imageTilingMenu Localized");
    
	if( [self orientationMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! orientationMenu Localized");
    
	if( [self opacityMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! opacityMenu Localized");
    
	if( [self convMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! convMenu Localized");
    
	if( [self clutMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! clutMenu Localized");
    
    if( [self workspaceMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! workspaceMenu Localized");
	
	if( [self exportMenuTestLocalized: YES] == nil)
        NSLog( @"******* WARNING MENU MOVED / RENAMED ! exportMenu Localized");

#endif
}

- (NSMenu*) viewerMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *mainMenu = [NSApp mainMenu];
    NSMenu *viewerMenu = [[mainMenu itemWithTitle:NSLocalizedString(@"2D Viewer", nil)] submenu];
    if( testLocalized) viewerMenu = nil;
    if( viewerMenu == nil)
    {
        viewerMenu = [[mainMenu itemAtIndex: 5]  submenu];
        if( testLocalized)
        {
            if( [[viewerMenu title] isEqualToString: NSLocalizedString(@"2D Viewer", nil)] == NO)
                return nil;
        }
    }
    
    return viewerMenu;
}

- (NSMenu*) viewerMenu
{
    return [self viewerMenuTestLocalized: NO];
}

- (NSMenu*) fileMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *mainMenu = [NSApp mainMenu];
    NSMenu *fileMenu = [[mainMenu itemWithTitle:NSLocalizedString(@"File", nil)] submenu];
    if( testLocalized) fileMenu = nil;
    if( fileMenu == nil)
    {
        fileMenu = [[mainMenu itemAtIndex: 1] submenu];
        if( testLocalized)
        {
            if( [[fileMenu title] isEqualToString: NSLocalizedString(@"File", nil)] == NO)
                return nil;
        }
    }
    
    return fileMenu;
}

- (NSMenu*) fileMenu
{
    return [self fileMenuTestLocalized: NO];
}

- (NSMenu*) exportMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *fileMenu = [self fileMenu];
    NSMenu *exportMenu = [[fileMenu itemWithTitle:NSLocalizedString(@"Export", nil)] submenu];
    if( testLocalized) exportMenu = nil;
    if( exportMenu == nil)
    {
        exportMenu = [[fileMenu itemAtIndex: 12] submenu];
        if( testLocalized)
        {
            if( [[exportMenu title] isEqualToString: NSLocalizedString(@"Export", nil)] == NO)
                return nil;
        }
    }
    
    return exportMenu;
}

- (NSMenu*) exportMenu
{
    return [self exportMenuTestLocalized: NO];
}

- (NSMenu*)imageTilingMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *viewerMenu = [self viewerMenu];
    NSMenu *imageTilingMenu = [[viewerMenu itemWithTitle: NSLocalizedString(@"Image Tiling", nil)] submenu];
    if( imageTilingMenu == nil)
    {
        imageTilingMenu = [[viewerMenu itemAtIndex: 48]  submenu];
        if( testLocalized)
        {
            if( [[imageTilingMenu title] isEqualToString: NSLocalizedString(@"Image Tiling", nil)] == NO)
                return nil;
        }
    }
    
    return imageTilingMenu;
}

- (NSMenu*)imageTilingMenu
{
    return [self imageTilingMenuTestLocalized: NO];
}

- (NSMenu*) orientationMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *viewerMenu = [self viewerMenu];
    NSMenu *orientationMenu = [[viewerMenu itemWithTitle: NSLocalizedString(@"Orientation", nil)] submenu];
    if( testLocalized) orientationMenu = nil;
    if( orientationMenu == nil)
    {
        orientationMenu = [[viewerMenu itemAtIndex: 12]  submenu];
        if( testLocalized)
        {
            if( [[orientationMenu title] isEqualToString: NSLocalizedString(@"Orientation", nil)] == NO)
                return nil;
        }
    }
    
    return orientationMenu;
}

- (NSMenu*) orientationMenu
{
    return [self orientationMenuTestLocalized: NO];
}

- (NSMenu*) opacityMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *viewerMenu = [self viewerMenu];
    NSMenu *opacityMenu = [[viewerMenu itemWithTitle: NSLocalizedString(@"Opacity", nil)] submenu];
    if( testLocalized) opacityMenu = nil;
    if( opacityMenu == nil)
    {
        opacityMenu = [[viewerMenu itemAtIndex: 44]  submenu];
        if( testLocalized)
        {
            if( [[opacityMenu title] isEqualToString: NSLocalizedString(@"Opacity", nil)] == NO)
                return nil;
        }
    }
    
    return opacityMenu;
}

- (NSMenu*) opacityMenu
{
    return [self opacityMenuTestLocalized: NO];
}

- (NSMenu*) wlwwMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *viewerMenu = [self viewerMenu];
    NSMenu *wlwwMenu = [[viewerMenu itemWithTitle:NSLocalizedString(@"Window Width & Level", nil)] submenu];
    if( testLocalized) wlwwMenu = nil;
    if( wlwwMenu == nil)
    {
        wlwwMenu = [[viewerMenu itemAtIndex: 41]  submenu];
        if( testLocalized)
        {
            if( [[wlwwMenu title] isEqualToString: NSLocalizedString(@"Window Width & Level", nil)] == NO)
                return nil;
        }
    }
    
    return wlwwMenu;
}

- (NSMenu*) wlwwMenu
{
    return [self wlwwMenuTestLocalized: NO];
}

- (NSMenu*) convMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *viewerMenu = [self viewerMenu];
    NSMenu *convMenu = [[viewerMenu itemWithTitle: NSLocalizedString(@"Convolution Filters", nil)] submenu];
    if( testLocalized) convMenu = nil;
    if( convMenu == nil)
    {
        convMenu = [[viewerMenu itemAtIndex: 45]  submenu];
        if( testLocalized)
        {
            if( [[convMenu title] isEqualToString: NSLocalizedString(@"Convolution Filters", nil)] == NO)
                return nil;
        }
    }
    
    return convMenu;
}

- (NSMenu*) convMenu
{
    return [self convMenuTestLocalized: NO];
}

- (NSMenu*) clutMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *viewerMenu = [self viewerMenu];
    NSMenu *clutMenu = [[viewerMenu itemWithTitle:NSLocalizedString(@"Color Look Up Table", nil)] submenu];
    if( testLocalized) clutMenu = nil;
    if( clutMenu == nil)
    {
        clutMenu = [[viewerMenu itemAtIndex: 42]  submenu];
        if( testLocalized)
        {
            if( [[clutMenu title] isEqualToString: NSLocalizedString(@"Color Look Up Table", nil)] == NO)
                return nil;
        }
    }
    
    return clutMenu;
}

- (NSMenu*) clutMenu
{
    return [self clutMenuTestLocalized: NO];
}

- (NSMenu*) workspaceMenuTestLocalized: (BOOL) testLocalized
{
    NSMenu *viewerMenu = [self viewerMenu];
    NSMenu *workspaceMenu = [[viewerMenu itemWithTitle:NSLocalizedString(@"Load Workspace State DICOM SR", nil)] submenu];
    if( testLocalized) workspaceMenu = nil;
    if( workspaceMenu == nil)
    {
        @try {
            workspaceMenu = [[viewerMenu itemAtIndex: 55]  submenu];
            if( testLocalized)
            {
                if( [[workspaceMenu title] isEqualToString: NSLocalizedString(@"Load Workspace State DICOM SR", nil)] == NO)
                    return nil;
            }
        }
        @catch (NSException *exception) {
            N2LogException( exception);
        }
    }
    
    return workspaceMenu;
}

- (NSMenu*) workspaceMenu
{
    return [self workspaceMenuTestLocalized: NO];
}

// Build the Load Workspace DICOM SR menu
- (void)menuNeedsUpdate:(NSMenu *)menu
{
    [menu removeAllItems];
   
    NSMutableArray *studies = [NSMutableArray array];
    
    if( [BrowserController.currentBrowser.window isKeyWindow] && BrowserController.currentBrowser.selectedStudy)
        [studies addObject: BrowserController.currentBrowser.selectedStudy];
    
    if( studies.count == 0)
    {
        for( ViewerController *v in [ViewerController getDisplayed2DViewers])
        {
            if( [studies containsObject: v.currentStudy] == NO)
                [studies addObject: v.currentStudy];
        }
    }
    
    if( studies.count)
    {
        int index = 1;
        DicomStudy *study = [studies objectAtIndex: 0];
        
        for( DicomImage *i in [study allWindowsStateSRSeries])
        {
            @try {
                SRAnnotation *r = [[SRAnnotation alloc] initWithContentsOfFile: [i completePathResolved]];
                
                NSArray *viewers = [NSPropertyListSerialization propertyListFromData: r.dataEncapsulated mutabilityOption: NSPropertyListImmutable format: nil errorDescription: nil];
                
                if( viewers.count)
                {
                    NSString *name = [[viewers lastObject] objectForKey: @"name"];
                    
                    if( name.length == 0)
                    {
                        if( [[viewers lastObject] objectForKey: @"date"])
                            name = [NSUserDefaults formatDateTime: [[viewers lastObject] objectForKey: @"date"]];
                        else
                        {
                            name = NSLocalizedString( @"State",  nil);
                            name = [name stringByAppendingFormat: @" %d", index++];
                        }
                    }
                    
                    NSMenuItem *mi = [[NSMenuItem alloc] initWithTitle: name action: @selector( loadWindowsStateDICOMSR:) keyEquivalent:@""];
                    
                    [mi setRepresentedObject: [NSDictionary dictionaryWithObjectsAndKeys: study, @"study", viewers, @"windowsState", nil]];
                    [mi setTarget: self];
                    
                    [menu addItem: mi];
                }
            }
            @catch (NSException *e) {
                N2LogException( e);
            }
        }
    }
    
    if( menu.numberOfItems == 0)
        [menu addItemWithTitle: NSLocalizedString( @"No saved state", nil) action: nil keyEquivalent: @""];
    
    return;
}

- (void) loadWindowsStateDICOMSR: (NSMenuItem*) menuItem
{
    DicomStudy *study = [menuItem.representedObject objectForKey: @"study"];
    NSArray *state = [menuItem.representedObject objectForKey: @"windowsState"];
    
    NSData *windowsState = [NSPropertyListSerialization dataFromPropertyList: state  format: NSPropertyListXMLFormat_v1_0 errorDescription: nil];
    
    if( study && windowsState)
    {
        // Replace the current windows state of the study, with the content of the DICOM SR
        [study setValue: windowsState forKey: @"windowsState"];
        
        BOOL c = [[NSUserDefaults standardUserDefaults] boolForKey:@"automaticWorkspaceLoad"];
        
        if( c == NO) [[NSUserDefaults standardUserDefaults] setBool: YES forKey:@"automaticWorkspaceLoad"];
        
        [[BrowserController currentBrowser] databaseOpenStudy: study];
        
        if( c == NO) [[NSUserDefaults standardUserDefaults] setBool: c forKey:@"automaticWorkspaceLoad"];
    }
}

-(void) UpdateOpacityMenu: (NSNotification*) note
{
    //*** Build the menu
    short       i;
    NSArray     *keys;
    NSArray     *sortedKeys;
    
	if( mainOpacityMenu == nil)
		mainOpacityMenu = [self opacityMenu];
	
	if( [[NSUserDefaults standardUserDefaults] dictionaryForKey: @"OPACITY"] != previousOpacityKeys)
	{
		previousOpacityKeys = [[NSUserDefaults standardUserDefaults] dictionaryForKey: @"OPACITY"];
		keys = [previousOpacityKeys allKeys];
		
		sortedKeys = [keys sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)];
		
        [mainOpacityMenu removeAllItems];
		
		[mainOpacityMenu addItemWithTitle:NSLocalizedString(@"Linear Table", nil) action:@selector (ApplyOpacity:) keyEquivalent:@""];
		for( i = 0; i < [sortedKeys count]; i++)
		{
			[mainOpacityMenu addItemWithTitle:[sortedKeys objectAtIndex:i] action:@selector (ApplyOpacity:) keyEquivalent:@""];
		}
		[mainOpacityMenu addItem: [NSMenuItem separatorItem]];
		[mainOpacityMenu addItemWithTitle:NSLocalizedString(@"Add an Opacity Table", nil) action:@selector (AddOpacity:) keyEquivalent:@""];
	}
}

-(void) UpdateWLWWMenu: (NSNotification*) note
{
    //*** Build the menu
    short       i;
    NSArray     *keys;
    NSArray     *sortedKeys;
    
	if( mainMenuWLWWMenu == nil)
		mainMenuWLWWMenu = [self wlwwMenu];
	
	if( [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"WLWW3"] != previousWLWWKeys)
	{
		previousWLWWKeys = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"WLWW3"];
		keys = [previousWLWWKeys allKeys];
		
		sortedKeys = [keys sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)];
		
        [mainMenuWLWWMenu removeAllItems];
		
		[mainMenuWLWWMenu addItemWithTitle:NSLocalizedString(@"Default WL & WW", nil) action:@selector (ApplyWLWW:) keyEquivalent:@"l"];
		[mainMenuWLWWMenu addItemWithTitle:NSLocalizedString(@"Other", nil) action:@selector (ApplyWLWW:) keyEquivalent:@""];
		[mainMenuWLWWMenu addItemWithTitle:NSLocalizedString(@"Full dynamic", nil) action:@selector (ApplyWLWW:) keyEquivalent:@"y"];
		
		[mainMenuWLWWMenu addItem: [NSMenuItem separatorItem]];
		
		for( i = 0; i < [sortedKeys count]; i++)
		{
			[mainMenuWLWWMenu addItemWithTitle:[NSString stringWithFormat:@"%d - %@", i+1, [sortedKeys objectAtIndex:i]] action:@selector (ApplyWLWW:) keyEquivalent:@""];
		}
		[mainMenuWLWWMenu addItem: [NSMenuItem separatorItem]];
		[mainMenuWLWWMenu addItemWithTitle:NSLocalizedString(@"Add Current WL/WW", nil) action:@selector (AddCurrentWLWW:) keyEquivalent:@""];
		[mainMenuWLWWMenu addItemWithTitle:NSLocalizedString(@"Set WL/WW manually", nil) action:@selector (AddCurrentWLWW:) keyEquivalent:@""];
	}
}

-(void) UpdateConvolutionMenu: (NSNotification*) note
{
	//*** Build the menu
	short       i;
	NSArray     *keys;
	NSArray     *sortedKeys;
	
	if( mainMenuConvMenu == nil)
		mainMenuConvMenu = [self convMenu];
	
	if( [[NSUserDefaults standardUserDefaults] dictionaryForKey: @"Convolution"] != previousConvKeys)
	{
		previousConvKeys = [[NSUserDefaults standardUserDefaults] dictionaryForKey: @"Convolution"];
		keys = [previousConvKeys allKeys];
		
		sortedKeys = [keys sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)];
		
        [mainMenuConvMenu removeAllItems];
		
		[mainMenuConvMenu addItemWithTitle:NSLocalizedString(@"No Filter", nil) action:@selector (ApplyConv:) keyEquivalent:@""];
		
		[mainMenuConvMenu addItem: [NSMenuItem separatorItem]];
		
		for( i = 0; i < [sortedKeys count]; i++)
		{
			[mainMenuConvMenu addItemWithTitle:[sortedKeys objectAtIndex:i] action:@selector (ApplyConv:) keyEquivalent:@""];
		}
		[mainMenuConvMenu addItem: [NSMenuItem separatorItem]];
		[mainMenuConvMenu addItemWithTitle:NSLocalizedString(@"Add a Filter", nil) action:@selector (AddConv:) keyEquivalent:@""];
	}
}

-(void) UpdateCLUTMenu: (NSNotification*) note
{
    //*** Build the menu
    short       i;
    NSArray     *keys;
    NSArray     *sortedKeys;
    
	if( mainMenuCLUTMenu == nil)
        mainMenuCLUTMenu = [self clutMenu];

	if( [[NSUserDefaults standardUserDefaults] dictionaryForKey: @"CLUT"] != previousCLUTKeys)
	{
		previousCLUTKeys = [[NSUserDefaults standardUserDefaults] dictionaryForKey: @"CLUT"];
		keys = [previousCLUTKeys allKeys];
		
		sortedKeys = [keys sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)];
		
        [mainMenuCLUTMenu removeAllItems];
		
		[mainMenuCLUTMenu addItemWithTitle:NSLocalizedString(@"No CLUT", nil) action:@selector (ApplyCLUT:) keyEquivalent:@""];
		
		[mainMenuCLUTMenu addItem: [NSMenuItem separatorItem]];
		
		for( i = 0; i < [sortedKeys count]; i++)
		{
			[mainMenuCLUTMenu addItemWithTitle:[sortedKeys objectAtIndex:i] action:@selector (ApplyCLUT:) keyEquivalent:@""];
		}
		[mainMenuCLUTMenu addItem: [NSMenuItem separatorItem]];
		[mainMenuCLUTMenu addItemWithTitle:NSLocalizedString(@"Add a CLUT", nil) action:@selector (AddCLUT:) keyEquivalent:@""];
	}
}

- (void) startDICOMBonjour:(NSTimer*) t
{
	NSLog( @"startDICOMBonjour");

	// SekhVet Paket CT: announce the DICOM node only while the listener is switched on - never a port nobody listens on.
	// (Checked again here because this runs 5 s after restartSTORESCP.)
	[BonjourDICOMService stop];
	BonjourDICOMService = nil;
	
	if( [[NSUserDefaults standardUserDefaults] boolForKey: @"STORESCP"] == NO || [[NSUserDefaults standardUserDefaults] boolForKey: @"publishDICOMBonjour"] == NO)
		return;
	
	if( isSessionInactive && [[NSUserDefaults standardUserDefaults] boolForKey: @"RunListenerOnlyIfActive"]) // listener stopped for this login session
		return;

	BonjourDICOMService = [[NSNetService alloc] initWithDomain:@"" type:@"_dicom._tcp." name: [[NSUserDefaults standardUserDefaults] stringForKey: @"AETITLE"] port:[[[NSUserDefaults standardUserDefaults] stringForKey: @"AEPORT"] intValue]];
	
	NSString* description = [NSUserDefaults bonjourSharingName];
	NSMutableDictionary *dict = [NSMutableDictionary dictionary];
	
	if( description && [description length] > 0)
		[dict setValue: description forKey: @"serverDescription"];
	
	[dict setValue: [[NSUserDefaults standardUserDefaults] stringForKey: @"AETITLE"] forKey: @"AETitle"]; 
	[dict setValue:[AppController UID] forKey: @"UID"]; 
	
	if( [[NSUserDefaults standardUserDefaults] boolForKey: @"activateCGETSCP"])
		[dict setValue: @"YES" forKey: @"CGET"]; // TXTRECORD doesnt support NSNumber
	else
		[dict setValue: @"NO" forKey: @"CGET"];  // TXTRECORD doesnt support NSNumber
	
	if( [[NSUserDefaults standardUserDefaults] boolForKey: @"httpWebServer"] && [[NSUserDefaults standardUserDefaults] boolForKey: @"wadoServer"])
	{
		int port = [NSUserDefaults webPortalPortNumber];
		[dict setValue: @"YES" forKey: @"WADO"]; // TXTRECORD doesnt support NSNumber
		[dict setValue: [NSString stringWithFormat:@"%d", port] forKey: @"WADOPort"];
		[dict setValue: @"/wado" forKey: @"WADOURL"];
		
		if( [[NSUserDefaults standardUserDefaults] boolForKey: @"encryptedWebServer"])
			[dict setValue: @"https" forKey: @"WADOProtocol"];
		else
			[dict setValue: @"http" forKey: @"WADOProtocol"];
	}
	
	switch( [[NSUserDefaults standardUserDefaults] integerForKey: @"preferredSyntaxForIncoming"])
	{
		case 0:
			[dict setValue: @"LittleEndianImplicit" forKey: @"preferredSyntax"];
		break;
		case 21:
			[dict setValue: @"JPEGProcess14SV1TransferSyntax" forKey: @"preferredSyntax"];
		break;
		case 26:
			[dict setValue: @"JPEG2000LosslessOnly" forKey: @"preferredSyntax"];
		break;
		case 27:
			[dict setValue: @"JPEG2000" forKey: @"preferredSyntax"];
		break;
		case 22:
			[dict setValue: @"RLELossless" forKey: @"preferredSyntax"];
		break;
        case 23:
			[dict setValue: @"JPEGLSLossless" forKey: @"preferredSyntax"];
            break;
        case 24:
			[dict setValue: @"JPEGLSLossy" forKey: @"preferredSyntax"];
            break;
		default:
			[dict setValue: @"LittleEndianExplicit" forKey: @"preferredSyntax"];
		break;
	}
	
	[BonjourDICOMService setTXTRecordData: [NSNetService dataFromTXTRecordDictionary: dict]];
		
	[BonjourDICOMService setDelegate: self];
	[BonjourDICOMService publish];
	
	[[DCMNetServiceDelegate sharedNetServiceDelegate] setPublisher: BonjourDICOMService];
}


#pragma mark-

-(void) restartSTORESCP
{
	NSLog(@"restartSTORESCP");
	
	// Is called restart because previous instances of storescp might exist and need to be killed before starting
	// This should be performed only if Horos is to handle storescp, depending on what is defined in the preferences
	// Key:@"STORESCP" is the corresponding switch
	
	@try
    {
		quitting = YES;
		
		// The Built-In StoreSCP is now the default and only storescp available in Horos.... Antoine 4/9/06
		if( [[NSUserDefaults standardUserDefaults] boolForKey: @"USESTORESCP"] != YES)
			[[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"USESTORESCP"];
		
		if ([[NSUserDefaults standardUserDefaults] boolForKey: @"STORESCP"])
		{
			// Kill DCMTK listener
			// built in dcmtk serve testing
			if (BUILTIN_DCMTK == YES)
			{
				dcmtkQRSCP = nil;
			}
			else
			{
				NSLog(@"********* WARNING - WE SHOULD NOT BE HERE - STORE-SCP");
				
				NSMutableArray *theArguments = [NSMutableArray array];
				NSTask *aTask = [[NSTask alloc] init];		
				[aTask setLaunchPath:@"/usr/bin/killall"];		
				[theArguments addObject:@"storescp"];
				[aTask setArguments:theArguments];		
				[aTask launch];
                while( [aTask isRunning]) [NSThread sleepForTimeInterval: 0.01];
//				[aTask waitUntilExit];
				[aTask interrupt];
				aTask = nil;
			}
			
			//make sure that there exist a receiver folder at @"folder" path
			NSString* path = [[DicomDatabase activeLocalDatabase] incomingDirPath];
			[[NSFileManager defaultManager] confirmNoIndexDirectoryAtPath:path];
			
			if ([[NSUserDefaults standardUserDefaults] boolForKey: @"USESTORESCP"])
			{
				if( [STORESCP tryLock])
				{
					[NSThread detachNewThreadSelector: @selector(startSTORESCP:) toTarget: self withObject: self];
					
					[STORESCP unlock];
				}
				else NSRunCriticalAlertPanel( NSLocalizedString( @"DICOM Listener Error", nil), NSLocalizedString( @"Cannot start DICOM Listener. Another thread is already running. Restart SekhVet.", nil), NSLocalizedString( @"OK", nil), nil, nil);
			}		
		}
		
		if([[NSUserDefaults standardUserDefaults] boolForKey:@"STORESCPTLS"])
		{
			dcmtkQRSCPTLS = nil;
			
			//make sure that there exist a receiver folder at @"folder" path
			NSString* path = [[DicomDatabase activeLocalDatabase] incomingDirPath];
			[[NSFileManager defaultManager] confirmNoIndexDirectoryAtPath:path];
			
			if( [STORESCPTLS tryLock])
			{
				[NSThread detachNewThreadSelector: @selector(startSTORESCPTLS:) toTarget: self withObject: self];
				
				[STORESCPTLS unlock];
			}
			else NSRunCriticalAlertPanel( NSLocalizedString( @"DICOM TLS Listener Error", nil), NSLocalizedString( @"Cannot start DICOM TLS Listener. Another thread is already running. Restart SekhVet.", nil), NSLocalizedString( @"OK", nil), nil, nil);
		}
	
	} @catch (NSException* e) {
		N2LogExceptionWithStackTrace(e);
        
        if( [NSThread isMainThread])
            NSRunAlertPanel( NSLocalizedString( @"Database", nil), @"%@", NSLocalizedString( @"OK", nil), nil, nil, e.reason);
	}
	
	[BonjourDICOMService stop];
	BonjourDICOMService = nil;
	
	// SekhVet Paket CT: only with the listener on (the announced port is AEPORT of the plain listener)
	if ([[NSUserDefaults standardUserDefaults] boolForKey:@"publishDICOMBonjour"] && [[NSUserDefaults standardUserDefaults] boolForKey: @"STORESCP"])
	{
		//Start DICOM Bonjour 
		[NSTimer scheduledTimerWithTimeInterval: 5 target: self selector: @selector(startDICOMBonjour:) userInfo: nil repeats: NO];
	}
}

-(void) displayError: (NSString*) err
{
	NSRunCriticalAlertPanel( NSLocalizedString( @"Error", nil), @"%@", NSLocalizedString( @"OK", nil), nil, nil, err);
}

-(void) displayListenerError: (NSString*) err // the DiscPublishing plugin swizzles this method, do not rename it
{
	NSLog( @"*** listener error (displayListenerError): %@", err);
	
	if ([[NSUserDefaults standardUserDefaults] boolForKey: @"hideListenerError"] == NO)
	{
		NSAlert* alert = [NSAlert new];
		[alert setMessageText: NSLocalizedString( @"DICOM Listener Error", nil)];
		[alert setInformativeText: [err stringByAppendingString: @"\r\rThis error message can be hidden by activating the Server Mode (see Listener Preferences)"]];
		[alert addButtonWithTitle: NSLocalizedString(@"OK", nil)];
		
		[alert beginSheetModalForWindow:[[BrowserController currentBrowser] window] completionHandler:nil];
	}
}

-(void) startSTORESCP:(id) sender
{
	// this method is always executed as a new thread detached from the NSthread command of RestartSTORESCP method

	#ifndef OSIRIX_LIGHT
	[STORESCP lock];
	
    [NSThread currentThread].name = @"DICOM Store-SCP";
    
	@try 
	{
		
		
		if( [[NSUserDefaults standardUserDefaults] boolForKey: @"UseHostNameForAETitle"])
			[self setAETitleToHostname];
		
		NSString *c = [[NSUserDefaults standardUserDefaults] stringForKey:@"AETITLE"];
		if( [c length] > 16)
		{
			c = [c substringToIndex: 16];
			[[NSUserDefaults standardUserDefaults] setObject: c forKey:@"AETITLE"];
		}
		
		NSString *aeTitle = [[NSUserDefaults standardUserDefaults] stringForKey: @"AETITLE"];
		int port = [[[NSUserDefaults standardUserDefaults] stringForKey: @"AEPORT"] intValue];
		NSDictionary *params = [NSDictionary dictionaryWithObject:[NSNumber numberWithBool:NO] forKey:@"TLSEnabled"];
		
		dcmtkQRSCP = [[DCMTKQueryRetrieveSCP alloc] initWithPort:port  aeTitle:(NSString *)aeTitle  extraParamaters:(NSDictionary *)params];
        
		[dcmtkQRSCP run];
	}
	@catch (NSException * e) 
	{
		N2LogExceptionWithStackTrace(e);
	}
	
	[STORESCP unlock];
	#endif
	
	return;
}

-(void) startSTORESCPTLS:(id) sender
{
	// this method is always executed as a new thread detached from the NSthread command of RestartSTORESCP method
#ifndef OSIRIX_LIGHT
    [NSThread currentThread].name = @"DICOM Store-SCP TLS";
    
	if([[NSUserDefaults standardUserDefaults] boolForKey:@"STORESCPTLS"])
	{
		[STORESCPTLS lock];
		
		@try 
		{
			NSString *c = [[NSUserDefaults standardUserDefaults] stringForKey:@"TLSStoreSCPAETITLE"];
			if( [c length] > 16)
			{
				c = [c substringToIndex: 16];
				[[NSUserDefaults standardUserDefaults] setObject: c forKey:@"TLSStoreSCPAETITLE"];
			}
			
			NSString *aeTitle = [[NSUserDefaults standardUserDefaults] stringForKey: @"TLSStoreSCPAETITLE"];
			int port = [[[NSUserDefaults standardUserDefaults] stringForKey: @"TLSStoreSCPAEPORT"] intValue];
			NSDictionary *params = [NSDictionary dictionaryWithObject:[NSNumber numberWithBool:YES] forKey:@"TLSEnabled"];
			
			dcmtkQRSCPTLS = [[DCMTKQueryRetrieveSCP alloc] initWithPort:port aeTitle:aeTitle extraParamaters:params];
			[dcmtkQRSCPTLS run];
		}
		@catch (NSException * e) 
		{
            N2LogExceptionWithStackTrace(e);
		}
		
		[STORESCPTLS unlock];
	}
#endif
	return;
}

// Manage the SekhVet URL scheme : sekhvet://
// SekhVet Paket CT: horos:// and osirix:// are no longer claimed (Info.plist), so links meant for a Horos or OsiriX on the same Mac stay with them.

- (void)getUrl:(NSAppleEventDescriptor *)event withReplyEvent:(NSAppleEventDescriptor *)replyEvent
{
	NSString *str = [[event paramDescriptorForKeyword:keyDirectObject] stringValue];
	NSURL *url = [NSURL URLWithString: str];
		
	if( [[[url scheme] lowercaseString] isEqualToString: @"sekhvet"])
	{
		if( [AppController sekhvetLegacyServersAllowed] == NO) // SekhVet Paket GD: sekhvet:// commands run over XML-RPC, which a release build does not have
		{
			NSLog( @"SekhVet: sekhvet:// link ignored, not available in SekhVet");
			return;
		}

		if( [[NSUserDefaults standardUserDefaults] boolForKey: @"httpXMLRPCServer"] == NO)
		{
			int result = NSRunInformationalAlertPanel(NSLocalizedString(@"URL scheme", nil), NSLocalizedString(@"The SekhVet URL scheme [sekhvet://] is currently not activated!\r\rShould I activate it now? Restart is necessary.", nil), NSLocalizedString(@"No",nil), NSLocalizedString(@"Activate & Restart",nil), nil);
			
			if( result == NSAlertAlternateReturn)
			{
				[[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"httpXMLRPCServer"];
				[[NSUserDefaults standardUserDefaults] synchronize];
				[[NSApplication sharedApplication] terminate: self];
			}
			// SekhVet Paket EF (Sicherheitspruefung 22.10.2026): ohne aktiviertes Schema nichts ausfuehren. Vorher lief der
			// Befehl nach diesem Hinweis trotzdem -- ein Link aus dem Browser konnte so z.B. DownloadURL, OpenDB oder
			// FindObject mit "Delete" ausloesen.
			NSLog( @"SekhVet: sekhvet:// link ignored, the URL scheme is not activated");
			return;
		}
		
		NSString *content = [url resourceSpecifier];
		
		BOOL betweenQuotation = NO;
		
		NSMutableString *parsedContent = [NSMutableString string];
		for( int i = 0 ; i < content.length; i++)
		{
			if( [content characterAtIndex: i] == '\'')
				betweenQuotation = !betweenQuotation;
				
			if( [content characterAtIndex: i] == '?' && betweenQuotation)
				[parsedContent appendString: @"__question__"];
			else
				[parsedContent appendFormat: @"%c", [content characterAtIndex: i]];
		}
		
		// parse the URL to find the parameters (if any)
		
		NSArray *urlComponents = [NSArray array];
		for( NSString *s in [parsedContent componentsSeparatedByString: @"?"])
		{
			urlComponents = [urlComponents arrayByAddingObject: [s stringByReplacingOccurrencesOfString:@"__question__" withString:@"?"]];
		}
		
        if([urlComponents count] == 2)
		{
            NSString *parameterString = @"";
			parameterString = [[urlComponents lastObject] stringByReplacingPercentEscapesUsingEncoding: NSUTF8StringEncoding];
		
			NSMutableDictionary *urlParameters = [NSMutableDictionary dictionary];
			if(![parameterString isEqualToString: @""])
			{
				NSMutableString *parsedParameterString = [NSMutableString string];
				for( int i = 0 ; i < parameterString.length; i++)
				{
					if( [parameterString characterAtIndex: i] == '\'')
						betweenQuotation = !betweenQuotation;
						
					if( [parameterString characterAtIndex: i] == '&' && betweenQuotation)
						[parsedParameterString appendString: @"__and__"];
					else
						[parsedParameterString appendFormat: @"%c", [parameterString characterAtIndex: i]];
				}
				
				NSArray *paramArray = [NSArray array];
				for( NSString *s in [parsedParameterString componentsSeparatedByString: @"&"])
				{
					paramArray = [paramArray arrayByAddingObject: [s stringByReplacingOccurrencesOfString:@"__and__" withString:@"&"]];
				}
				
				for(NSString *param in paramArray)
				{
					NSRange separatorRange = [param rangeOfString: @"="];
					
					if( separatorRange.location != NSNotFound)
					{
						@try
						{
                            NSString* value = [param substringFromIndex:separatorRange.location+1];
                            unichar c = [value characterAtIndex:0];
                            if ((c == '"' || c == '\'') && [value characterAtIndex:value.length-1] == c)
                                value = [value substringWithRange:NSMakeRange(1,value.length-2)];
							[urlParameters setObject:value forKey:[param substringToIndex: separatorRange.location]];
						}
						@catch (NSException * e)
						{
							NSLog( @"**** exception in getUrl: %@", param);
						}
					}
				}
				
				if( [urlParameters objectForKey: @"methodName"]) // XML-RPC message
				{
                    NSMutableDictionary* paramDict = [NSMutableDictionary dictionaryWithDictionary:urlParameters];
                    [XMLRPCServer methodCall:[urlParameters objectForKey:@"methodName"] parameters:paramDict error:NULL];
				}
				
				if( [urlParameters objectForKey: @"image"])
				{
					NSArray *components = [[urlParameters objectForKey: @"image"] componentsSeparatedByString:@"+"];
					
					if( [components count] == 2)
					{
						NSString *sopclassuid = [components objectAtIndex: 0];
						NSString *sopinstanceuid = [components objectAtIndex: 1];
//						int frame = [[urlParameters objectForKey: @"frames"] intValue];
						
						BOOL succeeded = NO;
						
						//First try to find it in the selected study
						if( succeeded == NO)
						{
							NSMutableArray *allImages = [NSMutableArray array];
							[[BrowserController currentBrowser] filesForDatabaseOutlineSelection: allImages];
							
							NSManagedObjectContext *context = [[[BrowserController currentBrowser] database] managedObjectContext];
							
							[context lock];
							
							@try
							{
								NSPredicate	*request = [NSComparisonPredicate predicateWithLeftExpression: [NSExpression expressionForKeyPath: @"compressedSopInstanceUID"] rightExpression: [NSExpression expressionForConstantValue: [DicomImage sopInstanceUIDEncodeString: sopinstanceuid]] customSelector: @selector(isEqualToSopInstanceUID:)];
								
								NSArray *imagesArray = [allImages filteredArrayUsingPredicate: request];
								
								if( [imagesArray count])
								{
									[[BrowserController currentBrowser] displayStudy: [[imagesArray lastObject] valueForKeyPath: @"series.study"] object: [imagesArray lastObject] command: @"Open"];
									succeeded = YES;
								}
							}
							@catch (NSException * e)
							{
                                N2LogExceptionWithStackTrace(e);
							}
							
							[context unlock];
						}
						//Second option, try to find the uid in the ENTIRE db....
						
						if( succeeded == NO)
						{
							NSFetchRequest *dbRequest = [[NSFetchRequest alloc] init];
							[dbRequest setEntity: [[[BrowserController currentBrowser] database] seriesEntity]];
							[dbRequest setPredicate: [NSPredicate predicateWithFormat: @"seriesSOPClassUID == %@", sopclassuid]];
							
							NSManagedObjectContext *context = [[[BrowserController currentBrowser] database] managedObjectContext];
							
							[context lock];
							
							WaitRendering *wait = [[WaitRendering alloc] init: NSLocalizedString( @"Locating the image in the database...", nil)];
							[wait showWindow: self];
							[wait setCancel: YES];
							[wait start];
							
							@try
							{
								NSError	*error = nil;
								NSArray *allSeries = [[context executeFetchRequest: dbRequest error: &error] valueForKey: @"images"];
								
								NSMutableArray *allImages = [NSMutableArray array];
								for( NSSet *s in allSeries)
									[allImages addObjectsFromArray: [s allObjects]];
								
								NSData *searchedUID = [DicomImage sopInstanceUIDEncodeString: sopinstanceuid];
								DicomImage *searchUIDImage = nil;
								
								for( DicomImage *i in allImages)
								{
									if( [[i valueForKey: @"compressedSopInstanceUID"] isEqualToSopInstanceUID: searchedUID])
										searchUIDImage = i;
									
									if( searchUIDImage)
										break;
									
									if( [wait run] == NO)
										break;
								}
								
								if( searchUIDImage)
									[[BrowserController currentBrowser] displayStudy: [searchUIDImage valueForKeyPath: @"series.study"] object: searchUIDImage command: @"Open"];
							}
							@catch (NSException * e)
							{
                                N2LogExceptionWithStackTrace(e);
							}
							[wait end];
							[wait close];
							
							[context unlock];
						}
					}
				}
			}
		}
        else if( [url.pathExtension isEqualToString: @"xml"])
        {
            [BrowserController asyncWADOXMLDownloadURL: url];
		}
	}
}

- (void)application:(NSApplication *)sender openFiles:(NSArray *)filenames
{
	if([filenames count] == 1) // for iChat Theatre... (drag & drop a DICOM file on the video chat window)
	{
		for( ViewerController *v in [ViewerController getDisplayed2DViewers])
		{
			for( id im in [v fileList])
				if([[im path] isEqualToString:[filenames objectAtIndex: 0]])
				{
					[[v window] makeKeyWindow];
					return;
				}
		}
	}

    // exclude --LoadPlugin arguments
    NSMutableArray* passedFilenames = [NSMutableArray array];
    NSArray* args = [[NSProcessInfo processInfo] arguments];
    for (NSString* path in filenames) {
        BOOL isLoadPlugin = NO;
        for (NSInteger i = 0; !isLoadPlugin && i < (long)args.count-1; ++i)
            if ([[args objectAtIndex:i] isEqualToString:@"--LoadPlugin"])
                if ([[args objectAtIndex:i+1] isEqualToString:path])
                    isLoadPlugin = YES;
        if (!isLoadPlugin)
            [passedFilenames addObject:path];
    }

	[[BrowserController currentBrowser] subSelectFilesAndFoldersToAdd: passedFilenames];
}

static BOOL firstCall = YES;

- (void)applicationWillBecomeActive:(NSNotification *)aNotification
{
    if( firstCall)
        return;
    
    [[NSRunningApplication currentApplication] activateWithOptions: NSApplicationActivateAllWindows];
}

- (void)applicationDidBecomeActive:(NSNotification *)aNotification
{
    if( firstCall)
    {
        firstCall = NO;
        return;
    }
    
    [[BrowserController currentBrowser] syncReportsIfNecessary];
    [SekhmetEinstellungen performSelector: @selector(wurdeAktiv) withObject: nil afterDelay: 1]; // SekhVet Paket DZ: neue Praxis-Einstellungen?
	
	if( [[NSUserDefaults standardUserDefaults] boolForKey: @"hideListenerError"] == NO) // Server mode
	{
		if( [[[BrowserController currentBrowser] window] isMiniaturized] == YES || [[[BrowserController currentBrowser] window] isVisible] == NO)
		{
			NSArray *winList = [NSApp windows];
            
			for( id loopItem in winList)
			{
				if( [[loopItem windowController] isKindOfClass:[ViewerController class]]) return;
			}
			
			[[[BrowserController currentBrowser] window] makeKeyAndOrderFront: self];
		}
	}
}

- (BOOL) applicationShouldHandleReopen:(NSApplication *)theApplication hasVisibleWindows:(BOOL)flag
{
	if( [[NSUserDefaults standardUserDefaults] boolForKey: @"hideListenerError"]) // Server mode
		return YES;
	
	if( flag == NO)
		[[[BrowserController currentBrowser] window] makeKeyAndOrderFront: self];
	
	return YES;
}

- (IBAction) killAllStoreSCU:(id) sender
{
	WaitRendering *wait = [[WaitRendering alloc] init: NSLocalizedString(@"Abort Incoming DICOM processes...", nil)];
	[wait showWindow: self];
	
	BOOL hideListenerError_copy = [[NSUserDefaults standardUserDefaults] boolForKey: @"hideListenerError"];
	
	[[NSUserDefaults standardUserDefaults] setBool: hideListenerError_copy forKey: @"copyHideListenerError"];
	[[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"hideListenerError"];
	[[NSUserDefaults standardUserDefaults] synchronize];
	
	[[NSFileManager defaultManager] createFileAtPath: @"/tmp/kill_all_storescu_sekhvet" contents: [NSData data] attributes: nil];
	[[NSRunLoop currentRunLoop] runUntilDate: [NSDate dateWithTimeIntervalSinceNow: 3]];
	
	[wait close];
	
	unlink( "/tmp/kill_all_storescu_sekhvet");
	
	[[NSUserDefaults standardUserDefaults] setBool: hideListenerError_copy forKey: @"hideListenerError"];
	[[NSUserDefaults standardUserDefaults] removeObjectForKey: @"copyHideListenerError"];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

- (void) applicationWillTerminate: (NSNotification*) aNotification
{
	unlink( "/tmp/kill_all_storescu_sekhvet");
	
#ifndef OSIRIX_LIGHT
    [DICOMTLS eraseKeys];
#endif
    
//	[webServer release];
//	webServer = nil;
	
	XMLRPCServer = nil;
	
	[self closeAllViewers: self];
	
	for (NSThread* t in [[ThreadsManager defaultManager] threads])
		[t cancel];
	
	[[BrowserController currentBrowser] browserPrepareForClose];
    
#ifndef OSIRIX_LIGHT
	[WebPortal finalizeWebPortalClass];
#endif

	[ROI saveDefaultSettings];
	
	[BonjourDICOMService stop];
	BonjourDICOMService = nil;

    quitting = YES;
	
//	if (BUILTIN_DCMTK == YES)
//	{
//		[dcmtkQRSCP release];
//		dcmtkQRSCP = nil;
//
//		[dcmtkQRSCPTLS release];
//		dcmtkQRSCPTLS = nil;
//	}
	
	[self destroyDCMTK];
	
	[AppController cleanOsiriXSubProcesses];
	
	// DELETE THE DUMP DIRECTORY...
	NSString *dumpDirectory = [[DicomDatabase activeLocalDatabase] dumpDirPath];
	if ([[NSFileManager defaultManager] fileExistsAtPath:dumpDirectory])
		[[NSFileManager defaultManager] removeItemAtPath:dumpDirectory error:NULL];
	if ([[NSFileManager defaultManager] fileExistsAtPath:dumpDirectory])
        [[NSFileManager defaultManager] moveItemAtPathToTrash: dumpDirectory];
    if ([[NSFileManager defaultManager] fileExistsAtPath: dumpDirectory])
        NSLog( @"******** FAILED to clean the dumpDirectory directory: %@", dumpDirectory);
    
    NSString *tempDirectory = [[DicomDatabase activeLocalDatabase] tempDirPath];
    NSString *decompressionDirectory = [[DicomDatabase activeLocalDatabase] decompressionDirPath];

    if (![NSUserDefaults.standardUserDefaults boolForKey:@"DoNotEmptyIncomingDir"]) // not DoNot -> delete files
    {
        // DELETE the content of TEMP.noindex directory...
        if ([[NSFileManager defaultManager] fileExistsAtPath:tempDirectory])
            [[NSFileManager defaultManager] removeItemAtPath:tempDirectory error:NULL];
        if ([[NSFileManager defaultManager] fileExistsAtPath:tempDirectory])
            [[NSFileManager defaultManager] moveItemAtPathToTrash: tempDirectory];
        if ([[NSFileManager defaultManager] fileExistsAtPath: tempDirectory])
            NSLog( @"******** FAILED to clean the tempDirectory directory: %@", tempDirectory);
        
        // DELETE THE DECOMPRESSION.noindex DIRECTORY...
        if ([[NSFileManager defaultManager] fileExistsAtPath:decompressionDirectory])
            [[NSFileManager defaultManager] removeItemAtPath:decompressionDirectory error:NULL];
        if ([[NSFileManager defaultManager] fileExistsAtPath:decompressionDirectory])
            [[NSFileManager defaultManager] moveItemAtPathToTrash: decompressionDirectory];
        if ([[NSFileManager defaultManager] fileExistsAtPath: decompressionDirectory])
            NSLog( @"******** FAILED to clean the decompressionDirectory directory: %@", decompressionDirectory);
    }

	// Delete all process_state files
	for (NSString* s in [[NSFileManager defaultManager] contentsOfDirectoryAtPath: @"/tmp" error:nil])
		if ([s hasPrefix:@"process_state-"])
			[[NSFileManager defaultManager] removeItemAtPath:[@"/tmp" stringByAppendingPathComponent:s] error:nil];
	
	[[NSFileManager defaultManager] removeItemAtPath:@"/tmp/zippedCD/" error:nil];

    NSString *tmpDirPath = [[NSFileManager defaultManager] tmpDirPath];
    if ([[NSFileManager defaultManager] fileExistsAtPath: tmpDirPath])
        [[NSFileManager defaultManager] removeItemAtPath: tmpDirPath error:NULL];
    if ([[NSFileManager defaultManager] fileExistsAtPath: tmpDirPath])
        [[NSFileManager defaultManager] moveItemAtPathToTrash: tmpDirPath];
    if ([[NSFileManager defaultManager] fileExistsAtPath: tmpDirPath])
        NSLog( @"******** FAILED to clean the tmpDirPath directory: %@", tmpDirPath);
    
    // EMPTY THE INCOMING.noindex DIRECTORY...
    NSString* incomingDirectoryPath = [[DicomDatabase activeLocalDatabase] incomingDirPath];
    if ([[NSFileManager defaultManager] fileExistsAtPath: incomingDirectoryPath] && ![NSUserDefaults.standardUserDefaults boolForKey:@"DoNotEmptyIncomingDir"])
    {
		for (NSString* file in [[NSFileManager defaultManager] contentsOfDirectoryAtPath: incomingDirectoryPath error: nil])
			[[NSFileManager defaultManager] removeItemAtPath: [tempDirectory stringByAppendingPathComponent:file] error: nil];
        
        for (NSString* file in [[NSFileManager defaultManager] contentsOfDirectoryAtPath: incomingDirectoryPath error: nil])
			[[NSFileManager defaultManager] moveItemAtPathToTrash: [tempDirectory stringByAppendingPathComponent:file]];
        
        if( [[[NSFileManager defaultManager] contentsOfDirectoryAtPath: incomingDirectoryPath error: nil] count])
            [[NSFileManager defaultManager] moveItemAtPathToTrash: incomingDirectoryPath];
        
        if ([[[NSFileManager defaultManager] contentsOfDirectoryAtPath: incomingDirectoryPath error: nil] count])
            NSLog( @"******** FAILED to clean the INCOMING.noindex directory: %@", incomingDirectoryPath);
    }

    [[NSFileManager defaultManager] confirmDirectoryAtPath: incomingDirectoryPath];
    
    [[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"NSConstraintBasedLayoutVisualizeMutuallyExclusiveConstraints"];
}

- (void) terminate :(id) sender
{
	if( [[BrowserController currentBrowser] shouldTerminate: sender] == NO) return;

#ifndef OSIRIX_LIGHT
    [[NSUserDefaults standardUserDefaults] setBool: [[[QueryController currentQueryController] window] isVisible] forKey: @"isQueryControllerVisible"];
#endif
    for( NSWindow *w in [NSApp windows])
		[w orderOut:sender];
    
	#ifndef OSIRIX_LIGHT
	[dcmtkQRSCP abort];
	[dcmtkQRSCPTLS abort];
	#endif
	
    [NSThread sleepForTimeInterval: 0.5];
	
    NSTimeInterval t = [NSDate timeIntervalSinceReferenceDate];
    while ([[[ThreadsManager defaultManager] threads] count] && [NSDate timeIntervalSinceReferenceDate]-t < 10) { // give declared background threads 10 secs to cancel
        for (NSThread* thread in [[ThreadsManager defaultManager] threads])
            if (![thread isCancelled])
                [thread cancel];
        [NSThread sleepForTimeInterval:0.05];
    }
    
    for( NSWindow *w in [NSApp windows])
		[w close];
    
	[[NSUserDefaults standardUserDefaults] synchronize];
	
    [OSIGeneralPreferencePanePref applyLanguagesIfNeeded];
    
	[NSApp terminate: sender];
}

- (id)init
{
    @try
    {
        self = [super init];
        OsiriX = appController = self;
        
#ifndef OSIRIX_LIGHT
        [DICOMTLS eraseKeys];
#endif
        [[NSFileManager defaultManager] removeItemAtPath:[[NSFileManager defaultManager] tmpDirPath] error:NULL];
        
        if ([[NSFileManager defaultManager] fileExistsAtPath:[[[[[[NSFileManager defaultManager] URLsForDirectory:NSApplicationSupportDirectory inDomains:NSLocalDomainMask] firstObject] path] stringByAppendingPathComponent:[[NSBundle mainBundle] objectForInfoDictionaryKey:(NSString*)kCFBundleNameKey]] stringByAppendingPathComponent:@"DLog.enable"]])
            [N2Debug setActive:YES];
        
    //  NSLog(@"%@ -> %d", [[[[NSFileManager defaultManager] findSystemFolderOfType:kApplicationSupportFolderType forDomain:kLocalDomain] stringByAppendingPathComponent:[[NSBundle mainBundle] objectForInfoDictionaryKey:(NSString*)kCFBundleNameKey]] stringByAppendingPathComponent:@"DLog.enable"], [N2Debug isActive]);
        
        PapyrusLock = [[NSRecursiveLock alloc] init];
        STORESCP = [[NSRecursiveLock alloc] init];
        STORESCPTLS = [[NSRecursiveLock alloc] init];
        
        [[NSAppleEventManager sharedAppleEventManager] setEventHandler:self andSelector:@selector(getUrl:withReplyEvent:) forEventClass:kInternetEventClass andEventID:kAEGetURL];
        
        #ifndef OSIRIX_LIGHT
        [VRView testGraphicBoard];
        #endif
    }
    @catch (NSException * e)
    {
        NSRunCriticalAlertPanel(NSLocalizedString(@"Error", nil), @"%@", NSLocalizedString(@"OK", nil), nil, nil, e.reason);
        
        N2LogExceptionWithStackTrace(e);
    }
        
	return self;
}


static BOOL initialized = NO;
+ (void) initialize
{
//	int test = NSSwapHostIntToBig( 19191919);
//	unsigned char *ptr = (unsigned char*) &test;
//	long result;
//	
//	EXTRACT_LONG_BIG2( ptr, result);
//	NSLog(@"%d", result);
//	
//	EXTRACT_LONG_BIG( ptr, result);
//	NSLog(@"%d", result);

//	@try 
//	{
//		NSException *e = [NSException exceptionWithName: @"hallo" reason: @"prout" userInfo: nil];
//		[e raise];
//	}
//	@catch (NSException * e) 
//	{
//    N2LogExceptionWithStackTrace(e);
//	}
	
//	NSSetUncaughtExceptionHandler( exceptionHandler);
//	
//	NSException *e = [NSException exceptionWithName: @"hallo" reason: @"prout" userInfo: nil];
//	[e raise];
	
	@try
	{
		if ( self == [AppController class] && initialized == NO)
		{
			if( [[[[NSBundle mainBundle] infoDictionary] objectForKey:@"CFBundlePackageType"] isEqualToString: @"APPL"])
			{
				[NSThread detachNewThreadSelector: @selector(DNSResolve:) toTarget: self withObject: nil];
							
				initialized = YES;
				
				long	i;
				
				srandom(time(NULL));
				
//				Altivec = HasAltiVec();
				//	if( Altivec == 0)
				//	{
				//		NSRunCriticalAlertPanel(@"Hardware Info", @"This application is optimized for Altivec - Velocity Engine unit, available only on G4/G5 processors.", @"OK", nil, nil);
				//		exit(0);
				//	}
				
                if ([AppController hasMacOSXElCapitan] == NO)
				{
					NSRunCriticalAlertPanel(NSLocalizedString(@"macOS", nil), NSLocalizedString(@"This application requires macOS 10.11 or higher. Please upgrade your operating system.", nil), NSLocalizedString(@"Quit", nil), nil, nil);
					exit(0);
				}

                int processors;
                int mib[2] = {CTL_HW, HW_NCPU};
                size_t dataLen = sizeof(int); // 'num' is an 'int'
                int result = sysctl(mib, 2, &processors, &dataLen, NULL, 0);
                if (result == -1)
                    processors = 1;
                
                NSString *bits = @"32-bit";
                if( sizeof( long) == 8)
                    bits = @"64-bit";
                
                NSLog(@"*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*-+-*");
				NSLog(@"Number of processors: %d / %d", processors, (int) [[NSProcessInfo processInfo] processorCount]);
                NSLog(@"Number of screens: %d", (int) [[NSScreen screens] count]);
				NSLog(@"Main screen backingScaleFactor: %f", (float) [[NSScreen mainScreen] backingScaleFactor]);
                NSLog(@"SekhVet version: %@ - %@ - %@", [[[NSBundle mainBundle] infoDictionary] objectForKey:(NSString *)kCFBundleVersionKey], [[[NSBundle mainBundle] infoDictionary] objectForKey: @"CFBundleShortVersionString"], bits);
                NSLog(@"OpenJPEG %d.%d.%d", OPJ_VERSION_MAJOR, OPJ_VERSION_MINOR, OPJ_VERSION_BUILD);                
                NSArray *components = [[[NSBundle mainBundle] pathForResource: @"Localizable" ofType: @"strings"] pathComponents];
                if( components.count > 3)
                    NSLog(@"Localization: %@", [components objectAtIndex: components.count -2]);
				#ifdef NDEBUG
				#else
				NSLog( @"**** DEBUG MODE ****");
				#endif
				
			//	if( [[NSCalendarDate dateWithYear:2006 month:6 day:2 hour:12 minute:0 second:0 timeZone:[NSTimeZone timeZoneWithAbbreviation:@"EST"]] timeIntervalSinceNow] < 0)
			//	{
			//		NSRunCriticalAlertPanel(@"Update needed!", @"This version of Horos is outdated. Please download the latest version from Horos web site!", @"OK", nil, nil);
			//		[[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:URL_HOROS_VIEWER]];
			//		exit(0);
			//	}
					
				//	switch( NSRunInformationalAlertPanel(@"Horos", @"Thank you for using Horos!\rWe need your help! Send us comments, bugs and ideas!\r\rI need supporting emails to prove utility of Horos!\r\rThanks!", @"Continue", @"Send an email", @"Web Site"))
				//	{
				//		case 0:
				//			[[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"mailto:horos@horosproject.org?subject=Horos"]];
				//		break;
				//		
				//		case -1:
				//			[[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:URL_HOROS_VIEWER]];
				//		break;
				//	}
				
				// ** REGISTER DEFAULTS DICTIONARY
                
				[AppController sekhvetMigrateDefaultsOnce]; // SekhVet Paket CT: must run before the defaults are registered
				[[NSUserDefaults standardUserDefaults] registerDefaults: [DefaultsOsiriX getDefaults]];
				[AppController sekhvetLegacyServersOff]; // SekhVet Paket GD
                
                
                if( [BrowserController _currentModifierFlags] & NSCommandKeyMask &&
                   [BrowserController _currentModifierFlags] & NSAlternateKeyMask)
                {
                    NSInteger result = NSRunInformationalAlertPanel( NSLocalizedString(@"Reset Preferences", nil), NSLocalizedString(@"Are you sure you want to reset ALL preferences of SekhVet? All the preferences will be reseted to their default values.", nil), NSLocalizedString(@"Cancel",nil), NSLocalizedString(@"OK",nil),  nil);
                    
                    if( result == NSAlertAlternateReturn)
                    {
                        for( NSString *k in [[[NSUserDefaults standardUserDefaults] dictionaryRepresentation] allKeys])
                            [[NSUserDefaults standardUserDefaults] removeObjectForKey: k];
                        
                        // SekhVet Paket CT: after a reset this is a fresh install - do not treat it as an existing one at the next start (see sekhvetMigrateDefaultsOnce)
                        [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"SekhVetDefaultsMigratedCT"];
                        
                        [[NSUserDefaults standardUserDefaults] synchronize];
                    }
                }
                
                
                
//				[[NSUserDefaults standardUserDefaults] addSuiteNamed: @BUNDLE_IDENTIFIER]; // Backward compatibility
                [[NSUserDefaults standardUserDefaults] setInteger:200 forKey:@"NSInitialToolTipDelay"];
                [[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"DontUseUndoQueueForROIs"];
                [[NSUserDefaults standardUserDefaults] setInteger: 20 forKey: @"UndoQueueSize"];
                
                // AutoClean evolution: old defaults AUTOCLEANINGSPACEPRODUCED and AUTOCLEANINGSPACEOPENED are merged into AutocleanSpaceMode
                if ([[NSUserDefaults standardUserDefaults] objectForKey:@"AutocleanSpaceMode"] == nil) {
                    BOOL cleanOldest = [[[NSUserDefaults standardUserDefaults] objectForKey:@"AUTOCLEANINGSPACEPRODUCED"] boolValue];
                    BOOL cleanOldestUnopened = [[[NSUserDefaults standardUserDefaults] objectForKey:@"AUTOCLEANINGSPACEOPENED"] boolValue];
                    if (!cleanOldest && !cleanOldestUnopened) {
                        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"AUTOCLEANINGSPACE"];
                        [[NSUserDefaults standardUserDefaults] setInteger:2 forKey:@"AutocleanSpaceMode"];
                    } else if (cleanOldestUnopened) {
                        [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:@"AutocleanSpaceMode"];
                    } else 
                        [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"AutocleanSpaceMode"];
                }
                
				[[NSUserDefaults standardUserDefaults] setInteger: [[NSUserDefaults standardUserDefaults] integerForKey: @"DEFAULT_DATABASELOCATION"] forKey: @"DATABASELOCATION"];
				[[NSUserDefaults standardUserDefaults] setObject: [[NSUserDefaults standardUserDefaults] stringForKey: @"DEFAULT_DATABASELOCATIONURL"] forKey: @"DATABASELOCATIONURL"];
				
                [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"OSIEnvironmentActivated"];
				[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"is12bitPluginAvailable"];
//				[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"DONTCOPYWLWWSETTINGS"];
				[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"ROITEXTNAMEONLY"];
				
				if( [[NSUserDefaults standardUserDefaults] objectForKey: @"copyHideListenerError"])
					[[NSUserDefaults standardUserDefaults] setBool: [[NSUserDefaults standardUserDefaults] boolForKey: @"copyHideListenerError"] forKey: @"hideListenerError"];
				
				#ifdef MACAPPSTORE
				[[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"MACAPPSTORE"]; // Also modify in DefaultsOsiriX.m
				[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"AUTHENTICATION"];
				[[NSUserDefaults standardUserDefaults] setObject: NSLocalizedString( @"(~/Library/Application Support/SekhVet App/)", nil) forKey:@"DefaultDatabasePath"];
				#else
				[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"MACAPPSTORE"]; // Also modify in DefaultsOsiriX.m
				[[NSUserDefaults standardUserDefaults] setObject: NSLocalizedString( @"(Current User Documents folder)", nil) forKey:@"DefaultDatabasePath"];
				#endif
				
				#ifdef __LP64__
				[[NSUserDefaults standardUserDefaults] setBool:YES forKey: @"LP64bit"];
				#else
				[[NSUserDefaults standardUserDefaults] setBool:NO forKey: @"LP64bit"];
				#endif
                
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_name"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_id"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_accession_number"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_birthdate"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_description"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_referring_physician"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_comments"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_institution"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_status"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_study_date"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_modality"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_blank_query"];
//                [[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"allow_qr_custom_dicom_field"];
				
                
                
                
                // if we are loading a database that isn't on the root volume, then we must wait for it to load - if it doesn't become available after a few minutes, then we'll just let osirix switch to the db at ~/Documents as it would do anyway
                
                NSString* dataBasePath = nil;
                @try {
                    dataBasePath = [DicomDatabase baseDirPathForMode: [[NSUserDefaults standardUserDefaults] integerForKey:@"DATABASELOCATION"] path:[[NSUserDefaults standardUserDefaults] stringForKey: @"DATABASELOCATIONURL"]];
                }
                @catch (NSException *e) {
                    N2LogException( e);
                }
                
                if ([dataBasePath hasPrefix:@"/Volumes/"] || dataBasePath == nil) {
                    NSString* volumePath = [[[dataBasePath componentsSeparatedByString:@"/"] subarrayWithRange:NSMakeRange(0,3)] componentsJoinedByString:@"/"];
                    if (![[NSFileManager defaultManager] fileExistsAtPath:volumePath]) {
                        NSPanel* dialog = [NSPanel alertWithTitle:@"SekhVet Data"
                                                          message:[NSString stringWithFormat:NSLocalizedString(@"SekhVet is configured to use the database located at %@. This volume is currently not available, most likely because it hasn't yet been mounted by the system, or because it is not plugged in or is turned off, or because you don't have write permissions for this location. SekhVet will wait for a few minutes, then give up and switch to a database in the current user's home directory.", nil), [[NSUserDefaults standardUserDefaults] stringForKey: @"DATABASELOCATIONURL"]]
                                                    defaultButton:@"Quit"
                                                  alternateButton:@"Continue"
                                                             icon:nil];
                        NSModalSession session = [NSApp beginModalSessionForWindow:dialog];
                        
                        NSTimeInterval endTime = [NSDate timeIntervalSinceReferenceDate]+10*60; // if ignored, the dialog stays up for 10 minutes
                        for (;;) {
                            NSInteger r = [NSApp runModalSession:session];
                            if (r == NSAlertDefaultReturn) // default button says Quit
                                exit(0);
                            else if (r == NSAlertAlternateReturn) // alternate button says Continue
                                break;
                            if ([[NSFileManager defaultManager] fileExistsAtPath:volumePath]) // the volume has become available, we can close the dialog
                                break;
                            if ([NSDate timeIntervalSinceReferenceDate] > endTime) { // time's out, we close the dialog
                                NSLog(@"Warning: after waiting for 10 minutes, SekhVet is switching to the default database location because %@ is still not available", volumePath);
                                break;
                            }
                        }
                        
                        [NSApp endModalSession:session];
                        [dialog orderOut:self];
                        
                        @try {
                            dataBasePath = [DicomDatabase baseDirPathForMode: [[NSUserDefaults standardUserDefaults] integerForKey:@"DATABASELOCATION"] path:[[NSUserDefaults standardUserDefaults] stringForKey: @"DATABASELOCATIONURL"]];
                        }
                        @catch (NSException *e) {
                            [[NSUserDefaults standardUserDefaults] setInteger: 0 forKey: @"DATABASELOCATION"];
                            [[NSUserDefaults standardUserDefaults] setInteger: 0 forKey: @"DEFAULT_DATABASELOCATION"];
                        }
                    }
                }
                
                // now, sometimes databases point to other volumes for data storage through the DBFOLDER_LOCATION file, so if it's the case verify that that volume is mounted, too
                dataBasePath = [DicomDatabase baseDirPathForPath:dataBasePath]; // we know this is the ".../Horos Data" path
                // TODO: sometimes people use an alias... and if it's an alias, we should check that it points to an available volume..... should.
                NSString* dataBaseDataPath = [NSString stringWithContentsOfFile:[dataBasePath stringByAppendingPathComponent:@"DBFOLDER_LOCATION"] encoding:NSUTF8StringEncoding error:NULL];
                if ([dataBaseDataPath hasPrefix:@"/Volumes/"]) {
                    NSString* volumePath = [[[dataBaseDataPath componentsSeparatedByString:@"/"] subarrayWithRange:NSMakeRange(0,3)] componentsJoinedByString:@"/"];
                    if (![[NSFileManager defaultManager] fileExistsAtPath:volumePath]) {
                        NSPanel* dialog = [NSPanel alertWithTitle:@"SekhVet Data"
                                                          message:[NSString stringWithFormat:NSLocalizedString(@"SekhVet is configured to use the database with data located at %@. This volume is currently not available, most likely because it hasn't yet been mounted by the system, or because it is not plugged in or is turned off, or because you don't have write permissions for this location. SekhVet will wait for a few minutes, then give up and ignore this highly dangerous situation.", nil), dataBaseDataPath]
                                                    defaultButton:@"Quit"
                                                  alternateButton:@"Continue"
                                                             icon:nil];
                        NSModalSession session = [NSApp beginModalSessionForWindow:dialog];
                        
                        NSTimeInterval endTime = [NSDate timeIntervalSinceReferenceDate]+10*60; // if ignored, the dialog stays up for 10 minutes
                        for (;;) {
                            NSInteger r = [NSApp runModalSession:session];
                            if (r == NSAlertDefaultReturn) // default button says Quit
                                exit(0);
                            else if (r == NSAlertAlternateReturn) // alternate button says Continue
                                break;
                            if ([[NSFileManager defaultManager] fileExistsAtPath:volumePath]) // the volume has become available, we can close the dialog
                                break;
                            if ([NSDate timeIntervalSinceReferenceDate] > endTime) { // time's out, we close the dialog
                                NSLog(@"Warning: after waiting for 10 minutes, SekhVet is switching to the default database location because %@ is still not available", volumePath);
                                break;
                            }
                        }
                        
                        [NSApp endModalSession:session];
                        [dialog orderOut:self];
                    }
                }
                
                
                
                
                
                
                // SekhVet 1.2.1 (Paket GP): ask about Protected Mode BEFORE the plugins load. Until 1.2 the PluginManager (and with it
                // every plugin and its approval question) loaded first, so Protected Mode never kept a crashing plugin out.
                {
                    NSString* loadingPath = [[DicomDatabase defaultBaseDirPath] stringByAppendingPathComponent:@"Loading"];
                    
                    if( [[NSUserDefaults standardUserDefaults] boolForKey: @"hideListenerError"] == NO && [[NSFileManager defaultManager] fileExistsAtPath: loadingPath])
                    {
                        int result;
                        const char *testAntwort = sekhvetTesthaken( "SEKHVET_ABSTURZ_ANTWORT"); // headless tests: "protected" or "normal"
                        if( testAntwort)
                            result = (strcmp( testAntwort, "protected") == 0) ? NSAlertAlternateReturn : NSAlertDefaultReturn;
                        else
                            result = NSRunInformationalAlertPanel(NSLocalizedString(@"SekhVet crashed during last startup", nil), NSLocalizedString(@"Previous crash is maybe related to a corrupt database or corrupted images.\r\rShould I run SekhVet in Protected Mode (recommended) (no images displayed)? To allow you to delete the crashing/corrupted images/studies.\r\rOr Should I rebuild the local database? All albums, comments and status will be lost.", nil), NSLocalizedString(@"Continue normally",nil), NSLocalizedString(@"Protected Mode",nil), NSLocalizedString(@"Rebuild Database",nil));
                        
                        if( result == NSAlertOtherReturn)
                        {
                            NEEDTOREBUILD = YES;
                            COMPLETEREBUILD = YES;
                        }
                        if( result == NSAlertAlternateReturn)
                        {
                            [DCMPix setRunOsiriXInProtectedMode: YES];
                            NSLog( @"Protected mode chosen after a crashed startup: plugins are not loaded.");
                        }
                    }
                }
                
                pluginManager = [[PluginManager alloc] init];
                
				//Add Endoscopy LUT, WL/WW, shading to existing prefs
				// Shading Preset
				NSMutableArray *shadingArray = [[[NSUserDefaults standardUserDefaults] objectForKey:@"shadingsPresets"] mutableCopy];
				NSDictionary *shading;
				BOOL exists = NO;
				
				exists = NO;
				for (shading in shadingArray)
				{
					if ([[shading objectForKey:@"name"] isEqualToString:@"Endoscopy"])
						exists = YES;					
				}
				
				if (exists == NO)
				{
					shading = [NSMutableDictionary dictionary];
					[shading setValue: @"Endoscopy" forKey: @"name"];
					[shading setValue: @"0.12" forKey: @"ambient"];
					[shading setValue: @"0.64" forKey: @"diffuse"];
					[shading setValue: @"0.73" forKey: @"specular"];
					[shading setValue: @"50" forKey: @"specularPower"];
					[shadingArray addObject:shading];
				}
				
				exists = NO;
				for (shading in shadingArray)
				{
					if ([[shading objectForKey:@"name"] isEqualToString:@"Glossy Bone"])
						exists = YES;					
				}
				
				if (exists == NO)
				{
					shading = [NSMutableDictionary dictionary];
					[shading setValue: @"Glossy Bone" forKey: @"name"];
					[shading setValue: @"0.15" forKey: @"ambient"];
					[shading setValue: @"0.24" forKey: @"diffuse"];
					[shading setValue: @"1.17" forKey: @"specular"];
					[shading setValue: @"6.98" forKey: @"specularPower"];
					[shadingArray addObject:shading];
				}
				
				exists = NO;
				for (shading in shadingArray)
				{
					if ([[shading objectForKey:@"name"] isEqualToString:@"Glossy Vascular"])
						exists = YES;					
				}
				
				if (exists == NO)
				{
					shading = [NSMutableDictionary dictionary];
					[shading setValue: @"Glossy Vascular" forKey: @"name"];
					[shading setValue: @"0.15" forKey: @"ambient"];
					[shading setValue: @"0.28" forKey: @"diffuse"];
					[shading setValue: @"1.42" forKey: @"specular"];
					[shading setValue: @"50" forKey: @"specularPower"];
					[shadingArray addObject:shading];
				}
				
				[[NSUserDefaults standardUserDefaults] setObject:shadingArray forKey:@"shadingsPresets"];
				
				// Endoscopy LUT
				NSMutableDictionary *cluts = [[[NSUserDefaults standardUserDefaults] objectForKey:@"CLUT"] mutableCopy];
				// fix bad CLUT in previous versions
				NSDictionary *clut = [cluts objectForKey:@"Endoscopy"];
				if (!clut || [[[clut objectForKey:@"Red"] objectAtIndex:0] intValue] != 240)
				{
						NSMutableDictionary *aCLUTFilter = [NSMutableDictionary dictionary];
						NSMutableArray		*rArray = [NSMutableArray array];
						NSMutableArray		*gArray = [NSMutableArray array];
						NSMutableArray		*bArray = [NSMutableArray array];
						for( i = 0; i < 256; i++)  {
							[bArray addObject: [NSNumber numberWithLong:(195 - (i * 0.26))]];
							[gArray addObject: [NSNumber numberWithLong:(187 - (i *0.26))]];
							[rArray addObject: [NSNumber numberWithLong:(240 + (i * 0.02))]];
						}
					[aCLUTFilter setObject:rArray forKey:@"Red"];
					[aCLUTFilter setObject:gArray forKey:@"Green"];
					[aCLUTFilter setObject:bArray forKey:@"Blue"];
			
					// Points & Colors
					NSMutableArray *colors = [NSMutableArray array], *points = [NSMutableArray array];
					[points addObject:[NSNumber numberWithLong: 0]];
					[points addObject:[NSNumber numberWithLong: 255]];
			
					[colors addObject:[NSArray arrayWithObjects: [NSNumber numberWithFloat: 1], [NSNumber numberWithFloat: 1], [NSNumber numberWithFloat: 1], nil]];
					[colors addObject:[NSArray arrayWithObjects: [NSNumber numberWithFloat: 0], [NSNumber numberWithFloat: 0], [NSNumber numberWithFloat: 0], nil]];

			
					[aCLUTFilter setObject:colors forKey:@"Colors"];
					[aCLUTFilter setObject:points forKey:@"Points"];
						
					[cluts setObject:aCLUTFilter forKey:@"Endoscopy"];
					[[NSUserDefaults standardUserDefaults] setObject:cluts forKey:@"CLUT"];
				}
				
				//ww/wl
				NSMutableDictionary *wlwwValues = [[[NSUserDefaults standardUserDefaults] objectForKey:@"WLWW3"] mutableCopy];
				NSDictionary *wwwl = [wlwwValues objectForKey:@"VR - Endoscopy"];
				if (!wwwl)
                {
					[wlwwValues setObject:[NSArray arrayWithObjects:[NSNumber numberWithFloat:-300], [NSNumber numberWithFloat:700], nil] forKey:@"VR - Endoscopy"];
					[[NSUserDefaults standardUserDefaults] setObject:wlwwValues forKey:@"WLWW3"];
				}
				
                
				// CREATE A TEMPORATY FILE DURING STARTUP
				
				NSString* path = [[DicomDatabase defaultBaseDirPath] stringByAppendingPathComponent:@"Loading"];
                
                // SekhVet 1.2.1 (Paket GP): the question after a crashed startup now comes before the plugins load, see above.
                
                [path writeToFile:path atomically:NO encoding: NSUTF8StringEncoding error: nil];
				
				Use_kdu_IfAvailable = [[NSUserDefaults standardUserDefaults] boolForKey:@"UseKDUForJPEG2000"];
				
				#ifndef OSIRIX_LIGHT
                [Reports checkForWordTemplates];
				[Reports checkForPagesTemplate];
				[DCMPixelDataAttribute setUse_kdu_IfAvailable: Use_kdu_IfAvailable];
				#endif
				
				// CHECK FOR THE HTML TEMPLATES DIRECTORY
//				
//				NSString *htmlTemplatesDirectory = [[DicomDatabase defaultBaseDirPath] stringByAppendingPathComponent:@"/HTML_TEMPLATES/"];
//				if ([[NSFileManager defaultManager] fileExistsAtPath:htmlTemplatesDirectory] == NO)
//					[[NSFileManager defaultManager] createDirectoryAtPath:htmlTemplatesDirectory attributes:nil];
//				
//				// CHECK FOR THE HTML TEMPLATES
//				
//				NSString *templateFile;
//				
//				templateFile = [htmlTemplatesDirectory stringByAppendingPathComponent:@"QTExportPatientsTemplate.html"];
//				NSLog(templateFile);
//				if ([[NSFileManager defaultManager] fileExistsAtPath:templateFile] == NO)
//					[[NSFileManager defaultManager] copyPath:[[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"/QTExportPatientsTemplate.html"] toPath:templateFile handler:nil];
//
//				templateFile = [htmlTemplatesDirectory stringByAppendingPathComponent:@"QTExportStudiesTemplate.html"];
//				NSLog(templateFile);
//				if ([[NSFileManager defaultManager] fileExistsAtPath:templateFile] == NO)
//					[[NSFileManager defaultManager] copyPath:[[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"/QTExportStudiesTemplate.html"] toPath:templateFile handler:nil];
//					
//				// CHECK FOR THE HTML EXTRA DIRECTORY
//				
//				NSString *htmlExtraDirectory = [htmlTemplatesDirectory stringByAppendingPathComponent:@"html-extra/"];
//				if ([[NSFileManager defaultManager] fileExistsAtPath:htmlExtraDirectory] == NO)
//					[[NSFileManager defaultManager] createDirectoryAtPath:htmlExtraDirectory attributes:nil];
//					
//				// CSS file
//				NSString *cssFile = [htmlExtraDirectory stringByAppendingPathComponent:@"style.css"];
//				if ([[NSFileManager defaultManager] fileExistsAtPath:cssFile] == NO)
//					[[NSFileManager defaultManager] copyPath:[[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"/QTExportStyle.css"] toPath:cssFile handler:nil];				
			}
		}
	}
	@catch( NSException *ne)
	{
		NSLog(@"+initialize exception: %@", [ne description]);
	}
	
}

#pragma mark-
#pragma mark notification

// For use with pre-macOS 10.14 notifications (reference NSUserNotificationCenterDelegate).
//
- (BOOL)userNotificationCenter:(NSUserNotificationCenter *)center shouldPresentNotification:(NSUserNotification *)notification{
    return YES;
}

// Sekhmet (P8, nach ThalesMMS/horos 4d46ba7): Eine Studie kommt in vielen Runden an, und jede Runde meldete
// sich mit einer neuen Kennung - Dutzende Mitteilungen pro Studie, die die Mitteilungszentrale alle behielt.
// Jetzt hat jede Art (name) eine Kennung, eine Mitteilung ersetzt die vorige ihrer Art, ein Schub wird
// hoechstens alle SekhmetNotificationInterval s mit dem neuesten Text zugestellt, und nur die erste nach
// SekhmetNotificationQuietSound s Ruhe macht einen Ton.
static const NSTimeInterval SekhmetNotificationInterval = 10, SekhmetNotificationQuietSound = 60;

- (void) notificationTitle:(NSString*) title description:(NSString*) description name:(NSString*) name
{
#ifndef OSIRIX_LIGHT
#ifndef MACAPPSTORE
    if (![NSThread isMainThread])
    {
        dispatch_async(dispatch_get_main_queue(), ^{ [self notificationTitle: title description: description name: name]; });
        return;
    }
    static NSMutableDictionary *delivered = nil, *pending = nil;
    if (!delivered) { delivered = [[NSMutableDictionary alloc] init]; pending = [[NSMutableDictionary alloc] init]; }
    NSString *kind = name.length ? name : @"sekhvet";
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    NSNumber *last = [delivered objectForKey: kind];
    NSTimeInterval wait = last ? last.doubleValue + SekhmetNotificationInterval - now : 0;
    if (wait > 0)
    {
        // SekhVet Paket CT: a different text is never dropped. Within the interval only identical title+text is
        // coalesced; different texts of one kind are delivered together, one per line, in the order they came.
        NSMutableArray *queue = [pending objectForKey: kind];
        BOOL scheduled = queue != nil;
        if (!queue) { queue = [NSMutableArray array]; [pending setObject: queue forKey: kind]; }
        NSArray *entry = @[title ?: @"", description ?: @""];
        if (![queue containsObject: entry])
            [queue addObject: entry];
        if (!scheduled)
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                NSArray *entries = [pending objectForKey: kind]; // ARC: die lokale Variable haelt das Array ueber removeObjectForKey hinaus
                [pending removeObjectForKey: kind];
                [delivered setObject: @([NSDate timeIntervalSinceReferenceDate]) forKey: kind];
                if (entries.count == 0) return;
                NSString *lastTitle = [[entries lastObject] objectAtIndex: 0];
                NSMutableArray *lines = [NSMutableArray array];
                for (NSArray *e in entries)
                {
                    NSString *t = [e objectAtIndex: 0], *d = [e objectAtIndex: 1];
                    if (t.length == 0 || [t isEqualToString: lastTitle]) [lines addObject: d];
                    else [lines addObject: [NSString stringWithFormat: @"%@: %@", t, d]];
                }
                [self sekhmetDeliverNotificationTitle: lastTitle description: [lines componentsJoinedByString: @"\n"] name: kind sound: NO];
            });
        return;
    }
    [delivered setObject: @(now) forKey: kind];
    [self sekhmetDeliverNotificationTitle: title description: description name: kind
                                    sound: !last || now - last.doubleValue >= SekhmetNotificationQuietSound];
#endif
#endif
}

- (void) sekhmetDeliverNotificationTitle:(NSString*) title description:(NSString*) description name:(NSString*) name sound:(BOOL) sound
{
#ifndef OSIRIX_LIGHT
#ifndef MACAPPSTORE
    NSString *identifier = [@"vet.kappa1.sekhvet.notification." stringByAppendingString: name];
    if (@available(macOS 10.14, *))
    {
        UNMutableNotificationContent *notification = [[UNMutableNotificationContent alloc] init];
        notification.title = title;
        notification.body = description;
        notification.categoryIdentifier = name;
        notification.threadIdentifier = name;
        if (sound) notification.sound = [UNNotificationSound defaultSound];
        
        UNNotificationTrigger* trigger = nil; // deliver immediately
        UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier: identifier content: notification trigger: trigger];
        UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
        [center addNotificationRequest:request withCompletionHandler:^(NSError * _Nullable error) {
            if (error) {
                NSLog(@"User Notification failed for name=[%@] error=[%@]", name, error.localizedDescription); // Sekhmet (P6): Text kann Patientennamen enthalten
            }
        }];
    } else {
        NSUserNotification *notification = [[NSUserNotification alloc] init];
        [notification setIdentifier: identifier];
        [notification setTitle: title];
        [notification setInformativeText: description];
        if (sound) [notification setSoundName: NSUserNotificationDefaultSoundName];
        [[NSUserNotificationCenter defaultUserNotificationCenter] deliverNotification: notification];
    }
#endif
#endif
}

#pragma mark-

- (void) killDICOMListenerWait: (BOOL) wait
{
	[dcmtkQRSCP abort];
	[dcmtkQRSCPTLS abort];
	
	[self killAllStoreSCU: self];
	
	#ifndef OSIRIX_LIGHT
	if( dcmtkQRSCP)
		[QueryController echo: [self privateIP] port:[dcmtkQRSCP port] AET: [dcmtkQRSCP aeTitle]];
	if( dcmtkQRSCPTLS)
		[QueryController echo: [self privateIP] port:[dcmtkQRSCPTLS port] AET: [dcmtkQRSCPTLS aeTitle]];
	#endif
	
	[NSThread sleepForTimeInterval: 0.1];
	
	if( wait)
	{
		while( [dcmtkQRSCP running])
		{
			NSLog( @"waiting for listener to stop...");
			[NSThread sleepForTimeInterval: 0.1];
		}
		while( [dcmtkQRSCPTLS running])
		{
			NSLog( @"waiting for TLS listener to stop...");
			[NSThread sleepForTimeInterval: 0.1];
		}
	}
	
	dcmtkQRSCP = nil;
	dcmtkQRSCPTLS = nil;
	
	// SekhVet Paket CT: the listener is stopped, so stop announcing it; restartSTORESCP announces it again
	if( [NSThread isMainThread])
	{
		[BonjourDICOMService stop];
		BonjourDICOMService = nil;
	}
	else
		dispatch_async( dispatch_get_main_queue(), ^{
			if( [dcmtkQRSCP running] == NO)
			{
				[BonjourDICOMService stop];
				BonjourDICOMService = nil;
			}
		});
}

- (void) switchHandler:(NSNotification*) notification
{
    if ([[notification name] isEqualToString:  NSWorkspaceSessionDidResignActiveNotification])
    {
		[[[BrowserController currentBrowser] database] save:nil];
		
		if( [[NSUserDefaults standardUserDefaults] boolForKey:@"RunListenerOnlyIfActive"])
		{
			NSLog( @"----- SekhVet : session deactivation: STOP DICOM LISTENER FOR THIS SESSION");
			
			[self killDICOMListenerWait: YES];
			
			isSessionInactive = YES;
		}
    }
    else if ([[notification name] isEqualToString:  NSWorkspaceSessionDidBecomeActiveNotification])
    {
		[NSThread sleepForTimeInterval: 4];
		
		isSessionInactive = NO;
		
		if( [[NSUserDefaults standardUserDefaults] boolForKey:@"RunListenerOnlyIfActive"])
		{
			NSLog( @"----- SekhVet : session activation: START DICOM LISTENER FOR THIS SESSION");
			
			// [[BrowserController currentBrowser] loadDatabase: [[BrowserController currentBrowser] currentDatabasePath]]; // TODO: hmm
			
			[self restartSTORESCP];
		}
	}
}

- (BOOL) isStoreSCPRunning
{
	if( [dcmtkQRSCP running])
		return YES;
		
	if( [dcmtkQRSCPTLS running])
		return YES;
    
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"NinjaSTORESCP"]) // some undefined external entity is linked to Horos for DICOM communications...
        return YES;
		
	return NO;
}

// Sekhmet
- (IBAction) sekhmetShowOrientationPanel:(id) sender
{
    [[SekhmetOrientationPanel shared] showWindow: sender];
    [[[SekhmetOrientationPanel shared] window] makeKeyAndOrderFront: sender];
}

- (IBAction) sekhmetShowSpine:(id) sender
{
    [[SekhmetSpine shared] showWindow: sender];
}

- (IBAction) sekhmetNorberg:(id) sender // SekhVet Paket U
{
    [[SekhmetNorberg shared] placeInFrontViewer: sender];
}

- (IBAction) sekhmetNorbergDelete:(id) sender // SekhVet Paket W
{
    [[SekhmetNorberg shared] deleteInFrontViewer: sender];
}

- (IBAction) sekhmetDI:(id) sender // SekhVet Paket BD
{
    [[SekhmetNorberg shared] placeDIInFrontViewer: sender];
}

- (IBAction) sekhmetDIDelete:(id) sender // SekhVet Paket BD
{
    [[SekhmetNorberg shared] deleteDIInFrontViewer: sender];
}

- (IBAction) sekhmetHipSwapSides:(id) sender // SekhVet Paket CS: R <-> L of the hip measurement (image shown mirrored)
{
    [[SekhmetNorberg shared] swapSidesInFrontViewer: sender];
}

- (IBAction) sekhmetDIRiskToggle:(id) sender // SekhVet Paket BE: risk level in the DI label (option)
{
    BOOL on = ![SekhmetNorberg showsRisk];
    [SekhmetNorberg setShowsRisk: on];
    [sender setState: on ? NSControlStateValueOn : NSControlStateValueOff];
}

- (IBAction) sekhmetQueryPatientDICOMweb:(id) sender   // SekhVet Paket GC: Vet Tools menu -> the database window does it
{
    if( [BrowserController currentBrowser]) [[BrowserController currentBrowser] sekhmetQueryPatientDICOMweb: sender];
}

- (IBAction) sekhmetShowDICOMweb:(id) sender
{
    // SekhVet Paket GC: Shift-click, as on Horos' Query button: the patient of the selected study
    if( ([[NSApp currentEvent] modifierFlags] & NSEventModifierFlagShift) && [BrowserController currentBrowser])
    {
        [[BrowserController currentBrowser] sekhmetQueryPatientDICOMweb: sender];
        return;
    }
    [[SekhmetDICOMweb shared] showWindow: sender];
    [[[SekhmetDICOMweb shared] window] makeKeyAndOrderFront: sender];
}

- (IBAction) sekhmetShowImport:(id) sender
{
    [[SekhmetImport shared] chooseFiles: sender];
}

- (IBAction) sekhmetNewStudyDatabase:(id) sender // SekhVet Paket DR
{
    [SekhmetStudienDB newStudyDatabaseFromFolder: sender];
}

- (IBAction) sekhmetToolbarMore:(id) sender // SekhVet Paket EP
{
    [SekhmetToolbarMore toggleForKeyWindow];
}

- (IBAction) sekhmetScreenshotGanz:(id) sender { [SekhmetScreenshot ganzesBild: [SekhmetScreenshot quelleVorne]]; } // SekhVet Paket FV: 2D oder MPR
- (IBAction) sekhmetScreenshotBereich:(id) sender { [SekhmetScreenshot bereich: [SekhmetScreenshot quelleVorne]]; } // SekhVet Paket FV: 2D oder MPR
- (IBAction) sekhmetScreenshotOrdner:(id) sender { [SekhmetScreenshot ordnerWaehlen: sender]; } // SekhVet Paket FV

- (IBAction) sekhmetAddTextAnnotation:(id) sender // SekhVet Paket FR: Cmd-T
{
    [DCMView sekhmetAddTextAtMouse];
}

- (IBAction) sekhmetShowArchiveExport:(id) sender // SekhVet Paket ER
{
    [[SekhmetArchivExport shared] show: sender];
}

- (IBAction) sekhmetShowDisplayPanel:(id) sender
{
    [[SekhmetDisplayPanel shared] showWindow: sender];
    [[[SekhmetDisplayPanel shared] window] makeKeyAndOrderFront: sender];
}

- (IBAction) sekhmetShowWindowingPanel:(id) sender // SekhVet Paket AE
{
    [[SekhmetWindowingPanel shared] showWindow: sender];
    [[[SekhmetWindowingPanel shared] window] makeKeyAndOrderFront: sender];
}

- (IBAction) sekhmetShowOpeningPanel:(id) sender // SekhVet Paket AU
{
    [[SekhmetOpeningPanel shared] showWindow: sender];
    [[[SekhmetOpeningPanel shared] window] makeKeyAndOrderFront: sender];
}

- (IBAction) sekhmetApplyOrientation:(id) sender
{
    [SekhmetOrientation applyToAllViewersOfStudyUID: nil];
}

// SekhVet Paket BW-3: Fenster in Lesereihenfolge -- je Bildschirm (links nach rechts), dann Zeile (oben zuerst), dann x
static NSArray *sekhmetInReadingOrder( NSArray *controllers)
{
    return [controllers sortedArrayUsingComparator: ^NSComparisonResult( NSWindowController *a, NSWindowController *b) {
        NSRect fa = [[a window] frame], fb = [[b window] frame];
        CGFloat sa = [[[a window] screen] frame].origin.x, sb = [[[b window] screen] frame].origin.x;
        if( sa != sb) return sa < sb ? NSOrderedAscending : NSOrderedDescending;
        if( fabs( NSMidY( fa) - NSMidY( fb)) > MIN( fa.size.height, fb.size.height) / 2)
            return NSMidY( fa) > NSMidY( fb) ? NSOrderedAscending : NSOrderedDescending;
        if( NSMinX( fa) != NSMinX( fb)) return NSMinX( fa) < NSMinX( fb) ? NSOrderedAscending : NSOrderedDescending;
        return NSOrderedSame;
    }];
}

// SekhVet Paket BW-3: jedes Fenster rueckt einen Platz weiter, das letzte kommt nach vorne (bei zwei = Tausch)
static void sekhmetRotateFrames( NSArray *ordered)
{
    NSUInteger n = [ordered count];
    NSMutableArray *frames = [NSMutableArray array];
    for( NSWindowController *wc in ordered) [frames addObject: [NSValue valueWithRect: [[wc window] frame]]];
    for( NSUInteger i = 0; i < n; i++)
        [[[ordered objectAtIndex: i] window] setFrame: [[frames objectAtIndex: (i + 1) % n] rectValue] display: YES];
}

// SekhVet Paket BW: Double MPR die Seite tauschen lassen; BW-3: allgemein "Swap".
// Zwei oder mehr MPR/3D-Fenster: ihre 2D-Quellserien rotieren, danach legt tile3DWindows (Paket BO) jedes MPR wieder ueber
// seine Serie (ohne eigene sichtbare Quellfenster rotieren die 3D-Rahmen selbst). Sonst rotieren die offenen 2D-Serien.
- (IBAction) sekhmetSwapMPRWindows:(id) sender
{
    NSMutableArray *list3D = [NSMutableArray array];
    for( NSWindow *win in [NSApp orderedWindows])
    {
        id wc = [win windowController];
        if( [wc isKindOfClass: [Window3DController class]] && [wc windowWillClose] == NO && [win isMiniaturized] == NO && [win isVisible])
            [list3D addObject: wc];
    }
    
    NSWindow *key = [NSApp keyWindow];
    
    if( list3D.count >= 2)
    {
        NSArray *ordered = sekhmetInReadingOrder( list3D);
        NSMutableArray *sources = [NSMutableArray array];
        for( Window3DController *wc in ordered)
        {
            ViewerController *v = [wc respondsToSelector: @selector(viewer)] ? [wc viewer] : nil;
            if( v == nil || [[v window] isVisible] == NO || [sources containsObject: v]) { sources = nil; break; }
            [sources addObject: v];
        }
        if( sources)
        {
            sekhmetRotateFrames( sekhmetInReadingOrder( sources));
            [self tile3DWindows: sender];
        }
        else
            sekhmetRotateFrames( ordered);
    }
    else
    {
        NSMutableArray *list2D = [NSMutableArray array];
        for( ViewerController *v in [ViewerController getDisplayed2DViewers])
            if( [[v window] isVisible] && [[v window] isMiniaturized] == NO) [list2D addObject: v];
        if( list2D.count < 2)
        {
            NSBeep();
            return;
        }
        sekhmetRotateFrames( sekhmetInReadingOrder( list2D));
    }
    
    [key makeKeyAndOrderFront: self];
}

// SekhVet Paket BZ: Import aus anderen Datenbanken (auch aus Einstellungen > Database, Ziel nil ueber die Responder-Kette)
- (IBAction) sekhmetShowOtherDatabases:(id) sender
{
    [[SekhmetDatenbankImport shared] zeigen: sender];
}

- (IBAction) sekhmetShowSettingsImport:(id) sender // SekhVet Paket EI
{
    [[SekhmetSettingsImport shared] show: sender];
}

// SekhVet Paket EM: the user manual PDFs ship in the app bundle (build phase "SekhVet Manuals"). A read-only copy is
// opened, never the file in the bundle: Preview saving notes into it would break the code signature.
- (NSString*) sekhmetManualCopy:(BOOL) german
{
    NSString *name = german ? @"SekhVet-Anleitung-DE" : @"SekhVet-Manual-EN";
    NSString *src = [[NSBundle mainBundle] pathForResource: name ofType: @"pdf"];
    if( src == nil) { NSLog( @"SekhVet manual %@.pdf missing in the app bundle", name); return nil; }
    NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
    NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent: @"SekhVet Manuals"];
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath: dir withIntermediateDirectories: YES attributes: nil error: nil];
    NSString *dst = [dir stringByAppendingPathComponent: [NSString stringWithFormat: @"%@ %@ (build %@).pdf", german ? @"SekhVet Anleitung" : @"SekhVet Manual",
                                                           [info objectForKey: @"CFBundleShortVersionString"], [info objectForKey: @"CFBundleVersion"]]];
    [fm removeItemAtPath: dst error: nil];
    NSError *err = nil;
    if( ![fm copyItemAtPath: src toPath: dst error: &err]) { NSLog( @"SekhVet manual copy failed: %@", err); return nil; }
    [fm setAttributes: [NSDictionary dictionaryWithObject: [NSNumber numberWithShort: 0444] forKey: NSFilePosixPermissions] ofItemAtPath: dst error: nil];
    return dst;
}

- (IBAction) sekhmetOpenManual:(id) sender // SekhVet Paket EM: tag 0 = English, 1 = German
{
    NSString *path = [self sekhmetManualCopy: [sender tag] == 1];
    if( path == nil) { NSBeep(); return; }
    [[NSWorkspace sharedWorkspace] openURL: [NSURL fileURLWithPath: path]];
}

#if SEKHVET_TESTHAKEN
- (void) sekhmetDebugManuals // SekhVet Paket EM: SEKHVET_MANUAL_TEST=1 - menu entries and the copies, without opening Preview
{
    for( NSMenuItem *top in [[NSApp mainMenu] itemArray])
        for( NSMenuItem *zwischen in [[top submenu] itemArray])   // SekhVet Paket GV: the manuals sit in Vet Tools > Help & About
            for( NSMenuItem *mi in [zwischen submenu] ? [[zwischen submenu] itemArray] : @[ zwischen])
                if( [mi action] == @selector(sekhmetOpenManual:))
                    NSLog( @"SekhVet Manual-Test: Menue \"%@\" > %@\"%@\" (tag %ld, Ziel %@)%@", [top title], [zwischen submenu] ? [NSString stringWithFormat: @"\"%@\" > ", [zwischen title]] : @"", [mi title], (long) [mi tag], [mi target] ? NSStringFromClass( [[mi target] class]) : @"Responder-Kette",
                          [[NSApp helpMenu] isEqual: [top submenu]] ? @" [NSApp helpMenu]" : @"");
    for( int de = 0; de < 2; de++)
    {
        NSString *p = [self sekhmetManualCopy: de == 1];
        NSDictionary *a = p ? [[NSFileManager defaultManager] attributesOfItemAtPath: p error: nil] : nil;
        NSString *head = p ? [[NSString alloc] initWithData: [[NSData dataWithContentsOfFile: p] subdataWithRange: NSMakeRange( 0, 5)] encoding: NSASCIIStringEncoding] : @"-";
        NSLog( @"SekhVet Manual-Test: %@ -> %@ (%llu Bytes, Modus %o, Kopf %@)", de ? @"DE" : @"EN", p ? p : @"FEHLT", [a fileSize], (int) [a filePosixPermissions], head);
    }
    NSLog( @"SekhVet Manual-Test: Responder-Kette fuer sekhmetOpenManual: -> %@", NSStringFromClass( [[NSApp targetForAction: @selector(sekhmetOpenManual:)] class]));
    NSLog( @"SekhVet Manual-Test fertig");
}
#endif

// SekhVet Paket GG: the "Vet Tools" title has to be in the menu bar before macOS draws it for the first time. Inserted
// only in applicationDidFinishLaunching, it stayed an untitled gap between Window and Help until a click or an app
// switch (macOS 27; at the first start the disclaimer forced a redraw). So the top item is reserved in
// applicationWillFinishLaunching, and sekhmetInstallMenu only hangs the finished submenu into it.
static NSMenuItem *gSekhVetToolsItem = nil;

// SekhVet Paket GV: group heading in the Vet Tools menu (macOS 14+: real section header, before: a disabled entry)
static NSMenuItem* sekhmetMenuUeberschrift( NSString *titel)
{
    if( @available( macOS 14.0, *)) return [NSMenuItem sectionHeaderWithTitle: titel];
    NSMenuItem *it = [[NSMenuItem alloc] initWithTitle: titel action: nil keyEquivalent: @""];
    [it setEnabled: NO];
    return it;
}

- (void) sekhmetReserveMenu
{
    NSMenu *main = [NSApp mainMenu];
    if( main == nil || gSekhVetToolsItem) return;
    gSekhVetToolsItem = [[NSMenuItem alloc] initWithTitle: NSLocalizedString( @"Vet Tools", nil) action: nil keyEquivalent: @""];
    [gSekhVetToolsItem setSubmenu: [[NSMenu alloc] initWithTitle: NSLocalizedString( @"Vet Tools", nil)]]; // ARC file
    [main insertItem: gSekhVetToolsItem atIndex: MAX( 0, [main numberOfItems] - 1)];
}

- (void) sekhmetInstallMenu
{
    // SekhVet Paket GV (1.2.1): the menu had ~37 entries on one level. Now groups with headings (Image & View, Measure,
    // Data, Report) and the rarely used entries in submenus (Hip, DICOMweb, Import, Help & About). Titles, actions,
    // targets, tags and shortcuts are unchanged; shortcuts work from submenus as well.
    NSMenu *sek = [[NSMenu alloc] initWithTitle: NSLocalizedString( @"Vet Tools", nil)]; // Paket F: App-Menue heisst SekhVet, darum eigener Name
    NSMenu* (^untermenue)( NSString*) = ^NSMenu*( NSString *titel) {
        NSMenuItem *it = [sek addItemWithTitle: titel action: nil keyEquivalent: @""];
        NSMenu *m = [[NSMenu alloc] initWithTitle: titel];
        [it setSubmenu: m];
        return m;
    };
    // --- Image & View
    [sek addItem: sekhmetMenuUeberschrift( NSLocalizedString( @"Image & View", nil))];
    [[sek addItemWithTitle: NSLocalizedString( @"Hanging Protocol…", nil) action: @selector(sekhmetShowOrientationPanel:) keyEquivalent: @""] setTarget: self];
    [[sek addItemWithTitle: NSLocalizedString( @"Opening Protocols (which series open)…", nil) action: @selector(sekhmetShowOpeningPanel:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket AU
    [[sek addItemWithTitle: NSLocalizedString( @"Window Presets (WL/WW)…", nil) action: @selector(sekhmetShowWindowingPanel:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket AE
    [[sek addItemWithTitle: NSLocalizedString( @"Display (Screen Area, Annotations, MPR)…", nil) action: @selector(sekhmetShowDisplayPanel:) keyEquivalent: @""] setTarget: self];
    [[sek addItemWithTitle: NSLocalizedString( @"Apply Hanging Protocol to Open Viewers", nil) action: @selector(sekhmetApplyOrientation:) keyEquivalent: @""] setTarget: self];
    [[sek addItemWithTitle: NSLocalizedString( @"Swap / Rotate Windows (MPR with their 2D series, else 2D series)", nil) action: @selector(sekhmetSwapMPRWindows:) keyEquivalent: @"h"] setTarget: self]; // SekhVet Paket BW-2: Cmd-H
    // SekhVet Paket BW-2: Cmd-H belongs to the window swap (documented in the manual, 5.17) -- "Hide SekhVet" (MainMenu.xib) gives up the shortcut, "Hide Others" (Opt-Cmd-H) stays
    NSMenuItem *appItem = [[[NSApp mainMenu] itemArray] firstObject];
    for( NSMenuItem *mi in [[appItem submenu] itemArray])
        if( [mi action] == @selector(hide:) && [[mi keyEquivalent] isEqualToString: @"h"] && ([mi keyEquivalentModifierMask] & NSEventModifierFlagOption) == 0)
            [mi setKeyEquivalent: @""];
    [DCMView sekhmetTextInstallShortcutInMenu: sek target: self]; // SekhVet Paket FR: Cmd-T = Add Text Annotation, Tile 2D -> Ctrl-Cmd-T
    [SekhmetScreenshot installiereMenue: sek target: self]; // SekhVet Paket FV: Ctrl-Cmd-3 / Ctrl-Cmd-4
    { NSMenuItem *mi = [sek addItemWithTitle: NSLocalizedString( @"Show Hidden Toolbar Buttons", nil) action: @selector(sekhmetToolbarMore:) keyEquivalent: @"t"]; // SekhVet Paket EP: Opt-Cmd-T
      [mi setKeyEquivalentModifierMask: NSEventModifierFlagCommand | NSEventModifierFlagOption]; [mi setTarget: self]; }
    // --- Measure
    [sek addItem: [NSMenuItem separatorItem]];
    [sek addItem: sekhmetMenuUeberschrift( NSLocalizedString( @"Measure", nil))];
    [[sek addItemWithTitle: NSLocalizedString( @"Spine Labeling…", nil) action: @selector(sekhmetShowSpine:) keyEquivalent: @""] setTarget: self];
    NSMenu *huefte = untermenue( NSLocalizedString( @"Hip Dysplasia", nil));
    [[huefte addItemWithTitle: NSLocalizedString( @"Norberg Angle (Hip Dysplasia) — Place / Reset", nil) action: @selector(sekhmetNorberg:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket U
    [[huefte addItemWithTitle: NSLocalizedString( @"Delete Norberg Measurement", nil) action: @selector(sekhmetNorbergDelete:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket W
    [[huefte addItemWithTitle: NSLocalizedString( @"Distraction Index (PennHIP) — Place / Reset", nil) action: @selector(sekhmetDI:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket BD
    [[huefte addItemWithTitle: NSLocalizedString( @"Delete Distraction Index", nil) action: @selector(sekhmetDIDelete:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket BD
    [[huefte addItemWithTitle: NSLocalizedString( @"Hip Measurement: Exchange Sides R ↔ L", nil) action: @selector(sekhmetHipSwapSides:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket CS
    [huefte addItem: [NSMenuItem separatorItem]];
    NSMenuItem *diRisk = [huefte addItemWithTitle: NSLocalizedString( @"Show DI Risk Level (< 0.30 low · 0.30–0.70 moderate · > 0.70 high)", nil) action: @selector(sekhmetDIRiskToggle:) keyEquivalent: @""]; // SekhVet Paket BE
    [diRisk setTarget: self];
    [diRisk setState: [SekhmetNorberg showsRisk] ? NSControlStateValueOn : NSControlStateValueOff];
    // --- Data
    [sek addItem: [NSMenuItem separatorItem]];
    [sek addItem: sekhmetMenuUeberschrift( NSLocalizedString( @"Data", nil))];
    NSMenu *web = untermenue( NSLocalizedString( @"DICOMweb", nil));
    [[web addItemWithTitle: NSLocalizedString( @"DICOMweb Query (QIDO-RS / WADO-RS)…", nil) action: @selector(sekhmetShowDICOMweb:) keyEquivalent: @""] setTarget: self];
    [[web addItemWithTitle: NSLocalizedString( @"DICOMweb: Query Selected Patient…", nil) action: @selector(sekhmetQueryPatientDICOMweb:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket GC
    [web addItem: [SekhmetDICOMweb sendMenuItemWithTitle: NSLocalizedString( @"Send Selected Studies via DICOMweb", nil)]]; // SekhVet Paket CH: je Knoten ein Eintrag
    NSMenu *imp = untermenue( NSLocalizedString( @"Import", nil));
    [[imp addItemWithTitle: NSLocalizedString( @"Import Image / PDF as DICOM…", nil) action: @selector(sekhmetShowImport:) keyEquivalent: @""] setTarget: self];
    [[imp addItemWithTitle: NSLocalizedString( @"Import from Other Databases (Horos, OsiriX …)…", nil) action: @selector(sekhmetShowOtherDatabases:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket BZ
    [[imp addItemWithTitle: NSLocalizedString( @"Import Settings from Horos / OsiriX…", nil) action: @selector(sekhmetShowSettingsImport:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket EI
    [[sek addItemWithTitle: NSLocalizedString( @"Archive Studies to ZIP…", nil) action: @selector(sekhmetShowArchiveExport:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket ER
    [[sek addItemWithTitle: NSLocalizedString( @"New Study Database from Folder…", nil) action: @selector(sekhmetNewStudyDatabase:) keyEquivalent: @""] setTarget: self]; // SekhVet Paket DR
    [[sek addItemWithTitle: NSLocalizedString( @"Teaching Case Browser…", nil) action: @selector(zeige:) keyEquivalent: @""] setTarget: [SekhmetLehrfallBrowser class]]; // SekhVet Paket FL
    [sek addItemWithTitle: NSLocalizedString( @"Rename Patient (DICOM)…", nil) action: @selector(sekhmetRenamePatient:) keyEquivalent: @""]; // SekhVet Paket BC: Ziel nil = Datenbankfenster ueber die Responder-Kette
    // --- Report
    [sek addItem: [NSMenuItem separatorItem]];
    [sek addItem: sekhmetMenuUeberschrift( NSLocalizedString( @"Report", nil))];
    [sek addItemWithTitle: NSLocalizedString( @"Send / File Report…", nil) action: @selector(sekhmetSendReport:) keyEquivalent: @""]; // SekhVet Paket EV: Ziel nil = Datenbankfenster
    [[sek addItemWithTitle: NSLocalizedString( @"Report Sending Settings (Practices, Folders, Texts)…", nil) action: @selector(showSettings:) keyEquivalent: @""] setTarget: [SekhmetBefundVersand class]]; // SekhVet Paket EV
    [[sek addItemWithTitle: NSLocalizedString( @"Monthly Billing (Excel / Numbers)…", nil) action: @selector(showBillingExport:) keyEquivalent: @""] setTarget: [SekhmetBefundVersand class]]; // SekhVet Paket EY
    // --- Settings, help
    [sek addItem: [NSMenuItem separatorItem]]; // SekhVet Paket DZ: Vet-Einstellungen sichern, exportieren, in der Praxis verteilen
    NSMenuItem *vetSettings = [sek addItemWithTitle: NSLocalizedString( @"Vet Settings", nil) action: nil keyEquivalent: @""];
    [vetSettings setSubmenu: [SekhmetEinstellungen menu]];
    NSMenu *hilfe = untermenue( NSLocalizedString( @"Help & About", nil));
    NSMenuItem *manEN = [hilfe addItemWithTitle: NSLocalizedString( @"SekhVet Manual (English)", nil) action: @selector(sekhmetOpenManual:) keyEquivalent: @""]; // SekhVet Paket EM
    [manEN setTarget: self]; [manEN setTag: 0];
    NSMenuItem *manDE = [hilfe addItemWithTitle: NSLocalizedString( @"SekhVet Manual (German)", nil) action: @selector(sekhmetOpenManual:) keyEquivalent: @""]; // SekhVet Paket EM
    [manDE setTarget: self]; [manDE setTag: 1];
    [hilfe addItem: [NSMenuItem separatorItem]];
    [[hilfe addItemWithTitle: NSLocalizedString( @"Send Feedback…", nil) action: @selector(feedback:) keyEquivalent: @""] setTarget: [SekhmetAbout shared]]; // SekhVet Paket AZ
    [[hilfe addItemWithTitle: NSLocalizedString( @"Contribute to SekhVet…", nil) action: @selector(donate:) keyEquivalent: @""] setTarget: [SekhmetAbout shared]];
    [[hilfe addItemWithTitle: NSLocalizedString( @"Dictate with VoiceInk (partner link)…", nil) action: @selector(voiceInk:) keyEquivalent: @""] setTarget: [SekhmetAbout shared]];
    [hilfe addItem: [NSMenuItem separatorItem]];
    [[hilfe addItemWithTitle: NSLocalizedString( @"About SekhVet…", nil) action: @selector(about:) keyEquivalent: @""] setTarget: self];
    NSMenu *main = [NSApp mainMenu];
    if( gSekhVetToolsItem && [main indexOfItem: gSekhVetToolsItem] >= 0) // SekhVet Paket GG: reserved before launch
        [gSekhVetToolsItem setSubmenu: sek];
    else
    {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle: NSLocalizedString( @"Vet Tools", nil) action: nil keyEquivalent: @""];
        [item setSubmenu: sek];
        [main insertItem: item atIndex: MAX( 0, [main numberOfItems] - 1)];
    }
    [SekhmetDICOMweb performSelector: @selector(startAutoRefreshIfConfigured) withObject: nil afterDelay: 20]; // SekhVet Paket DN: Auto-Refresh lief beim Beenden
    if( sekhvetTesthaken( "SEKHVET_SETTINGS_TEST") == NULL) [SekhmetEinstellungen performSelector: @selector(beimStart) withObject: nil afterDelay: 8]; // SekhVet Paket DZ: Sicherung, neue Vorgaben, Praxisordner
    // SekhVet Paket EI: derselbe Eintrag auch unter File > Import, und der Erststart-Dialog (einmalig, nur ohne eigene Knoten).
    // SekhVet 1.2 (08.12.): stand bis Build 287 versehentlich im Block SEKHVET_TESTHAKEN und fehlte darum im Release.
    {
        NSMenu *fileMenu = [[[NSApp mainMenu] itemWithTitle: NSLocalizedString( @"File", nil)] submenu];
        NSMenu *importMenu = [[fileMenu itemWithTitle: NSLocalizedString( @"Import", nil)] submenu];
        if( importMenu)
        {
            [importMenu addItem: [NSMenuItem separatorItem]];
            [[importMenu addItemWithTitle: NSLocalizedString( @"Import Settings from Horos / OsiriX…", nil) action: @selector(sekhmetShowSettingsImport:) keyEquivalent: @""] setTarget: self];
        }
        // SekhVet Paket ER: Archiv-Export hinter dem letzten "Export…"-Eintrag des File-Menues
        NSInteger after = -1;
        for( NSMenuItem *mi in [fileMenu itemArray]) if( [[mi title] hasPrefix: @"Export"]) after = [fileMenu indexOfItem: mi];
        NSMenuItem *arch = [[NSMenuItem alloc] initWithTitle: NSLocalizedString( @"Archive Studies to ZIP…", nil) action: @selector(sekhmetShowArchiveExport:) keyEquivalent: @""];
        [arch setTarget: self];
        if( fileMenu) [fileMenu insertItem: arch atIndex: after >= 0 ? after + 1 : [fileMenu numberOfItems]];
    }
    if( sekhvetTesthaken( "SEKHVET_SETTINGS_IMPORT_TEST") == NULL && sekhvetTesthaken( "SEKHVET_SETTINGS_TEST") == NULL) [SekhmetSettingsImport performSelector: @selector(offerAtStartIfNeeded) withObject: nil afterDelay: 12]; // SekhVet Paket EI: Horos-Angebot beim ersten Start, auch im Release
#if SEKHVET_TESTHAKEN
    if( sekhvetTesthaken( "SEKHVET_MANUAL_TEST")) [self performSelector: @selector(sekhmetDebugManuals) withObject: nil afterDelay: 15]; // SekhVet Paket EM
    if( sekhvetTesthaken( "SEKHVET_LISTENER_PANE_PNG")) [NSClassFromString( @"PreferencesWindowController") performSelector: NSSelectorFromString( @"sekhvetDebugRenderListenerPane") withObject: nil afterDelay: 10]; // SekhVet Paket GH
    if( sekhvetTesthaken( "SEKHVET_IMPORT_TEST")) [SekhmetImport performSelector: @selector(debugImportFromEnvironment) withObject: nil afterDelay: 20]; // SekhVet: Headless-Test von Paket G
    if( sekhvetTesthaken( "SEKHVET_IMPORT_UI_TEST")) [SekhmetImport performSelector: @selector(debugImportUIFromEnvironment) withObject: nil afterDelay: 25]; // SekhVet Paket EJ
    if( sekhvetTesthaken( "SEKHVET_REPORT_FIELDS_TEST")) [SekhmetBefundFelder performSelector: @selector(debugFieldsFromEnvironment) withObject: nil afterDelay: 14]; // SekhVet Paket EW
    if( sekhvetTesthaken( "SEKHVET_REPORT_SYNC_TEST")) [SekhmetBefundFelder performSelector: @selector(debugReportSyncFromEnvironment) withObject: nil afterDelay: 14]; // SekhVet Paket FN
    if( sekhvetTesthaken( "SEKHVET_DICOM_EXPORT_TEST")) [SekhmetDICOMExport performSelector: @selector(debugTestFromEnvironment) withObject: nil afterDelay: 12 inModes: @[ NSDefaultRunLoopMode, NSModalPanelRunLoopMode ]]; // SekhVet Paket FF
    if( sekhvetTesthaken( "SEKHVET_TEACHING_CASE_TEST")) [SekhmetTeachingCase performSelector: @selector(debugTestFromEnvironment) withObject: nil afterDelay: 12 inModes: @[ NSDefaultRunLoopMode, NSModalPanelRunLoopMode ]]; // SekhVet Paket FI
    if( sekhvetTesthaken( "SEKHVET_TC_BROWSER_TEST")) [SekhmetLehrfallBrowser performSelector: @selector(debugTestFromEnvironment) withObject: nil afterDelay: 12 inModes: @[ NSDefaultRunLoopMode, NSModalPanelRunLoopMode ]]; // SekhVet Paket FL
    if( sekhvetTesthaken( "SEKHVET_REPORT_SEND_TEST")) [SekhmetBefundVersand performSelector: @selector(debugTestFromEnvironment) withObject: nil afterDelay: 12 inModes: @[ NSDefaultRunLoopMode, NSModalPanelRunLoopMode ]]; // SekhVet Paket EV
    if( sekhvetTesthaken( "SEKHVET_TEMPLATE_IMPORT_TEST")) [SekhmetSettingsImport performSelector: @selector(debugTemplatesFromEnvironment) withObject: nil afterDelay: 12 inModes: @[ NSDefaultRunLoopMode, NSModalPanelRunLoopMode ]]; // SekhVet Paket EQ
    if( sekhvetTesthaken( "SEKHVET_SETTINGS_IMPORT_TEST")) [SekhmetSettingsImport performSelector: @selector(debugImportFromEnvironment) withObject: nil afterDelay: 12 inModes: @[ NSDefaultRunLoopMode, NSModalPanelRunLoopMode ]]; // auch waehrend eines Startdialogs (das Angebot steht dann oben aus)
    if( sekhvetTesthaken( "SEKHVET_VIDEO_SKIP_TEST")) [NSClassFromString( @"DCMTKStoreSCU") performSelector: NSSelectorFromString( @"sekhmetDebugVideoSkip") withObject: nil afterDelay: 15]; // SekhVet 1.2 R4-1
    if( sekhvetTesthaken( "SEKHVET_USB_TEST")) [SekhmetStudienDB performSelector: @selector(debugUSBFromEnvironment) withObject: nil afterDelay: 20]; // Diagnose USB-Quellen
    if( sekhvetTesthaken( "SEKHVET_STUDYDB_TEST")) [SekhmetStudienDB performSelector: @selector(debugFromEnvironment) withObject: nil afterDelay: 25]; // SekhVet Paket DR
    if( sekhvetTesthaken( "SEKHVET_SETTINGS_TEST")) [SekhmetEinstellungen performSelector: @selector(debugFromEnvironment) withObject: nil afterDelay: 20]; // SekhVet Paket DZ
    if( sekhvetTesthaken( "SEKHVET_EJECT_TEST")) [SekhmetStudienDB performSelector: @selector(debugEjectFromEnvironment) withObject: nil afterDelay: 25]; // SekhVet Paket DV
    if( sekhvetTesthaken( "SEKHVET_DBIMPORT_TEST")) [SekhmetDatenbankImport performSelector: @selector(debugDatenbankImportFromEnvironment) withObject: nil afterDelay: sekhvetTesthaken( "SEKHVET_STUDYDB_TEST") ? 45 : 20]; // SekhVet Paket BZ
    if( sekhvetTesthaken( "SEKHVET_RENAME_TEST")) [SekhmetRename performSelector: @selector(debugRenameFromEnvironment) withObject: nil afterDelay: 20]; // SekhVet Paket BC
    if( sekhvetTesthaken( "SEKHVET_STOW_TEST")) [[SekhmetDICOMweb shared] performSelector: @selector(debugStowFromEnvironment) withObject: nil afterDelay: 20]; // SekhVet: Headless-Test STOW-RS
    if( sekhvetTesthaken( "SEKHVET_WADO_TEST")) [[SekhmetDICOMweb shared] performSelector: @selector(debugWadoFromEnvironment) withObject: nil afterDelay: 20]; // SekhVet: Headless-Test WADO-RS-Stream
    if( sekhvetTesthaken( "SEKHVET_SPINE_TEST")) NSLog( @"SekhVet Wirbel-Labels Selbsttest: %@", [SekhmetSpine debugSelfTest]);
    if( sekhvetTesthaken( "SEKHVET_OVERLAY_TEST")) NSLog( @"SekhVet Overlay self-test: %@", [SekhmetUeberlagerung debugSelfTest]); // SekhVet Paket CJ
    if( sekhvetTesthaken( "SEKHVET_OVERLAY_E2E_TEST")) [SekhmetUeberlagerung performSelector: @selector(debugE2E) withObject: nil afterDelay: 60 inModes: @[ NSDefaultRunLoopMode, NSModalPanelRunLoopMode ]]; // SekhVet Paket CJ
    if( sekhvetTesthaken( "SEKHVET_OVERLAY_SCHAERFE_TEST")) [SekhmetUeberlagerung performSelector: NSSelectorFromString( @"debugSchaerfe") withObject: nil afterDelay: 40]; // SekhVet Diagnose 08.11.26
    if( sekhvetTesthaken( "SEKHVET_SUBTRAKTION_E2E_TEST")) [SekhmetUeberlagerung performSelector: @selector(debugSubtraktionE2E) withObject: nil afterDelay: 60]; // SekhVet Paket CX
    if( sekhvetTesthaken( "SEKHVET_MPR_OVERLAY_E2E_TEST")) [SekhmetUeberlagerung performSelector: @selector(debugMPROverlayE2E) withObject: nil afterDelay: 60 inModes: @[ NSDefaultRunLoopMode, NSModalPanelRunLoopMode ]]; // SekhVet Paket DA
    if( sekhvetTesthaken( "SEKHVET_SPINE_E2E_TEST")) [SekhmetSpine performSelector: @selector(debugE2E) withObject: nil afterDelay: 60]; // SekhVet Paket BR
    if( sekhvetTesthaken( "SEKHVET_NORBERG_TEST")) NSLog( @"SekhVet Norberg self-test: %@", [SekhmetNorberg debugSelfTest]); // SekhVet Paket U
    if( sekhvetTesthaken( "SEKHVET_USCAL_TEST")) NSLog( @"SekhVet US calibration self-test: %@", [SekhmetUSKalibrierung debugSelfTestWithDirectory: [NSString stringWithUTF8String: sekhvetTesthaken( "SEKHVET_USCAL_TEST")]]); // SekhVet Paket BH
#endif // SEKHVET_TESTHAKEN
    [SekhmetNorberg shared]; // SekhVet Paket U: Beobachter fuer gespeicherte Messungen ab Start
    [SekhmetOpening installObservers]; // SekhVet Paket AU: schwarze Kacheln aufraeumen
#if SEKHVET_TESTHAKEN
    if( sekhvetTesthaken( "SEKHVET_FEEDBACK_TEST")) NSLog( @"SekhVet Feedback-Vorlage:\n%@", [SekhmetAbout feedbackBody]); // SekhVet Paket AZ
    if( sekhvetTesthaken( "SEKHVET_OPENING_SELFTEST")) NSLog( @"SekhVet Oeffnungsprotokoll Selbsttest: %@", [SekhmetOpening debugSelfTest]); // SekhVet Paket AU
    if( sekhvetTesthaken( "SEKHVET_OPENING_TEST")) [SekhmetOpening performSelector: @selector(debugOpeningFromEnvironment) withObject: nil afterDelay: 25]; // SekhVet Paket AU
    if( sekhvetTesthaken( "SEKHVET_RESLICE_TEST")) [SekhmetOrientation performSelector: @selector(debugResliceFromEnvironment) withObject: nil afterDelay: 45];
    if( sekhvetTesthaken( "SEKHVET_MPR_TEST")) [SekhmetOrientation performSelector: @selector(debugMPRFromEnvironment) withObject: nil afterDelay: 45];
    if( sekhvetTesthaken( "SEKHVET_ICONSET_TEST")) [SekhmetDisplayPanel performSelector: @selector(debugIconSet) withObject: nil afterDelay: MAX( 40, atoi( sekhvetTesthaken( "SEKHVET_ICONSET_TEST")))]; // SekhVet Paket EO: Wert = Sekunden nach dem Start
    if( sekhvetTesthaken( "SEKHVET_SCREENSHOT_TEST")) [SekhmetScreenshot performSelector: @selector(debugFromEnvironment) withObject: nil afterDelay: MAX( 30, atoi( sekhvetTesthaken( "SEKHVET_SCREENSHOT_TEST")))]; // SekhVet Paket FV
    if( sekhvetTesthaken( "SEKHVET_TEXT_MPR_TEST")) [DCMView performSelector: @selector(sekhmetDebugTextMPR) withObject: nil afterDelay: 50];   // SekhVet Paket GA
    if( sekhvetTesthaken( "SEKHVET_TEXT_TEST")) [DCMView performSelector: @selector(sekhmetDebugTextDirekt) withObject: nil afterDelay: MAX( 40, atoi( sekhvetTesthaken( "SEKHVET_TEXT_TEST")))]; // SekhVet Paket FR
    if( sekhvetTesthaken( "SEKHVET_TOOLBAR_MORE_TEST")) [SekhmetToolbarMore performSelector: @selector(debugFromEnvironment) withObject: nil afterDelay: MAX( 50, atoi( sekhvetTesthaken( "SEKHVET_TOOLBAR_MORE_TEST")))]; // SekhVet Paket EP
    if( sekhvetTesthaken( "SEKHVET_ARCHIVE_TEST")) [SekhmetArchivExport performSelector: @selector(debugFromEnvironment) withObject: nil afterDelay: 30]; // SekhVet Paket ER
    if( sekhvetTesthaken( "SEKHVET_ZIP64_TEST")) [SekhmetArchivExport performSelector: @selector(debugZip64FromEnvironment) withObject: nil afterDelay: 10]; // SekhVet Paket ER
    if( sekhvetTesthaken( "SEKHVET_ANONYMIZE_TEST")) [Anonymization performSelector: @selector(debugFromEnvironment) withObject: nil afterDelay: 30]; // SekhVet Paket ES
    if( sekhvetTesthaken( "SEKHVET_POINT_TEST")) [SekhmetOrientation performSelector: @selector(debugPointTest) withObject: nil afterDelay: 60]; // SekhVet Build 67
    if( sekhvetTesthaken( "SEKHVET_POINT_LIFETIME_TEST")) [SekhmetOrientation performSelector: @selector(debugPointLifetimeTest) withObject: nil afterDelay: 60]; // SekhVet Paket AM
    if( sekhvetTesthaken( "SEKHVET_DICOMWEB_LIST_TEST")) [[SekhmetDICOMweb shared] performSelector: @selector(debugLocalListFromEnvironment) withObject: nil afterDelay: 20]; // SekhVet Paket AM
    if( sekhvetTesthaken( "SEKHVET_DICOMWEB_AUTO_TEST")) [[SekhmetDICOMweb shared] performSelector: @selector(debugAutoFromEnvironment) withObject: nil afterDelay: 20]; // SekhVet Paket ED
    if( sekhvetTesthaken( "SEKHVET_DICOMWEB_PATIENT_TEST")) [[SekhmetDICOMweb shared] performSelector: @selector(debugPatientFromEnvironment) withObject: nil afterDelay: 20]; // SekhVet Paket GC
    if( sekhvetTesthaken( "SEKHVET_ARBEITSPLATZ_TEST")) [SekhmetDisplayPanel performSelector: @selector(debugWorkplaceFromEnvironment) withObject: nil afterDelay: 10]; // SekhVet Paket EE
    if( sekhvetTesthaken( "SEKHVET_2D_OFFSET_TEST")) [ViewerController performSelector: NSSelectorFromString( @"sekhmetDebug2DOffsetSync") withObject: nil afterDelay: 40]; // SekhVet Paket EZ
    if( sekhvetTesthaken( "SEKHVET_TEXT_STIL_TEST")) [DCMView performSelector: NSSelectorFromString( @"sekhmetDebugTextStil") withObject: nil afterDelay: 15]; // SekhVet Paket GT
#endif // SEKHVET_TESTHAKEN
}

// SekhVet Paket CT: the question about the daily update check. It is asked once, on a fresh install, after the
// medical disclaimer has been accepted. Existing installs are marked as asked by sekhvetMigrateDefaultsOnce
// and keep their setting. Headless test runs skip the disclaimer and therefore this question as well.
- (void) sekhvetAskUpdateConsentIfNeeded
{
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    
    if( [d boolForKey: @"SekhVetUpdateConsentAsked"]) return;
    if( [d integerForKey: @"SekhmetDisclaimerAccepted"] < 1) return;
    if( [SekhmetEinstellungen klinikSchaltetUpdatePruefungAus]) return;   // SekhVet Paket GE: the clinic updates its Macs, nobody needs to be asked
#if SEKHVET_TESTHAKEN                               // test build only: never block a headless test run
    for( NSString *k in [[NSProcessInfo processInfo] environment])
        if( [k hasPrefix: @"SEKHVET_"]) return;
#endif
    
    NSAlert *a = [[NSAlert alloc] init];
    [a setAlertStyle: NSAlertStyleInformational];
    [a setMessageText: NSLocalizedString( @"Check for updates?", nil)];
    [a setInformativeText: NSLocalizedString( @"SekhVet can check GitHub once a day for a new version and tell you about it. Nothing is installed automatically; you download and install updates yourself.", nil)];
    [a addButtonWithTitle: NSLocalizedString( @"Check for Updates", nil)];
    [a addButtonWithTitle: NSLocalizedString( @"Don't Check", nil)];
    
    [d setBool: ([a runModal] == NSAlertFirstButtonReturn) forKey: @"CheckHorosUpdates"];
    [d setBool: YES forKey: @"SekhVetUpdateConsentAsked"];
}

- (void) applicationDidFinishLaunching:(NSNotification*) aNotification
{
	unlink( "/tmp/kill_all_storescu_sekhvet");
    [self sekhmetInstallMenu]; // Sekhmet-Menue vor "Help"
    [SekhmetAbout showDisclaimerIfNeeded]; // SekhVet Paket AA: Hinweis beim ersten Start
    [self sekhvetAskUpdateConsentIfNeeded]; // SekhVet Paket CT: after the disclaimer, only on a fresh install
    [SekhmetContribute showReminderIfNeeded]; // SekhVet Paket AR: zurueckhaltende Beitrags-Erinnerung
    [SekhmetDisplayPanel startWorkplaces]; // SekhVet Paket EE: Monitor-Kombination erkennen, Flaechen/Viewer-Bildschirme/DB-Fenster je Arbeitsplatz
	
    [[[NSWorkspace sharedWorkspace] notificationCenter]
            addObserver:self
            selector:@selector(switchHandler:)
            name:NSWorkspaceSessionDidBecomeActiveNotification
            object:nil];
 
    [[[NSWorkspace sharedWorkspace] notificationCenter]
            addObserver:self
            selector:@selector(switchHandler:)
            name:NSWorkspaceSessionDidResignActiveNotification
            object:nil];
    
    // Will request authorization for notifications now even if not enabled in preferences as user may update
    // preferences while running. NOTE: requirements for application to be able to get authorization are more
    // stringent for later releases (e.g., properly signed, notarized).
    //
    if (@available(macOS 10.14, *)) {
        UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
        [center removeAllDeliveredNotifications]; // Sekhmet (P8): fruehere Versionen hinterliessen eine Mitteilung je Import-Runde
        [center requestAuthorizationWithOptions:(UNAuthorizationOptionSound | UNAuthorizationOptionAlert)
                              completionHandler:^(BOOL granted, NSError * _Nullable error) {
            if (!error) {
                NSLog(@"User Notification authorization request succeeded");
            }
            else {
                NSLog(@"User Notification authorization request failed, error=[%@]", error.localizedDescription);
            }
        }];
    } else {
        [[NSUserNotificationCenter defaultUserNotificationCenter] setDelegate:self];
    }
    
//	if ([[NSUserDefaultsController sharedUserDefaultsController] boolForKey: @"ActivityWindowVisibleFlag"])
//		[[[ActivityWindowController defaultController] window] makeKeyAndOrderFront:self];

//#ifdef WITH_IMPORTANT_NOTICE
//	[AppController displayImportantNotice: self];
//#endif
    
//	if( [[NSUserDefaults standardUserDefaults] integerForKey: @"TOOLKITPARSER4"] == 0 || [[NSUserDefaults standardUserDefaults] boolForKey:@"USEPAPYRUSDCMPIX4"] == NO)
//	{
//		[self notificationTitle: NSLocalizedString( @"Warning!", nil) description: NSLocalizedString( @"DCM Framework is selected as the DICOM reader/parser. The performances of this toolkit are slower.", nil)  name:@"result"];
//        
//        NSLog( @"********");
//        NSLog( @"********");
//        NSLog( @"********");
//		NSLog( @"******** %@", NSLocalizedString( @"DCM Framework is selected as the DICOM reader/parser. The performances of this toolkit are slower.", nil));
//        NSLog( @"********");
//        NSLog( @"********");
//        NSLog( @"********");
//	}
	
	if( [[NSUserDefaults standardUserDefaults] boolForKey: @"SingleProcessMultiThreadedListener"] == NO)
		NSLog( @"----- %@", NSLocalizedString( @"DICOM Listener is multi-processes mode.", nil));
	
    [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"USEALWAYSTOOLBARPANEL2"];
    [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"syncPreviewList"];
    [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"SeriesListVisible"];
//    [[NSUserDefaults standardUserDefaults] setBool: NO  forKey: @"AUTOHIDEMATRIX"];
    
    
	#ifndef MACAPPSTORE
	#ifndef OSIRIX_LIGHT
    // SekhVet Paket CT: no plugin update check at start (it fetched a list over plain http from horosproject.org), and the unused /tmp/HorosCrashed marker is gone.
    [SekhmetUpdate pruefenNachStart]; // SekhVet Paket CB: still, hoechstens alle 24 h, nur mit Haekchen in General
    
	#endif
	#endif
    
    // Remove PluginManager items...
    #ifdef MACAPPSTORE
    NSMenu *pluginsMenu = [filtersMenu supermenu];
    
    [pluginsMenu removeItemAtIndex: [pluginsMenu numberOfItems]-1];
    [pluginsMenu removeItemAtIndex: [pluginsMenu numberOfItems]-1];
    #endif
	
	if( [[NSUserDefaults standardUserDefaults] boolForKey: @"hideListenerError"]) // Server mode
		[[[BrowserController currentBrowser] window] orderOut: self];

#ifdef OSIRIX_LIGHT
	@try
	{
		int button = NSRunAlertPanel( NSLocalizedString( @"SekhVet Lite", nil), NSLocalizedString( @"This is the Lite version of SekhVet: many functions are not available. You can download the full version of SekhVet on the Internet.", nil), NSLocalizedString( @"Continue", nil), NSLocalizedString( @"Download", nil), nil);
	
		if (NSCancelButton == button)
			[[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:URL_HOROS_VIEWER]];
	}
	@catch (NSException * e)
	{
		N2LogExceptionWithStackTrace(e);
		exit( 0);
	}
	
#endif
	
	
//	NSString *source = [NSString stringWithContentsOfFile: [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"/dicom.dic"]];
//	
//	NSArray *lines = [source componentsSeparatedByString: @"\n"];
//	
//	NSMutableDictionary *nameDictionary = [NSMutableDictionary dictionary], *tagDictionary = [NSMutableDictionary dictionary];
//	
//    NSBundle *bundle = [NSBundle bundleForClass:NSClassFromString(@"DCMTagDictionary")];
//    
//    tagDictionary = [NSMutableDictionary dictionaryWithContentsOfFile: [bundle pathForResource:@"tagDictionary" ofType:@"plist"]];
//    nameDictionary = [NSMutableDictionary dictionaryWithContentsOfFile: [bundle pathForResource:@"nameDictionary" ofType:@"plist"]];
//    
//	for( NSString *l in lines)
//	{
//		if( [l hasPrefix: @"#"] == NO)
//		{
//			NSArray *f = [l componentsSeparatedByString: @"\t"];
//			
//			if( [f count] == 5)
//			{
//				NSString *grel = [[f objectAtIndex: 0] stringByReplacingOccurrencesOfString: @"(" withString:@""];
//				grel = [grel stringByReplacingOccurrencesOfString: @")" withString:@""];
//				grel = [grel uppercaseString];
//				
//				if( [grel length] >= 9 && [grel characterAtIndex:4] == ',')
//				{
//					grel = [grel substringToIndex: 9];
//					
//					NSDictionary *d = [NSDictionary dictionaryWithObjectsAndKeys: [f objectAtIndex: 2], @"Description", [f objectAtIndex: 3], @"VM", [f objectAtIndex: 1], @"VR", nil];	//[f objectAtIndex: 4], @"Version", nil];
//					
//                    if( [tagDictionary objectForKey: grel])
//                    {
////                        NSLog( @"%@", [tagDictionary objectForKey: grel]);
//                    }
//                    else
//                    {
//                        NSLog( @"%@", d);
//                        
//                        [tagDictionary setObject: d forKey: grel];
//                        [nameDictionary setObject: grel forKey: [f objectAtIndex: 2]];
//                    }
//				}
//			}
//			else
//				NSLog( @"%@", f);
//		}
//	}
//	
//	[tagDictionary writeToFile: @"/tmp/tagDictionary.plist" atomically: YES];
//	[nameDictionary writeToFile: @"/tmp/nameDictionary.plist" atomically: YES];
    
//	warning : patientssex -> patientsex, patientsname -> patientname, ...
	
//	<?xml version="1.0" encoding="UTF-8"?>
//	<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
//	<plist version="1.0">
//	<dict>
//	<key>Description</key>
//	<string>PhilipsFactor</string>
//	<key>VM</key>
//	<string>1</string>
//	<key>VR</key>
//	<string>DS</string>
//	</dict>
//	</plist>
	
//	NSBitmapImageRep *rep = [NSBitmapImageRep imageRepWithData: [NSData dataWithContentsOfFile: @"/tmp/test.jp2"]];
//	
//	NSUInteger pix;
//	
//	[rep getPixel: &pix atX: 2 y: 2];
//	
//	NSLog( @"%@", rep);

	[self testMenus];
    
    [ROI loadDefaultSettings];
    
#ifndef OSIRIX_LIGHT
#ifdef NDEBUG
    PFMoveToApplicationsFolderIfNecessary();
    
#ifdef WITH_CODE_SIGNING
    SecRequirementRef requirement = 0;
    SecStaticCodeRef code = 0;
    
    OSStatus status = SecRequirementCreateWithString( (CFStringRef) @"anchor trusted and certificate leaf [subject.OU] = \"66HE7FMBC4\"", kSecCSDefaultFlags, &requirement);
    
    if( status == noErr)
        status = SecStaticCodeCreateWithPath( (CFURLRef) [[NSBundle mainBundle] bundleURL], kSecCSDefaultFlags, &code);
    
    NSError *errors = nil;
    
    if( status == noErr)
    {
        if( code && requirement)
            status = SecStaticCodeCheckValidityWithErrors(code, kSecCSDefaultFlags, requirement, (CFErrorRef*) &errors);
        else
            status = -1;
    }
    
    if(status != noErr)
    {
        NSLog( @"SecStaticCodeCheckValidity: %d", (int) status);
        NSLog( @"%@", errors);
        
        NSRunCriticalAlertPanel( NSLocalizedString( @"Code signing and Certificate", nil), NSLocalizedString( @"Invalid code signing or certificate. You should re-download SekhVet from the web site\r\rAre you using an utility such as CleanMyMac or CCleaner? Turn it off for SekhVet.", nil), NSLocalizedString( @"Continue", nil) , nil, nil);

    }
    CFRelease( requirement);
    CFRelease( code);
#endif // WITH_CODE_SIGNING
#endif // NDEBUG
#endif // OSIRIX_LIGHT
    
    if( [AppController hasMacOSXElCapitan] == NO)
    {
        NSRunCriticalAlertPanel( NSLocalizedString( @"macOS Version", nil), NSLocalizedString( @"SekhVet requires macOS 10.11 or higher. Please update your OS: Apple Menu - Software Update...", nil), NSLocalizedString( @"Quit", nil) , nil, nil);
        exit( 0);
    }
    
    if( [[NSUserDefaults standardUserDefaults] boolForKey: @"SyncPreferencesFromURL"])
        [NSThread detachNewThreadSelector: @selector( addPreferencesFromURL:) toTarget: [OSIGeneralPreferencePanePref class] withObject: [NSURL URLWithString: [[NSUserDefaults standardUserDefaults] stringForKey: @"SyncPreferencesURL"]]];


#ifdef NDEBUG
    [[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"NSConstraintBasedLayoutVisualizeMutuallyExclusiveConstraints"];
#else
    [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"NSConstraintBasedLayoutVisualizeMutuallyExclusiveConstraints"];
#endif

#ifndef OSIRIX_LIGHT
    if( [[NSUserDefaults standardUserDefaults] boolForKey: @"isQueryControllerVisible"])
    {
        if([QueryController currentQueryController] == nil)
            (void)[[QueryController alloc] initAutoQuery: NO];
        
        [[QueryController currentQueryController] showWindow: self];
    }
#endif
}

- (void) checkForOsirixMimeType
{
	NSString *path = @"~/Library/Preferences/com.apple.LaunchServices.plist";
	
	NSDictionary *dict = [NSMutableDictionary dictionaryWithContentsOfFile: [path stringByExpandingTildeInPath]];

	for( NSDictionary* handler in [dict objectForKey: @"LSHandlers"])
	{
		if( [[handler objectForKey: @"LSHandlerURLScheme"] isEqualToString: @"dicom"])
		{
			return;
		}
	}
	
	NSMutableDictionary *mutableDict = [NSMutableDictionary dictionaryWithDictionary: dict];
	
	NSDictionary *handlerForOsiriX = [NSDictionary dictionaryWithObjectsAndKeys: ([[NSBundle mainBundle] bundleIdentifier] ?: @BUNDLE_IDENTIFIER), @"LSHandlerRoleAll", @"dicom", @"LSHandlerURLScheme", nil]; // SekhVet Paket CT: the real bundle identifier, not the one of Horos
	
	[mutableDict setObject: [[dict objectForKey: @"LSHandlers"] arrayByAddingObject: handlerForOsiriX] forKey: @"LSHandlers"];
	
	[[NSFileManager defaultManager] removeItemAtPath: [path stringByExpandingTildeInPath]  error: nil];
	[mutableDict writeToFile: [path stringByExpandingTildeInPath]  atomically: YES];
}

#define kIOPCIDevice                "IOPCIDevice"
#define kIONameKey                  "IOName"
#define kDisplayKey                 "display"
#define kModelKey                   "model"
#define kIntelGPUPrefix             @"Intel"
+ (NSArray *)getGPUNames
{
    NSMutableArray *GPUs = [NSMutableArray array];
    
    // The IOPCIDevice class includes display adapters/GPUs.
    CFMutableDictionaryRef devices = IOServiceMatching(kIOPCIDevice);
    io_iterator_t entryIterator;
    
    if (IOServiceGetMatchingServices(kIOMasterPortDefault, devices, &entryIterator) == kIOReturnSuccess) {
        io_registry_entry_t device;
        
        while ((device = IOIteratorNext(entryIterator))) {
            CFMutableDictionaryRef serviceDictionary;
            
            if (IORegistryEntryCreateCFProperties(device, &serviceDictionary, kCFAllocatorDefault, kNilOptions) != kIOReturnSuccess) {
                // Couldn't get the properties for this service, so clean up and
                // continue.
                IOObjectRelease(device);
                continue;
            }
            
            const void *ioName = CFDictionaryGetValue(serviceDictionary, @kIONameKey);
            
            if (ioName) {
                // If we have an IOName, and its value is "display", then we've
                // got a "model" key, whose value is a CFDataRef that we can
                // convert into a string.
                if (CFGetTypeID(ioName) == CFStringGetTypeID() && CFStringCompare(ioName, CFSTR(kDisplayKey), kCFCompareCaseInsensitive) == kCFCompareEqualTo) {
                    const void *model = CFDictionaryGetValue(serviceDictionary, @kModelKey);
                    
                    NSString *gpuName = [[NSString alloc] initWithData:(__bridge NSData *)model
                                                              encoding:NSASCIIStringEncoding];
                    
                    [GPUs addObject:gpuName];
                }
            }
            
            CFRelease(serviceDictionary);
        }
    }
    
    return GPUs;
}

-(void)verifyHardwareInterpolation
{
    if( [AppController hasMacOSX1083]) // Intel 10.8.3 graphic bug
    {
        BOOL onlyIntelGraphicBoard = YES;
        for( NSString *gpuName in [AppController getGPUNames])
        {
            if( [gpuName hasPrefix: kIntelGPUPrefix] == NO)
                onlyIntelGraphicBoard = NO;
        }
        
        if( onlyIntelGraphicBoard)
        {
            NSLog( @"**** 10.8.3 graphic board bug: only intel board discovered : No 32-bit pipeline available");
            NSLog( @"%@", [AppController getGPUNames]);
            
            [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"FULL32BITPIPELINE"];
            return;
        }
    }
    
	NSUInteger size = 32, size2 = size*size;
	
	NSWindow* win = [[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,size,size) styleMask:NSTitledWindowMask backing:NSBackingStoreBuffered defer:NO];
	
	long annotCopy = [[NSUserDefaults standardUserDefaults] integerForKey:@"ANNOTATIONS"];
	long clutBarsCopy = [[NSUserDefaults standardUserDefaults] integerForKey:@"CLUTBARS"];
	BOOL noInterpolationCopy = [[NSUserDefaults standardUserDefaults] boolForKey:@"NOINTERPOLATION"];
	BOOL highQInterpolationCopy = [[NSUserDefaults standardUserDefaults] boolForKey:@"SOFTWAREINTERPOLATION"];
	
	float pixData[] = {0,1,1,0};
	DCMPix* dcmPix = [[DCMPix alloc] initWithData:pixData :32 :2 :2 :1 :1 :0 :0 :0];
	
	DCMView* dcmView;
	unsigned char gray_2[size2];
    unsigned char gray_1[size2];
    
	[[NSUserDefaults standardUserDefaults] setInteger:annotNone forKey:@"ANNOTATIONS"];
	[[NSUserDefaults standardUserDefaults] setInteger:barHide forKey:@"CLUTBARS"];
	
	// pix 1: no interpolation
    
	[[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"NOINTERPOLATION"];
	[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"SOFTWAREINTERPOLATION"];
	[[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"FULL32BITPIPELINE"];
	
	dcmView = [[DCMView alloc] initWithFrame:NSMakeRect(0, 0, size,size)];
	[dcmView setPixels:[NSMutableArray arrayWithObject:dcmPix] files:NULL rois:NULL firstImage:0 level:'i' reset:YES];
	[dcmView setScaleValueCentered:size];
	[win.contentView addSubview:dcmView];
	[dcmView drawRect:NSMakeRect(0,0,size,size)];
    
    {
        float imOrigin[ 3], imSpacing[ 2];
        long width, height, spp, bpp;
        
        unsigned char *data = [dcmView getRawPixelsViewWidth: &width height: &height spp: &spp bpp: &bpp screenCapture: YES force8bits: YES removeGraphical: YES squarePixels: YES allowSmartCropping: NO origin: imOrigin spacing: imSpacing offset: nil isSigned: nil];
        
        assert( spp == 3);
        
        if( data)
        {
            for (int i = 0; i < size2; ++i)
                gray_1[i] = (data[i*3]+data[i*3+1]+data[i*3+2])/3;
            free( data);
            
//            planes[0] = gray_1;
//            NSBitmapImageRep* representation = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:planes
//                                                                                       pixelsWide:size pixelsHigh:size bitsPerSample:8
//                                                                                  samplesPerPixel:1 hasAlpha:NO isPlanar:NO
//                                                                                   colorSpaceName:NSCalibratedBlackColorSpace bytesPerRow:size
//                                                                                     bitsPerPixel:8];
//            [[representation TIFFRepresentation] writeToFile:@"/tmp/aaaaa1.tif" atomically:YES];
//            [representation release];
        }
    }
    
	[dcmView removeFromSuperview];
	
	// pix 2: interpolation
	
	[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"NOINTERPOLATION"];
	[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"SOFTWAREINTERPOLATION"];
	[[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"FULL32BITPIPELINE"];
	dcmView = [[DCMView alloc] initWithFrame: NSMakeRect(0, 0, size,size)];
	[dcmView setPixels:[NSMutableArray arrayWithObject:dcmPix] files:NULL rois:NULL firstImage:0 level:'i' reset:YES];
	[dcmView setScaleValueCentered:size];
	[win.contentView addSubview:dcmView];
	[dcmView drawRect:NSMakeRect(0,0,size,size)];
	
    {
        float imOrigin[ 3], imSpacing[ 2];
        long width, height, spp, bpp;
        
        unsigned char *data = [dcmView getRawPixelsViewWidth: &width height: &height spp: &spp bpp: &bpp screenCapture: YES force8bits: YES removeGraphical: YES squarePixels: YES allowSmartCropping: NO origin: imOrigin spacing: imSpacing offset: nil isSigned: nil];
        
        assert( spp == 3);
        
        if( data)
        {
            for (int i = 0; i < size2; ++i)
                gray_1[i] = (data[i*3]+data[i*3+1]+data[i*3+2])/3;
            free( data);
            
//            planes[0] = gray_1;
//            NSBitmapImageRep* representation = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:planes
//                                                                                       pixelsWide:size pixelsHigh:size bitsPerSample:8
//                                                                                  samplesPerPixel:1 hasAlpha:NO isPlanar:NO
//                                                                                   colorSpaceName:NSCalibratedBlackColorSpace bytesPerRow:size
//                                                                                     bitsPerPixel:8];
//            [[representation TIFFRepresentation] writeToFile:@"/tmp/aaaaa2.tif" atomically:YES];
//            [representation release];
        }
    }
	[dcmView removeFromSuperview];
	
	
	[[NSUserDefaults standardUserDefaults] setInteger: annotCopy forKey:@"ANNOTATIONS"];
	[[NSUserDefaults standardUserDefaults] setInteger: clutBarsCopy forKey:@"CLUTBARS"];
	[[NSUserDefaults standardUserDefaults] setBool: noInterpolationCopy forKey:@"NOINTERPOLATION"];
	[[NSUserDefaults standardUserDefaults] setBool: highQInterpolationCopy forKey:@"SOFTWAREINTERPOLATION"];
	
	[DCMView setCLUTBARS:clutBarsCopy ANNOTATIONS:annotCopy];
	
	// eval results
	
	CGFloat delta = 0;
	for (int i = 0; i < size2; ++i)
		delta += fabsf((float)gray_1[i]-(float)gray_2[i]);
	BOOL has32bitPipeline = delta > 1000; // we may want to raise this..
	
	if (has32bitPipeline)
	{
		NSLog( @"-- 32bit pipeline available : delta = %f", delta);
		[[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"hasFULL32BITPIPELINE"];
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"FULL32BITPIPELINE"];
	}
	else
	{
		NSLog( @"-- 32bit pipeline inactivated : delta = %f", delta);
		[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"hasFULL32BITPIPELINE"];
		[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"FULL32BITPIPELINE"];
	}
}


- (void) applicationWillFinishLaunching: (NSNotification *) aNotification
{
    [self sekhmetReserveMenu]; // SekhVet Paket GG: "Vet Tools" title before the menu bar is drawn
    [SekhmetDisplayPanel applyAppearance]; // SekhVet Paket N: System/Hell/Dunkel vor dem ersten Fenster
    [SekhmetDisplayPanel applyIconSet]; // SekhVet Paket EO: Pferdebilder in den Werkzeugleisten, wenn gewaehlt
    if( ![[NSUserDefaults standardUserDefaults] boolForKey: @"SekhmetZoomSyncMigrated"]) // SekhVet Paket P: Horos-Zoom-Gleichlauf einmalig aus (08.09.)
    {
        [[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"syncZoomLevelMPR"];
        [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"SekhmetZoomSyncMigrated"];
    }
    if( ![[NSUserDefaults standardUserDefaults] boolForKey: @"SekhmetPropagateMigrated"]) // SekhVet Paket AH: Propagate + Magnetic einmalig aus (11.09.)
    {
        [[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"COPYSETTINGS"];
        [[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"MagneticWindows"];
        [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"SekhmetPropagateMigrated"];
    }
    if( ![[NSUserDefaults standardUserDefaults] boolForKey: @"SekhVetExampleServerMigrated"]) // SekhVet Paket EB: Beispielziel aus der Horos-Zeit heisst SEKHVET (19.10.)
    {
        // Installationen vor Paket CT haben das Horos-Beispielziel "Horos - This is an example" in den eigenen Prefs
        // gespeichert, die neue Vorgabe (DefaultsOsiriX) kommt dort nie an. Umbenannt wird nur genau dieses Ziel.
        NSArray *servers = [[NSUserDefaults standardUserDefaults] arrayForKey: @"SERVERS"];
        NSMutableArray *migrated = [NSMutableArray arrayWithCapacity: servers.count];
        BOOL changed = NO;
        for( id s in servers)
        {
            if( [s isKindOfClass: [NSDictionary class]]
               && [@"HOROS" isEqualToString: [[s objectForKey: @"AETitle"] uppercaseString]]
               && [@"127.0.0.1" isEqualToString: [s objectForKey: @"Address"]]
               && [[s objectForKey: @"Port"] intValue] == 4444
               && [@"This is an example" isEqualToString: [s objectForKey: @"Description"]])
            {
                NSMutableDictionary *m = [NSMutableDictionary dictionaryWithDictionary: s];
                [m setObject: @"SEKHVET" forKey: @"AETitle"];
                [migrated addObject: m];
                changed = YES;
            }
            else
                [migrated addObject: s];
        }
        if( changed)
            [[NSUserDefaults standardUserDefaults] setObject: migrated forKey: @"SERVERS"];
        [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"SekhVetExampleServerMigrated"];
    }
    // SekhVet Paket CT: the Horos crash reporter (FeedbackReporter) is no longer built in; macOS keeps the crash logs.
    
    ////////////////////////////
    
    [AppController cleanOsiriXSubProcesses];
    
    NSError *error = nil;
    [NSWindow jr_swizzleMethod:@selector(showsFullScreenButton) withMethod:@selector(HOROS_showsFullScreenButton) error:&error];
    if (error) {
        NSLog(@"Unable to swizzle showsFullScreenButton: %@", error);
    }
    
    if( [NSDate timeIntervalSinceReferenceDate] - [[NSUserDefaults standardUserDefaults] doubleForKey: @"lastDate32bitPipelineCheck"] > 60L*60L*24L) // 1 days
	{
		[[NSUserDefaults standardUserDefaults] setDouble: [NSDate timeIntervalSinceReferenceDate] forKey: @"lastDate32bitPipelineCheck"];
		[self verifyHardwareInterpolation];
	}
    
//    NSWindow.allowsAutomaticWindowTabbing = NO;
    
	BOOL dialog = NO;
    
//	if( [[NSFileManager defaultManager] fileExistsAtPath: @"/tmp/"] == NO)
//		[[NSFileManager defaultManager] createDirectoryAtPath: @"/tmp/" attributes: nil];
	
    
    NSMutableArray *dbArray = [[[NSUserDefaults standardUserDefaults] arrayForKey: @"localDatabasePaths"] deepMutableCopy];
    NSMutableArray *toBeRemoved = [NSMutableArray array];
    // SekhVet: our temp folder lives in /var/folders/.../T/ (NSTemporaryDirectory), not in /tmp; entries saved from there
    // (temp databases of USB sticks and CDs, "SekhVet_<date>_..._XXXXXX DB") are removed as well
    NSString *sekhvetTmp = [[[NSFileManager defaultManager] tmpDirPath] stringByAppendingString: @"/"];
    NSString *sekhvetTmpResolved = [[[[NSFileManager defaultManager] tmpDirPath] stringByResolvingSymlinksAndAliases] stringByAppendingString: @"/"];
    for( NSMutableDictionary *d in dbArray)
	{
		if( [[d valueForKey:@"Path"] hasPrefix: @"/tmp/"] || [[d valueForKey:@"Path"] hasPrefix: @"/private/tmp/"] || [[d valueForKey:@"Path"] hasPrefix: @"/private/var/tmp/"])
			[toBeRemoved addObject: d];
		else if( [[d valueForKey:@"Path"] hasPrefix: sekhvetTmp] || (sekhvetTmpResolved.length > 1 && [[d valueForKey:@"Path"] hasPrefix: sekhvetTmpResolved]))
			[toBeRemoved addObject: d];
	}
    if( toBeRemoved.count)
    {
        [dbArray removeObjectsInArray: toBeRemoved];
        [[NSUserDefaults standardUserDefaults] setObject: dbArray forKey: @"localDatabasePaths"];
    }
    
	if( [[NSUserDefaults standardUserDefaults] valueForKey: @"timeZone"])
	{
		if( [[NSUserDefaults standardUserDefaults] integerForKey: @"timeZone"] != [[NSTimeZone localTimeZone] secondsFromGMT])
		{
		//	NSLog( @"***** Time zone has changed: this modification can affect study dates, study times and birth dates!");
		//	[NSTimeZone setDefaultTimeZone: [NSTimeZone timeZoneForSecondsFromGMT: [[NSUserDefaults standardUserDefaults] integerForKey: @"timeZone"]]];
		}
	}
	else [[NSUserDefaults standardUserDefaults] setInteger: [[NSTimeZone localTimeZone] secondsFromGMT] forKey: @"timeZone"];
	
    if ([[[NSUserDefaults standardUserDefaults] valueForKey:@"COPYDATABASEMODE"] intValue] == 1) // tag 1 "if on CD", disappeared after new CD/DVD import system
        [[NSUserDefaults standardUserDefaults] setInteger:2 forKey:@"COPYDATABASEMODE"];
        
//	NSLog(@"%s", __PRETTY_FUNCTION__, nil);
	
	if( dialog == NO)
	{
		
	}
	
	[PluginManager setMenus: filtersMenu :roisMenu :othersMenu :dbMenu];
    
	appController = self;
	[self initDCMTK];
	[self restartSTORESCP];
	
//	[NSTimer scheduledTimerWithTimeInterval: 2 target: self selector: @selector(checkForRestartStoreSCPOrder:) userInfo: nil repeats: YES];
	
	[DicomDatabase initializeDicomDatabaseClass];
	[BrowserController initializeBrowserControllerClass];
	#ifndef OSIRIX_LIGHT
	[WebPortal initializeWebPortalClass];
    _bonjourPublisher = [[BonjourPublisher alloc] init];
	#endif
	
	#ifndef OSIRIX_LIGHT
	if( [[NSUserDefaults standardUserDefaults] boolForKey:@"httpXMLRPCServer"] && [AppController sekhvetLegacyServersAllowed]) { // SekhVet Paket GD
		if(XMLRPCServer == nil) XMLRPCServer = [[XMLRPCInterface alloc] init];
	}
	#endif
	
	NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver: self
           selector: @selector(UpdateWLWWMenu:)
               name: OsirixUpdateWLWWMenuNotification
             object: nil];
    [nc addObserver: self
           selector: @selector(UpdateConvolutionMenu:)
               name: OsirixUpdateConvolutionMenuNotification
             object: nil];
	[nc addObserver: self
           selector: @selector(UpdateCLUTMenu:)
               name: OsirixUpdateCLUTMenuNotification
             object: nil];
	[nc addObserver: self
           selector: @selector(UpdateOpacityMenu:)
               name: OsirixUpdateOpacityMenuNotification
             object: nil];
	
	[[NSNotificationCenter defaultCenter] postNotificationName: OsirixUpdateOpacityMenuNotification object: NSLocalizedString(@"Linear Table", nil) userInfo: nil];
	[[NSNotificationCenter defaultCenter] postNotificationName: OsirixUpdateCLUTMenuNotification object: NSLocalizedString(@"No CLUT", nil) userInfo: nil];
	[[NSNotificationCenter defaultCenter] postNotificationName: OsirixUpdateWLWWMenuNotification object: NSLocalizedString(@"Other", nil) userInfo: nil];
	[[NSNotificationCenter defaultCenter] postNotificationName: OsirixUpdateConvolutionMenuNotification object:NSLocalizedString( @"No Filter", nil) userInfo: nil];
	
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applicationDidChangeScreenParameters:) name:NSApplicationDidChangeScreenParametersNotification object:NSApp];
    
    [self updateScreenParameters];
	
//	if( USETOOLBARPANEL) [[toolbarPanel window] makeKeyAndOrderFront:self];
	
// Increment the startup counter.
	
	long startCount = [[NSUserDefaults standardUserDefaults] integerForKey: @"STARTCOUNT"];
	[[NSUserDefaults standardUserDefaults] setInteger: startCount+1 forKey: @"STARTCOUNT"];
	
	// SekhVet Paket CT: the update question moved to applicationDidFinishLaunching (after the medical disclaimer), see sekhvetAskUpdateConsentIfNeeded.
	
		
	//Checks for Bonjour enabled dicom servers. Most likely other copies of Horos
	[DCMNetServiceDelegate sharedNetServiceDelegate];
	
	previousDefaults = [[NSUserDefaults standardUserDefaults] dictionaryRepresentation];
	showRestartNeeded = YES;
		
	[[NSNotificationCenter defaultCenter]	addObserver: self
											   selector: @selector(preferencesUpdated:)
												   name: NSUserDefaultsDidChangeNotification
												 object: nil];
	
	[[NSUserDefaults standardUserDefaults] setBool:YES forKey: @"SAMESTUDY"];
		
	[[NSUserDefaults standardUserDefaults] setBool: [AppController hasMacOSXSnowLeopard] forKey: @"hasMacOSXSnowLeopard"];
	
    [[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"UseKDUForJPEG2000"];
    [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"UseOpenJpegForJPEG2000"];
    [[NSUserDefaults standardUserDefaults] setBool: YES forKey: @"useDCMTKForJP2K"];
    
    if( [[[NSUserDefaults standardUserDefaults] objectForKey:@"HOTKEYS"] count] < SetKeyImageAction) {
        NSMutableDictionary *d = [[[NSUserDefaults standardUserDefaults] objectForKey:@"HOTKEYS"] mutableCopy];
        
        BOOL f = NO;
        for( NSString *key in d) {
            if( [[d objectForKey: key] integerValue] == FullScreenAction)
                f = YES;
            
            if( [[d objectForKey: key] integerValue] == Sync3DAction)
                f = YES;
            
            if( [[d objectForKey: key] integerValue] == SetKeyImageAction)
                f = YES;
        }
        
        if( f == NO) {
            [d setObject: @(FullScreenAction) forKey: @"dbl-click"];
            [d setObject: @(Sync3DAction) forKey: @"dbl-click + alt"];
            [d setObject: @(SetKeyImageAction) forKey: @"dbl-click + cmd"];
            
            [[NSUserDefaults standardUserDefaults] setObject: d forKey: @"HOTKEYS"];
        }
    }
    
    	
	[self initTilingWindows];
    
    //if ([NSUserDefaults.standardUserDefaults boolForKey:@"DoNotEmptyIncomingDir"]) // move temp & decompress to incoming
    {
        NSString* inc = [[DicomDatabase activeLocalDatabase] incomingDirPath];
        for (NSString* path in [NSArray arrayWithObjects: [[DicomDatabase activeLocalDatabase] tempDirPath], [[DicomDatabase activeLocalDatabase] decompressionDirPath], nil])
            for (NSString* f in [[NSFileManager defaultManager] enumeratorAtPath:path filesOnly:NO recursive:NO])
                [[NSFileManager defaultManager] moveItemAtPath:[path stringByAppendingPathComponent:f] toPath:[inc stringByAppendingPathComponent:f] error:NULL];
    }
	
//	[self checkForOsirixMimeType];
	
//	[html2pdf pdfFromURL: @"http://zimbra.latour.ch"];

	if( [AppController isKDUEngineAvailable])
		NSLog( @"/*\\ /*\\ KDU Engine AVAILABLE /*\\ /*\\");
    }

- (IBAction) updateViews:(id) sender
{
	NSArray *winList = [NSApp windows];
	
	for( id loopItem in winList)
	{
		if( [[loopItem windowController] isKindOfClass:[ViewerController class]])
		{
			[[loopItem windowController] needsDisplayUpdate];
		}
	}	
}

	// CONVERT OLD LUT FILES TO XML - PLEASE DONT DELETE THESE LINES!!! THANKS!!!!!
	//	{
	//		FILE*			fp;
	//		long			c, i;
	//		long			nb,r,g,b;
	//		long			red[ 256], green[ 256], blue[ 256];
	//		NSOpenPanel		*oPanel = [NSOpenPanel openPanel];
	//		
	//		for (i =0; i < 8; i++)
	//		{
	//		
	//		
	//		[oPanel setAllowsMultipleSelection:NO];
	//		[oPanel setCanChooseDirectories:NO];
	//	
	//		[oPanel runModalForDirectory:nil file:nil types:nil];
	//		
	//		fp = fopen ([[[oPanel filenames] objectAtIndex:0] UTF8String], "r");
	//		
	//		c = ' ';
	//		 while ((c = fgetc (fp)) != EOF) 
	//		  {
	//			switch (c) {
	//			  case 'S' : // rgb specified by a multiple of 256
	//					 fscanf (fp, "%li %li %li %li", &nb, &r, &g, &b);
	//				 
	//				 if (nb >= nil && nb < 256L &&
	//					 r >= nil && r < 256L &&
	//					 g >= nil && g < 256L &&
	//					 b >= nil && b < 256L) 
	//				{
	//				   red[nb] = (int) (r );
	//				   green[nb] = (int) (g );
	//				   blue[nb] = (int) (b);
	//				 } // if
	//			  break;
	//
	//			  case 'L' : // rgb specified by real values
	//					 fscanf (fp, "%li %li %li %li", &nb, &r, &g, &b);
	//				 
	//				 if (nb >= nil && nb < 256L &&
	//					 r >= nil && r <= 65535L &&
	//					 g >= nil && g <= 65535L &&
	//					 b >= nil && b <= 65535L) 
	//				{
	//				   red[nb] = (int) r / 256;
	//				   green[nb] = (int) g / 256;
	//				   blue[nb] = (int) b / 256;
	//				 } // if
	//						 break;
	//
	//			} // switch
	//
	//			// read until the end of line or eof
	//			while (((c = fgetc (fp)) != EOF) && (c != '\n') && (c!= '\r')) {}
	//
	//		  } // while ...not eof
	//		  
	//			NSMutableDictionary *xaCLUTFilter = [NSMutableDictionary dictionary];
	//			NSMutableArray		*xrArray = [NSMutableArray array];
	//			for( i = 0; i < 256; i++)
	//			{
	//				[xrArray addObject: [NSNumber numberWithLong: red[ i]]];
	//			}
	//			[xaCLUTFilter setObject:xrArray forKey:@"Red"];
	//			
	//			NSMutableArray		*xgArray = [NSMutableArray array];
	//			for( i = 0; i < 256; i++)
	//			{
	//				[xgArray addObject: [NSNumber numberWithLong: green[ i]]];
	//			}
	//			[xaCLUTFilter setObject:xgArray forKey:@"Green"];
	//			
	//			NSMutableArray		*xbArray = [NSMutableArray array];
	//			for( i = 0; i < 256; i++)
	//			{
	//				[xbArray addObject: [NSNumber numberWithLong: blue[ i]]];
	//			}
	//			[xaCLUTFilter setObject:xbArray forKey:@"Blue"];
	//			
	//			[xaCLUTFilter writeToFile:[[[oPanel filenames] objectAtIndex:0] stringByAppendingPathExtension:@"plist"] atomically:YES];
	//			}
	//	}
	

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————


#pragma mark-

+ (BOOL) isFDACleared
{
	return NO;
}

- (void) displayUpdateMessage: (NSString*) msg
{
	if( [msg isEqualToString:@"LISTENER"])
	{
		NSRunAlertPanel( NSLocalizedString( @"DICOM Listener Error", nil), NSLocalizedString( @"SekhVet listener cannot start. Is the Port valid? Is there another process using this Port?\r\rSee Listener - Preferences.", nil), NSLocalizedString( @"OK", nil), nil, nil);
	}
	// SekhVet Paket CT: the branches of the old Horos update feed (UPTODATE, ERROR, UPDATECRASH, SEKHVET, UPDATE) are gone - only "LISTENER" is ever sent; updates are handled by SekhmetUpdate.
}

- (id) splashScreen
{
	WaitRendering *wait = nil;
	
	#ifdef OSIRIX_LIGHT
	wait = [[[WaitRendering alloc] init: NSLocalizedString(@"Starting SekhVet Lite...", nil)] autorelease];
	#else
	if( sizeof( long) == 8)
		wait = [[WaitRendering alloc] init: NSLocalizedString(@"Starting SekhVet 64-bit", nil)];
	else
		wait = [[WaitRendering alloc] init: NSLocalizedString(@"Starting SekhVet 32-bit", nil)];
	#endif

	return wait;
}

#ifndef OSIRIX_LIGHT
#ifndef MACAPPSTORE

- (IBAction) checkForUpdates: (id) sender
{
	// SekhVet Paket CB: GitHub-Releases statt Horos-Feed; der Menuepunkt prueft sofort und meldet auch "aktuell".
	[SekhmetUpdate pruefen: YES];
}
#endif
#endif

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————
#pragma mark-

- (IBAction) about: (id) sender
{
    // SekhVet Paket F: eigenes About statt Horos-Splash
    [[SekhmetAbout shared] showWindow: sender];
    [[[SekhmetAbout shared] window] makeKeyAndOrderFront: sender];
}

-(IBAction)showPreferencePanel:(id)sender
{
	[[PreferencesWindowController sharedPreferencesWindowController] showWindow: sender];
}


//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

-(void) dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver: self];
	
	dcmtkQRSCP = nil;
	dcmtkQRSCPTLS = nil;
}

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

- (id) FindViewer:(NSString*) nib :(NSArray*) pixList
{
	for( id loopItem in [NSApp windows])
	{
		if( [[[loopItem windowController] windowNibName] isEqualToString: nib])
		{
			id wc = [loopItem windowController];
			if( [wc isKindOfClass: [Window3DController class]] && [(Window3DController*) wc windowWillClose]) continue; // SekhVet: schliessendes 3D-Fenster nie wiederverwenden
			if( [wc pixList] == pixList)
				return wc;
		}
	}
	
	return nil;
}

- (NSArray*) FindRelatedViewers:(NSArray*) pixList
{
	NSMutableArray *viewersList = [NSMutableArray array];
	
	for( id loopItem in [NSApp windows])
	{
		if( [[loopItem windowController] respondsToSelector:@selector(pixList)])
		{
			if( [[loopItem windowController] pixList] == pixList)
			{
				[viewersList addObject: [loopItem windowController]];
			}
		}
	}
	
	return viewersList;
}

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

- (NSScreen *)dbScreen
{
	//return screen if there is a reserved DB Screen otherwise return nil;
	if ([[NSUserDefaults standardUserDefaults] boolForKey:@"ReserveScreenForDB"] == 1)
		return [dbWindow screen];
	return nil;
}

- (NSArray*)viewerScreens
{
	NSMutableArray* screens = [[[NSUserDefaults standardUserDefaults] screensUsedForViewers] mutableCopy];
    if (!screens.count)
        screens = [[NSScreen screens] mutableCopy];
	
    // SekhVet Paket FQ: as soon as a viewer screen of this workplace carries a part area (a half, two thirds, a pixel
    // rectangle), the areas say where viewers go, and the rest of that screen is room for the database window. Reserving
    // the whole screen the database window stands on then took a monitor away: with the database window lying mostly on
    // the full-screen monitor, every viewer ended up in the half of the other one (27.11.2026, CB272 G right half +
    // LG HDR 4K full screen). Workplaces with full screens only keep the Horos behaviour.
    BOOL sekhvetPartArea = NO;
    for (NSScreen *s in screens)
        if ([SekhmetDisplayPanel modeForScreen: s] != SekhmetAreaFull) sekhvetPartArea = YES;

    if (!sekhvetPartArea && [[NSUserDefaults standardUserDefaults] boolForKey:@"ReserveScreenForDB"] && [screens containsObject:[dbWindow screen]] && [screens count] > 1)
        [screens removeObjectIdenticalTo:[dbWindow screen]];
    
    if (!screens.count)
        screens = [[NSScreen screens] mutableCopy];
    
	// arrange them left to right
    [screens sortUsingComparator:^NSComparisonResult(id o1, id o2) {
        NSRect f1 = ((NSScreen*)o1).frame, f2 = ((NSScreen*)o2).frame;
        CGFloat c1 = f1.origin.x+f1.size.width/2, c2 = f2.origin.x+f2.size.width/2;
        if (c1 < c2) return NSOrderedAscending;
        if (c1 > c2) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    
    return screens;
}

- (void) checkAllWindowsAreVisible:(id) sender makeKey: (BOOL) makeKey
{
	if( checkAllWindowsAreVisibleIsOff) return;

	NSArray *winList = [NSApp windows];
	NSWindow *last = nil;
	
	for( NSWindow *loopItem in winList)
	{
		if( [[loopItem windowController] isKindOfClass:[ViewerController class]])
		{
			if( [[loopItem windowController] windowWillClose] == NO)
			{
				last = loopItem;
				[loopItem orderFront: self];
				[[loopItem windowController] checkBuiltMatrixPreview];
//				[[loopItem windowController] redrawToolbar];	// To avoid the drag & remove item bug - multiple windows
			}
		}
	}
	
	if( makeKey)
	{
		[last makeKeyAndOrderFront: self];
		
		if( [[NSUserDefaults standardUserDefaults] boolForKey:@"syncPreviewList"])
			[[last windowController] syncThumbnails];
	}
}

- (void) checkAllWindowsAreVisible:(id) sender
{
	[self checkAllWindowsAreVisible: sender makeKey: NO];
}

- (void) displayViewers: (NSArray*) viewers monitorIndex: (int) monitorIndex screens: (NSArray*) screens numberOfMonitors:(int) numberOfMonitors rowsPerScreen:(int) rowsPerScreen columnsPerScreen:(int) columnsPerScreen
{
	BOOL strechWindows = [[NSUserDefaults standardUserDefaults] boolForKey: @"StrechWindows"];
	BOOL lastScreen = NO;
	
    if( columnsPerScreen <= 0)
        columnsPerScreen = 1;
    
    if( rowsPerScreen <= 0)
        rowsPerScreen = 1;
    
	int OcolumnsPerScreen = columnsPerScreen;
	int OrowsPerScreen = rowsPerScreen;
	
	for( int i = 0; i < [viewers count]; i++)
	{
		if( monitorIndex == numberOfMonitors-1 && strechWindows == YES && lastScreen == NO)
		{
			int remaining = [viewers count] - i;
            
            if( remaining < 0)
                remaining = 0;
            
			lastScreen = YES;
		
			while( rowsPerScreen*columnsPerScreen > remaining && rowsPerScreen >= 0 && columnsPerScreen >= 0)
			{
				rowsPerScreen--;
				
				if( rowsPerScreen*columnsPerScreen > remaining)
					columnsPerScreen--;
			}
		
            if( columnsPerScreen > 0)
                while( rowsPerScreen*columnsPerScreen < remaining)
                    rowsPerScreen++;
		}
		
        if( columnsPerScreen == 0)
            columnsPerScreen = 1;
        
		int posInScreen = i % (OcolumnsPerScreen*OrowsPerScreen);
		int row = posInScreen / columnsPerScreen;
		int column = posInScreen % columnsPerScreen;
		
		NSRect frame = [AppController usefullRectForScreen: [screens objectAtIndex: monitorIndex]];
        
		int temp;

		temp = frame.size.width / columnsPerScreen;
		frame.size.width = temp * columnsPerScreen;

		temp = frame.size.height / rowsPerScreen;
		frame.size.height = temp * rowsPerScreen;

		NSRect visibleFrame = frame;
		frame.size.width /= columnsPerScreen;
		frame.origin.x += (frame.size.width * column);

		frame.size.height /= rowsPerScreen;
		frame.origin.y += frame.size.height * ((rowsPerScreen - 1) - row);

		if( lastScreen)
		{
			if( i + columnsPerScreen >= [viewers count] && strechWindows == YES)
			{
				frame.size.height += frame.origin.y - visibleFrame.origin.y;
				frame.origin.y = visibleFrame.origin.y;
			}
		}

		[[viewers objectAtIndex:i] setWindowFrame:frame showWindow:YES animate: YES];
	}
}

- (NSArray*) orderedScreens
{
	NSMutableArray *srcScreens = [NSMutableArray arrayWithArray: [NSScreen screens]];
	NSMutableArray *dstScreens = [NSMutableArray array];
	
	while( [srcScreens count])
	{
		float minY = 1000000, minX = 1000000;
		
		NSScreen *screen = nil;
		for( NSScreen *s in srcScreens)
		{
			if( [s visibleFrame].origin.y <= minY)
			{
				if( [s visibleFrame].origin.x < minX)
				{
					minY = [s visibleFrame].origin.y;
					minX = [s visibleFrame].origin.x;
					screen = s;
				}
			}
		}
		
		if( screen)
		{
			[dstScreens addObject: screen];
			[srcScreens removeObject: screen];
		}
	}
    
	return dstScreens;
}

- (int) currentRowForViewer: (ViewerController*) v
{
	NSUInteger i = [[self orderedScreens] indexOfObject: [[v window] screen]];
	if( i == NSNotFound) i = 0;
	i++;
	
	i *= 3000;
	
	return i - ([[v window] frame].origin.y + (3*[[v window] frame].size.height)/4 - [[[v window] screen] visibleFrame].origin.y);
}

- (void) scaleToFit:(id)sender
{
	NSArray *array = [ViewerController getDisplayed2DViewers];
	
	for( ViewerController *v in array)
		[[v imageView] scaleToFit];
}

- (NSPoint) windowCenter: (NSWindow*) w
{
	NSUInteger i = [[self orderedScreens] indexOfObject: [w screen]];
	if( i == NSNotFound) i = 0;
	i++;
	
	i *= 3000;
	
	return NSMakePoint( i + [w frame].origin.x + [w frame].size.width/2, i + [w frame].origin.y + [w frame].size.height/2);
}

#pragma mark-

- (void) addStudyToRecentStudiesMenu: (NSManagedObjectID*) studyID
{
    if( [NSThread isMainThread] == NO)
    {
        [self performSelectorOnMainThread: @selector( addStudyToRecentStudiesMenu:) withObject: studyID waitUntilDone: NO];
        return;
    }
         
    if( recentStudies == nil)
    {
        recentStudies = [[NSMutableArray alloc] init];
        recentStudiesAlbums = [[NSMutableDictionary alloc] init];
    }
    
    [recentStudies removeObject: studyID];
    [recentStudies insertObject: studyID atIndex: 0];
    
    if( BrowserController.currentBrowser.selectedAlbumName)
        [recentStudiesAlbums setObject: BrowserController.currentBrowser.selectedAlbumName forKey: studyID];
     
    if( recentStudies.count > [[NSUserDefaults standardUserDefaults] integerForKey: @"MaxNumberOfRecentStudies"])
        [recentStudies removeLastObject];
    
    [self buildRecentStudiesMenu];
}

- (void) loadRecentStudy: (NSMenuItem*) item
{
    [ViewerController closeAllWindows];
    
    DicomDatabase *db = [[BrowserController currentBrowser] database];
    DicomStudy *study = [db objectWithID: item.representedObject];
    
    if( study && study.isDeleted == NO)
    {
        if( [recentStudiesAlbums objectForKey: item.representedObject])
            [[BrowserController currentBrowser] selectAlbumWithName: [recentStudiesAlbums objectForKey: item.representedObject]];
        
        [[BrowserController currentBrowser] selectThisStudy: study];
        [[BrowserController currentBrowser] databaseOpenStudy: study];
    }
}

- (void) buildRecentStudiesMenu
{
    [recentStudiesMenu removeAllItems];
    
    NSMutableArray *studiesToRemove = [NSMutableArray array];
    DicomDatabase *db = [[BrowserController currentBrowser] database];
    for( NSManagedObjectID *studyID in recentStudies)
    {
        DicomStudy *study = [db objectWithID: studyID];
        if( study == nil)
            [studiesToRemove addObject: studyID];
        else
        {
            NSMutableArray* components = [NSMutableArray array];
            
            if( study.name.length)
                [components addObject: study.name];
            
            if( study.date)
                [components addObject: [[NSUserDefaults dateTimeFormatter] stringFromDate: study.date]];
            
            if( study.studyName.length)
                [components addObject: study.studyName];
            
            if( study.modality.length)
                [components addObject: study.modality];
            
            NSAttributedString *title = [[NSAttributedString alloc] initWithString: [components componentsJoinedByString:@" / "] attributes: [NSDictionary dictionaryWithObject: [NSFont boldSystemFontOfSize: 14] forKey: NSFontAttributeName]];
            
            NSMenuItem *menuItem = [[NSMenuItem alloc] initWithTitle: title.string action: @selector( loadRecentStudy:) keyEquivalent: @""];
            
            [menuItem setAttributedTitle: title];
            [menuItem setTarget: self];
            [menuItem setRepresentedObject: studyID];
            
            [recentStudiesMenu addItem: menuItem];
        }
    }
    
    [recentStudies removeObjectsInArray: studiesToRemove];
}

#pragma mark-

- (void) initTilingWindows
{
	for( NSMenuItem *item in [windowsTilingMenuRows itemArray])
	{
		[item setTarget: self];
		[item setAction: @selector(setFixedTilingRows:)];
	}
	
	for( NSMenuItem *item in [windowsTilingMenuColumns itemArray])
	{
		[item setTarget: self];
		[item setAction: @selector(setFixedTilingColumns:)];
	}
}

- (IBAction) setFixedTilingRows: (id) sender
{
	[self tileWindows: [NSDictionary dictionaryWithObjectsAndKeys: [NSNumber numberWithInt: [sender tag]], @"rows", nil]];
}

- (IBAction) setFixedTilingColumns: (id) sender
{
	[self tileWindows: [NSDictionary dictionaryWithObjectsAndKeys: [NSNumber numberWithInt: [sender tag]], @"columns", nil]];
}

- (BOOL) validateMenuItem:(NSMenuItem *) item
{
    if( [item action] == @selector(sekhmetScreenshotGanz:) || [item action] == @selector(sekhmetScreenshotBereich:)) // SekhVet Paket FV
        return [SekhmetScreenshot quelleVorne] != nil;
    if( [item action] == @selector(sekhmetAddTextAnnotation:)) // SekhVet Paket FR, GA: also over an MPR window
        return [ViewerController frontMostDisplayed2DViewer] != nil || [[[NSApp mainWindow] windowController] isKindOfClass: [MPRController class]];
    if( [item action] == @selector(loadRecentStudy:))
    {
        DicomDatabase *db = [[BrowserController currentBrowser] database];
        
        for( NSMenuItem *item in recentStudiesMenu.itemArray)
        {
            DicomStudy *study = [db objectWithID: item.representedObject];
            
            if( study == nil || study.isDeleted)
            {
                [item setEnabled: NO];
                [item setState: NSOffState];
            }
            else
            {
                [item setEnabled: YES];
                
                if( [[[[ViewerController getDisplayed2DViewers] valueForKey: @"currentStudy"] valueForKey: @"objectID"] containsObject: item.representedObject])
                    [item setState: NSOnState];
                else
                    [item setState: NSOffState];
            }
        }
        return YES;
    }
    else if( [item action] == @selector(setFixedTilingRows:) || [item action] == @selector(setFixedTilingColumns:))
	{
		if( [item action] == @selector(setFixedTilingColumns:))
		{
		   if( [item tag] == lastColumns && [item tag] <= [[ViewerController getDisplayed2DViewers] count])
				[item setState: NSOnState];
			else
				[item setState: NSOffState];
		}
		
		if( [item action] == @selector(autoQueryRefresh:))
		{
			#ifndef OSIRIX_LIGHT
			if( [QueryController currentAutoQueryController])
				return YES;
			else
			#endif
				return NO;
		}
		
		if( [item action] == @selector(setFixedTilingRows:))
		{
			if( [item tag] == lastRows && [item tag] <= [[ViewerController getDisplayed2DViewers] count])
				[item setState: NSOnState];
			else
			   [item setState: NSOffState];
		}
		
		if( [item tag] > [[ViewerController getDisplayed2DViewers] count])
			return NO;
    }
    return YES;
}

+ (NSRect) usefullRectForScreen: (NSScreen*) screen
{
    return [AppController usefullRectForScreen: screen showFloatingWindows: YES];
}

+ (NSRect) usefullRectForScreen: (NSScreen*) screen showFloatingWindows: (BOOL) showFloatingWindows
{
    NSRect screenFrame = [SekhmetDisplayPanel areaForScreen: screen frame: screen.visibleFrame]; // Sekhmet: Viewer-Flaeche je Bildschirm
    
    if( showFloatingWindows)
    {
        if( [AppController USETOOLBARPANEL] || [[NSUserDefaults standardUserDefaults] boolForKey: @"USEALWAYSTOOLBARPANEL2"] == YES)
            screenFrame.size.height -= 78;  //[[AppController toolbarForScreen: screen] exposedHeight];
        
        if( [[NSUserDefaults standardUserDefaults] boolForKey: @"UseFloatingThumbnailsList"] && [[NSUserDefaults standardUserDefaults] boolForKey: @"SeriesListVisible"])
        {
            screenFrame.origin.x += [ThumbnailsListPanel fixedWidth];
            screenFrame.size.width -= [ThumbnailsListPanel fixedWidth];
        }
        
        screenFrame = [NavigatorView adjustIfScreenAreaIf4DNavigator: screenFrame];
    }
    
    return screenFrame;
}

- (IBAction) tileWindows:(id)sender
{
    NSMutableArray *viewersList = [NSMutableArray array];
    
    //get 2D viewer windows
	for( NSWindow *win in [NSApp orderedWindows])
	{
		if( [[win windowController] isKindOfClass:[OSIWindowController class]] == YES)
		{
			if( [[win windowController] magnetic])
			{
				if( [[win windowController] windowWillClose] == NO && [win isMiniaturized] == NO)
					[viewersList addObject: [win windowController]];
                
				else if( [[win windowController] windowWillClose])
				{
				}
                
				if( [[viewersList lastObject] FullScreenON])
                    return;
			}
		}
        
        [win setAnimationBehavior: NSWindowAnimationBehaviorNone];
	}
    
    [self tileWindows: sender windows: viewersList display2DViewerToolbar: USETOOLBARPANEL displayThumbnailsList: [[NSUserDefaults standardUserDefaults] boolForKey: @"UseFloatingThumbnailsList"]];
    
    [[BrowserController currentBrowser] closeWaitWindowIfNecessary];
}

- (IBAction) tile3DWindows:(id)sender
{
    NSMutableArray *viewersList = [NSMutableArray array];
    
    //get 2D viewer windows
	for( NSWindow *win in [NSApp orderedWindows])
	{
		if( [[win windowController] isKindOfClass:[Window3DController class]] == YES)
		{
            if( [[win windowController] windowWillClose] == NO && [win isMiniaturized] == NO && [win isVisible] == YES)
                [viewersList addObject: [win windowController]];
            
            else if( [[win windowController] windowWillClose])
            {
            }
            
            if( [[viewersList lastObject] FullScreenON])
                return;
		}
	}
    
    // SekhVet Paket BO: die Kachelung sortiert nach der aktuellen Fensterlage -- ein von Hand verschobenes MPR tauschte deshalb den Platz,
    // sobald ein zweites aufging. Jedes 3D-Fenster vorher ueber seine 2D-Quellserie legen: die Reihenfolge folgt dann den Serien.
    if( viewersList.count > 1)
    {
        for( Window3DController *wc in viewersList)
        {
            ViewerController *src = [wc respondsToSelector: @selector(viewer)] ? [wc viewer] : nil;
            if( src && [[src window] isVisible] && [[src window] screen] == [[wc window] screen])
                [[wc window] setFrame: [[src window] frame] display: NO];
        }
    }
    
    [self tileWindows: sender windows: viewersList display2DViewerToolbar: NO displayThumbnailsList: NO];
    
    for( NSWindowController *win in viewersList)
        [[win window] makeKeyAndOrderFront: self];
}

- (void) tileWindows:(id)sender windows: (NSMutableArray*) viewersList display2DViewerToolbar: (BOOL) display2DViewerToolbar displayThumbnailsList: (BOOL) displayThumbnailsList
{
	BOOL origCopySettings = [[NSUserDefaults standardUserDefaults] boolForKey: @"COPYSETTINGS"];
	NSRect screenRect =  screenFrame();
	BOOL keepSameStudyOnSameScreen = [[NSUserDefaults standardUserDefaults] boolForKey: @"KeepStudiesTogetherOnSameScreen"];
	NSMutableArray *studyList = [NSMutableArray array];
	ViewerController *keyWindow = nil;
    
	delayedTileWindows = NO;
	
	[AppController checkForPreferencesUpdate: NO];
	[[NSUserDefaults standardUserDefaults] setBool: NO forKey: @"COPYSETTINGS"];
	[AppController checkForPreferencesUpdate: YES];
	
	//order windows from left-top to right-bottom, per screen if necessary
	NSMutableArray	*cWindows = [NSMutableArray arrayWithArray: viewersList];
	
	// Only the visible windows
	for( int i = (long) [cWindows count]-1; i >= 0; i--)
	{
		if( [[[cWindows objectAtIndex: i] window] isVisible] == NO) [cWindows removeObjectAtIndex: i];
	}
	
	NSMutableArray* screens = [[self viewerScreens] mutableCopy];
    
    if (viewersList.count < screens.count && [[NSUserDefaults standardUserDefaults] boolForKey: @"UseDBScreenAtLast"])
    {
        NSScreen* dbscreen = [dbWindow screen];
        [screens removeObjectIdenticalTo:dbscreen];
    }
    
    if( screens.count <= 0)
        screens = [[self viewerScreens] mutableCopy];
    
    int numberOfMonitors = [screens count];

	NSMutableArray *cResult = [NSMutableArray array];
    
	@try
	{
		int count = [cWindows count];
		while( count > 0)
		{
			int index = 0;
			int row = [self currentRowForViewer: [cWindows objectAtIndex: index]];
			
			for( int x = 0; x < [cWindows count]; x++)
			{
				if( [self currentRowForViewer: [cWindows objectAtIndex: x]] < row)
				{
					row = [self currentRowForViewer: [cWindows objectAtIndex: x]];
					index = x;
				}
			}
			
			float minX = [self windowCenter: [[cWindows objectAtIndex: index] window]].x;
			
			for( int x = 0; x < [cWindows count]; x++)
			{
				if( [self windowCenter: [[cWindows objectAtIndex: x] window]].x < minX && [self currentRowForViewer: [cWindows objectAtIndex: x]] <= row)
				{
					minX = [self windowCenter: [[cWindows objectAtIndex: x] window]].x;
					index = x;
				}
			}
			
			[cResult addObject: [cWindows objectAtIndex: index]];
			[cWindows removeObjectAtIndex: index];
			count--;
		}
	}
	@catch ( NSException *e)
	{
		NSLog( @"***** 1: %@", e);
	}
	
	NSMutableArray *hiddenWindows = [NSMutableArray array];
	
	// Add the hidden windows
	for( ViewerController *v in viewersList)
	{
		if( [[v window] isVisible] == NO)
		{
			[hiddenWindows addObject: v];
			[cResult addObject: v];
            
            keyWindow = v;
		}
	}
	
	viewersList = cResult;
	
    if( keyWindow == nil)
    {
        for( ViewerController *v in viewersList)
        {
            if( [[v window] isKeyWindow])
                keyWindow = v;
        }
    }
	
	BOOL identical = YES;
	
    if( [[NSUserDefaults standardUserDefaults] boolForKey: @"tileWindowsOrderByStudyDate"])
    {
        if( [hiddenWindows count])
            [hiddenWindows removeAllObjects];
        
        [viewersList sortUsingComparator: ^NSComparisonResult(id obj1, id obj2)
        {
            NSDate *date1 = [[obj1 currentStudy] date];
            NSDate *date2 = [[obj2 currentStudy] date];
            
            if( [[NSUserDefaults standardUserDefaults] boolForKey: @"reversedTileWindowsOrderByStudyDate"])
                return [date1 compare: date2];
            else
                return [date2 compare: date1];
        }];
    }
    
	if( keepSameStudyOnSameScreen)
	{
		// Are there different studies
		if( [viewersList count])
		{
			NSString	*studyUID = [[[[viewersList objectAtIndex: 0] fileList] objectAtIndex: 0] valueForKeyPath:@"series.study.studyInstanceUID"];
			
			//get 2D viewer study arrays
			for( int i = 0; i < [viewersList count]; i++)
			{
				if( [[[[[viewersList objectAtIndex: i] fileList] objectAtIndex: 0] valueForKeyPath:@"series.study.studyInstanceUID"] isEqualToString: studyUID] == NO)
					identical = NO;
			}
		}
	}
	
	@try
	{
		if( keepSameStudyOnSameScreen == YES && identical == NO)
		{
			//get 2D viewer study arrays
			for( int i = 0; i < [viewersList count]; i++)
			{
				NSString	*studyUID = [[[[viewersList objectAtIndex: i] fileList] objectAtIndex: 0] valueForKeyPath:@"series.study.studyInstanceUID"];
				
				BOOL found = NO;
				// loop through and add to correct array if present
				for( int x = 0; x < [studyList count]; x++)
				{
					if( [[[[[[studyList objectAtIndex: x] objectAtIndex: 0] fileList] objectAtIndex: 0] valueForKeyPath:@"series.study.studyInstanceUID"] isEqualToString: studyUID])
					{
						[[studyList objectAtIndex: x] addObject: [viewersList objectAtIndex: i]];
						found = YES;
					}
				}
				// create new array for current UID
				if( found == NO)
				{
					[studyList addObject: [NSMutableArray array]];
					[[studyList lastObject] addObject: [viewersList objectAtIndex: i]];
				}
			}
		}
		else keepSameStudyOnSameScreen = NO;
	}
	@catch ( NSException *e)
	{
		NSLog( @"***** 2: %@", e);
	}
	
	int viewerCount = [viewersList count];
	
	screenRect = [[screens objectAtIndex:0] visibleFrame];
	
	BOOL landscape = (screenRect.size.width/screenRect.size.height > 1) ? YES : NO;
	
    float landscapeRatio = 1.5;
    
    if( screenRect.size.width/screenRect.size.height > 1.7) // 16/9 screen or more
        landscapeRatio = 2.0;
    
    float portraitRatio = 0.9;
    
    if( screenRect.size.height/screenRect.size.width > 1.7) // 16/9 screen or more
        portraitRatio = 0.49;
    
	int rows = [[WindowLayoutManager sharedWindowLayoutManager] windowsRows];
	int columns = [[WindowLayoutManager sharedWindowLayoutManager] windowsColumns];
	
	if( [sender isKindOfClass: [NSDictionary class]])
	{
        if( [[sender objectForKey: @"rows"] intValue] && [[sender objectForKey: @"columns"] intValue])
        {
            rows = [[sender objectForKey: @"rows"] intValue];
            columns = [[sender objectForKey: @"columns"] intValue];
        }
		else if( [[sender objectForKey: @"rows"] intValue])
		{
			rows = [[sender objectForKey: @"rows"] intValue];
			columns = floor( (float) viewerCount / (float) rows);
		}
		else if( [[sender objectForKey: @"columns"] intValue])
		{
			columns = [[sender objectForKey: @"columns"] intValue];
			rows = floor( (float) viewerCount / (float) columns);
		}
        
        if( [[sender objectForKey: @"Rows"] intValue] && [[sender objectForKey: @"Columns"] intValue])
        {
            rows = [[sender objectForKey: @"Rows"] intValue];
            columns = [[sender objectForKey: @"Columns"] intValue];
        }
		else if( [[sender objectForKey: @"Rows"] intValue])
		{
			rows = [[sender objectForKey: @"Rows"] intValue];
			columns = floor( (float) viewerCount / (float) rows);
		}
		else if( [[sender objectForKey: @"Columns"] intValue])
		{
			columns = [[sender objectForKey: @"Columns"] intValue];
			rows = floor( (float) viewerCount / (float) columns);
		}
	}
	else if( ![[WindowLayoutManager sharedWindowLayoutManager] currentHangingProtocol] || viewerCount < rows * columns)
	{
		if (landscape)
		{
			columns = 2 * numberOfMonitors;
			rows = 1;
		}
		else
		{
			columns = numberOfMonitors;
			rows = 2;
		}
	}
	
    if( rows <= 0)
        rows = 1;
    
    if( columns <= 0)
        columns = 1;
    
	//excess viewers. Need to add spaces to accept
	if( viewerCount > (rows * columns))
	{
		float ratioValue;
		
		if( landscape) ratioValue = landscapeRatio;
		else ratioValue = portraitRatio;
		
		float viewerCountPerScreen = (float) viewerCount / (float) numberOfMonitors;
		int columnsPerScreen = ceil( (float) columns / (float) numberOfMonitors);
        
        BOOL fixedRows = NO, fixedColumns = NO;
        
        if( [sender isKindOfClass: [NSDictionary class]] && [sender objectForKey: @"rows"])
            fixedRows = YES;
        
        if( [sender isKindOfClass: [NSDictionary class]] && [sender objectForKey: @"columns"])
            fixedColumns = YES;
        
		while (viewerCountPerScreen > (rows * columnsPerScreen))
		{
			if( fixedRows)
				columnsPerScreen++;
			else if( fixedColumns)
				rows++;
			else
			{
				float ratio = (float) columnsPerScreen / (float) rows;
			
				if (ratio > ratioValue)
					rows ++;
				else 
					columnsPerScreen ++;
			}
		}
        
        int intViewerCountPerScreen = ceilf( viewerCountPerScreen);
        
        if( rows * columnsPerScreen > intViewerCountPerScreen && rows*(columnsPerScreen-1) == intViewerCountPerScreen)
            columnsPerScreen --;

        if( rows * columnsPerScreen > intViewerCountPerScreen && columnsPerScreen*(rows-1) == intViewerCountPerScreen)
            rows --;
        
        columns = columnsPerScreen * numberOfMonitors;
	}
	
	// Smart arrangement if one window was added or removed
	if( numberOfMonitors == 1)
	{
		@try 
		{
			if( lastColumns != columns)
			{
				if( lastCount == (long) [viewersList count] -1)	// One window was added
				{
					if( columns < [viewersList count])
					{
						[viewersList insertObject: [viewersList lastObject] atIndex: lastColumns];
						[viewersList removeObjectAtIndex: (long) [viewersList count]-1];
					}
						
				}
				
//				if( lastCount == [viewersList count] +1)	// One window was removed
//				{
//					if( viewersAddresses)
//					{
//						// Try to find the missing Viewer
//						
//						for( int i = 0 ; i < [viewersAddresses count]; i++)
//						{
//							if( [viewersList containsObject: [[viewersAddresses objectAtIndex: i] nonretainedObjectValue]] == NO)
//							{
//								// We found the missing viewer
//								[viewersList insertObject: [viewersList lastObject] atIndex: i];
//								[viewersList removeObjectAtIndex: [viewersList count]-1];
//								break;
//							}
//						}
//					}
//				}
			}
		}
		@catch (NSException * e) 
		{
            N2LogExceptionWithStackTrace(e);
		}
		
	}
	
	lastColumns = columns;
	lastRows = rows;
	lastCount = [viewersList count];
	
//	if( viewersAddresses == nil)
//		viewersAddresses = [[NSMutableArray array] retain];
//	
//	[viewersAddresses removeAllObjects];
//	for( id v in viewersList)
//		[viewersAddresses addObject: [NSValue valueWithNonretainedObject: v]];
	
	accumulateAnimations = YES;
	
	if( keepSameStudyOnSameScreen && numberOfMonitors > 1)
	{
        int columnsForThisScreen = columns;
		int rowsForThisScreen = rows;
		
		columnsForThisScreen = ceil(((float) columns / (float) numberOfMonitors));
        
		@try
		{
			NSLog(@"Tile Windows with keepSameStudyOnSameScreen == YES");
			
			for( int i = 0; i < numberOfMonitors && i < [studyList count]; i++)
			{
				NSMutableArray	*viewersForThisScreen = [studyList objectAtIndex:i];
				
				if( i == numberOfMonitors -1 || i == (long) [studyList count]-1)
				{
					// Take all remaining studies
					
					for( int x = i+1; x < [studyList count]; x++)
					{
						[viewersForThisScreen addObjectsFromArray: [studyList objectAtIndex: x]];
					}
				}
				
                if( viewersForThisScreen.count > (rowsForThisScreen * columnsForThisScreen))
                {
                    {
                        float ratioValue;
                        
                        if( landscape) ratioValue = landscapeRatio;
                        else ratioValue = portraitRatio;
                        
                        BOOL fixedRows = NO, fixedColumns = NO;
                        
                        if( [sender isKindOfClass: [NSDictionary class]] && [sender objectForKey: @"rows"])
                            fixedRows = YES;
                        
                        if( [sender isKindOfClass: [NSDictionary class]] && [sender objectForKey: @"columns"])
                            fixedColumns = YES;
                        
                        while (viewersForThisScreen.count > (rowsForThisScreen * columnsForThisScreen))
                        {
                            if( fixedRows)
                                columnsForThisScreen++;
                            else if( fixedColumns)
                                rowsForThisScreen++;
                            else
                            {
                                float ratio = (float) columnsForThisScreen / (float) rowsForThisScreen;
                                
                                if (ratio > ratioValue)
                                    rowsForThisScreen ++;
                                else 
                                    columnsForThisScreen ++;
                            }
                        }
                        
                        int intViewerCountPerScreen = ceilf( viewersForThisScreen.count);
                        
                        if( rowsForThisScreen * columnsForThisScreen > intViewerCountPerScreen && rowsForThisScreen*(columnsForThisScreen-1) == intViewerCountPerScreen)
                            columnsForThisScreen --;
                        
                        if( rowsForThisScreen * columnsForThisScreen > intViewerCountPerScreen && columnsForThisScreen*(rowsForThisScreen-1) == intViewerCountPerScreen)
                            rowsForThisScreen --;
                        
                        columns = columnsForThisScreen * numberOfMonitors;
                    }
                }
                
				[self displayViewers: viewersForThisScreen monitorIndex: i screens: screens numberOfMonitors: i+1 rowsPerScreen: rowsForThisScreen columnsPerScreen: columnsForThisScreen];
			}
			
		}
		@catch ( NSException *e)
		{
			NSLog( @"***** 3: %@", e);
		}
	}
	
	// if monitor count is greater than or equal to viewers. One viewer per window
	
	else if (viewerCount <= numberOfMonitors)
	{
		int count = [viewersList count];

		// SekhVet Paket FQ: fewer viewers than screens -- the full-screen monitors first, then those with a part area,
		// left to right within each group: one series goes onto the big area, not into the half of the leftmost monitor.
		// With as many viewers as screens every screen is used and the Horos order (left to right) stays.
		NSArray *sekhvetOrder = screens;
		if( count < numberOfMonitors)
			sekhvetOrder = [screens sortedArrayWithOptions: NSSortStable usingComparator: ^NSComparisonResult( id a, id b) {
				BOOL pa = [SekhmetDisplayPanel modeForScreen: a] != SekhmetAreaFull, pb = [SekhmetDisplayPanel modeForScreen: b] != SekhmetAreaFull;
				if( pa == pb) return NSOrderedSame;
				return pa ? NSOrderedDescending : NSOrderedAscending;
			}];

		for( int i = 0; i < count; i++)
		{
			NSRect frame = [AppController usefullRectForScreen: [sekhvetOrder objectAtIndex:i] showFloatingWindows: display2DViewerToolbar];
			
			[[viewersList objectAtIndex:i] setWindowFrame: frame showWindow:YES animate: YES];			
		}
		
        lastRows = 1;
		lastColumns = numberOfMonitors;
	}
	
	/* Will have columns but no rows. 
	 There are more columns than monitors. 
	  Need to separate columns among the window evenly  */
	
	else if((viewerCount <= columns) &&  (viewerCount % numberOfMonitors == 0))
	{
		int viewersPerScreen = viewerCount / numberOfMonitors;
		for( int i = 0; i < viewerCount; i++)
		{
			int index = (int) i/viewersPerScreen;
			int viewerPosition = i % viewersPerScreen;
			NSRect frame = [AppController usefullRectForScreen: [screens objectAtIndex:index] showFloatingWindows: display2DViewerToolbar];
			
			frame.size.width /= viewersPerScreen;
			frame.origin.x += (frame.size.width * viewerPosition);
			
			[[viewersList objectAtIndex:i] setWindowFrame: frame showWindow:YES animate: YES];
		}
		
		lastRows = 1;
		lastColumns = viewerCount;
	} 
	//have different number of columns in each window
	else if( viewerCount <= columns) 
	{
		int columnsPerScreen = ceil(((float) columns / numberOfMonitors));
		int extraViewers = viewerCount % numberOfMonitors;
		
		for( int i = 0; i < viewerCount; i++)
		{
			int monitorIndex = (int) i /columnsPerScreen;
			int viewerPosition = i % columnsPerScreen;
			NSScreen *screen = [screens objectAtIndex: monitorIndex];
			NSRect frame = [AppController usefullRectForScreen: screen showFloatingWindows: display2DViewerToolbar];
			
			if (monitorIndex < extraViewers) 
				frame.size.width /= columnsPerScreen;
			else
				frame.size.width /= (columnsPerScreen - 1);
				
			frame.origin.x += (frame.size.width * viewerPosition);
			
			if( [hiddenWindows count])	// We have new viewers to insert !
			{
				if( [[[viewersList objectAtIndex:i] window] screen] != screen)
				{
					[viewersList removeObject: [hiddenWindows objectAtIndex: 0]];
					[viewersList insertObject: [hiddenWindows objectAtIndex: 0] atIndex: i];
					
					[hiddenWindows removeObject: [hiddenWindows objectAtIndex: 0]];
				}
			}
			
			[[viewersList objectAtIndex:i] setWindowFrame:frame showWindow:YES animate: YES];
            
            [hiddenWindows removeObject: [viewersList objectAtIndex:i]];
		}
		
		lastRows = 1;
		lastColumns = viewerCount;
	}
	//adjust for actual number of rows needed
	else if (viewerCount <=  columns * rows)  
	{
		int columnsPerScreen = columns;
		int rowsPerScreen = rows;
		
		columnsPerScreen = ceil(((float) columns / (float) numberOfMonitors));
		
		
		NSMutableArray *viewersForThisScreen = [NSMutableArray array];
		
		int previousIndex = 0;
		int monitorIndex;
		
		if( viewerCount)
		{
			for( int i = 0; i < viewerCount; i++)
			{
				monitorIndex =  i / (columnsPerScreen*rowsPerScreen);
				
				if( monitorIndex == numberOfMonitors) monitorIndex = numberOfMonitors-1;
				
				NSScreen *screen = [screens objectAtIndex: monitorIndex];
				
				if( monitorIndex != previousIndex)
				{
					[self displayViewers: viewersForThisScreen monitorIndex: previousIndex screens: screens numberOfMonitors: numberOfMonitors rowsPerScreen: rowsPerScreen columnsPerScreen: columnsPerScreen];
					[viewersForThisScreen removeAllObjects];
					
					previousIndex = monitorIndex;
				}
				
				if( [hiddenWindows count])	// We have new viewers to insert !
				{
					if( [[[viewersList objectAtIndex:i] window] screen] != screen)
					{
						[viewersList removeObject: [hiddenWindows objectAtIndex: 0]];
						[viewersList insertObject: [hiddenWindows objectAtIndex: 0] atIndex: i];
						
						[hiddenWindows removeObject: [hiddenWindows objectAtIndex: 0]];
					}
				}
				
				[viewersForThisScreen addObject: [viewersList objectAtIndex:i]];
                
                [hiddenWindows removeObject: [viewersList objectAtIndex:i]];
			}
			
			if( [viewersForThisScreen count])
				[self displayViewers: viewersForThisScreen monitorIndex: monitorIndex screens: screens numberOfMonitors: numberOfMonitors rowsPerScreen: rowsPerScreen columnsPerScreen: columnsPerScreen];
		}
	}
	else
		NSLog(@"NO tiling");
	
    int p = lastColumns / [[[AppController sharedAppController] viewerScreens] count];
    if( p < 1)
        p = 1;
    
    [[NSUserDefaults standardUserDefaults] setObject: [NSString stringWithFormat: @"%d%d", lastRows, p] forKey: @"LastWindowsTilingRowsColumns"];
    
	accumulateAnimations = NO;
	if( [accumulateAnimationsArray count])
	{
		[OSIWindowController setDontEnterMagneticFunctions: YES];
		[OSIWindowController setDontEnterWindowDidChangeScreen: YES];
		
		NSViewAnimation * animation = [[NSViewAnimation alloc]  initWithViewAnimations: accumulateAnimationsArray];
		[animation setAnimationBlockingMode: NSAnimationBlocking];
		
		if( [accumulateAnimationsArray count] == 1)
			[animation setDuration: 0.20];
		else
			[animation setDuration: 0.40];
		[animation startAnimation];
		
		accumulateAnimationsArray = nil;
		
		[OSIWindowController setDontEnterMagneticFunctions: NO];
		[OSIWindowController setDontEnterWindowDidChangeScreen: NO];
	}
	
	[AppController checkForPreferencesUpdate: NO];
	[[NSUserDefaults standardUserDefaults] setBool: origCopySettings forKey: @"COPYSETTINGS"];
	[AppController checkForPreferencesUpdate: YES];
	
    NSDisableScreenUpdates();
    
    for( int i = 0; i < [[NSScreen screens] count]; i++)
        [thumbnailsListPanel[ i] setThumbnailsView: nil viewer: nil];
    
    if( keyWindow == nil)
        keyWindow = [ViewerController frontMostDisplayed2DViewerForScreen: nil];
    
	if( [viewersList count] > 0 && keyWindow != nil)
	{
        [DCMView setDontListenToSyncMessage: YES];
        
        [[keyWindow window] makeKeyAndOrderFront:self];
		[keyWindow propagateSettings];
        
		for( id v in [[viewersList reverseObjectEnumerator] allObjects])
		{
			if( [v isKindOfClass:[ViewerController class]])
			{
                if( v != keyWindow)
                {
                    [v buildMatrixPreview: [hiddenWindows containsObject: [v window]]];
//                    [v redrawToolbar]; this is very slow if several windows are displayed : cannot reproduce the bug// To avoid the drag & remove item bug - multiple windows
                }
			}
		}
        
        [ToolbarPanelController checkForValidToolbar];
        
        if( [keyWindow isKindOfClass:[ViewerController class]])
        {
            [[keyWindow imageView] becomeMainWindow];
            [keyWindow buildMatrixPreview: YES];
            
            [keyWindow redrawToolbar];
		}
        
		if( [[NSUserDefaults standardUserDefaults] boolForKey:@"syncPreviewList"])
			[keyWindow syncThumbnails];
        
        [DCMView setDontListenToSyncMessage: NO];
	}
    NSEnableScreenUpdates();
}


//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

- (IBAction) closeAllViewers: (id) sender
{
    // Is there a full screen window displayed?
    for( id window in [NSApp orderedWindows])
    {
        if( [window isKindOfClass: [NSFullScreenWindow class]])
        {
            NSBeep();
            return;
        }
    }
    
	[ViewerController closeAllWindows];
}

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————

#pragma mark-
#pragma mark HTML Templates
+ (void)checkForHTMLTemplates { // __deprecated
	[[[BrowserController currentBrowser] database] checkForHtmlTemplates];
}

#pragma mark-
#pragma mark 12 Bit Display support.

+ (BOOL)canDisplay12Bit;
{
	return canDisplay12Bit;
}

+ (void)setCanDisplay12Bit:(BOOL)boo;
{
	canDisplay12Bit = boo;
	[[NSUserDefaults standardUserDefaults] setBool:boo forKey:@"is12bitPluginAvailable"];
}

+ (void)setLUT12toRGB:(unsigned char*)lut;
{
	LUT12toRGB = lut;
}

+ (unsigned char*)LUT12toRGB;
{
	return LUT12toRGB;
}

+ (void)set12BitInvocation:(NSInvocation*)invocation;
{
	fill12BitBufferInvocation = invocation;
}

+ (NSInvocation*)fill12BitBufferInvocation;
{
	return fill12BitBufferInvocation;
}

#pragma mark -

- (NSManagedObjectContext*) defaultWebPortalManagedObjectContext
{
    @try
    {
        #ifndef OSIRIX_LIGHT
        return [[[WebPortal defaultWebPortal] database] managedObjectContext];
        #endif
    }
    @catch (NSException *e) {
        NSLog( @"***** defaultWebPortalManagedObjectContext : %@", e);
    }
    
    static NSManagedObjectContext *fakeContext = nil;
    if( fakeContext == nil)
    {
        fakeContext  = [[NSManagedObjectContext alloc] init];
        NSManagedObjectModel *model = [[NSManagedObjectModel alloc] initWithContentsOfURL: [NSURL fileURLWithPath: [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"/WebPortalDB.momd"]]];
        NSPersistentStoreCoordinator *psc = [[NSPersistentStoreCoordinator alloc] initWithManagedObjectModel: model];
        [fakeContext setPersistentStoreCoordinator: psc];
    }
    return fakeContext;
}

-(WebPortal*)defaultWebPortal {
	#ifndef OSIRIX_LIGHT
	return [WebPortal defaultWebPortal];
	#else
	return nil;
	#endif
}

#ifndef OSIRIX_LIGHT

-(NSString*)weasisBasePath {
	return [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"weasis"];
}

#endif

static NSMutableDictionary* _receivingDict = nil;

-(void)_receivingIconUpdate {
	if (!_receivingDict.count)
		[NSApp setApplicationIconImage:[NSImage imageNamed:@"Horos.icns"]];
	else [NSApp setApplicationIconImage:[NSImage imageNamed:@"SekhVetDownload.icns"]];
}

-(void)_receivingIconSet:(BOOL)flag {
	@synchronized (self) {
		if (!_receivingDict)
			_receivingDict = [[NSMutableDictionary alloc] init];
		
		NSThread* thread = [NSThread currentThread];
        NSValue* threadValue = [NSValue valueWithPointer:CFBridgingRetain(thread)];
		N2MutableUInteger* setCount = [_receivingDict objectForKey:threadValue];
		
		if (flag) {
			if (!setCount)
				[_receivingDict setObject: setCount = [N2MutableUInteger mutableUIntegerWithUInteger:1] forKey:threadValue];
			else [setCount increment];
		} else {
			if (setCount) {
                if (setCount.unsignedIntegerValue > 0)
                    [setCount decrement];
				if (!setCount.unsignedIntegerValue)
					[_receivingDict removeObjectForKey:threadValue];
			}
		}
		
		[self performSelectorOnMainThread:@selector(_receivingIconUpdate) withObject:nil waitUntilDone:NO];
	}
}

-(void)setReceivingIcon {
	[self _receivingIconSet:YES];
}

-(void)unsetReceivingIcon {
	[self _receivingIconSet:NO];
}

-(void)setBadgeLabel:(NSString*)label {
	[[NSApp dockTile] setBadgeLabel:label];
	[[NSApp dockTile] display];
}

-(void)playGrabSound {
    NSString* path = @"/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds/system/Grab.aif";
    NSSound* sound = [[NSSound alloc] initWithContentsOfFile:path byReference:NO];
    sound.delegate = self;
    [sound play];
}

- (void)sound:(NSSound*)sound didFinishPlaying:(BOOL)finishedPlaying {
    sound = nil;
}


@end
