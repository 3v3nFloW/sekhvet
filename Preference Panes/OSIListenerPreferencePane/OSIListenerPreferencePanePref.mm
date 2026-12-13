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

#import "OSIListenerPreferencePanePref.h"
#import "DefaultsOsiriX.h"
#import "BrowserController.h"
#import "NSUserDefaultsController+OsiriX.h"
//#import "DDKeychain.h"
#import <SecurityInterface/SFChooseIdentityPanel.h>
#import "WebPortal.h"
#import "WebPortalDatabase.h"
#import "NSAppleScript+N2.h"

#include <netdb.h>
#include <unistd.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#import "url.h"
#import <objc/message.h> // SekhVet Paket GD

//char *GetPrivateIP()
//{
//	struct			hostent *h;
//	char			hostname[100];
//	gethostname(hostname, 99);
//	if ((h=gethostbyname(hostname)) == NULL)
//	{
//        perror("Error: ");
//        return (char*)"(Error locating Private IP Address)";
//    }
//	
//    return (char*) inet_ntoa(*((struct in_addr *)h->h_addr));
//}

@implementation OSIListenerPreferencePanePref

@synthesize TLSAuthenticationCertificate;
@synthesize TLSSupportedCipherSuite;
@synthesize TLSCertificateVerification;
@synthesize TLSUseDHParameterFileURL;
@synthesize TLSDHParameterFileURL;
@synthesize TLSUseSameAETITLE;
@synthesize TLSStoreSCPAETITLE;
@synthesize TLSStoreSCPAETITLEIsDefaultAET;

- (id) initWithBundle:(NSBundle *)bundle
{
	if( self = [super init])
	{
		NSNib *nib = [[[NSNib alloc] initWithNibNamed: @"OSIListenerPreferencePanePref" bundle: nil] autorelease];
		[nib instantiateWithOwner:self topLevelObjects:&_tlos];
        
        [TLSSettingsWindow retain];
		
		[self setMainView: [mainWindow contentView]];
		[self mainViewDidLoad];
	}
	
	return self;
}

-(NSArray*)IPv4Address;
{
	NSEnumerator* e = [[[DefaultsOsiriX currentHost] addresses] objectEnumerator];
	NSString* addr;
	NSMutableArray* r = [NSMutableArray array];

	while (addr = (NSString*)[e nextObject])
	{
		if ([[addr componentsSeparatedByString:@"."] count] == 4 && ![addr isEqualToString:@"127.0.0.1"])
		{
			[r addObject: addr];
		}
	}
	
	if( [r count] == 0) [r addObject: [NSString stringWithFormat:@"127.0.0.1"]];
   
   return r;
}

-(void)awakeFromNib {
	[sharingNameField.cell setPlaceholderString:NSUserDefaults.defaultBonjourSharingName];
}

- (void) dealloc
{
	NSLog(@"dealloc OSIListenerPreferencePanePref");
	
	[TLSAuthenticationCertificate release];
	[TLSSupportedCipherSuite release];
	[TLSDHParameterFileURL release];
    [TLSStoreSCPAETITLE release];
    
    [TLSSettingsWindow release];
    
    [_tlos release]; _tlos = nil;
	
	[super dealloc];
}

// SekhVet Paket GD: hide the switches of the servers a release build does not have (XML-RPC, database sharing)
// together with the controls that depend on them; asks the app, the pane bundle is built without its flags.
static void sekhvetHideLegacyServerControls( NSView *view)
{
    for( NSView *sub in [view subviews])
    {
        for( NSString *binding in @[NSValueBinding, NSEnabledBinding])
        {
            NSString *keyPath = [[sub infoForBinding: binding] objectForKey: NSObservedKeyPathKey];
            for( NSString *key in @[@"values.httpXMLRPCServer", @"values.bonjourSharing"])
                if( [keyPath isEqualToString: key] || [keyPath isEqualToString: [key stringByAppendingString: @"Port"]])
                    [sub setHidden: YES];
        }
        sekhvetHideLegacyServerControls( sub);
    }
}

