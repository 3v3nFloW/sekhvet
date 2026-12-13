# SekhVet Diagnose ohne Bildschirm

Screenshots per ssh scheitern an TCC. Stattdessen:

1. SekhVet (Debug-Build, nur fuer lldb) starten und CT-Studie per XML-RPC (Port 8085, in den SekhVet-Prefs eingeschaltet) oeffnen: bash start-und-pruefen.sh
2. Fensterliste (Lage, Sichtbarkeit) ohne Screen-Recording: swift fensterliste.swift <pid>
3. View-Baum von Werkzeugleiste, DB- und Viewer-Fenster: lldb -p <pid> --batch -s toolbar-layout.lldb

lldb-Fallen: @import AppKit greift nicht, Struct-Literale (CGRect) und variadische Methoden scheitern -> nur po mit Casts und App-eigene Methoden rufen.
defaults-Falle: die CLI loest vet.kappa1.sekhvet.horos auf den alten Sandbox-Container auf; immer mit Pfad ~/Library/Preferences/vet.kappa1.sekhvet.horos.plist arbeiten.

Sauber beenden statt pkill (nur dann speichert AppKit den Fensterzustand):
  curl -s -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" --data "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params><param><value><struct></struct></value></param></params></methodCall>"
Fensterzustand unter macOS 26: ~/Library/Daemon\ Containers/<UUID>/Data/Library/Saved\ Application\ State/<UUID>.savedState/windows.plist (per UUID, nicht Bundle-ID).

## Testskripte der Pakete AT/AU/AV (15.09.2026)

Beide brauchen einen Bau **mit** Testhaken:
`xcodebuild … -xcconfig SekhVet/SekhVet-Testhaken.xcconfig` — danach ohne die xcconfig neu
bauen, bevor die App installiert oder weitergegeben wird.

- `double-mpr-zoom-test.sh <PatientID> <Ansicht 1..3>` — Paket AT/AV. Oeffnet die Studie,
  macht in jedem Viewer eine MPR auf (`SEKHVET_MPR_TEST=all`), klickt synthetisch doppelt in
  die genannte Ansicht des ersten MPR-Fensters und protokolliert je Fenster Zoomzustand,
  Ansichtshoehen, Fadenkreuz, vrView-Groesse, WL/WW und LOD — vor dem Klick, SOFORT danach und
  1,5 s spaeter. Ein `<-- ENTARTET (0 Pixel)` in der Ausgabe ist der Fehler aus Paket AV.
- `oeffnungsprotokoll-test.sh <Namensteil> [black]` — Paket AU/AV. Selbsttest der
  Kontrasterkennung, dann Protokollwahl, Kandidatenserien mit Suchtext/Fensterregel/Kontrast,
  Belegung je Position, Oeffnen, Lage und WL/WW der Viewer, schwarze Kacheln; mit `black` ein
  Testraster 2x2 mit unbesetzter Position in der Mitte. `SEKHVET_OPENING_TAKE_TEST=1` haengt
  ausserdem "Take from screen" auf ein Wegwerf-Protokoll an.

**Warum im Repo und nicht in /tmp:** die Skripte der Pakete AM/AN lagen in `/tmp` und waren
beim naechsten Zugriff weg.

## Testskripte der Pakete AX/AY (16.09.2026)

Beide brauchen ebenfalls den Bau **mit** Testhaken.

- `hp-dreh-test.sh <PatientID> <"Grad,mm,vN"> <Preset-Folge> [take]` — Paket AX. Oeffnet die
  Studie, macht in jedem Viewer eine MPR auf, dreht bei 12 s das Fadenkreuz in Ansicht N um die
  angegebenen Grad (`90,0,v0` = der gemeldete Handgriff vom 16.09.: Fenster 2 und 3 tauschen die
  Ebene), und schaltet ab 20 s alle 6 s die Presets der Folge (1 Head/Spine, 2 Hindlimbs,
  3 Forelimbs). Protokolliert je Fenster Buchstaben, Normale, Kamera und `<-- NaN`.
  Mit `take` wird bei 16 s "Take from screen" fuer das aktive Preset ausgefuehrt und die
  Test-Anordnung am Ende wieder geloescht.
  Grundbelegung (ohne eigene Anordnung): Ansicht 0 Normale x, Ansicht 1 z, Ansicht 2 y.
