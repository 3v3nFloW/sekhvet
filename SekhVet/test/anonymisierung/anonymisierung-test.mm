// SekhVet Paket ES: Kommandozeilentest fuer SekhmetDeidentify.h ohne App.
// Aufruf: anonymisierung-test <Eingabeordner> <Ausgabeordner>  -> jede Datei wie im Dialog (Name/ID ersetzt) + Profil
#import <Foundation/Foundation.h>
#include <GDCM/gdcmReader.h>
#include <GDCM/gdcmWriter.h>
#include <GDCM/gdcmAnonymizer.h>
#include "SekhmetDeidentify.h"   // aus Horos/Sources
int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 3) { fprintf(stderr, "Aufruf: %s <ein> <aus>\n", argv[0]); return 2; }
        NSString *in = @(argv[1]), *out = @(argv[2]);
        [[NSFileManager defaultManager] createDirectoryAtPath:out withIntermediateDirectories:YES attributes:nil error:NULL];
        sekhvet_deid::Context c;
        const char salt[] = "testsalz-testsalz-testsalz-1234";
        c.salt = [NSData dataWithBytes:salt length:32];
        c.userTags = { gdcm::Tag(0x0010,0x0010), gdcm::Tag(0x0010,0x0020) };
        int n = 0, burned = 0, fail = 0;
        for (NSString *f in [[[NSFileManager defaultManager] contentsOfDirectoryAtPath:in error:NULL] sortedArrayUsingSelector:@selector(compare:)]) {
            if ([f hasPrefix:@"."]) continue;
            gdcm::Reader r; r.SetFileName([[in stringByAppendingPathComponent:f] fileSystemRepresentation]);
            if (!r.Read()) { fail++; continue; }
            gdcm::File &file = r.GetFile();
            sekhvet_deid::BeginFile(file, c);
            gdcm::Anonymizer anon; anon.SetFile(file);
            anon.Replace(gdcm::Tag(0x0010,0x0010), "ANONYMIZED");
            anon.Replace(gdcm::Tag(0x0010,0x0020), "ANON-1");
            sekhvet_deid::Result res = sekhvet_deid::Deidentify(file, c);
            if (res.mayHaveBurnedInText) burned++;
            gdcm::Writer w; w.SetFileName([[out stringByAppendingPathComponent:f] fileSystemRepresentation]); w.SetFile(file);
            if (!w.Write()) { fail++; continue; }
            n++;
        }
        printf("geschrieben %d, Fehler %d, Einbrenn-Verdacht %d\n", n, fail, burned);
        return fail ? 1 : 0;
    }
}