// SekhVet Paket GH (08.12.): close the gap the hidden switches leave. In a box whose content has hidden
// controls, the visible ones move together to the top and bottom margins of the box, the box shrinks from below,
// and the whole pane gets shorter by the same amount (the preferences window takes its height from the pane).
// Assumes the visible controls of a box form one block (true for "Other options": hidden rows on top and below).
static CGFloat sekhvetCompactBox( NSBox *box)
{
    NSView *cv = [box contentView];
    CGFloat allMin = CGFLOAT_MAX, allMax = -CGFLOAT_MAX, visMin = CGFLOAT_MAX, visMax = -CGFLOAT_MAX;
    BOOL anyHidden = NO;
    for( NSView *v in [cv subviews])
    {
        NSRect f = [v frame];
        allMin = MIN( allMin, NSMinY( f)); allMax = MAX( allMax, NSMaxY( f));
        if( [v isHidden]) anyHidden = YES;
        else { visMin = MIN( visMin, NSMinY( f)); visMax = MAX( visMax, NSMaxY( f)); }
    }
    if( anyHidden == NO || visMax < visMin) return 0;
    CGFloat drop = visMin - allMin, shrink = (allMax - visMax) + drop;
    if( shrink < 1) return 0;
    NSArray *subs = [NSArray arrayWithArray: [cv subviews]];
    NSMutableArray *ziele = [NSMutableArray arrayWithCapacity: subs.count];   // final frames in the shrunken box
    for( NSView *v in subs) { NSRect f = [v frame]; f.origin.y -= drop; [ziele addObject: [NSValue valueWithRect: f]]; }
    NSRect bf = [box frame];
    bf.origin.y += shrink; bf.size.height -= shrink;   // top edge stays
    [box setFrame: bf];
    [box layoutSubtreeIfNeeded];   // NSBox resizes its content view in the layout pass; let that happen first,
    for( NSUInteger i = 0; i < subs.count; i++)   // then place the controls, so the pass cannot shift them a second time
        [[subs objectAtIndex: i] setFrame: [[ziele objectAtIndex: i] rectValue]];
    return shrink;
}

static void sekhvetCompactPane( NSView *main)
{
    CGFloat total = 0;
    for( NSView *v in [NSArray arrayWithArray: [main subviews]])
    {
        if( [v isKindOfClass: [NSBox class]] == NO) continue;
        CGFloat oldBottom = NSMinY( [v frame]);
        CGFloat s = sekhvetCompactBox( (NSBox*) v);
        if( s <= 0) continue;
        for( NSView *w in [main subviews])   // whatever lies below the box moves up with its lower edge
            if( w != v && NSMaxY( [w frame]) <= oldBottom + 0.5) { NSRect f = [w frame]; f.origin.y += s; [w setFrame: f]; }
        total += s;
    }
    if( total < 1) return;
    BOOL ar = [main autoresizesSubviews];
    [main setAutoresizesSubviews: NO];
    NSRect mf = [main frame]; mf.size.height -= total; [main setFrame: mf];
    for( NSView *w in [main subviews]) { NSRect f = [w frame]; f.origin.y -= total; [w setFrame: f]; }   // keep the distance from the top
    [main setAutoresizesSubviews: ar];
}

- (void) mainViewDidLoad
{
	Class app = NSClassFromString( @"AppController");
	SEL allowed = NSSelectorFromString( @"sekhvetLegacyServersAllowed");
	if( app && [app respondsToSelector: allowed] && ((BOOL (*)(id, SEL)) objc_msgSend)( app, allowed) == NO)
	{
		sekhvetHideLegacyServerControls( [self mainView]);
		sekhvetCompactPane( [self mainView]); // SekhVet Paket GH
	}

	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	
	if( [defaults integerForKey:@"DICOMTimeout"] < 1)
		[defaults setObject:@"1" forKey:@"DICOMTimeout"];
	
	if( [defaults integerForKey:@"DICOMTimeout"] > 480)
		[defaults setObject:@"480" forKey:@"DICOMTimeout"];
	

	//setup GUI
	
//	NSString *ip = [NSString stringWithUTF8String:GetPrivateIP()];
	NSString *ip = [[self IPv4Address] componentsJoinedByString:@", "];
	char hostname[ _POSIX_HOST_NAME_MAX+1];
	gethostname(hostname, _POSIX_HOST_NAME_MAX);
	NSString *name = [NSString stringWithUTF8String: hostname];
	
	[ipField setStringValue: ip];
	[nameField setStringValue: name];
	
	[self getTLSCertificate];
}

- (void) willUnselect
{
	[[[self mainView] window] makeFirstResponder: nil];
	
	if( [[NSUserDefaults standardUserDefaults] integerForKey:@"DICOMTimeout"] < 1)
		[[NSUserDefaults standardUserDefaults] setObject:@"1" forKey:@"DICOMTimeout"];
	
	if( [[NSUserDefaults standardUserDefaults] integerForKey:@"DICOMTimeout"] > 480)
		[[NSUserDefaults standardUserDefaults] setObject:@"480" forKey:@"DICOMTimeout"];
}