- `zweiebenen-test.sh <Namensteil> [links]` — Paket AY. Selbsttest (Kontrast + Zwei-Ebenen),
  Paarbildung, Oeffnen, Lage der Viewer (x-Koordinate). `links` schaltet fuer den Lauf
  "seitliche Aufnahme links" ein. Testpaare in der Test-Datenbank: Katzogramm, Abdomen,
  Thorax — bei allen dreien hat die SEITLICHE die kleinere Seriennummer,
  Horos allein wuerde sie also links haengen.

## Testskript Paket EE (21.10.2026)

Braucht den Bau **mit** Testhaken.

- `arbeitsplatz-e2e.sh` — Arbeitsplaetze (Viewer-Flaeche je Monitor-Kombination). Startet SekhVet
  fuenfmal und ersetzt die EDID von Bildschirm 1 (`SEKHVET_MONITORE_TEST`): A = DELL 27", B = 49",
  A, B, A. Prueft Uebernahme der alten Einstellung, neue Kombination = ganze Flaeche, Flaeche,
  "Screens used for viewers" und Lage des DB-Fensters je Arbeitsplatz, Einrasten und Pixel-Rechteck.
  Sichert die SekhVet-Prefs vorher und stellt sie danach byte-gleich wieder her (Pruefung am Ende).
  Unit-Test der Logik: `bash SekhVet/test/arbeitsplatz-test.sh` (27 Faelle).

## Testskript Paket EK (01.11.2026)

Braucht den Bau **mit** Testhaken in `build-test/` und zwei Bildschirme. Nicht an einem Rechner, an dem gearbeitet
wird, und nie neben einem laufenden SekhVet: `CFFIXED_USER_HOME` trennt `~/Documents`, aber nicht die Prefs.

- `virtueller-monitor.m` -- zweiter Bildschirm ohne Hardware (privates CoreGraphics-API, nur Diagnose). Ein Mac ohne
  Monitor braucht zwei Stueck, der erste ersetzt nur den Headless-Bildschirm: `virtueller-monitor 330 4711` und
  `virtueller-monitor 327 4712`. Er endet **nicht** mit dem Prozess, sondern bleibt bis zur naechsten Anmeldung
  online; zurueck zu einem `NSScreen` durch Spiegeln (`CGConfigureDisplayMirrorOfDisplay`). Solange zwei da sind,
  schlaegt `arbeitsplatz-e2e.sh` fehl, es erwartet genau einen.
- `monitor-auslassen-e2e.sh` -- "Don't use this screen": Popup, Sperre am letzten Bildschirm, Fenster und Viewer
  verlassen den Monitor, Werkzeugleiste folgt dem Viewer, Merken ueber den Neustart, Bildschirm mit Menueleiste
  ausgelassen. 26 Faelle, Positivkontrolle zuerst. Prefs werden gesichert und byte-gleich zurueckgestellt.

## Testskript Paket EH (23.10.2026)

Braucht den Bau **mit** Testhaken in `build-test/` (`~/Projects/horos-vet-bau-test.sh`; `build/` mit dem
Release bleibt dabei unberuehrt).

- `layout-sync-e2e.sh <PatientID>` — Ansichtsgroessen zwischen zwei MPR-Fenstern. Oeffnet die Studie, macht in
  jedem Viewer eine MPR auf, schaltet den Gleichlauf ein und zieht die Teiler mit echten Mausereignissen
  (NSSplitView-Tracking): A waagrecht → B folgt; B senkrecht → A folgt; Doppelklick-Zoom in A → B bleibt;
  Teiler in B waehrend A gezoomt → A bleibt; Zoom zurueck → A uebernimmt den Stand aus B; Schalter aus → B bleibt.
  Erwartet `ERGEBNIS 6/6`, kein `ENTARTET`, kein `ZIEHEN GRIFF NICHT`. Testpatient: eine CT-Studie mit zwei Volumenserien aus der eigenen Datenbank.

## Testskript Paket EJ (30.10.2026)

Braucht den Bau **mit** Testhaken.

- `import-dialog-e2e.sh` — Import-Dialog fuer Bilder und PDFs (`SEKHVET_IMPORT_UI_TEST`). Spielt durch: keine Markierung,
  "New patient" nur mit Name, Name fehlt, Drop auf eine Studienzeile, kompakte Ansicht, Wechsel hin und zurueck, Esc,
  kaputte Datei, JPG+PDF mit Return, "New patient" danach (Felder leer), "More details…". Loescht die Testbilder am Ende. Schreibt nach jedem Schritt eine Protokollzeile
  und den Fensterinhalt als PNG nach `~/Projects/sekhvet-import-ui/`, denn `screencapture` scheitert per ssh an TCC.

