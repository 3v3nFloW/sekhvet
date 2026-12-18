// Teil des SekhVet-Forks von Horos, LGPL-3.0.
// SekhVet Paket GS (17.12.2026): recognise that macOS privacy settings (TCC, "Files & Folders") deny SekhVet
// access to the database folder, so the index error dialog can say so instead of offering a reset.
//
// Measured on macOS 26: a TCC or sandbox denial fails open()/opendir() with EPERM ("Operation not permitted");
// missing Unix permissions (chmod 000) fail with EACCES ("Permission denied"), a missing file with ENOENT.
// Only EPERM counts as a privacy denial. A damaged SQL file opens fine and is not reported here.
//
// Found 17.12.2026: SekhVet 1.2 is signed with a Developer ID, earlier builds were signed ad hoc. macOS treats
// the new signature as a new app and asks again for the Documents folder; "Don't Allow" then blocked the
// database at the next launch.
//
// Header only, so SekhVet/test/ordnerzugriff-test.m can test it without building SekhVet.
#ifndef SEKHMET_ORDNERZUGRIFF_H
#define SEKHMET_ORDNERZUGRIFF_H

#import <Foundation/Foundation.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>
#include <dirent.h>

// Probes the SQL file and its folder. Returns YES when macOS blocks either of them (EPERM).
// fileErrno / folderErrno receive the errno of each probe, 0 when it succeeded.
static inline BOOL SekhmetOrdnerzugriffVerweigert(NSString *sqlFilePath, int *fileErrno, int *folderErrno)
{
    int fe = 0, de = 0;
    if (sqlFilePath.length) {
        int fd = open(sqlFilePath.fileSystemRepresentation, O_RDONLY | O_NONBLOCK);
        if (fd >= 0) close(fd); else fe = errno;

        DIR *dir = opendir([sqlFilePath stringByDeletingLastPathComponent].fileSystemRepresentation);
        if (dir) closedir(dir); else de = errno;
    }
    if (fileErrno) *fileErrno = fe;
    if (folderErrno) *folderErrno = de;
    return (fe == EPERM || de == EPERM);
}

// The name of the switch under System Settings > Privacy & Security > Files & Folders > SekhVet that covers this
// path, as macOS 26 shows it in English. nil when the path is not in one of the folders macOS asks about.
static inline NSString *SekhmetOrdnerzugriffSchalter(NSString *sqlFilePath, NSString *homeDirectory)
{
    NSString *path = [sqlFilePath stringByStandardizingPath];
    NSString *home = [homeDirectory stringByStandardizingPath];
    NSArray *folders = @[ @[ @"Documents", @"Documents Folder" ], @[ @"Desktop", @"Desktop Folder" ], @[ @"Downloads", @"Downloads Folder" ] ];
    for (NSArray *folder in folders) {
        NSString *prefix = [[home stringByAppendingPathComponent:folder[0]] stringByAppendingString:@"/"];
        if ([path hasPrefix:prefix])
            return folder[1];
    }
    if ([path hasPrefix:@"/Volumes/"]) {
        // pathComponents of "/Volumes/Disk/x" = "/", "Volumes", "Disk", "x": the volume is the first three
        NSArray *components = [path pathComponents];
        NSUInteger count = MIN((NSUInteger)3, components.count);
        NSURL *volume = [NSURL fileURLWithPath:[NSString pathWithComponents:[components subarrayWithRange:NSMakeRange(0, count)]]];
        NSNumber *isLocal = nil;
        if ([volume getResourceValue:&isLocal forKey:NSURLVolumeIsLocalKey error:NULL] && isLocal && !isLocal.boolValue)
            return @"Network Volumes";
        return @"Removable Volumes";
    }
    return nil;
}

#endif