- (IBAction)smartAlbumHelpButton: (id)sender
{
	if( [sender tag] == 0)
    {
        [[NSFileManager defaultManager] removeItemAtPath: @"/tmp/SekhVetTables.pdf" error:nil];
        [[NSFileManager defaultManager] copyItemAtPath: [[NSBundle mainBundle] pathForResource:@"OsiriXTables" ofType:@"pdf"] toPath: @"/tmp/SekhVetTables.pdf" error: nil];
		[[NSWorkspace sharedWorkspace] openFile: @"/tmp/SekhVetTables.pdf"];
	}
    
	if( [sender tag] == 1)
		[[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"http://developer.apple.com/documentation/Cocoa/Conceptual/Predicates/Articles/pSyntax.html#//apple_ref/doc/uid/TP40001795"]];
}

- (IBAction) openKeyChainAccess:(id) sender
{
	NSString *path = [[NSWorkspace sharedWorkspace] absolutePathForAppBundleWithIdentifier:@"com.apple.keychainaccess"];
	
	[[NSWorkspace sharedWorkspace] launchApplication: path];
}

-(IBAction)editAddresses:(id)sender {
    NSAppleScript* as = [[[NSAppleScript alloc] initWithSource:
                          @"tell application \"System Preferences\"\n"
                          @"activate\n"
                          @"set current pane to pane \"com.apple.preference.network\"\n"
                          @"end tell\n"] autorelease];
    [as runWithArguments:nil error:NULL];
}

-(IBAction)editHostname:(id)sender {
    NSAppleScript* as = [[[NSAppleScript alloc] initWithSource:
                          @"tell application \"System Preferences\"\n"
                          @"activate\n"
                          @"set current pane to pane \"com.apple.preferences.sharing\"\n"
                          @"end tell\n"] autorelease];
    [as runWithArguments:nil error:NULL];
}

#pragma mark TLS