## Testskript Paket EL (03.11.2026)

Braucht den Bau **mit** Testhaken.

- `versatz-sync-e2e.sh <PatientID>` — MPR-Sync mit Versatz (Option-Klick auf MPR-Sync). Braucht eine
  Studie mit zwei Volumenserien desselben Frame of Reference (Studio: Wirbelsaeule nativ + KM). Zwoelf
  Schritte: absolut, aus, A verdreht/verschoben, Option-Klick (nichts springt), Scrollen/Drehen/Zoomen in
  beiden Richtungen, Kopplungsprobe, Preset-Wechsel (Merkstand neu), aus, wieder absolut. Gemessen wird die
  Beziehung der Lagen in mm und Grad. Erwartet `ERGEBNIS 12/12` und `Prefs byte-gleich zur Sicherung`
  (Prefs werden gesichert und ueber cfprefsd zurueckgespielt).
## Testskript Paket EZ (12.11.2026)

Braucht den Bau **mit** Testhaken.

- `versatz-sync-2d-e2e.sh <PatientID> "<Serie A>:<Serie B>" [knockout]` — 2D-Sync mit Versatz (Option-Klick auf Sync)
  zwischen zwei 2D-Fenstern derselben Studie. Zwoelf Schritte: absolut, aus, B allein ~20 mm verschoben, Option-Klick
  (nichts springt, Knopf "Offset Sync"), A ~15 mm weiter, Mausrad, B ~25 mm, Rueckweg, Option-Klick bei laufendem Versatz,
  aus, wieder absolut, setSyncro (Hanging Protocol) beendet den Versatz. Gemessen in mm (sliceLocation). Ist Serie B nicht
  angezeigt, laedt der Haken sie in ein anderes Fenster. Studio: `<PatientID> "nativ:KM"` (0,6/0,6 mm) und `178 "WT nativ:WT KM"`
  (0,5/0,8 mm, prueft mm statt Bildzahl). Erwartet `ERGEBNIS 12/12` und `Prefs byte-gleich`; mit `knockout` muessen die
  Schritte 5-8 rot werden (12.11.: 8/12). Headless wird das Fenster nicht Hauptfenster; der Haken leert dann den Merker des
  vordersten Fensters wie `windowDidBecomeMain:` und schreibt das ins Protokoll.

## Testskript Paket EM (04.11.2026)

Braucht den Bau **mit** Testhaken.

- `handbuch-e2e.sh` — Handbuecher als PDF im Programmpaket: Eintraege im Menue Help (mit `NSApp helpMenu`) und
  Vet Tools, Aktion ueber die Responder-Kette bei AppController, die schreibgeschuetzte Kopie (Modus 444, Kopf
  `%PDF-`), die statt der Datei im Paket geoeffnet wird. Vorschau startet nicht. Prefs werden zurueckgespielt.
- Die PDFs macht `docs/build-pdf.sh` (pandoc + Chrome oder Playwrights chrome-headless-shell), im Bau die Phase
  "SekhVet Manuals" mit Cache in `DERIVED_FILE_DIR`. Passen die PDFs nicht zur Pruefsumme von docs/, bricht der Bau ab.

## Testskript Paket EN (06.11.2026)

Braucht den Bau **mit** Testhaken.

- `hp-schief-e2e.sh <PatientID A> <PatientID B> [Drehungen] [DICOM-Ordner A] [DICOM-Ordner B]` — Hanging Protocol mit
  schiefem Fadenkreuz. Lauf 1: Studie A, MPR, Fadenkreuz drehen (Vorgabe `35,0,v0;20,0,v2`, doppelt schief), Take from
  screen, Protokoll weg (Positivkontrolle: gerade) und zurueck -> dieselben Kameras. Lauf 2: Neustart, Studie B geht mit
  denselben Kamerarichtungen auf und bleibt nach Protokollwahl + Kopplungsprobe stehen. Auswertung
  `hp-schief-auswertung.py`, erwartet `ERGEBNIS 7/7` und `Prefs byte-gleich`. Fehlt eine Studie, wird der Ordner ueber
  INCOMING.noindex eingelesen. Studio 06.11.2026: zwei Pferde-CTs (Zehe, Karpus; beide FFS; PatientIDs nur am Studio, siehe Memory-Karte).
## Testskript Paket EO (06.11.2026)

Braucht den Bau **mit** Testhaken.

