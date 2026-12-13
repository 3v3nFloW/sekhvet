// SekhVet Paket DZ: unit test of the settings groups (SekhmetEinstellungen.m, logic part above SEKHVET_LOGIC_TEST).
// Call from the repository root: bash SekhVet/test/einstellungen-test.sh
#import "SekhmetEinstellungen.h"

static int pass = 0, fail = 0;
static void check( NSString *n, BOOL c, id d)
{
    if( c) { pass++; printf( "  ✅ %s\n", n.UTF8String); }
    else { fail++; printf( "  ❌ %s  %s\n", n.UTF8String, [[d description] UTF8String]); }
}

int main( void)
{
    @autoreleasepool
    {
        Class E = [SekhmetEinstellungen class];
        printf( "[Gruppen und Sperrliste]\n");
        check( @"Oeffnungsprotokolle -> opening", [[E gruppeFuerSchluessel: @"SekhmetOpeningProtocols"] isEqualToString: @"opening"], nil);
        check( @"Hanging-Regeln per Praefix", [[E gruppeFuerSchluessel: @"SekhmetVetRules2_7"] isEqualToString: @"hanging"], nil);
        check( @"MPR-Achsenfarbe per Praefix", [[E gruppeFuerSchluessel: @"MPR_AXIS_1_RED"] isEqualToString: @"display"], nil);
        check( @"WLWW3 -> window", [[E gruppeFuerSchluessel: @"WLWW3"] isEqualToString: @"window"], nil);
        check( @"SERVERS -> network", [[E gruppeFuerSchluessel: @"SERVERS"] isEqualToString: @"network"], nil);
        for( NSString *k in @[ @"STORESCP", @"AETITLE", @"AEPORT", @"publishDICOMBonjour", @"DATABASELOCATION", @"localDatabasePaths", @"SekhmetScreenAreas",
                               @"NSWindow Frame QR", @"SekhVetInstallUUID", @"SekhmetDICOMwebAutoRetrieve", @"AUTOROUTINGACTIVATED", @"RoutingRules",
                               @"WebPortalUsers", @"PluginsPath", @"SekhmetPracticeSettingsFolder", @"SekhmetSettingsBackupBuild", @"SomePassword"])
            check( [NSString stringWithFormat: @"%@ gesperrt, keine Gruppe", k], [E istGesperrt: k] && [E gruppeFuerSchluessel: k] == nil, nil);
        check( @"unbekannter Schluessel -> keine Gruppe", [E gruppeFuerSchluessel: @"irgendwas"] == nil, nil);

        printf( "[Bereinigen]\n");
        NSArray *knoten = [E bereinigt: @[ @{ @"name": @"Web", @"url": @"https://x", @"user": @"u", @"password": @"geheim", @"Passwort": @"g2", @"token": @"t", @"sub": @{ @"clientSecret": @"s", @"ok": @1}}]];
        NSDictionary *k0 = knoten[ 0];
        check( @"password/Passwort/token/secret entfernt, Rest bleibt", k0[ @"password"] == nil && k0[ @"Passwort"] == nil && k0[ @"token"] == nil && k0[ @"sub"][ @"clientSecret"] == nil && [k0[ @"sub"][ @"ok"] isEqual: @1] && [k0[ @"user"] isEqual: @"u"], k0);

        printf( "[Export und Uebernahme]\n");
        NSDictionary *domain = @{ @"SekhmetOpeningProtocols": @[ @{ @"name": @"CT spine"}], @"SekhmetOpeningEnabled": @YES, @"STORESCP": @YES, @"AETITLE": @"MAC1",
                                  @"SekhmetVetRules2_1": @{ @"a": @1}, @"SekhmetDICOMwebNodes": @[ @{ @"name": @"Web", @"password": @"geheim"}], @"irgendwas": @3};
        NSDictionary *werte = [E gruppenAus: domain gruppen: @[ @"opening", @"hanging", @"network"]];
        check( @"Export: nur Gruppenschluessel", [werte[ @"opening"] count] == 2 && [werte[ @"hanging"] count] == 1 && werte[ @"window"] == nil, werte);
        check( @"Export: kein Passwort im Netzwerk-Knoten", werte[ @"network"][ @"SekhmetDICOMwebNodes"][ 0][ @"password"] == nil && [werte[ @"network"][ @"SekhmetDICOMwebNodes"][ 0][ @"name"] isEqual: @"Web"], werte[ @"network"]);
        NSDictionary *ziel = @{ @"SekhmetOpeningProtocols": @[ @{ @"name": @"eigen"}], @"SekhmetOpeningSmallMax": @4, @"STORESCP": @NO, @"SekhmetVetRules2_9": @{ @"b": @2}, @"FONTSIZE": @14};
        NSDictionary *neu = [E domain: ziel nachUebernahmeVon: werte gruppen: @[ @"opening"]];
        check( @"Uebernahme ersetzt die Gruppe als Ganzes", [neu[ @"SekhmetOpeningProtocols"] isEqual: domain[ @"SekhmetOpeningProtocols"]] && neu[ @"SekhmetOpeningSmallMax"] == nil && [neu[ @"SekhmetOpeningEnabled"] isEqual: @YES], neu);
        check( @"Uebernahme laesst andere Gruppen und Gesperrtes stehen", [neu[ @"STORESCP"] isEqual: @NO] && [neu[ @"SekhmetVetRules2_9"] isEqual: @{ @"b": @2}] && [neu[ @"FONTSIZE"] isEqual: @14] && neu[ @"AETITLE"] == nil, neu);
        NSDictionary *neu2 = [E domain: ziel nachUebernahmeVon: werte gruppen: @[ @"hanging"]];
        check( @"Praefix-Gruppe: alte Regeln weg, neue da", neu2[ @"SekhmetVetRules2_9"] == nil && [neu2[ @"SekhmetVetRules2_1"] isEqual: @{ @"a": @1}], neu2);
        NSDictionary *boese = @{ @"opening": @{ @"STORESCP": @YES, @"SekhmetOpeningEnabled": @NO}};
        NSDictionary *neu3 = [E domain: ziel nachUebernahmeVon: boese gruppen: @[ @"opening"]];
        check( @"fremder Schluessel in einer Gruppe wird nicht uebernommen", [neu3[ @"STORESCP"] isEqual: @NO] && [neu3[ @"SekhmetOpeningEnabled"] isEqual: @NO], neu3);

        printf( "[Datei pruefen]\n");
        NSDictionary *datei = [E dateiInhaltAus: werte build: 183 version: @"1.1" rechner: @"Mac A"];
        NSString *f = nil;
        NSDictionary *g = [E gepruefterDateiInhalt: datei fehler: &f];
        check( @"eigene Datei ist gueltig", g != nil && [g[ @"Build"] isEqual: @183] && [g[ @"Groups"] count] == 3, f);
        NSMutableDictionary *manip = [NSMutableDictionary dictionaryWithDictionary: datei];
        manip[ @"Groups"] = @{ @"opening": @{ @"SekhmetOpeningEnabled": @YES, @"AETITLE": @"BOESE"}, @"evil": @{ @"x": @1}, @"window": @"keinDict"};
        g = [E gepruefterDateiInhalt: manip fehler: &f];
        check( @"manipulierte Datei: gesperrter Schluessel, fremde Gruppe, falscher Typ verworfen", [g[ @"Groups"][ @"opening"] count] == 1 && g[ @"Groups"][ @"evil"] == nil && g[ @"Groups"][ @"window"] == nil, g);
        check( @"keine Einstellungsdatei -> Fehler", [E gepruefterDateiInhalt: @[ @1] fehler: &f] == nil && f.length, f);
        check( @"neueres Format -> Fehler", [E gepruefterDateiInhalt: @{ @"SekhVetSettings": @2, @"Groups": @{}} fehler: &f] == nil, f);

        printf( "[Zusammenfassung]\n");
        NSString *z = [E zusammenfassungVon: @{ @"SekhmetOpeningProtocols": @[ @{ @"name": @"CT Kopf"}, @{ @"name": @"CT"}]}
                                        nach: @{ @"SekhmetOpeningProtocols": @[ @{ @"name": @"CT head"}, @{ @"name": @"CT spine"}, @{ @"name": @"CT"}]} gruppe: @"opening"];
        check( @"Namen: neu und entfernt", [z rangeOfString: @"2 → 3"].location != NSNotFound && [z rangeOfString: @"new: CT head, CT spine"].location != NSNotFound && [z rangeOfString: @"removed: CT Kopf"].location != NSNotFound, z);
        check( @"keine Aenderung -> nil", [E zusammenfassungVon: @{ @"FONTSIZE": @12} nach: @{ @"FONTSIZE": @12} gruppe: @"display"] == nil, nil);
        z = [E zusammenfassungVon: @{ @"FONTSIZE": @12, @"ROIThickness": @2} nach: @{ @"FONTSIZE": @14} gruppe: @"display"];
        check( @"einfache Werte gezaehlt", [z isEqualToString: @"2 settings change"], z);
        check( @"Vorgabe-Versionen fuer alle Gruppen", [[E vorgabeVersionen] count] == [[E gruppen] count], [E vorgabeVersionen]);

        // ---------------- SekhVet Paket GE: clinic profile ----------------
        printf( "[GE Gruppe Praxen]\n");
        check( @"Praxen -> reports", [[E gruppeFuerSchluessel: @"SekhmetReportSendPractices"] isEqualToString: @"reports"], nil);
        check( @"Versand-Einstellungen -> reports", [[E gruppeFuerSchluessel: @"SekhmetReportSendSettings"] isEqualToString: @"reports"], nil);
        for( NSString *k in @[ @"SekhmetClinicRevision", @"SekhmetClinicManaged", @"SekhmetReportSendLearned", @"httpXMLRPCServer", @"httpWebServer", @"bonjourSharing"])
            check( [NSString stringWithFormat: @"%@ reist nie mit", k], [E gruppeFuerSchluessel: k] == nil, nil);
        NSDictionary *mitBasis = @{ @"SekhmetReportSendSettings": @{ @"baseFolder": @"/Volumes/x/Reports", @"mailApp": @"com.apple.mail"}, @"SekhmetReportSendPractices": @[ @{ @"name": @"P1", @"email": @"a@b.c"}]};
        NSDictionary *ex = [E gruppenAus: mitBasis gruppen: @[ @"reports"]];
        check( @"Export: baseFolder bleibt auf dem Rechner", ex[ @"reports"][ @"SekhmetReportSendSettings"][ @"baseFolder"] == nil && [ex[ @"reports"][ @"SekhmetReportSendSettings"][ @"mailApp"] isEqual: @"com.apple.mail"], ex);
        NSDictionary *nachImport = [E domain: mitBasis nachUebernahmeVon: @{ @"reports": @{ @"SekhmetReportSendSettings": @{ @"baseFolder": @"/fremd", @"mailApp": @""}}} gruppen: @[ @"reports"]];
        check( @"Import: eigener baseFolder bleibt, fremder kommt nicht", [nachImport[ @"SekhmetReportSendSettings"][ @"baseFolder"] isEqual: @"/Volumes/x/Reports"] && [nachImport[ @"SekhmetReportSendSettings"][ @"mailApp"] isEqual: @""], nachImport);

        printf( "[GE verwaltete Eintraege]\n");
        NSArray *eigen = @[ @{ @"Description": @"PACS Main", @"Address": @"10.20.0.10"}, @{ @"Description": @"My Horos", @"Address": @"10.0.0.5"},
                            @{ @"Description": @"Old clinic", @"Address": @"10.0.0.9"}, @{ @"Address": @"ohne Namen"}];
        NSArray *klinik = @[ @{ @"Description": @"PACS Main", @"Address": @"10.20.0.11"}, @{ @"Description": @"Orthanc Main", @"Address": @"10.20.0.12", @"password": @"x"}];
        NSArray *l = [E liste: eigen mitKlinik: klinik vorherVerwaltet: @[ @"PACS Main", @"Old clinic"]];
        NSArray *namen = [l valueForKey: @"Description"];
        check( @"Klinik ersetzt gleichnamigen Knoten (neue Adresse)", [l[ 0][ @"Address"] isEqual: @"10.20.0.11"], l);
        check( @"neuer Klinik-Knoten dazu, ohne Passwort", [namen containsObject: @"Orthanc Main"] && l[ 1][ @"password"] == nil, l);
        check( @"eigener Knoten bleibt", [namen containsObject: @"My Horos"], namen);
        check( @"frueher verwalteter, jetzt fehlender Knoten weg", [namen containsObject: @"Old clinic"] == NO, namen);
        check( @"Eintrag ohne Namen bleibt", l.count == 4 && [[l lastObject][ @"Address"] isEqual: @"ohne Namen"], l);
        l = [E liste: eigen mitKlinik: klinik vorherVerwaltet: nil];
        check( @"nie verwaltet: gleichnamig ersetzt, Rest bleibt", l.count == 5 && [[l valueForKey: @"Description"] containsObject: @"Old clinic"], l);

        NSDictionary *vorDomain = @{ @"SERVERS": eigen, @"SekhmetDICOMwebSelectedNode": @"http://x|u", @"SekhmetDICOMwebInstitutionFilter": @YES,
                                     @"SekhmetOpeningProtocols": @[ @{ @"name": @"eigen"}], @"STORESCP": @YES, @"AETITLE": @"WS01",
                                     @"SekhmetReportSendSettings": @{ @"baseFolder": @"/lokal", @"mailApp": @"x"},
                                     @"SekhmetReportSendPractices": @[ @{ @"name": @"Own practice"}, @{ @"name": @"Practice A", @"email": @"alt@a.ch"}]};
        NSDictionary *profilWerte = @{ @"network": @{ @"SERVERS": klinik, @"SekhmetDICOMwebNodes": @[ @{ @"name": @"Orthanc Main web", @"url": @"http://10.20.0.12:8042/dicom-web"}]},
                                       @"opening": @{ @"SekhmetOpeningProtocols": @[ @{ @"name": @"Klinik CT"}]},
                                       @"reports": @{ @"SekhmetReportSendPractices": @[ @{ @"name": @"Practice A", @"email": @"neu@a.ch"}], @"SekhmetReportSendSettings": @{ @"mailApp": @"com.apple.mail", @"baseFolder": @"/fremd"}}};
        NSDictionary *nv = nil;
        NSDictionary *nach = [E domain: vorDomain nachKlinikProfil: profilWerte verwaltet: nil neuVerwaltet: &nv];
        check( @"Profil: SERVERS verwaltet (2 Klinik + 2 eigene + 1 ohne Namen)", [nach[ @"SERVERS"] count] == 5 && [nach[ @"SERVERS"][ 0][ @"Address"] isEqual: @"10.20.0.11"], nach[ @"SERVERS"]);
        check( @"Profil: DICOMweb-Knoten da", [nach[ @"SekhmetDICOMwebNodes"] count] == 1, nach[ @"SekhmetDICOMwebNodes"]);
        check( @"Profil: Auswahl/Filter unberuehrt", [nach[ @"SekhmetDICOMwebSelectedNode"] isEqual: @"http://x|u"] && [nach[ @"SekhmetDICOMwebInstitutionFilter"] isEqual: @YES], nach);
        check( @"Profil: andere Gruppe als Ganzes ersetzt", [nach[ @"SekhmetOpeningProtocols"] isEqual: @[ @{ @"name": @"Klinik CT"}]], nach[ @"SekhmetOpeningProtocols"]);
        check( @"Profil: Listener/AE unberuehrt", [nach[ @"STORESCP"] isEqual: @YES] && [nach[ @"AETITLE"] isEqual: @"WS01"], nach);
        check( @"Profil: Praxis-Mailadresse ersetzt, eigene Praxis bleibt", [nach[ @"SekhmetReportSendPractices"][ 0][ @"email"] isEqual: @"neu@a.ch"] && [nach[ @"SekhmetReportSendPractices"] count] == 2, nach[ @"SekhmetReportSendPractices"]);
        check( @"Profil: Versand-Einstellungen ersetzt, eigener baseFolder bleibt", [nach[ @"SekhmetReportSendSettings"][ @"baseFolder"] isEqual: @"/lokal"] && [nach[ @"SekhmetReportSendSettings"][ @"mailApp"] isEqual: @"com.apple.mail"], nach[ @"SekhmetReportSendSettings"]);
        check( @"Profil: verwaltete Namen gemerkt", [nv[ @"SERVERS"] isEqual: @[ @"PACS Main", @"Orthanc Main"]] && [nv[ @"SekhmetReportSendPractices"] isEqual: @[ @"Practice A"]], nv);
        NSDictionary *nach2 = [E domain: nach nachKlinikProfil: @{ @"network": @{ @"SERVERS": @[ @{ @"Description": @"Orthanc Main", @"Address": @"10.20.0.12"}]}} verwaltet: nv neuVerwaltet: NULL];
        check( @"naechste Revision ohne PACS Main: dieser verschwindet, eigene bleiben", [[nach2[ @"SERVERS"] valueForKey: @"Description"] containsObject: @"PACS Main"] == NO && [[nach2[ @"SERVERS"] valueForKey: @"Description"] containsObject: @"My Horos"], nach2[ @"SERVERS"]);
        check( @"naechste Revision ohne DICOMweb-Liste: Klinik hat keine mehr", nach2[ @"SekhmetDICOMwebNodes"] == nil, nach2[ @"SekhmetDICOMwebNodes"]);

        printf( "[GE Signatur — Dateien vom echten Skript]\n");
        NSString *fx = [[[NSProcessInfo processInfo] environment] objectForKey: @"GE_FIXTURES"];
        NSString *pubB64 = [[[NSProcessInfo processInfo] environment] objectForKey: @"GE_PUB"];
        NSData *pub = pubB64 ? [[[NSData alloc] initWithBase64EncodedString: pubB64 options: 0] autorelease] : nil;
        check( @"Fixtures vorhanden", fx.length && pub.length == 65, fx);
        NSData *(^lies)(NSString*) = ^( NSString *n) { return [NSData dataWithContentsOfFile: [fx stringByAppendingPathComponent: n]]; };
        NSString *fe = nil;
        NSDictionary *ok5 = [E gepruefteKlinikDatei: lies( @"ok-r5.sekhvet-clinic") schluessel: pub klinik: @"Example Clinic" mindestRevision: 0 fehler: &fe];
        check( @"gueltig: angenommen, Revision 5", [ok5[ @"Revision"] isEqual: @5] && [ok5[ @"Clinic"] isEqual: @"Example Clinic"], fe);
        check( @"gueltig: Gruppen geprueft, gesperrte Schluessel raus", ok5[ @"Groups"][ @"network"][ @"SERVERS"] && ok5[ @"Groups"][ @"network"][ @"httpXMLRPCServer"] == nil && ok5[ @"Groups"][ @"network"][ @"AETITLE"] == nil, ok5[ @"Groups"]);
        fe = nil;
        check( @"gleiche Revision abgelehnt", [E gepruefteKlinikDatei: lies( @"ok-r5.sekhvet-clinic") schluessel: pub klinik: @"Example Clinic" mindestRevision: 5 fehler: &fe] == nil && [fe rangeOfString: @"revision"].location != NSNotFound, fe);
        fe = nil;
        check( @"aeltere Revision abgelehnt", [E gepruefteKlinikDatei: lies( @"ok-r5.sekhvet-clinic") schluessel: pub klinik: @"Example Clinic" mindestRevision: 7 fehler: &fe] == nil, fe);
        fe = nil;
        check( @"veraenderte Nutzlast abgelehnt", [E gepruefteKlinikDatei: lies( @"manipuliert.sekhvet-clinic") schluessel: pub klinik: @"Example Clinic" mindestRevision: 0 fehler: &fe] == nil && [fe rangeOfString: @"signature"].location != NSNotFound, fe);
        fe = nil;
        check( @"fremder Schluessel abgelehnt", [E gepruefteKlinikDatei: lies( @"fremder-schluessel.sekhvet-clinic") schluessel: pub klinik: @"Example Clinic" mindestRevision: 0 fehler: &fe] == nil && [fe rangeOfString: @"signature"].location != NSNotFound, fe);
        fe = nil;
        check( @"andere Klinik abgelehnt", [E gepruefteKlinikDatei: lies( @"andere-klinik.sekhvet-clinic") schluessel: pub klinik: @"Example Clinic" mindestRevision: 0 fehler: &fe] == nil && [fe rangeOfString: @"Andere"].location != NSNotFound, fe);
        fe = nil;
        check( @"unsignierte Einstellungsdatei abgelehnt", [E gepruefteKlinikDatei: lies( @"unsigniert.sekhvet-settings") schluessel: pub klinik: @"Example Clinic" mindestRevision: 0 fehler: &fe] == nil, fe);
        fe = nil;
        check( @"abgeschnittene Datei abgelehnt", [E gepruefteKlinikDatei: [lies( @"ok-r5.sekhvet-clinic") subdataWithRange: NSMakeRange( 0, 40)] schluessel: pub klinik: @"Example Clinic" mindestRevision: 0 fehler: &fe] == nil, fe);
        fe = nil;
        NSMutableData *kaputterSchluessel = [[pub mutableCopy] autorelease];
        ((uint8_t*) kaputterSchluessel.mutableBytes)[ 0] = 0x03;
        check( @"ungueltiger Schluessel abgelehnt", [E gepruefteKlinikDatei: lies( @"ok-r5.sekhvet-clinic") schluessel: kaputterSchluessel klinik: @"Example Clinic" mindestRevision: 0 fehler: &fe] == nil, fe);
    }
    printf( "%s (%d)\n", fail ? "▸ ROT" : "▸ GRÜN", fail ? fail : pass);
    return fail ? 1 : 0;
}