- (IBAction)editTLS:(id)sender;
{
	NSArray *selectedCipherSuites = [[NSUserDefaults standardUserDefaults] valueForKey:@"TLSStoreSCPCipherSuites"];
	
	if ([selectedCipherSuites count])
	{
		NSMutableArray *mutableSelectedCipherSuites = [NSMutableArray array];
		for( id suite in selectedCipherSuites)
			[mutableSelectedCipherSuites addObject: [[suite mutableCopy] autorelease]];
		self.TLSSupportedCipherSuite = mutableSelectedCipherSuites;
	}
	else
		self.TLSSupportedCipherSuite = [DICOMTLS defaultCipherSuites];

	self.TLSUseDHParameterFileURL = [[[NSUserDefaults standardUserDefaults] valueForKey:@"TLSStoreSCPUseDHParameterFileURL"] boolValue];
	NSString *dhParameterFileURL = [[NSUserDefaults standardUserDefaults] valueForKey:@"TLSStoreSCPDHParameterFileURL"];
	if(!dhParameterFileURL)
		dhParameterFileURL = NSHomeDirectory();
	self.TLSDHParameterFileURL = [NSURL fileURLWithPath:dhParameterFileURL];
	
	if([[NSUserDefaults standardUserDefaults] valueForKey:@"TLSStoreSCPCertificateVerification"])
		self.TLSCertificateVerification = (TLSCertificateVerificationType)[[[NSUserDefaults standardUserDefaults] valueForKey:@"TLSStoreSCPCertificateVerification"] intValue];
	else
		self.TLSCertificateVerification = IgnorePeerCertificate;
	
	self.TLSUseSameAETITLE = [[[NSUserDefaults standardUserDefaults] valueForKey:@"TLSUseSameAETITLE"] boolValue];
	self.TLSStoreSCPAETITLE = [[NSUserDefaults standardUserDefaults] valueForKey:@"TLSStoreSCPAETITLE"];
	
	[self updateTLSStoreSCPAETITLEIsDefaultAETButton];
	
	[TLSPreferredSyntaxTextField setStringValue:[[preferredSyntaxPopUpButton selectedItem] title]];
	
	if( [self.TLSStoreSCPAETITLE length] <= 0)
	{
		self.TLSUseSameAETITLE = YES;
		self.TLSStoreSCPAETITLE = [[NSUserDefaults standardUserDefaults] objectForKey:@"AETITLE"];
	}
	
	if( [[NSUserDefaults standardUserDefaults] integerForKey: @"TLSStoreSCPAEPORT"] <= 0)
		[[NSUserDefaults standardUserDefaults] setInteger: [[NSUserDefaults standardUserDefaults] integerForKey: @"AEPORT"] + 1 forKey: @"TLSStoreSCPAEPORT"]; 
		
	[NSApp beginSheet: TLSSettingsWindow
	   modalForWindow: [[self mainView] window]
		modalDelegate: nil
	   didEndSelector: nil
		  contextInfo: nil];
	
	int result = [NSApp runModalForWindow: TLSSettingsWindow];
	[TLSSettingsWindow makeFirstResponder: nil];
	
	[NSApp endSheet: TLSSettingsWindow];
	[TLSSettingsWindow orderOut: self];
	
	if( result == NSRunStoppedResponse)
	{
		if( [self.TLSStoreSCPAETITLE length] <= 0)
		{
			self.TLSUseSameAETITLE = YES;
			self.TLSStoreSCPAETITLE = [[NSUserDefaults standardUserDefaults] objectForKey:@"AETITLE"];
		}
		
		if( [[NSUserDefaults standardUserDefaults] integerForKey: @"TLSStoreSCPAEPORT"] <= 0)
			[[NSUserDefaults standardUserDefaults] setInteger: [[NSUserDefaults standardUserDefaults] integerForKey: @"AEPORT"] + 1 forKey: @"TLSStoreSCPAEPORT"]; 
		
		[[NSUserDefaults standardUserDefaults] setObject:self.TLSSupportedCipherSuite forKey:@"TLSStoreSCPCipherSuites"];
		[[NSUserDefaults standardUserDefaults] setObject:[NSNumber numberWithBool:self.TLSUseDHParameterFileURL] forKey:@"TLSStoreSCPUseDHParameterFileURL"];
		[[NSUserDefaults standardUserDefaults] setObject:[self.TLSDHParameterFileURL path] forKey:@"TLSStoreSCPDHParameterFileURL"];
		[[NSUserDefaults standardUserDefaults] setObject:[NSNumber numberWithInt:self.TLSCertificateVerification] forKey:@"TLSStoreSCPCertificateVerification"];
		[[NSUserDefaults standardUserDefaults] setObject:[NSNumber numberWithBool:self.TLSUseSameAETITLE] forKey:@"TLSUseSameAETITLE"];
		[[NSUserDefaults standardUserDefaults] setObject:self.TLSStoreSCPAETITLE forKey:@"TLSStoreSCPAETITLE"];
		[[NSUserDefaults standardUserDefaults] setObject:[NSNumber numberWithBool:self.TLSStoreSCPAETITLEIsDefaultAET] forKey:@"TLSStoreSCPAETITLEIsDefaultAET"];
		
		NSRunAlertPanel( NSLocalizedString( @"DICOM Listener", nil), NSLocalizedString( @"Restart SekhVet to apply these changes.", nil), NSLocalizedString( @"OK", nil), nil, nil);
	}
}

- (IBAction)cancel:(id)sender;
{
	[NSApp abortModal];
}

- (IBAction)ok:(id)sender;
{
	[NSApp stopModal];
}

- (IBAction)selectAllSuites:(id)sender;
{
	for( NSMutableDictionary *suite in self.TLSSupportedCipherSuite)
		[suite setObject: [NSNumber numberWithBool: YES] forKey: @"Supported"];
}

- (IBAction)deselectAllSuites:(id)sender;
{
	for( NSMutableDictionary *suite in self.TLSSupportedCipherSuite)
		[suite setObject: [NSNumber numberWithBool: NO] forKey: @"Supported"];
}

- (IBAction)chooseTLSCertificate:(id)sender;
{
	NSArray *certificates = [DDKeychain KeychainAccessCertificatesList];

	if([certificates count])
	{	
		[[SFChooseIdentityPanel sharedChooseIdentityPanel] setAlternateButtonTitle:NSLocalizedString(@"Cancel", nil)];
		NSInteger clickedButton = [[SFChooseIdentityPanel sharedChooseIdentityPanel] runModalForIdentities:certificates message:NSLocalizedString( @"Choose a certificate from the following list.", nil)];
		
		if(clickedButton==NSOKButton)
		{
			SecIdentityRef identity = [[SFChooseIdentityPanel sharedChooseIdentityPanel] identity];
			if(identity)
			{
				[DDKeychain KeychainAccessSetPreferredIdentity:identity forName:TLS_KEYCHAIN_IDENTITY_NAME_SERVER keyUse:CSSM_KEYUSE_ANY];
				[self getTLSCertificate];
			}
		}
		else if(clickedButton==NSCancelButton)
			return;
	}
	else
	{
		NSInteger clickedButton = NSRunCriticalAlertPanel(NSLocalizedString(@"No Valid Certificate", nil), NSLocalizedString(@"Your Keychain does not contain any valid certificate.", nil), NSLocalizedString(@"Help", nil), NSLocalizedString(@"Cancel", nil), nil);
		
		if(clickedButton==NSOKButton)
		{
			[[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:URL_HOROS_DOC_SECURITY]];
		}
		
		return;
	}
}