- `iconset-e2e.sh <PatientID>` — Bilder der Werkzeugleisten Kleintier/Pferd (Vet Tools › Display › Toolbar pictures).
  Oeffnet die Studie, bei 70 s vergleicht `SEKHVET_ICONSET_TEST` jedes der 15 benannten Bilder pixelweise mit der
  Kleintier- und der Pferdedatei, schaltet auf Pferd und zurueck und zeichnet je Schritt die Fenster samt dem
  Werkzeugleisten-Panel (ToolbarPanel, unsichtbar solange die App nicht vorne ist) nach `~/Projects/sekhvet-iconset-test/`.
  Erwartet `1-start: … small animal 15`, `2-equine: equine 15`, `3-small: small animal 15`, `Prefs byte-gleich`.
- Quellen der Pferdebilder: `~/Projects/sekhvet-pferde/` am Studio (Volumen, Skripte `bin/make.py`, `run2.py`, `run3d.py`,
  `endo2.py`, `final1.py`..`final4.py`; Auswahl 06.11.2026). Die TIFs haben 1x + 2x wie die Kleintierbilder
  (`tiffutil -cathidpicheck`).
## Testskript Paket EP (06.11.2026)

Braucht den Bau **mit** Testhaken.

- `toolbar-more-e2e.sh <PatientID>` — Knopf **More** (verdeckte Knoepfe als Streifen unter der Leiste). MPR-Fenster auf
  640 pt: More an Index 0, Streifen direkt unter der Leiste mit allen geliehenen Ansichten, Esc schliesst, wieder breit =
  alle Ansichten zurueck in der Leiste, Klick ins Bild schliesst; dann dasselbe im ToolbarPanel des 2D-Viewers (700 pt).
  Erwartet Schritte 1-8 ohne `NEIN`/`NOCH OFFEN`, `Prefs byte-gleich`. PNGs in `~/Projects/sekhvet-toolbar-more-test/`.
## Testskript Paket EQ (06.11.2026)

Braucht den Bau **mit** Testhaken.

- `vorlagen-e2e.sh` — Befundvorlagen aus Horos/OsiriX (`SEKHVET_TEMPLATE_IMPORT_TEST`). Legt Quelle und Ziel in
  `~/Projects/sekhvet-vorlagen-test` an (danach geloescht): ergaenzen (Pages-Paket neu, gleichnamige Pages-Vorlage als
  "(from Horos)", Word neu, HTML/RTF bleiben), nochmals (nichts doppelt), Overwrite (HTML/RTF ersetzt, alte in der
  Sicherung, Pages-Standard bleibt), Quelle fehlt, Datenordner der Quelle (5 Faelle inkl. eigener Ort und OsiriX).
  Erwartet `ERGEBNIS 5/5`, `Prefs byte-gleich`; zeichnet den Dialog nach `~/Projects/sekhvet-import-dialog-eq.png`.
## Testskripte Paket ER (06.11.2026)

Brauchen den Bau **mit** Testhaken.

- `archiv-e2e.sh <DICOM-Serie fuer Testdaten> <horos_export.py> [<fremder Datenordner>]` — Archiv-Export. Erzeugt mit
  `archiv-testdaten.py` (pydicom, `PY=`) drei Studien "Archiv^Test A/B/C" (2001-02-03; B mit Umlaut-Serie; bei C fehlt
  nach dem Import eine Datei), Vergleich mit `horos_export.py --probe`, dann `SEKHVET_ARCHIVE_TEST`: Export, Nachlesen,
  zweiter Lauf (alles uebersprungen), Loeschen (nur A und B; C = Positivkontrolle), fremde Datenbank nur lesen, C wieder
  weg. Auswertung `archiv-auswertung.py`, erwartet `ERGEBNIS 16/16`, `Prefs byte-gleich`; zeichnet das Fenster nach
  `~/Projects/sekhvet-archiv-fenster.png`. Hinweis Testdaten: Horos nimmt das Datum aus der Aufnahme (AcquisitionDate) und
  den Seriennamen aus ProtocolName.
- `zip64-e2e.sh` — der eigene ZIP-Schreiber: 3 x 2,1 GB + 4,4 GB (Kopf-Positionen > 4 GB, Datei > 4 GB), UTF-8-Namen,
  fehlende Quelle, Deflate; geprueft mit unzip -t und Python zipfile. Schreibt ~11 GB nach $TMPDIR (danach geloescht).
  Erwartet `ERGEBNIS 4/4`.
