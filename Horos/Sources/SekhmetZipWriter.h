// Teil des SekhVet-Forks von Horos, LGPL-3.0.
// SekhVet Paket ER (06.11.2026): eigener ZIP-Schreiber (UTF-8-Namen, Zip64, ungepackt oder Deflate), Implementierung in
// SekhmetArchivExport.m. Seit Paket FI (19.11.2026) im eigenen Header, weil auch Teaching Cases ihn nutzt.

#import <Foundation/Foundation.h>

@interface SekhmetZipWriter : NSObject
{
    NSFileHandle *fh;
    NSMutableData *central;
    uint64_t offset, count;
    BOOL useDeflate;
}
- (id) initWithPath:(NSString*) path deflate:(BOOL) d;
// 1 = geschrieben, 0 = Quelle fehlt (uebersprungen, nichts geschrieben), -1 = Fehler (Archiv unbrauchbar), -2 = abgebrochen
- (int) addFile:(NSString*) src name:(NSString*) name cancel:(BOOL*) cancel;
- (BOOL) finish;
@end