- (IBAction)viewTLSCertificate:(id)sender;
{
	[DDKeychain openCertificatePanelForLabel:TLS_KEYCHAIN_IDENTITY_NAME_SERVER];
}

- (void)getTLSCertificate;
{	
	NSString *name = [DDKeychain certificateNameForLabel:TLS_KEYCHAIN_IDENTITY_NAME_SERVER];
	NSImage *icon = [DDKeychain certificateIconForLabel:TLS_KEYCHAIN_IDENTITY_NAME_SERVER];
	
	if(!name)
	{
		name = NSLocalizedString(@"No certificate selected.", nil);	
		[TLSCertificateButton setHidden:YES];
		[TLSChooseCertificateButton setTitle:NSLocalizedString(@"Choose", nil)];
	}
	else
	{
		[TLSCertificateButton setHidden:NO];
		[TLSCertificateButton setImage:icon];
		[TLSChooseCertificateButton setTitle:NSLocalizedString(@"Change", nil)];
	}
	
	self.TLSAuthenticationCertificate = name;
}

- (IBAction)useSameAETitleForTLSListener:(id)sender;
{
	NSString *aet;
	if([sender state] == NSOnState)
	{
		aet = [[NSUserDefaults standardUserDefaults] objectForKey:@"AETITLE"];
		self.TLSStoreSCPAETITLE = aet;
		[self updateTLSStoreSCPAETITLEIsDefaultAETButton];
	}
}

- (IBAction)activateDICOMTLSListenerAction:(id)sender;
{
	[self updateTLSStoreSCPAETITLEIsDefaultAETButton];
}

- (void)updateTLSStoreSCPAETITLEIsDefaultAETButton;
{
	// default state
	[TLSStoreSCPAETITLEIsDefaultAETButton setEnabled:NO];
	[TLSStoreSCPAETITLEIsDefaultAETButton setState:NSOffState];
	
	if ([[NSUserDefaults standardUserDefaults] boolForKey:@"STORESCP"]
		&& [[NSUserDefaults standardUserDefaults] boolForKey:@"STORESCPTLS"]
		&& ![[TLSAETitleTextField stringValue] isEqualToString:[[NSUserDefaults standardUserDefaults] objectForKey:@"AETITLE"]])
	{
		[TLSStoreSCPAETITLEIsDefaultAETButton setEnabled:YES];
		NSInteger state = ([[NSUserDefaults standardUserDefaults] boolForKey:@"TLSStoreSCPAETITLEIsDefaultAET"]) ? NSOnState : NSOffState;
		[TLSStoreSCPAETITLEIsDefaultAETButton setState:state];
	}	
}

#pragma mark NSControl Delegate Methods

- (void)controlTextDidEndEditing:(NSNotification *)aNotification
{
	NSTextField *textField = [aNotification object];
	if (textField == TLSPortTextField)
	{
		NSString *submittedPortString = [textField stringValue];
		NSString *portString = [[NSUserDefaults standardUserDefaults] objectForKey:@"AEPORT"];
		int submittedPort = [submittedPortString intValue];
		int port = [portString intValue];
		
		if(submittedPort == port)
		{		
			int newPort = submittedPort;
			if(submittedPort+1<131072) newPort = submittedPort+1;
			else if(submittedPort-1>1) newPort = submittedPort-1;
			
			NSString *newStr = [NSString stringWithFormat:@"%d", newPort];
			
			[textField setStringValue:newStr];
			[[NSUserDefaults standardUserDefaults] setObject:[NSNumber numberWithInt:newPort] forKey:@"TLSStoreSCPAEPORT"];
			
			NSString *msg = [NSString stringWithFormat:NSLocalizedString( @"The port %d is already use by the standard DICOM Listener. The port %d was automatically chosen instead.", nil), submittedPort, newPort];
			NSRunAlertPanel(NSLocalizedString(@"Port already in use", nil),  @"%@", NSLocalizedString(@"OK", nil), nil, nil, msg);
		}
	}
}

- (void)controlTextDidChange:(NSNotification *)aNotification
{
	NSTextField *textField = [aNotification object];
	if (textField == TLSAETitleTextField)
	{
		[self updateTLSStoreSCPAETITLEIsDefaultAETButton];
	}
}

@end
