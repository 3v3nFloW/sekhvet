// Paket GS: unit test of SekhmetOrdnerzugriff.h (header only).
// Normal run: readable file, damaged SQL file, chmod 000 file, chmod 000 folder, missing file, switch names.
// "--gesperrt <dir>" is run by ordnerzugriff-test.sh under sandbox-exec, which denies <dir> the way TCC does (EPERM).
// "--knockout <dir>" is the same check without the sandbox: it must NOT report a denial.
#import <Foundation/Foundation.h>
#include <sys/stat.h>
#import "SekhmetOrdnerzugriff.h"

static int ok = 0, total = 0;
static void check(BOOL cond, NSString *what) { total++; if (cond) ok++; printf("%s %s\n", cond ? "OK  " : "FAIL", what.UTF8String); }

int main(int argc, const char **argv)
{
    @autoreleasepool {
        int fe = -1, de = -1;
        if (argc == 3 && (!strcmp(argv[1], "--gesperrt") || !strcmp(argv[1], "--knockout"))) {
            BOOL gesperrt = !strcmp(argv[1], "--gesperrt");
            NSString *sql = [[NSString stringWithUTF8String:argv[2]] stringByAppendingPathComponent:@"Database.sql"];
            BOOL denied = SekhmetOrdnerzugriffVerweigert(sql, &fe, &de);
            if (gesperrt)
                check(denied && fe == EPERM && de == EPERM, [NSString stringWithFormat:@"sandbox-denied folder -> denied (file errno %d, folder errno %d)", fe, de]);
            else
                check(!denied && fe == 0 && de == 0, [NSString stringWithFormat:@"knockout, same folder without sandbox -> not denied (file errno %d, folder errno %d)", fe, de]);
            printf("ERGEBNIS %d/%d\n", ok, total);
            return ok == total ? 0 : 1;
        }

        NSString *base = [[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"gs-test-%d", getpid()]] stringByResolvingSymlinksInPath];
        NSFileManager *fm = [NSFileManager defaultManager];
        [fm createDirectoryAtPath:base withIntermediateDirectories:YES attributes:nil error:NULL];

        NSString *good = [base stringByAppendingPathComponent:@"Database.sql"];
        [@"SQLite format 3" writeToFile:good atomically:NO encoding:NSUTF8StringEncoding error:NULL];
        check(!SekhmetOrdnerzugriffVerweigert(good, &fe, &de) && fe == 0 && de == 0, @"readable file -> not denied");

        // damaged SQL file: readable bytes, but no database -> the old dialog with Reset must stay
        NSString *damagedDir = [base stringByAppendingPathComponent:@"damaged"];
        [fm createDirectoryAtPath:damagedDir withIntermediateDirectories:YES attributes:nil error:NULL];
        NSString *damaged = [damagedDir stringByAppendingPathComponent:@"Database.sql"];
        [@"garbage, not SQLite" writeToFile:damaged atomically:NO encoding:NSUTF8StringEncoding error:NULL];
        check(!SekhmetOrdnerzugriffVerweigert(damaged, &fe, &de) && fe == 0, @"damaged file -> not denied");

        NSString *lockedDir = [base stringByAppendingPathComponent:@"chmod-file"];
        [fm createDirectoryAtPath:lockedDir withIntermediateDirectories:YES attributes:nil error:NULL];
        NSString *locked = [lockedDir stringByAppendingPathComponent:@"Database.sql"];
        [@"x" writeToFile:locked atomically:NO encoding:NSUTF8StringEncoding error:NULL];
        chmod(locked.fileSystemRepresentation, 0);
        BOOL d = SekhmetOrdnerzugriffVerweigert(locked, &fe, &de);
        check(!d && fe == EACCES, [NSString stringWithFormat:@"chmod 000 file -> not denied, EACCES (file errno %d)", fe]);
        chmod(locked.fileSystemRepresentation, 0600);

        NSString *closedDir = [base stringByAppendingPathComponent:@"chmod-folder"];
        [fm createDirectoryAtPath:closedDir withIntermediateDirectories:YES attributes:nil error:NULL];
        chmod(closedDir.fileSystemRepresentation, 0);
        d = SekhmetOrdnerzugriffVerweigert([closedDir stringByAppendingPathComponent:@"Database.sql"], &fe, &de);
        check(!d && de == EACCES, [NSString stringWithFormat:@"chmod 000 folder -> not denied, EACCES (folder errno %d)", de]);
        chmod(closedDir.fileSystemRepresentation, 0700);

        d = SekhmetOrdnerzugriffVerweigert([base stringByAppendingPathComponent:@"missing/Database.sql"], &fe, &de);
        check(!d && fe == ENOENT && de == ENOENT, [NSString stringWithFormat:@"missing folder (volume not mounted) -> not denied, ENOENT (%d/%d)", fe, de]);

        check(!SekhmetOrdnerzugriffVerweigert(nil, &fe, &de) && fe == 0 && de == 0, @"nil path -> not denied, no crash");

        NSString *home = @"/Testhome";
        check([SekhmetOrdnerzugriffSchalter(@"/Testhome/Documents/SekhVet Data/Database.sql", home) isEqualToString:@"Documents Folder"], @"switch: Documents");
        check([SekhmetOrdnerzugriffSchalter(@"/Testhome/Desktop/SekhVet Data/Database.sql", home) isEqualToString:@"Desktop Folder"], @"switch: Desktop");
        check([SekhmetOrdnerzugriffSchalter(@"/Testhome/Downloads/SekhVet Data/Database.sql", home) isEqualToString:@"Downloads Folder"], @"switch: Downloads");
        check([SekhmetOrdnerzugriffSchalter(@"/Volumes/USB-Disk/SekhVet Data/Database.sql", home) isEqualToString:@"Removable Volumes"], @"switch: external disk");
        check(SekhmetOrdnerzugriffSchalter(@"/Testhome/DocumentsOld/SekhVet Data/Database.sql", home) == nil, @"switch: DocumentsOld is not Documents");
        check(SekhmetOrdnerzugriffSchalter(@"/Testhome/SekhVet Data/Database.sql", home) == nil, @"switch: home folder itself -> none");

        [fm removeItemAtPath:base error:NULL];
        printf("ERGEBNIS %d/%d\n", ok, total);
        return ok == total ? 0 : 1;
    }
}
