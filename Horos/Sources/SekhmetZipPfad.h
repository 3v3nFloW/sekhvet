// Teil des SekhVet-Forks von Horos, LGPL-3.0.
// SekhVet 1.2 (Pruefung): Info-ZIP's unzip and zipinfo read the ZIP file name as a wildcard pattern. "Case [HD].zip" opened
// "Case H.zip" lying beside it (measured on macOS 26, 06.12.2026); cleanFileName keeps [ and ], so a keyword or a patient
// name can bring them in. A path with [ ] * ? goes in through a symlink with a plain name in a temporary folder.
// *aufraeumen = that folder (remove it when done), nil when the path was used as it is.
#ifndef SEKHMET_ZIP_PFAD_H
#define SEKHMET_ZIP_PFAD_H
#import <Foundation/Foundation.h>

static inline NSString* sekhmetZipOhneMuster( NSString *zip, NSString **aufraeumen)
{
    if( aufraeumen) *aufraeumen = nil;
    if( zip.length == 0 || [zip rangeOfCharacterFromSet: [NSCharacterSet characterSetWithCharactersInString: @"[]*?"]].location == NSNotFound) return zip;
    NSFileManager *fm = [[[NSFileManager alloc] init] autorelease];
    NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent: [@"SekhVet-ZIP-" stringByAppendingString: [[NSUUID UUID] UUIDString]]];
    NSString *link = [dir stringByAppendingPathComponent: @"case.zip"];
    NSString *ziel = [zip isAbsolutePath] ? zip : [[fm currentDirectoryPath] stringByAppendingPathComponent: zip];
    if( [fm createDirectoryAtPath: dir withIntermediateDirectories: YES attributes: nil error: NULL] == NO) return zip;
    if( [fm createSymbolicLinkAtPath: link withDestinationPath: [ziel stringByStandardizingPath] error: NULL] == NO) { [fm removeItemAtPath: dir error: NULL]; return zip; }
    if( aufraeumen) *aufraeumen = dir;
    return link;
}
#endif
