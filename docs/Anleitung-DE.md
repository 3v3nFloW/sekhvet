<p><img src="sekhvet-wordmark.svg" alt="SekhVet" width="240"></p>

# SekhVet — Anleitung (Deutsch)

Version 1.2.1 · Stand 18.12.2026

> **SekhVet ist ein veterinärmedizinischer DICOM-Viewer und kein zertifiziertes Medizinprodukt.**
> Es ist weder FDA-cleared noch CE-gekennzeichnet und hat keine formale Validierung durchlaufen.
> Es ist ausschliesslich für Veterinärmedizin, Forschung und Lehre bestimmt und darf nicht für
> die Diagnose oder Behandlung von Menschen eingesetzt werden. Messwerkzeuge und
> Orientierungshilfen sind Hilfsmittel; Bildinterpretation und Diagnose bleiben in der
> Verantwortung der Tierärztin oder des Tierarztes. SekhVet wird ohne Gewährleistung
> bereitgestellt (GNU LGPL v3).

> **Version 1.2.1.** Neu: **Textstil** – Schrift, fett/kursiv/unterstrichen, Grösse und Farbe einer
> Textanmerkung über den Knopf **Aa** am Eingabefeld, SekhVet merkt sich die Wahl; **Pfeile behalten
> ihre Farbe** (beides 5.36); **Länge mit zwei Klicks** statt Ziehen, wahlweise (5.14); die
> **Datenbanksuche findet Besitzer und Tier**, also jeden Namensteil (5.19); die gewählte Studie bleibt
> **blau markiert**, auch wenn man in die Vorschau klickt (Abschnitt 4). Dazu: CT-Lungenkerne öffnen im
> Knochenfenster, ausser die Serie heisst Lunge (5.4); Videos der Klassen Video Photographic und Video
> Microscopic erscheinen als Serie (Abschnitt 3); sperrt macOS den Datenbankordner, sagt SekhVet das
> beim Start und führt zur richtigen Einstellung (Abschnitt 3). Das Menü **Vet Tools** ist in Gruppen
> geordnet, Seltenes liegt in Untermenüs (Abschnitt 4, Punkt 4). **Hell oder dunkel** umstellen:
> Abschnitt 4, Punkt 5.

> **Version 1.2.** Neu: **Befunde senden und ablegen** direkt aus SekhVet, mit dem Mailprogramm
> nach Wahl (5.30); **Befundvorlagen in Pages** füllen Patientenzeile, Untersuchung und bei MRT die
> **Sequenzliste** selbst aus, auf Wunsch mit einer **Vorlage je Praxis** (5.31); **Leistungen
> erfassen** mit Monatsliste für Excel und Numbers (5.32); **DICOM Export** mit eigenen Dateinamen in
> einen Ordner (5.33); **Lehrfälle** ablegen, durchsuchen und öffnen (5.34, 5.35); **Text direkt ins
> Bild** (5.36) und **Screenshots mit Messwerten** (5.37); ein **Klinik-Profil**, das alle Macs einer
> Klinik gleich einrichtet (5.26). Dazu die Patientensuche per DICOMweb (5.12), DICOM-Videos über das
> Netz und C-GET mit streng standardtreuen PACS (Abschnitt 3), das Einrasten der MPR-Fenster an den
> Bildschirmkanten (5.10) und 2D-Sync mit Versatz (⌥-Klick auf Sync). Sicherer: drei ungeschützte
> Server aus Horos sind stillgelegt, neue Plugins laden erst nach Rückfrage (Abschnitt 3). SekhVet ist
> ab 1.2 mit einer Developer ID signiert und von Apple notarisiert.

> **Version 1.1.3.** Neu: **Studien als ZIP archivieren** (5.28) und **Anonymisieren** nach DICOM
> PS3.15 Annex E (5.29); dazu „Don't use this screen“ je Monitor (5.14), MPR-Sync mit Versatz
> (5.10), schräge Ebenen im Hanging Protocol (5.2), Befundvorlagen beim Übernehmen der Einstellungen
> (5.27) und diese Anleitung als PDF im Help-Menü.

> **Version 1.1.** Seit 1.0 (Build 174) neu: eigene **Studien-Datenbanken** auf externen Platten
> samt Auswerfen aus SekhVet (5.25), **Overlay mit mehreren Kontrastphasen** und einfacherer
> Auswahl (5.20) und **Öffnungsprotokolle**, die arterielle, venöse und späte Phasen erkennen
> (5.3) sowie das **Sichern, Exportieren und Verteilen der Vet-Einstellungen** (5.26). SekhVet 1.0 war die erste reguläre Version nach der öffentlichen Beta (Builds 45–149).
> Der Horos-Kern und die Vet-Werkzeuge sind in einer Praxis täglich im Einsatz; was erst an
> wenigen Geräten geprüft ist, zählt Abschnitt 7 auf. Bitte melden Sie, was Ihnen auffällt
> (Abschnitt 5.15).

## 1. Was SekhVet ist

SekhVet ist ein Fork von Horos 4.0 (horosproject.org), das seinerseits auf OsiriX beruht.
Der Horos-Kern ist unverändert: Datenbank, 2D-Viewer, 3D-MPR, Volume Rendering, CPR,
Fusion, Subtraktion, Key Images, Export, DICOM-Netzwerk (C-STORE, C-FIND, C-MOVE, WADO-URI),
Plugins. Alles, was Sie in Horos kennen, funktioniert gleich.

Dazu kommt eine Schicht veterinärmedizinischer Funktionen, gesammelt im Menü **Vet Tools**,
plus eine Reihe von Bedienverbesserungen. Die Oberfläche von SekhVet ist Englisch.

Entwickelt und gepflegt von der Kappa1-VRS GmbH, Zürich. Lizenz GNU LGPL-3.0, Quellcode auf
GitHub. Horos wird seit 2025 kaum noch gepflegt; SekhVet ist ein eigenständiger Pflegefork,
kein Upstream-Beitrag.

## 2. Systemvoraussetzungen

| | |
|---|---|
| Mac | Apple Silicon (M1 oder neuer). Kein Intel-Build. |
| macOS | 12 Monterey oder neuer. Getestet unter macOS 26 Tahoe (täglich) und macOS 27 (Testinstallation, Double MPR mit grossem CT). |
| Bildschirm | Läuft auf jedem Bildschirm; die Funktion „Screen Area" ist für breite Monitore gedacht. |
| Netz | Für DICOMweb einen Server mit QIDO-RS/WADO-RS (z. B. Orthanc mit DICOMweb-Plugin). |

## 3. Installation

1. `SekhVet-<Version>-build<N>-macOS.dmg` von der Releases-Seite
   https://github.com/3v3nFloW/sekhvet/releases laden und öffnen. Die Zip-Datei auf derselben
   Seite enthält dieselbe App, für alle, die das lieber mögen.
2. Im geöffneten Fenster SekhVet auf den Ordner „Programme“ ziehen, danach das Laufwerk
   auswerfen. Liegt dort schon eine ältere SekhVet-Kopie: **zuerst beenden**, dann ersetzen. Laufen zwei Kopien mit
   eingeschaltetem DICOM-Listener gleichzeitig, meldet die zweite „DICOM Listener Error", weil der Empfangsport schon belegt ist.
3. **Gatekeeper:** SekhVet ist seit 1.2 mit der Developer ID der Kappa1-VRS GmbH signiert und
   von Apple notarisiert; macOS öffnet es beim ersten Start ohne Umweg (nur die übliche Frage, ob
   ein aus dem Internet geladenes Programm geöffnet werden soll). *Bis 1.1.3 war SekhVet nur ad hoc
   signiert und brauchte „Trotzdem öffnen“ oder `xattr`.* Wer von einer älteren Version kommt:
   Weil sich die Signatur geändert hat, fragt macOS einmal neu nach den Freigaben (Ordner
   „Dokumente“, lokales Netzwerk) und beim ersten Zugriff auf gespeicherte Passwörter nach dem
   Schlüsselbund („Immer erlauben“).
4. Beim ersten Zugriff auf den Ordner „Dokumente" fragt macOS nach Erlaubnis. „Erlauben" klicken,
   sonst bleibt das Fenster leer.
5. **Beim ersten Start** zeigt SekhVet einmalig den Hinweis, dass es kein zertifiziertes
   Medizinprodukt ist. „I understand" bestätigt ihn, „Quit" beendet das Programm. Der Hinweis
   kommt erst wieder, wenn sich sein Wortlaut ändert. Direkt danach fragt SekhVet einmal, ob es
   täglich auf GitHub nach Updates sehen darf („SekhVet can check GitHub once a day …“):
   **Check for Updates** oder **Don't Check**; umschaltbar später unter Preferences › General.
6. Prüfsumme (optional): `shasum -a 256 SekhVet-<Version>-build<N>-macOS.dmg` (oder die Zip)
   muss mit dem Wert auf der Releases-Seite übereinstimmen.

**SekhVet neben Horos oder OsiriX:** SekhVet hat eine eigene Datenbank
(`~/Documents/SekhVet Data`), eigene Einstellungen und einen eigenen Plugin-Ordner
(`~/Library/Application Support/SekhVet/Plugins`). Horos und OsiriX
bleiben unberührt und können parallel installiert bleiben. Links mit `sekhvet://` öffnen
SekhVet, führen aber keinen Befehl aus *(seit 1.2; vorher nur mit eingeschaltetem XML-RPC-Server)*;
`horos://` bleibt bei Horos.

**Geerbte Server stillgelegt** *(seit 1.2)*: Den HTTP-XML-RPC-Server (Fernsteuerung, Port 8080),
das Web-Portal (Port 3333) und die Bonjour-Datenbankfreigabe („Activate database sharing“,
Port 8780) gibt es in SekhVet nicht mehr. Sie stammen aus Horos und hatten keinen ausreichenden
Schutz: keine Anmeldung, ein Löschbefehl für die ganze Datenbank, ein Passwort, das nicht geprüft
wurde. Ihre Schalter und der Reiter „Web Server“ sind ausgeblendet; war einer in einer älteren
Version eingeschaltet, schaltet SekhVet ihn beim Start aus. Unverändert bleiben der DICOM-Listener,
das Senden und das Finden anderer DICOM-Knoten per Bonjour. Ein Abruf per C-MOVE geht nur noch an
Knoten, die unter **Preferences › Locations** eingetragen sind, nicht mehr an Knoten, die sich
selbst per Bonjour angekündigt haben. Den Suchtext der Datenbanksuche, die Dateinamen von Berichten und die Patienten-ID im
DICOMweb-Fenster schreibt SekhVet nicht mehr ins macOS-Systemlog, und Zwischendateien mit Patientendaten (SR-Ansicht, Bericht-Zip,
entpackte Zips) liegen im privaten Temp-Ordner des Benutzers statt im für alle lesbaren `/tmp`.

**Plugins: Rückfrage bei neuen und veränderten Plugins** *(seit 1.2)*: SekhVet bleibt offen für
Horos-Plugins, auch für eigene und unsignierte. Ein Plugin läuft aber mit denselben Rechten wie
SekhVet und kann alle Studien lesen und ändern. Darum lädt SekhVet kein Plugin mehr unbemerkt:
Liegt beim Start ein neues Plugin im Plugin-Ordner, oder hat sich ein bekanntes seit der letzten
Freigabe verändert, fragt SekhVet nach, mit Ordner und Signatur. **Load** gibt dieses Plugin auf
diesem Mac frei. **Don't Load** verschiebt es nach „Plugins Disabled“; im Plugin Manager lässt es
sich wieder einschalten, und das gilt dann als Freigabe. Keine Rückfrage gibt es für Plugins,
die beim ersten Start mit 1.2 schon installiert sind, und für Plugins, die Sie per Doppelklick
installieren und bestätigen. Die Freigaben gelten pro Mac
und werden beim Einstellungs-Import nicht übernommen.

**Netz: der DICOM-Listener ist ab Werk aus.** Eine frische Installation empfängt nichts, meldet
sich nicht per Bonjour und beantwortet weder C-FIND noch C-GET; ihre Kennung im Netz ist eine
Zufalls-UUID. Senden an andere Knoten geht sofort, DICOMweb (5.12) ebenfalls. Für den Empfang:
**Preferences › Listener**, Listener einschalten, Port (Vorschlag 11113; Horos: 11112, damit
beide gleichzeitig laufen können) und AE-Titel setzen, dann SekhVet neu starten. Ohne Listener
gibt es kein klassisches Query/Retrieve (die Abfrage meldet das). „Reset preferences“ schaltet
den Listener wieder aus. SekhVet prüft keine Plugin-Updates; der Web-Reiter des Plugin-Managers
ist leer.

**DICOM-Videos** (z. B. Endoskopie; MPEG-2, MPEG-4 AVC/H.264, HEVC) empfängt und sendet SekhVet
unverändert im Original, unabhängig von der eingestellten Kompression *(seit 1.2; vorher nur MPEG-2,
empfangene HEVC-Videos gingen still verloren)*. Anzeigen kann SekhVet davon nur MPEG-2 (über VLC);
H.264- und HEVC-Videos bleiben im Viewer schwarz. Nimmt die Gegenstelle ein Videoformat nicht an, lässt
SekhVet nur diesen Clip aus, sendet alles andere und meldet es. **Abholen** einer Studie mit Clips aus einem PACS
(C-MOVE oder C-GET) bringt die Clips mit *(seit 1.2; vorher scheiterte C-GET einer solchen Studie ganz)*.
**Holt** ein anderer Rechner (ein PACS,
ein Kollege) eine Studie bei SekhVet ab (C-MOVE/C-GET), kommen die Clips noch nicht mit; dann die Studie
von SekhVet aus senden *(Abholen mit Clips ist für 1.3 geplant)*. *Seit 1.2.1* erscheinen auch Videos der
Klassen **Video Photographic** und **Video Microscopic** (z. B. aus Modalizer+) als Serie mit
Vorschaubild, wie Endoskopie-Videos; vorher waren sie gespeichert, aber unsichtbar. Fürs Abspielen gilt
dasselbe wie oben.

**Abholen per C-GET bei streng standardtreuen PACS** *(seit 1.2)*: SekhVet meldet beim C-GET jetzt an, dass es
die Bilder selbst entgegennimmt (SCP-Rollenauswahl), wie es der DICOM-Standard verlangt. Vorher kam von PACS,
die das genau nehmen (z. B. dcm4chee), per C-GET kein einziges Bild an; C-MOVE und DICOMweb waren nicht betroffen.

**Updates:** SekhVet kann einmal täglich auf GitHub nach einer neuen Version sehen (Frage beim
ersten Start, umschaltbar unter Preferences › General). Geprüft wird höchstens alle 24 Stunden,
etwa 15 Sekunden nach dem Start, und nur gegen reguläre Releases. Gibt es eine neuere Version,
zeigt ein Dialog die Release Notes an und bietet **Download** (öffnet die DMG-Adresse im
Browser), **Release Notes**, **Later** und das Häkchen **Skip this version**. SekhVet installiert
nichts selbst: das DMG lädt und installiert man von Hand, ein neuer Build wird einfach über den
alten kopiert (vorher beenden); Datenbank und Einstellungen bleiben erhalten. **SekhVet ›
Check for Updates** prüft sofort und meldet „up-to-date (build N)“ oder „No Internet
connection“. Verglichen wird die Build-Nummer, wenn das Disk-Image eine trägt, sonst die Version
(Tag `v1.2` gegen die Version unter **About SekhVet**); nur wenn beides fehlt, sagt SekhVet, dass
es den Stand nicht vergleichen kann, und bietet **Open Releases Page** an.

**Datenbank-Index:** Lässt sich der Index beim Start nicht öffnen, bietet der Dialog **Try
Again**, **Reveal in Finder**, **Reset SQL Index…** und **Quit SekhVet**; vor einem Neuaufbau
wird der alte Index immer gesichert. Verweigert macOS SekhVet den Zugriff auf den Ordner der
Datenbank (zum Beispiel, weil bei der Frage nach dem Ordner „Dokumente“ **Nicht erlauben**
gewählt wurde), sagt der Dialog das ausdrücklich und bietet **Open Privacy Settings**, **Try
Again** und **Quit SekhVet**, aber keinen Neuaufbau. Abhilfe: **Systemeinstellungen ›
Datenschutz & Sicherheit › Dateien & Ordner › SekhVet**, dort den Ordner einschalten, danach
**Try Again** oder SekhVet neu starten. macOS fragt erneut, wenn eine anders signierte SekhVet-Kopie
startet, etwa beim ersten Start nach dem Update auf 1.2 oder beim Start direkt aus dem
Disk-Image.

## 4. Erste Schritte

1. Studien hereinholen wie in Horos: Dateien ins Fenster ziehen, **File › Import**, DICOM-Empfang
   (nach dem Einschalten des Listeners, Abschnitt 3), per DICOMweb (Abschnitt 5.12) oder aus
   einer Horos-/OsiriX-Datenbank (5.18). Während des Empfangs zeigt das Dock das SekhVet-Signet
   mit Pfeil.
2. Studie per Doppelklick öffnen. Welche Serien aufgehen und wie sie hängen, bestimmen die
   Öffnungsprotokolle (5.3) und das Hanging Protocol (5.2). Röntgenstudien mit genau zwei
   Aufnahmen hängen VD links, seitlich rechts (5.3).
3. In der Serienleiste des Viewers und in der Vorschau der Datenbank tragen die Miniaturen
   **Plaketten**: bei MRT die Sequenz (T1, T2, FLAIR, STIR …), bei CT und MRT **KM** für eine
   Kontrastmittelserie und SUB für Subtraktionen. Der Serienname steht in bis zu drei Zeilen
   unter der Miniatur, der volle Name als Tooltip.
4. Die eigenen Fenster von SekhVet öffnen sich innerhalb der Viewer-Fläche und stehen im Menü
   **Vet Tools**. Es ist in Gruppen geordnet *(seit 1.2.1)*: **Image & View** (Hanging Protocol,
   Öffnungsprotokolle, Fenstervorgaben, Display, Text, Screenshot, versteckte Knöpfe), **Measure**
   (Wirbelbeschriftung, Untermenü **Hip Dysplasia** mit Norberg-Winkel und Distraktionsindex),
   **Data** (Untermenüs **DICOMweb** und **Import**, ZIP-Archiv, Studien-Datenbank, Lehrfälle,
   Patient umbenennen) und **Report** (Befund senden, Versand-Einstellungen, Monatsliste); darunter
   **Vet Settings** und **Help & About** (Handbücher, Feedback, Beitrag, VoiceInk, About).
   Tastenkürzel wie ⌘H, ⌘T oder ⌃⌘3 bleiben gleich. Das Hilfe-Menü (**Help**) enthält dieses Handbuch als PDF – **SekhVet Manual (English)**
   und **SekhVet Manual (German)**, auch unter Vet Tools › Help & About – und **Report a bug** (öffnet die SekhVet-Issues).
   Die PDFs liegen in der App, gehen also auch ohne Internet, und gehören immer zum installierten Build.
5. **Hell oder dunkel:** SekhVet startet dunkel. Umstellen unter **Vet Tools › Display (Screen Area,
   Annotations, MPR)… › Appearance**: **Light** = immer hell, **Dark** = immer dunkel, **System** = wie
   macOS (Systemeinstellungen › Erscheinungsbild). Wirkt sofort in allen Fenstern (5.14).
6. Klickt man im Datenbankfenster in die Vorschau, bleibt die gewählte Studie in der Liste in der
   Auswahlfarbe von macOS markiert (ab Werk **blau**), wie solange die Liste den Fokus hat *(seit 1.2.1; vorher blassgrau, im Dunkelmodus kaum zu
   sehen)*. Dasselbe gilt für die Liste der früheren Studien.

## 5. Vet Tools im Einzelnen

### 5.1 Veterinäre Randbuchstaben

Horos schreibt A/P, S/I, R/L an die Bildränder. SekhVet schreibt **Cr/Cd** (kranial/kaudal),
**D/V** (dorsal/ventral) und **R/L**; in 2D, im MPR und am Orientierungswürfel der 3D-Fenster.

Die Zuordnung: A → V, P → D, S → Cr, I → Cd; R und L bleiben.

Die Buchstaben sind ab Werk an. Wer die Horos-Buchstaben zurückhaben will, tippt im Terminal:
```
defaults write vet.kappa1.sekhvet.horos VetOrientationLetters -bool NO
```
und startet SekhVet neu.

### 5.2 Hanging Protocol (Vet Tools › Hanging Protocol…)

Ein Hanging-Protokoll legt fest, **wie eine Serie auf dem Bildschirm gedreht wird**: welche
anatomische Richtung oben und welche links steht — in 2D-Fenstern und in den drei Ebenen des
3D-MPR. Es ist eine reine Anzeigetransformation (Drehung und Spiegelung), die Bilddaten werden
nie verändert. Welche Serien aufgehen und in welchem Raster, regeln dagegen die
Öffnungsprotokolle (5.3).

**Die Protokolle.** Mitgeliefert sind *Head / Spine*, *Hindlimbs*, *Forelimbs*, *Custom 1* und
*Custom 2*, dazu **Off**. Mit Off verhält sich SekhVet wie Horos und stellt die zuletzt
gespeicherte Ausrichtung wieder her. Die Liste links im Fenster gehört Ihnen:

| Sie möchten … | So geht es |
|---|---|
| ein Protokoll anlegen | **+** unter der Liste, Namen eintippen. Es beginnt mit den Regeln von Head / Spine. |
| ein Protokoll umbenennen | Doppelklick auf den Namen. |
| die Reihenfolge ändern | Zeile ziehen. Die Popups in den Werkzeugleisten von Viewer und MPR folgen dieser Reihenfolge. |
| ein Protokoll löschen | markieren, **−**. Seine Regeln, MPR-Anordnung und Stichwörter gehen mit; Studien, die es benutzt haben, fallen auf Stichwort oder Vorgabe zurück. Die drei eingebauten (Head / Spine, Hindlimbs, Forelimbs) lassen sich umbenennen und verschieben, aber nicht löschen. |

Umbenennen und Umsortieren macht nichts kaputt: Stichwörter, Regeln, MPR-Anordnung und die je
Studie gemerkte Wahl hängen am Protokoll selbst, nicht an seinem Namen oder Platz. Das Fenster
ist in der Grösse veränderbar und merkt sich seine Grösse.

**Regeln des markierten Protokolls** (rechte Seite; zuerst ein Protokoll markieren). Die vier
Regel-Schalter gelten für Protokolle **ohne eigene MPR-Anordnung** („Standard layout“); hat ein
Protokoll eine Anordnung („Take from screen“, siehe unten), bestimmt diese die Ausrichtung je
Ebene, und die Schalter wirken nicht.

| Regel | an | aus |
|---|---|---|
| Transverse: dorsal up | dorsal oben | ventral oben |
| Sagittal: cranial left | kranial links, dorsal oben | kranial/proximal oben (Gliedmassen) |
| Dorsal plane: cranial up | kranial oben | kranial links |
| Patient left on the right side of the image | radiologische Konvention | links ist links |
| Limb: proximal = caudal (forelimb) | nach vorn gestreckte Vordergliedmasse: kaudal (= proximal) oben | — |

**Welches Protokoll eine Studie bekommt**, in dieser Reihenfolge:

1. was Sie für diese Studie im **Popup „Hanging Protocol“** der Viewer- oder MPR-Werkzeugleiste
   gewählt haben (bleibt je Studie gemerkt, auch nach einem Neustart). Der erste Eintrag des
   Popups, **Automatic (by keywords)**, hebt diese Wahl wieder auf;
2. das **Stichwort**, das in Studien- oder Serienbeschreibung vorkommt (Tabelle „Keywords“:
   Text → Protokoll; z. B. „Ellbogen“, „Schulter“, „Karpus“ → Forelimbs). Passen mehrere, gewinnt
   das längste; kurze Stichwörter zählen nur als ganzes Wort („Kopf“ trifft nicht „Kopfstütze“);
3. das **Vorgabe-Protokoll** oben im Fenster.

**3D-MPR.** Die drei Ebenen werden so gedreht, dass die Randbuchstaben stimmen (bei Head /
Spine: sagittal Cr links, transversal D oben, dorsal Cr oben), auch wenn die Ebenen vorher
schräg standen. Um festzulegen, *welche Ebene in welcher der drei Ansichten liegt*: ein
MPR-Fenster so anordnen wie gewünscht, das Protokoll in der Liste markieren, **Take from
screen** drücken. Jedes MPR-Fenster, das mit diesem Protokoll aufgeht oder darauf umgeschaltet
wird, ordnet sich danach so an. **Standard layout** nimmt die Anordnung wieder weg. Die zuletzt
geradegestellte Lage einer Serie wird je Protokoll gemerkt; sie gilt nur, solange die Regeln
des Protokolls unverändert sind. Der Fenstertitel des MPR zeigt den Stand, z. B. „HP: Head /
Spine“ oder „HP: Head / Spine (not applied: oblique)“; mit **Off** kehrt der schlichte Titel
zurück. Vor „Reset“ fragt SekhVet nach.

**Schräge Ebenen im Protokoll.** Take from screen behält auch ein gedrehtes Fadenkreuz: das
Fadenkreuz so drehen, dass die Ebenen der Anatomie folgen (z. B. längs des Röhrbeins oder einer
Gelenkfläche), dann **Take from screen** drücken. Die Neigung wird so gespeichert, wie sie ist,
gemessen an den Patientenachsen der Aufnahme, und jedes MPR-Fenster, das mit diesem Protokoll
aufgeht oder darauf umgeschaltet wird, beginnt mit derselben Neigung; der Titel zeigt dann z. B.
„HP: Forelimbs (tilted 35°)“. Sie passt bei anderen Patienten so weit, wie diese ähnlich im Gerät
liegen; das Fadenkreuz bei Bedarf von Hand nachführen. Linke und rechte Gliedmasse werden nicht
gespiegelt: für ein Protokoll, das beide Seiten bedient, die häufiger untersuchte Seite nehmen.
2D-Fenster und Orthogonal-MPR behalten gerade Ebenen. **Standard layout** nimmt die Neigung
zusammen mit der Anordnung wieder weg.

**Eine MPR-Anordnung gilt auch in 2D und im Orthogonal-MPR.** Hat ein Protokoll eine Anordnung,
bestimmt sie die Ausrichtung je Ebene nicht nur im 3D-MPR, sondern auch in den 2D-Fenstern und
im 2D Orthogonal MPR. Beispiel Knie-MRT: die sagittale Serie steht im 2D-Fenster so wie im MPR
(kaudal oben, dorsal links), auch wenn sie frisch in ein Fenster gezogen wird. Das Popup
„Hanging Protocol“ gibt es ausserdem im **Curved MPR** und im **2D Orthogonal MPR**; dort werden
die Ebenen wie im 3D-MPR gerichtet (im Curved MPR bleibt die Achsen-Anordnung, wie sie ist).

**Röntgen (DX/CR)** hat keine Ebenen und bekommt stattdessen eine Regel je Quelle: Text im
StationName oder in der Modalität → Drehung und Spiegelung. Bilder eines Geräts, das „immer
falsch ankommt“, hängen damit vom ersten Öffnen an richtig.

**Apply to open viewers** (Knopf, und Vet Tools › Apply Hanging Protocol to Open Viewers)
wendet die aktuellen Einstellungen auf alle offenen Fenster an. Localizer und schräge Serien
werden gekennzeichnet, nicht gedreht. Die Fensterung bleibt unberührt (siehe 5.4).

**Zwei MPR-Fenster nebeneinander.** Mit „Tile 3D windows automatically when opened“ (Vet Tools ›
Display) stehen die MPR-Fenster in der Reihenfolge ihrer 2D-Quellserien: das MPR der linken
Serie steht links, auch wenn Sie ein Fenster vorher verschoben haben. Ohne die Option
platzieren Sie MPR-Fenster selbst; ein MPR öffnet dann über seinem eigenen 2D-Fenster.

### 5.3 Öffnungsprotokolle (Vet Tools › Opening Protocols (which series open)…)

Legt je Modalität und Körperregion fest, **welche Serien** beim Doppelklick aufgehen, in welcher
Anordnung und mit welcher Fensterung. Greift ein Protokoll, macht es alles; greift keines, öffnet
Horos wie gewohnt.

- **Erkennung** aus der ersten Datei jeder Serie: Region aus Serienname, Protokollname und
  Körperregion; bei CT die Fensterregel (z. B. Soft tissue, Bone) aus dem Faltungskern und die
  Kontrastphase (nativ / KM als ganzes Wort; *seit 1.1* auch „arteriell“, „venös“, „portalvenös“,
  „Spätphase“ und ihre englischen Formen). Nennt der Serienname keine Phase, entscheidet das
  DICOM-Feld *Contrast/Bolus Agent*: ist es gefüllt, gilt die Serie als KM — so werden auch
  Geräte erkannt, die nativ und KM gleich benennen. Bei MR der Sequenzname.
- **Vorlagen** für MR Kopf (2×2: T2 sag · T2 tra · T1 tra · T1 tra post KM), Wirbelsäule (1×2)
  und Knie (1×4). Für CT *seit 1.1* je ein Protokoll für **Wirbelsäule, Kopf, Becken/Hüfte,
  Vorder- und Hintergliedmasse, Gliedmassen/Gelenke, Abdomen und Thorax** sowie eines für alle
  übrigen CT, jeweils 1×3: **Knochen nativ · Weichteil KM · Weichteil nativ**, beim Thorax **Lunge**
  statt Knochen. Die Region erkennt SekhVet an deutschen und englischen Wörtern in Studien-,
  Serien- und Protokollname sowie der Körperregion (z. B. „Wirbelsäule“, „HWS“, „Spine“, „Kopf“,
  „Gehirn“, „Nase“, „Bulla“, „Dental“, „Becken“, „Hüfte“, „Schulter“, „Ellbogen“, „Knie“, „Tarsus“,
  „Abdomen“, „Leber“, „Niere“, „Shunt“, „Thorax“, „Lunge“, „Metastasen“ …). Alles editierbar.
  Leere Kacheln wahlweise schwarz füllen.
- **Reihenfolge zählt:** Das erste passende Protokoll von oben gewinnt. Ein Protokoll ohne
  Region greift für jede Studie seiner Modalität — gehört also ans Ende der Liste, sonst kommen
  die Protokolle darunter nie zum Zug. Für Untersuchungen mit mehreren Regionen (z. B. Thorax und
  Abdomen) die Region auch als Stichwort in die Positionen schreiben, damit jede Position nur
  Serien dieser Region nimmt.
- **Take from screen:** Studie so öffnen, wie sie sein soll, dann den Knopf drücken; die
  Positionen des gewählten Protokolls füllen sich aus den offenen Fenstern.
- **Röntgen-Zweiebenen:** hat eine Studie genau zwei Röntgenaufnahmen derselben Körperregion,
  hängt die VD/DV-Aufnahme links und die seitliche rechts. Schalter und Seitenwahl („lateral on
  the left") im selben Panel.

### 5.4 Fensterungs-Presets (Vet Tools › Window Presets (WL/WW)…)

Das Panel hat zwei Teile.

**Regeln beim Öffnen.** Regeln „Modalität + Beschreibung enthält … → Fensterwerte" (z. B.
Bone (vet), Soft tissue), die beim Öffnen einer Serie greifen. Die erste passende Regel von oben
gewinnt. Bei einem CT mit Faltungskern im Header entscheidet **nur der Kern** (Knochenkern →
Knochenfenster), nicht der Serienname. *Seit 1.1* gilt der Canon-Kern `BODY_SHARP` als
Weichteilkern (in den Canon-Studien der Praxis heissen damit die Weichteilserien „WT …“).
Wer die Regeln schon einmal gespeichert hat, behält seine Liste; dann `BODY_SHARP` von Hand aus
der Regel „Bone (vet)“ nehmen. Ein Fenster, das Sie selbst verstellt und mit der Serie
gespeichert haben, bleibt beim Wiederöffnen erhalten; die Regeln greifen nur beim ersten
Öffnen. Die Öffnungsprotokolle (5.3) verwenden dieselben Regelnamen.

*Seit 1.2.1* öffnet ein Lungenkern allein im **Knochenfenster**; das Lungenfenster gilt nur, wenn
der **Serienname** Lunge sagt („Lunge“, „Lung“, „Pulmo“, „Thorax-Lunge“ …), wie in SekhVet
To-Go. Ein Knochen- oder Weichteilkern bleibt beim Kern, auch wenn die Serie „Lunge“ heisst. Die
Öffnungsprotokolle ordnen weiter nach dem Kern: eine Lungenkern-Serie füllt beim Thorax den
Platz „Lung“, öffnet dort aber im Knochenfenster, solange ihr Name nicht Lunge sagt. MR öffnet ab
Werk mit **1000/2500** (vorher 400/800); eine gespeicherte Regelliste behält ihre Werte. Die
Lungen-Bedingung gilt auch für gespeicherte Listen: jede CT-Regel mit WL unter −200 zählt als
Lungenregel.

**Globale WL/WW-Presets.** Die Tabelle darunter enthält die Presets des WL/WW-Menüs in jedem
Viewer, zum Beispiel „CT - Bone" oder „CT - Abdomen". Name, WL und WW lassen sich direkt
ändern; **+** legt ein Preset an, **−** löscht das markierte, **Reset presets to defaults** stellt
die SekhVet-Werte wieder her. Offene Viewer übernehmen Änderungen sofort. Die Tasten 1–9 wenden
die Presets in der alphabetischen Reihenfolge der Tabelle an.

### 5.5 Spine Labeling (Vet Tools › Spine Labeling…)

Wirbel per Klick zählen, im CT (2D oder MPR) und im MRT. Nicht für Röntgenbilder gedacht.

**Wohin klicken — das ist wichtig.** Setzen Sie jeden Punkt **in die Mitte des Wirbelkörpers**,
auf einem sagittalen Bild nahe der Medianen. Aus diesen Punkten leitet SekhVet die Höhe jeder
anderen Schicht ab: auf der Strecke von einer Wirbelkörpermitte zur nächsten gehören die ersten
40 % zum ersten Wirbel, die letzten 40 % zum nächsten, und die **mittleren 20 % werden als
Zwischenwirbelspalt angezeigt** („L3-L4“). Gleichmässig mittig gesetzte Punkte ergeben
Bandscheiben-Labels, die auf der Bandscheibe liegen; ein Punkt an der Endplatte verschiebt die
Bandscheibenzone um genau diesen Betrag. Vor dem ersten und nach dem letzten beschrifteten
Wirbel wird die Höhe noch einen halben Wirbelabstand weit angezeigt, danach nichts.
Sonderfälle: C1 — Mitte des Atlasrings auf Höhe des Dens; Kreuzbein — ein Punkt je Segment oder
nur S1; Blockwirbel oder Übergangswirbel — siehe „Formula“ unten.

**Schritt für Schritt**

1. **Spine Labeling** in der Werkzeugleiste des 2D- oder MPR-Fensters drücken (oder das Menü).
   Das Fenster öffnet sich, das Beschriften läuft, das Punkt-Werkzeug ist gewählt.
2. **Species** setzt die Wirbelformel (**Dog / Cat 7-13-7-3**, **Rabbit 7-12-7-4**,
   **Horse 7-18-6-5** = C-T-L-S). **Formula:** eine Zahl ändern, wenn dieses Tier abweicht — z. B.
   L = 6 oder 8, T = 12 oder 14 bei einem Übergangswirbel. Die geänderte Formel wird mit der
   Studie gespeichert; Zählen und Neuzählen folgen ihr (bei L = 6 folgt S1 auf L6).
3. **Start at:** der Wirbel, den Sie zuerst anklicken, z. B. L1 — einen wählen, den Sie sicher
   bestimmen können (letzte Rippe → T13, Kreuzbein → L7, C2).
4. Den ersten Wirbel anklicken, dann den Nachbarn. Mit **Direction: Automatic** nimmt SekhVet
   die Zählrichtung aus diesen ersten zwei Klicks (Richtung Schwanz = aufwärts zählen, Richtung
   Kopf = abwärts). Bei ungewöhnlicher Lagerung die Richtung von Hand wählen. Das nächste Label
   steht im Fenster und oben im aktiven Bild („Spine ▸ next: L3“).
5. Weiterklicken; die Übergänge C7→T1, T13→L1, L7→S1, S3→Cd1 kommen von selbst.
6. **Bandscheiben:** ein Klick **zwischen** zwei beschriftete Nachbarn wird zu „L3-L4“, ohne dass
   das Zählwerk weiterläuft; zwischen zwei Wirbeln, die nicht Nachbarn sind (L2 und L5), gibt es
   kein Bandscheiben-Label. **Alt-Klick** erzwingt während des Zählens eine Bandscheibe
   zwischen dem letzten und dem nächsten Wirbel.
7. **⌫** nimmt das letzte Label zurück; ist in der Liste eine Messung ausgewählt, löscht ⌫ diese,
   auch während des Beschriftens. **Esc**, **Stop** oder das Schliessen des Fensters beendet
   das Beschriften; in jedem Fenster kommt das vorher gewählte Werkzeug zurück. Zählen in
   Richtung Kopf endet bei C1.

**Label colour** (Farbfeld in der Zeile von „Delete label“) bestimmt die Farbe der Höhenanzeige,
der projizierten Marker und der Namen der Label-Punkte. Vorgabe: das bisherige Grün.

**Was Sie danach sehen**

- **Transversale Bilder** — jede Serie der Studie mit demselben Frame of Reference und die
  transversale MPR-Ansicht — zeigen die Höhe gross und grün oben im Bild: „L3“, zwischen zwei
  Wirbeln „L3-L4“. Das läuft beim Scrollen mit und braucht keine Punkte in dieser Serie. Die
  Höhe läuft über mehrere Serien weiter: bei einer Thorax- und einer Abdomen-Serie zeigt die
  Abdomen-Serie L1, L2 … und nicht „T13“ bis zum Becken.
- Die **dorsale MPR-Ansicht** zeigt genauso die Höhe an der Stelle des Fadenkreuzes.
- Die **sagittale Ansicht** zeigt die Punkte mit Namen; in anderen sagittalen Serien der Studie
  erscheinen sie als kleine Kreise mit Hilfslinie.
- **Show the label points** (Haken im Fenster) blendet alle Punkte auf einmal aus und ein; die
  Höhenanzeige bleibt. Beim Start des Beschriftens werden die Punkte wieder eingeblendet.
- **… also in the transverse and dorsal views** ist in der Vorgabe aus, damit die Punkte diese
  Ansichten nicht stören. Einschalten, wenn Sie einen Punkt dort sehen oder **verschieben**
  möchten, z. B. um ihn links–rechts zu zentrieren.

**Korrigieren**

- Punkt **ziehen** = verschieben; die Höhenanzeige folgt.
- **Umbenennen mit Neuzählung:** Doppelklick auf ein Label in der Liste des Fensters (oder auf
  den Punkt selbst) und den richtigen Namen eintippen, z. B. L1 → T13. Alle Labels kaudal davon
  werden neu gezählt, Bandscheiben eingeschlossen, nach der Formel dieser Studie. So korrigiert
  man einen Zählfehler am Anfang.
- Die **Liste** im Fenster zeigt alle Labels der Studie. Ein Klick springt in allen 2D-Fenstern
  der Studie auf diese Schicht. **Delete label** löscht eines, **Delete all** alle Labels der
  Studie. Umbenennen und Löschen setzen voraus, dass die Serie offen ist, in der das Label
  gesetzt wurde.

Labels sind gewöhnliche Punkt-ROIs, die die Datenbank wie in Horos mit der Serie speichert.
Zusätzlich hält SekhVet die 3D-Lagen je Studie im Ordner `SPINE` des Datenordners; daraus
zeigen die anderen Serien die Höhe.

### 5.6 Norberg-Winkel (Vet Tools › Hip Dysplasia › Norberg Angle (Hip Dysplasia) — Place / Reset)

HD-Auswertung am VD-Becken (gestreckte Aufnahme). Der Toolbar-Knopf **Norberg Angle** ist ein
**Umschaltknopf**: gedrückt heisst, die Messung liegt auf dem Bild. Ein Klick legt im vordersten
2D-Fenster zwei Femurkopfkreise (R blau, L rot) und zwei Punkte für den kranialen Pfannenrand
an; ein zweiter Klick nimmt die Messung wieder weg (**⌘Z** holt sie zurück). Der Knopf folgt dem
Bild: blättert man zu einer Aufnahme mit Messung, ist er gedrückt.

- **Kreis verschieben:** am Zentrum fassen und ziehen (grosse Trefferzone).
- **Radius ändern:** gelben Griff aussen am Kreis ziehen, oder **Mausrad** über dem Kreis
  (gesperrte Kreise reagieren nicht auf das Mausrad).
- **Pfannenrand:** Punkt an den kranialen Acetabulumrand ziehen.
- Der Winkel wird live gezeichnet (Arm, Bogen, Wert bei 10 Uhr für R, 2 Uhr für L) und im
  Namen des Punkts gespeichert („Norberg R: 104.3°"). Er bleibt in der Datenbank und kommt beim
  nächsten Öffnen zurück.
- **Reset:** Menü **Vet Tools › Hip Dysplasia › Norberg Angle (Hip Dysplasia) — Place / Reset** legt die Messung
  neu in die Fenstermitte. **Delete Norberg Measurement** im selben Menü entfernt sie. Setzen,
  Reset und Löschen lassen sich mit ⌘Z widerrufen. Löscht man einen Femurkopfkreis von Hand,
  verschwindet der Rest der Messung mit.
- Bildschirm links = Patient rechts (VD-Konvention). Spiegeln des Bildes ändert die Zuordnung
  nicht. Zeigt das Gerät das Becken gespiegelt, tauscht **Vet Tools › Hip Dysplasia › Hip Measurement: Exchange
  Sides R ↔ L** die Beschriftung; Geometrie und Werte bleiben.

Gemessen wird der Innenwinkel zwischen der Zentrenlinie und der Linie Zentrum → Pfannenrand,
in Millimetern über das Pixel-Spacing der Aufnahme, auf 0,1° gerundet. Ein kaudal statt
kranial gesetzter Punkt liefert denselben Innenwinkel; der Punkt gehört an den kranialen Rand.
**Nicht enthalten:** Flückiger-Schema und automatische HD-Grad-Zuordnung. Die Beurteilung nach
FCI oder einem anderen Schema nimmt die Tierärztin oder der Tierarzt selbst vor.

### 5.7 Distraktionsindex (Vet Tools › Hip Dysplasia › Distraction Index (PennHIP) — Place / Reset)

Laxitätsmessung auf der **Distraktionsaufnahme** nach der PennHIP-Formel. Der Toolbar-Knopf
**Distraction Index** ist wie der Norberg-Knopf ein Umschaltknopf (gedrückt = Messung liegt auf
dem Bild, zweiter Klick entfernt sie, ⌘Z holt sie zurück). Er legt je Seite zwei Kreise an: den
Femurkopfkreis (R blau, L rot, derselbe wie beim Norberg-Winkel) und einen gelben Kreis für die
Pfanne.

- **Femurkopfkreis:** auf den Femurkopf legen, Radius über den gelben Griff aussen oder das
  Mausrad.
- **Pfannenkreis:** auf die Gelenkpfanne legen; Griff auf der Innenseite, Mausrad über dem Kreis.
  Überlappen beide Kreise, reagiert der, dessen Zentrum näher am Mauszeiger liegt.
- **DI** = Abstand der beiden Kreiszentren geteilt durch den Femurkopfradius. Eine rote Linie
  verbindet die Zentren, der Wert steht unter dem Femurkopf („DI 0.65") und wird im Namen des
  Pfannenkreises gespeichert.
- **Show DI Risk Level** (Haken unter Vet Tools › Hip Dysplasia) ergänzt das Label um die Stufe, bezogen auf
  die angezeigte, gerundete Zahl: < 0.30 low · 0.30–0.70 moderate · > 0.70 high. Diese Grenzen
  sind Praxiswerte; die rassebezogene Einordnung nach PennHIP bleibt Sache der Beurteilung.
- **Vet Tools › Hip Dysplasia › Distraction Index (PennHIP) — Place / Reset** legt die Messung neu,
  **Delete Distraction Index** entfernt die Pfannenkreise; beides widerrufbar.
- Norberg-Winkel und Distraktionsindex teilen sich die Femurkopfkreise. Beide Messungen können
  auf demselben Bild liegen; Reset oder Löschen der einen lässt die Kreise stehen, solange die
  andere sie braucht.

Der amtliche PennHIP-DI setzt Zertifizierung und Einsendung voraus; SekhVet misst nach derselben
Formel für den Praxisgebrauch.

### 5.8 Point-Werkzeug „Punkt in allen Serien zeigen"

Toolbar-Knopf **Point** (Fadenkreuz-Symbol): Klick ins Bild zeigt dieselbe Stelle in allen
anderen offenen Serien der Studie und springt dort auf die passende Schicht (Horos: nur über
Alt-Doppelklick erreichbar). Die Markierungen verschwinden beim Weiterblättern oder beim
Werkzeugwechsel.

### 5.9 Patient umbenennen (Rename Patient (DICOM)…)

Im Kontextmenü der Datenbank (unter „Unify patient identity") und in **Vet Tools**. Schreibt
Name (Owner^Animal), Patient-ID, Geburtsdatum und Geschlecht in die DICOM-Dateien einer oder
mehrerer markierter Studien; die alten Werte wandern wie bei Horos' „Unify" in die Felder
Other Patient Names/IDs. Das Popup **Take identity from** übernimmt die Daten eines vorhandenen
Patienten, damit eine als „Notfall" registrierte Röntgenstudie unter dem richtigen Tier landet.
Offene Viewer werden vorher geschlossen. Je Studie gilt **alles oder nichts**: vor dem Schreiben
legt SekhVet eine Sicherungskopie der Dateien an, und die Datenbank wird erst geändert, wenn
alle Dateien geschrieben sind; scheitert eine, kommt die Sicherung zurück. **Verlinkte Studien**
(importiert mit „Copy links“, Dateien z. B. noch in Downloads) kopiert SekhVet nach Rückfrage zuerst
in den Datenbankordner — wie *Copy Linked Files to Database Folder* — und schreibt nur die Kopien
um; die Originale bleiben unverändert (Knopf „Copy and Rename“ bzw. „Copy and Unify“). Abgelehnt
werden Studien aus entfernten Datenbanken, Namen mit Zeichen, die der Zeichensatz
der Dateien nicht darstellen kann, fehlende Dateien (auch verlinkte, deren Original
verschoben wurde) und zu wenig freier Platz (Meldung sagt, warum). Ein PACS, das die Studie schon hat, behält den alten Namen.

**Patientenidentität vereinheitlichen (Unify patient identity).** Mehrere Studien markieren,
Rechtsklick › *Unify patient identity*. Es öffnet dasselbe Fenster im Modus „Unify“: Das Popup
**Take identity from** listet zuerst die Identitäten der markierten Studien (Name · ID ·
Geburtsdatum, Studienbeschreibung), vorgewählt ist die zuletzt angeklickte; darunter alle
Patienten der Datenbank. Die Felder bleiben editierbar — so lässt sich auch ein eigener Eintrag
machen, etwa der Name aus der einen und die Patienten-ID aus der anderen Studie. Alle markierten
Studien bekommen genau diese Identität; ein leeres Geburtsdatum entfernt es, damit sie danach als
**ein** Patient erscheinen. Die Rückfrage zeigt jede Studie mit ihrer bisherigen Identität.
Studien, die die gewählte Identität schon tragen, werden nicht umgeschrieben. Horos' Variante
„Database only“ gibt es nicht mehr: SekhVet schreibt immer Dateien und Datenbank, sonst kommt
der alte Name beim Neuindizieren oder Senden zurück.

### 5.10 Double MPR

Zwei MPR-Fenster derselben Studie (z. B. nativ und Kontrastmittel) laufen synchron:
Fadenkreuzpunkt, Ebenenlage, Schichtdicke, Rotation/Spiegelung und der Zoom je Ansicht
(sagittal ↔ sagittal usw.). Bedingung: gleiche Studie und gleicher Frame of Reference.

- Schalter **MPR-Sync** in der MPR-Toolbar (Vorgabe an).
- **Mit Versatz koppeln: ⌥-Klick auf MPR-Sync.** Für zwei Serien, die nicht deckungsgleich liegen,
  z. B. Wirbelsäule gebeugt und gestreckt. Zuerst MPR-Sync ausschalten und beide Serien von Hand
  auf dieselbe Struktur stellen (Fadenkreuz auf denselben Wirbel, Winkel nach Bedarf), dann
  ⌥-Klick. Jedes Fenster behält seine Lage, nichts springt; der Knopf heisst jetzt **Offset Sync**.
  Ab dann folgt jedes Fenster der Bewegung des anderen in seinen eigenen Achsen: 5 mm Scrollen in
  der einen Serie sind 5 mm in der anderen, eine Drehung am Fadenkreuz dreht beide gleich weit,
  Zoom im selben Verhältnis. Spiegelung und Fensterung bleiben je Fenster. Weil die Krümmung in
  beiden Serien verschieden ist, passt das um die ausgerichtete Stelle gut und läuft weiter weg
  auseinander: dort neu ausrichten (MPR-Sync aus, ausrichten, ⌥-Klick). Ein normaler Klick
  schaltet ab, der nächste koppelt wieder absolut. Ein MPR-Fenster, das erst danach geöffnet wird,
  läuft nicht mit, bis man erneut ⌥-klickt. Wechselt man das Hanging-Protocol-Preset, gilt die
  Lage danach als neuer Versatz.
- **Dasselbe in den 2D-Serien: ⌥-Klick auf Sync** (Toolbar des 2D-Viewers, Fenster derselben
  Studie), z. B. Nativ- und Kontrastserie, die nicht genau übereinanderliegen. Sync ausschalten
  (normaler Klick), in jeder Serie dieselbe Struktur einstellen, dann ⌥-Klick auf **Sync**: jedes
  Fenster behält seine Schicht, der Knopf heisst jetzt **Offset Sync**. Ab dann folgt jede Serie
  der anderen um dieselben **Millimeter**, nicht um dieselbe Bildzahl. Das passt auch bei
  verschiedener Schichtdicke: 15 mm in einer 0,5-mm-Serie (30 Bilder) sind 15 mm in einer
  0,8-mm-Serie (19 Bilder). ⌥-Klick bei laufendem Sync koppelt ebenfalls mit den Schichten, wie
  sie gerade stehen; ein normaler Klick schaltet ab, der nächste koppelt wieder absolut. Ein
  Hanging Protocol, das Sync neu setzt, beendet den Versatz. Fenster, die erst danach geöffnet
  oder mit einer anderen Serie belegt werden, laufen absolut mit, bis man erneut ⌥-klickt. Bei
  Fenstern verschiedener Studien bleibt es beim bisherigen Verhalten von Horos (Sync koppelt dort
  immer mit dem Versatz beim Einschalten).
- Schalter **WL/WW** in der MPR-Toolbar (hinter Zoom, Vorgabe aus): an = Fensterung (WL/WW) läuft
  zwischen allen MPR-Fenstern derselben Modalität mit — mit der Maus, per Taste oder über das
  WL/WW-Menü; auch zwischen zwei Untersuchungen (Vor-/Kontrollstudie). Beim Einschalten gibt das
  Fenster, in dem man klickt, die Fensterung vor; ein neu geöffnetes MPR übernimmt sie. Aus = jedes
  Fenster behält seine eigene Fensterung (z. B. Knochen- neben Weichteilkern). Derselbe Schalter
  steht unter **Vet Tools › Display** (5.14).
- **Ansichtsgrössen** (Vet Tools › Display, Vorgabe aus): an = zieht man in einem MPR-Fenster einen
  Teiler zwischen den Ansichten, übernehmen die anderen MPR-Fenster dieselbe Aufteilung – als Anteil,
  passend auch bei verschieden grossen Fenstern. Beim Einschalten gibt das vorderste MPR-Fenster vor,
  ein neu geöffnetes übernimmt sie. Der Doppelklick-Zoom einer Ansicht bleibt im eigenen Fenster.
- Neue MPR-Fenster öffnen über ihrer 2D-Serie und werden in der Viewer-Fläche gekachelt; sie
  bleiben frei verschiebbar.
- Ein zweites MPR übernimmt beim Öffnen die Lage des ersten.
- **Doppelklick auf eine Ansicht** vergrössert sie auf das ganze Fenster, ein zweiter Doppelklick
  stellt die drei Ansichten wieder her; das andere MPR-Fenster ist davon nicht betroffen.
- **Ein Klick** in eine 2D-Serie macht sie zur aktiven Serie: der MPR-Knopf baut das MPR dann aus
  dieser Serie (kein zweiter Klick und kein Scrollen nötig).
- **Seiten tauschen:** **⌘H** oder der Toolbar-Knopf **Swap** lässt die beiden MPR-Fenster die
  Seite wechseln, samt ihrer 2D-Serien darunter; jedes MPR liegt danach wieder über seiner
  eigenen Serie (5.17).
- **An den Bildschirmkanten einrasten** *(neu)*: ein MPR- oder 3D-Fenster an der Titelleiste an eine
  Kante ziehen; ein blauer Rahmen zeigt, wo es landet, Loslassen setzt es dorthin. **Unten in der
  Mitte** (mit etwas Spielraum um die Naht zwischen den beiden MPR) = die ganze Viewer-Fläche, z. B.
  die vollen 2/3; **unten links / unten rechts** = die linke / rechte Hälfte der Viewer-Fläche, also
  die Plätze von Double MPR. Liegt dort das andere MPR-Fenster, wechselt es auf die freie Hälfte. So
  geht ein MPR auf die ganze Fläche und mit „unten links“ bzw. „unten rechts“ wieder zurück. Zieht man
  ein so eingerastetes Fenster an der Titelleiste weg, bekommt es sofort seine Grösse von vorher
  zurück (wie bei Magnet) und lässt sich frei absetzen. **Oben**
  = ganzer Bildschirm, **linke / rechte Kante** = halber Bildschirm. Unter dem Datenbank-Teil des
  Bildschirms gibt es keine Zone. Einstellung unter **Vet Tools › Display**, „Snap MPR windows at
  the screen edges“: **Automatic** (Vorgabe) pausiert, solange Magnet, Rectangle, BetterSnapTool oder
  Moom läuft, damit nicht zwei Programme gleichzeitig einrasten; daneben steht dann „paused: Magnet is
  running“. **Always** rastet auch dann ein: Man lässt die andere App SekhVet ignorieren (bei Magnet
  im Menü „Ignore SekhVet“) und hat für SekhVet die Zonen, die die Viewer-Fläche kennen. **Off**
  schaltet das Einrasten ab. Ist in macOS „Fenster an Bildschirmränder ziehen, um sie zu
  teilen“ eingeschaltet (Systemeinstellungen › Schreibtisch & Dock), bleiben oben, die Seiten und die
  Ecken bei macOS; die Zonen unten bleiben SekhVet. **⇧⌘T** kachelt alle 3D-Fenster wie beim Öffnen.

### 5.11 Weitere MPR-Verbesserungen

- **Convolution filter (SekhVet):** Popup in der MPR-Toolbar; Gauss, Sharpen, Unsharp Mask,
  Highpass auf allen drei Ebenen.
- **Thick Slab** steht ab Werk auf Mean (Horos: MIP). Der Modus (MIP/Mean) gilt je MPR-Fenster,
  nicht für alle offenen MPR.
- **Keine Streifen bei schrägen Ebenen:** Horos tastet eine dünne MPR-Schicht mit nur ein bis zwei
  Proben je Bildpunkt ab; steht die Ebene fast, aber nicht genau achsparallel (nach Drehen in nur
  einer Ansicht), zerfällt das Bild dann in schwarze Zeilen. SekhVet nimmt mindestens vier Proben je
  Schichtdicke. Geometrie und Messungen ändern sich dadurch nicht.
- **Film-Export zeigt die ganze Ansicht:** In Horos ist ein QuickTime-Film einer MPR-Ansicht
  (3D-Rotation oder Stapel) oft nur ein Streifen in der Mitte, weil die mitgedrehte Nachbaransicht
  ihre Grösse aufzwingt; bei Exportgrösse 512 oder 768 wird zudem ein Quadrat ausgeschnitten.
  SekhVet exportiert Ausschnitt, Zoom und Drehung so, wie sie in der Ansicht eingestellt sind; 512/768
  verkleinern die ganze Ansicht (lange Seite), das Seitenverhältnis bleibt (seit Build 196). Ebenso beim
  DICOM-Export als Bildschirmfoto (MPR, CPR) mit 512/768: ganze Ansicht statt Quadrat, Pixelabstand
  passend umgerechnet (seit Build 197).
- **Zoom** (Checkbox in der MPR-Toolbar): koppelt den Zoom der drei Ansichten eines Fensters.
  Vorgabe aus; zwischen Fenstern folgt der Zoom je Ansicht immer. Der Knopf lässt sich über
  Customize Toolbar entfernen.
- **Rechtsklick ohne Ziehen** öffnet in jeder MPR-Ansicht das Werkzeugmenü wie im 2D-Viewer
  (seit Build 175 mit **3D Rotate**); mit gedrückter rechter Taste ziehen zoomt wie in Horos.
  Ein Linksklick neben das Menü schliesst es und greift gleich das Fadenkreuz bzw. startet das
  gewählte Werkzeug — vor Build 175 sprang dabei die Fensterung (sehr dunkel/sehr grau).
- **Icons:** die Orientierungsknöpfe (Axial, Coronal, Sagittal und ihre Gegenseite) zeigen ein
  Wirbel-CT im Knochenfenster, „3D MPR“ einen dorsalen MRT-Schnitt mit Fadenkreuz, „2D Orthogonal
  MPR“ drei Streifen eines Knie-CT; die Funktionen sind die von Horos.
- **Fadenkreuz-Trefferzonen** grösser als in Horos (Zentrum 18 px, Linien 12 px), einstellbar in
  Vet Tools › Display.
- **Ruhiger Cursor:** Horos wechselt den Mauszeiger je nach Position; SekhVet zeigt den Pfeil
  (abschaltbar in Display).
- CT mit sehr grossem Wertebereich wird ohne Rückfrage auf −1024…7168 HU beschnitten
  (der Horos-Dialog „High Dynamic Values" entfällt).

### 5.12 DICOMweb (Vet Tools › DICOMweb › DICOMweb Query (QIDO-RS / WADO-RS)…)

Horos spricht nur DIMSE (C-FIND/C-MOVE) und WADO-URI. SekhVet hat ein eigenes Fenster für
DICOMweb, das gegen Orthanc, dcm4chee und andere Server läuft.

1. **Knoten anlegen:** **+** legt „New node“ an; URL bis `/dicom-web` (z. B.
   `http://pacs.local:8042/dicom-web`), Benutzername. Das Passwort wird beim ersten Abruf
   abgefragt und im Schlüsselbund gespeichert (Basic Auth); ändern Sie URL oder Benutzer, fragt
   SekhVet es neu. Ein Knoten mit `http://` (unverschlüsselt), Passwort und Ziel ausserhalb des
   lokalen Netzes wird einmal mit einer Warnung bestätigt. Beim Knotenwechsel leert sich die
   Trefferliste.
2. **Suchen** nach Name, ID, Datum, Modalität; Zeitraum-Popup (Vorgabe **Today**; Any date,
   Yesterday, **Last 2 days** (gestern und heute), Last 3 days, Last 4 days, Last week, Last
   month) oder ein eigener Bereich in den Feldern „from YYYYMMDD“ / „to YYYYMMDD“. Ergebnis mit
   Serien, Bildzahl, Uhrzeit und Institution. Eine Kugel vor dem Namen zeigt, ob die Studie schon
   ganz (grün) oder teilweise (orange) in der lokalen Datenbank liegt, wie beim Horos-Q/R.
   Gezählt werden Bilder (Instanzen) wie auf dem Server: ein US-Cine-Loop zählt als ein Bild,
   nicht als seine Frames *(korrigiert in Build 187 — vorher konnte ein einziger Loop eine
   unvollständige US-Studie grün machen)*.
   *Aufbau (neu in 1.2):* die Zeilen lesen sich von oben nach unten **Node** · **Patient** (Name,
   Patienten-ID, Modalität, Institution, **Clear**, der blaue Knopf **Search**) · **Period**
   (Popup und die beiden Datumsfelder) · **Auto-refresh**. Return in einem beliebigen Feld sucht
   ebenfalls; **Clear** leert Name, ID und Modalität und setzt den Zeitraum auf Today. „The node
   may have more“ erscheint nur noch, wenn der Server die Liste wirklich gekappt hat (300 Studien
   oder seine Warnung 299).
3. **Retrieve:** markierte Studien oder einzelne Serien per WADO-RS laden; die Bilder gehen in
   die Datenbank. Grosse Studien werden gestreamt, nicht ganz im Speicher gehalten. Liegt von
   der Auswahl schon etwas hier (grüne oder orange Kugel), fragt SekhVet: **Only missing parts**
   (überspringt alles Grüne, holt nur unvollständige Serien), **Download everything again** oder
   Abbrechen. Alt-Klick auf Retrieve lädt alles ohne Frage.
   **Retrieve bleibt während eines Downloads bedienbar:** weitere Studien kommen in eine
   Warteschlange (ohne Doppel; die Statuszeile zeigt „Added to the queue: N — M waiting“). Ein
   fehlgeschlagener Abruf hält die Warteschlange nicht mehr an; Fehler stehen am Ende gesammelt
   da. Die Warteschlange merkt sich den Knoten nicht: wer während des Downloads den Knoten
   wechselt, holt den Rest vom neuen. **Stop** neben Retrieve bricht den laufenden Abruf samt
   Warteschlange ab.
   **Sortieren:** Klick auf einen Spaltenkopf sortiert die Studien (Datum/Uhrzeit beim ersten
   Klick neueste zuerst, erneuter Klick kehrt um); die Wahl bleibt gemerkt.
   Strukturierte Berichte (Dosisbericht, Untersuchungsbericht) werden als eigene Serie
   importiert und öffnen als gesetzte Seite. Berichtsarten, die die Datenbank nicht aufnimmt
   (z. B. Key Object Selection), tragen „report — not in the database“ und halten eine Studie
   nicht davon ab, grün zu werden.
4. **Senden aus der Datenbank (STOW-RS):** Studien oder Serien im Datenbankfenster markieren,
   dann entweder den Toolbar-Knopf **Send DICOMweb** drücken oder mit Rechtsklick **Send via
   DICOMweb ›** wählen; beide zeigen die Liste Ihrer Knoten (und „DICOMweb Nodes…“ zum
   Anlegen). Der Versand läuft im Hintergrund, der Fortschritt steht im Aktivitätsfenster und
   lässt sich dort abbrechen; am Ende kommt eine Mitteilung. Bestätigt der Server den Empfang
   nicht ausdrücklich, heisst es „NOT confirmed“ — dann im PACS nachsehen. Dasselbe tun **Vet
   Tools › DICOMweb › Send Selected Studies via DICOMweb ›** und der Knopf **Send** im DICOMweb-Fenster.

5. **Nach Institution filtern** *(neu in Build 167)*: Feld **Institution (partial; a; b)** in der
   Suchzeile — zeigt nur Studien, deren Institution den Text enthält (Gross-/Kleinschreibung und
   Akzente egal, mehrere Namen mit „;“ trennen). Zusätzlich hat **jeder Knoten seine Zuweiser-
   Liste:** **Choose…** liest alle Institutionen des Servers (mit Zahl der Studien; „(none)“ =
   Studien ohne Institution), Sie haken an, was angezeigt werden soll (**All** / **None**), und
   **Save**. Das Häkchen **Only the N chosen institutions** schaltet den Filter ein und aus
   (Vorgabe an). Von Hand bearbeiten lässt sich die Liste in der Spalte **Institutions filter
   (a; b; …)** der Knotenliste unten. Gefiltert wird in SekhVet, nicht auf dem Server; die
   Statuszeile nennt, wie viele Studien der Filter ausgeblendet hat („… hidden by the institution
   filter“). Der Server liefert höchstens 300 Studien je Suche — darum mit Zeitraum suchen.
6. **Automatisch aktualisieren (Auto-Q/R)** *(neu in Build 167)*: Popup **Auto-refresh** (Off,
   Every 1 / 3 / 5 / 10 / 15 / 30 min.) wiederholt die Suche mit den aktuellen Feldern — auch bei
   geschlossenem Fenster und nach einem Neustart (dann Zeitraum Today, Knoten und Institution wie
   zuletzt, Name/ID/Modalität leer). Aufgeklappte Studien und die Markierung bleiben stehen; die
   Statuszeile zeigt Uhrzeit und neue Treffer („Auto-refresh 14:05, 2 new: …“). Häkchen
   **Retrieve new studies automatically** holt danach jede gezeigte Studie, die noch nicht (ganz)
   hier ist, per WADO-RS — nur mit gesetztem Zeitraum. *Ab Build 187:* SekhVet wartet, bis die
   Bildzahl auf dem Server eine Dreiviertelminute lang gleich bleibt (Statuszeile „N still
   arriving“), und holt dann; liegt danach noch nicht alles hier — Abbruch, Netzfehler, Bilder
   nachgereicht —, versucht es SekhVet nach 3 und nach 10 Minuten noch einmal (nur die fehlenden
   Serien), höchstens dreimal je Bildzahl. Kommen auf dem Server Bilder dazu, beginnt die Zählung
   neu. Was gerade ansteht, zeigt der Tooltip der Kugel („Auto-retrieve failed (try 1 of 3) —
   next try at 09:06“, „… gave up after 3 tries — use Retrieve“). **Stop** nimmt die gestoppten
   Studien aus dem automatischen Abruf, bis der Server mehr Bilder davon hat; Auto-Retrieve aus-
   und wieder einschalten setzt alle Versuche zurück.
7. **Komprimiert laden** *(neu in Build 184)*: Häkchen **Compressed transfer (JPEG-LS,
   lossless)** direkt über **Retrieve** (Vorgabe an, bleibt gemerkt). SekhVet bittet den Server,
   die Bilder vor dem Senden verlustfrei als JPEG-LS zu packen: eine CT braucht rund ein Drittel
   der Datenmenge (gemessen an Orthanc 1.13: 72 → 27 MB je Serie), spürbar schneller in langsamen
   oder mobilen Netzen. Die Pixelwerte bleiben bitgleich. Gilt nur für Studien bzw. Serien aus
   CT, MR, DX, CR, MG, PX, IO (plus SR/KO/PR); **Ultraschall**, Angiographie oder eine unbekannte
   Modalität kommen immer unkomprimiert — Cine-Schleifen müsste der Server dafür ganz in seinen
   Arbeitsspeicher entpacken, was ihn zum Absturz bringen kann. Kann der Server nicht
   komprimieren (Fehlerantwort oder abgebrochener Strom), holt SekhVet denselben Auftrag einmal
   unkomprimiert; die Statuszeile sagt es. Auch der automatische Abruf (6) folgt dem Häkchen.
8. **Patient abfragen** *(neu in 1.2)*: wie „Query Selected Patient from Q&R Window“ in Horos,
   aber per DICOMweb — alle Studien eines Patienten auf dem Server, jeden Datums, zum Holen bereit.
   - **Aus der Datenbank:** Studie (oder eine ihrer Serien) markieren, Rechtsklick → **Query
     Selected Patient via DICOMweb…**; ebenso unter **Vet Tools › DICOMweb › DICOMweb: Query Selected
     Patient…** oder mit **Shift-Klick** auf den Toolbar-Knopf **DICOMweb**. Gefragt wird der im
     DICOMweb-Fenster gewählte Knoten.
   - **In der Ergebnisliste:** Rechtsklick auf eine Studie → **All Studies of This Patient**.
     Dasselbe Menü bietet **Retrieve (WADO-RS)** und **Copy Patient ID**.
   - SekhVet sucht nach der **Patienten-ID** mit Zeitraum **Any date**; der Fenstertitel lautet
     „— Patient <ID>“, die Statuszeile „Patient <ID>: N studies“. Eine Studie ohne Patienten-ID
     wird stattdessen über den Namen gesucht; ohne ID und Namen wird nichts gesucht.
   - **Mehrere Namen unter einer ID** (zwei Praxen vergeben dieselbe Nummer) meldet die
     Statuszeile: „careful: 2 different patient names under this ID“. Vor dem Holen die Spalte
     Name prüfen. Die Institutionsfilter (5) bleiben aktiv.
   - Ihre Liste (Felder und Zeitraum, z. B. Today) bleibt gemerkt: **◀ Back to the List** neben
     dem Knoten stellt sie wieder her und sucht neu. **Der Auto-Refresh (6) pausiert, solange ein
     Patient gezeigt wird** — er ersetzt also weder die Patientenliste noch holt er mit
     automatischem Abruf die ganze Krankengeschichte; die Statuszeile sagt „auto-refresh
     paused“. Eine getippte Suche nach jemand anderem oder das Schliessen des Fensters führt
     ebenfalls zur Liste zurück.

Toolbar-Knöpfe **DICOMweb** (Abfrage) und **Send DICOMweb** in der Datenbank neben „Query".
Die klassischen Horos-Locations (DIMSE) bleiben unverändert nutzbar.

### 5.13 Bild / PDF als DICOM (Vet Tools › Import › Import Image / PDF as DICOM…)

Fotos, Screenshots, Laborbefunde und Überweisungen in die Studie legen.

- Formate: JPG, PNG, TIFF, GIF, BMP, HEIC, PDF.
- **Mit markierter Studie** zeigt der Dialog nur Datei, Zielstudie, Serienbeschreibung und
  Modalität (OT, XC, ES, DX, US): Return importiert, Esc bricht ab. Das Fenster schliesst sich,
  die Serie erscheint in der Studie. Patientendaten und Study-UID kommen aus der Studie.
- **Direkt auf eine Studienzeile ziehen:** Diese Studie wird markiert und ist das Ziel.
- **New patient** ist für Bilder, die zu keiner Studie gehören: Ein Name genügt, die Felder
  sind leer. Die Patient ID entsteht von selbst
  (`IMP-` + Datum und Uhrzeit), jeder solche Import ist darum ein eigener Patient. Weitere
  Bilder desselben Tiers: Studie markieren und anhängen. **More details…** blendet ID,
  Geburtsdatum, Geschlecht, Studienbeschreibung (zum Beispiel die Region), Datum,
  Serienbeschreibung und Modalität ein; alles ist freiwillig.
- **PDF seitenweise als Bilder** (150 dpi) oder als Encapsulated PDF; die Wahl erscheint nur,
  wenn ein PDF dabei ist. Bilder werden als Secondary Capture (RGB) geschrieben.
- Solche Dateien, die man in die Datenbank zieht oder per **File › Import** wählt, landen
  automatisch in diesem Dialog.

### 5.14 Display (Vet Tools › Display (Screen Area, Annotations, MPR)…)

- **Screen Area:** je Bildschirm festlegen, welchen Teil die Viewer-Fenster belegen
  (Brüche wie „rechte 2/3" oder ein Pixelrechteck). Offene Viewer werden sofort neu gekachelt.
  Ersetzt Magnet & Co. am breiten Monitor. *(Seit 1.2 nur noch hier; das Popup **Screen** in der
  Viewer-Toolbar gibt es nicht mehr, es zeigte nicht immer den gültigen Wert.)*
- **Arbeitsplätze — mehrere Monitore** *(neu in Build 188)*: Die Viewer-Fläche gilt je
  **Kombination angeschlossener Monitore**. Beispiel 2 × 27": Monitor 1 ganz, auf Monitor 2 nur
  die linke Hälfte, die rechte bleibt frei für den Befund (z. B. Pages oder Word). Am Laptop allein
  oder am 49-Zöller gelten wieder die dort gewählten Flächen. SekhVet erkennt die Monitore an
  Hersteller, Modell und Seriennummer, nicht an der Reihenfolge, in der macOS sie aufzählt; zwei
  baugleiche Monitore ohne Seriennummer unterscheidet es nach ihrer Lage (links/rechts). Je
  Arbeitsplatz merkt sich SekhVet auch die Auswahl **Screens used for viewers** (Einstellungen ›
  Viewers) und die Lage des Datenbankfensters. Beim An- oder Abstecken stellt SekhVet alles von
  selbst um und kachelt offene Viewer neu.
  - Neue Monitor-Kombination: Zuerst gilt auf jedem Monitor die ganze Fläche. Einmal fragt
    SekhVet, ob man sie einrichten will (**Set Up Screens…** öffnet dieses Fenster).
  - Im Fenster stehen die Monitore mit Namen und Lage („2 · DELL U2723QE (right)“), darüber der
    erkannte Arbeitsplatz.
  - **Don't use this screen** (letzter Eintrag im Popup des Monitors): SekhVet lässt diesen
    Monitor in dieser Kombination ganz aus. Dort öffnen sich keine Viewer und keine neuen Fenster;
    das Datenbankfenster und andere offene Fenster wandern auf einen benutzten Monitor. Ein anderer
    Eintrag im Popup holt den Monitor zurück. Mindestens ein Monitor bleibt in Betrieb, darum ist
    der Eintrag am letzten benutzten Monitor gesperrt. Zieht man ein Fenster von Hand hinüber,
    bleibt es dort; Viewer kommen beim nächsten Kacheln zurück. Dahinter steht dieselbe Liste wie
    **Screens used for viewers**, nur räumt jene Einstellung keine Fenster weg.
  - **Teilfläche und Datenbankfenster** *(neu in 1.2)*: Horos hält den Monitor frei, auf dem das
    Datenbankfenster steht. Hat ein Monitor des Arbeitsplatzes eine Teilfläche (Hälfte, Drittel,
    Pixelrechteck), gilt das nicht mehr: Der Rest dieses Monitors ist der Platz für das
    Datenbankfenster, und alle Monitore nehmen Viewer auf. Öffnet man weniger Serien, als Monitore
    da sind, kommen sie zuerst auf die Monitore mit ganzer Fläche, dann auf die mit Teilfläche, je
    von links nach rechts. Beispiel: links ein Monitor mit rechter Hälfte, rechts einer ganz — eine
    einzelne Serie öffnet ganz auf dem rechten. Das Datenbankfenster gehört dann in die freie
    Hälfte; dorthin gezogen, bleibt es je Arbeitsplatz dort. Mit lauter ganzen Flächen bleibt
    alles wie in Horos.
  - **Identify Screens** blendet auf jedem Monitor für ein paar Sekunden Nummer, Name und
    Viewer-Fläche ein; die Fläche ist blau getönt, ein ausgelassener Monitor grau.
  - **Use Front Viewer's Place**:
    ein Viewer-Fenster dorthin ziehen und auf die Grösse bringen, wo die Viewer hin sollen,
    dann klicken. Liegt es nahe an einer Hälfte oder einem Drittel, rastet SekhVet darauf ein,
    sonst gilt das genaue Rechteck.
  - Nach dem Update übernimmt der erste Arbeitsplatz die bisher gewählten Flächen.
- **Annotations:** Schrift, Grösse (Vorgabe Helvetica Bold 14; „Classic (1 px shadow)“ und
  „classic: Geneva 12“ stellen das Horos-Aussehen her), Textfarbe (Vorgabe weiss, „ROI color
  (classic)“ = je Messung ihre Farbe), Kontur/Kasten für Messtexte, Ecken-Text und die Werte der
  HD-Messungen: Popup mit dem Horos-Original, **Outline** (nur Kontur, **Vorgabe**),
  „Semi-transparent box“ und „Outline and box“; Kastenfarbe und Deckkraft bleiben wählbar.
  Änderungen greifen sofort. Schrift im Bild erscheint auf jedem Bildschirm in voller Farbe und
  Deckkraft.
- **Measurements:** Häkchen **Measurement navigator: thumbnails of the images with measurements**
  (Messungen-Navigator, 5.24), Häkchen **Magnified view in a corner while measuring** (Messlupe, 5.21),
  Popup **Magnifier size (of the shorter side)** 25–75 % (Vorgabe 55 %) und **Line width (px)**
  getrennt für Linien, Flächen und Pfeile (1–10) mit Knopf **Apply to open**. Häkchen **Length with
  two clicks (click start, click end; Esc cancels)** *(seit 1.2.1, Vorgabe aus)*: ein Klick setzt den
  Anfang, die Linie folgt der Maus mit laufender Länge, ein zweiter Klick setzt das Ende. Esc, ein
  anderes Werkzeug oder ein anderes Bild bricht ab. Ziehen geht weiterhin; die Länge wird gleich
  berechnet wie beim Ziehen. Nur im 2D-Viewer.
- **Overlay:** die Tasten für die nächste und die vorige Serie im Overlay (5.20); Vorgabe `<`
  und `y`.
- **Eck-Informationen (Preferences › Annotations):** die Vorgabe zeigt oben links
  Bildgrösse, WL/WW und Mausposition; oben Mitte Orientierung und Patient Orientation; oben
  rechts Patient-ID, Studien- und Serienbeschreibung; unten rechts MR-Daten, Aufnahmedatum und
  Aufnahmedauer. **CT** hat einen eigenen Eintrag, der unten links kVp, mA und mAs zeigt; CBCT-Studien
  werden als Modalität CT gespeichert und bekommen dasselbe. Eine selbst gespeicherte Belegung
  bleibt erhalten.
- **Appearance (hell/dunkel, Dark Mode):** System / Light / Dark, Vorgabe Dark. **Light** stellt
  SekhVet dauerhaft hell, **System** folgt macOS (Systemeinstellungen › Erscheinungsbild). Gilt
  sofort für alle Fenster.
- **Toolbar pictures:** Small animal / Equine. Bilder der 3D- und MPR-Knöpfe und der Knöpfe
  axial, dorsal und sagittal, aus Kleintier-CT (Vorgabe) oder aus Pferde-CT (Fesselgelenk, Zehe,
  Kopf, Halswirbelsäule). Wechselt sofort, auch in offenen Fenstern.
- **Modality colours:** Studien- und Serienzeilen in der Datenbank nach Modalität getönt
  (CT blau, MR violett, Röntgen grün, US orange …). Abschaltbar.
- **Magnetic windows:** ab Werk aus, Fenster bleiben frei verschiebbar.
- **Knöpfe, die nicht mehr passen (More):** auf einem kleinen Bildschirm oder mit zwei MPR-Fenstern
  nebeneinander versteckt die Werkzeugleiste Knöpfe hinter ». **More** ganz links in der 2D- und
  MPR-Leiste (oder Vet Tools › Show Hidden Toolbar Buttons, **⌥⌘T**) klappt sie als Streifen unter der
  Leiste auf, voll bedienbar (Popups, Regler, Schalter). Esc, ein Klick ins Bild oder nochmals **More**
  klappt ihn zu; die Leiste selbst bleibt, wie sie ist.
- **MPR:** Trefferzonen, statischer Cursor, MPR-Sync, Kachelung, Einrasten an den Bildschirmkanten (5.10), Zoom-Sync, WL/WW-Sync, Ansichtsgrössen.
- Die Bildschirm-Zeilen (Screen Area) folgen neu angeschlossenen Bildschirmen von selbst; die
  Werte gehören zum jeweiligen Arbeitsplatz (siehe oben).

### 5.15 Rückmeldung und Beitrag

Die drei Einträge stehen unter **Vet Tools › Help & About**.

- **Send Feedback…** öffnet eine E-Mail an das SekhVet-Postfach mit ausgefüllter Vorlage
  (Build, macOS, was passiert ist). Bilder mit Patientendaten vorher beschneiden oder
  anonymisieren.
- **Contribute to SekhVet…** zeigt zwei Zahlungs-QR (Swiss QR-Rechnung in CHF, GiroCode in EUR)
  mit IBAN zum Kopieren. Kein Zahlungsdienstleister dazwischen, Betrag frei, keine
  Gegenleistung.
- **Dictate with VoiceInk** führt zum Partnerlink der Diktiersoftware.
- **GitHub:** Fehlermeldungen und Wünsche können auch als Issue unter
  https://github.com/3v3nFloW/sekhvet/issues eingetragen werden. Gleiche Regel: keine
  Screenshots mit Besitzer- oder Tiernamen.

### 5.16 Ultraschall: Kalibrierung vom Nachbarbild *(experimentell)*

Manche Ultraschallgeräte schreiben einzelne Standbilder ohne Kalibrierdaten (keine
Ultraschall-Region und kein Pixelabstand); Längenmessungen zeigen dort nur Pixel. SekhVet
übernimmt dann die Kalibrierung eines anderen Bildes derselben Serie, sofern beide gleich gross
sind und am rechten Rand dieselbe skalenartige Tiefenskala zeigen (die Skalenstreifen werden
verglichen). Der Messtext trägt den Zusatz „US calibration from image N“ (bei Mehrbild-Dateien
„image N, frame M“), damit die Herkunft sichtbar bleibt. Cine-Loops dienen nie als Quelle.
**Ab Werk nur für Mindray-Geräte aktiv**, dem einzigen bisher geprüften Hersteller (Vetus 9).
Für andere Hersteller lässt sich die Funktion im Terminal freischalten, z. B. für Esaote:
```
defaults write vet.kappa1.sekhvet.horos SekhmetUSCalibrationFallbackVendors -array Mindray Esaote
```
und ganz abschalten mit
```
defaults write vet.kappa1.sekhvet.horos SekhmetUSCalibrationFallback -bool NO
```
Stimmt eine geborgte Kalibrierung bei Ihrem Gerät nicht, schalten Sie die Funktion ab und melden
Sie das Gerätemodell.

### 5.17 Fenster tauschen / rotieren (⌘H)

**⌘H**, der Toolbar-Knopf **Swap** (im 2D-Viewer neben Point, im MPR-Fenster hinter Zoom-Sync und WL/WW)
oder **Vet Tools › Swap / Rotate Windows** ordnet die offenen Fenster um:

| Offen | Ergebnis |
|---|---|
| zwei MPR-Fenster | sie wechseln die Seite samt ihrer 2D-Serien; jedes MPR liegt wieder über seiner Serie |
| drei oder mehr MPR-Fenster | jedes MPR rückt samt Serie einen Platz weiter |
| kein oder ein MPR, zwei 2D-Serien | die beiden 2D-Fenster tauschen die Plätze |
| kein oder ein MPR, drei oder mehr 2D-Serien | jedes Fenster rückt einen Platz nach rechts, das letzte kommt nach vorne: `[A][B][C]` → `[C][A][B]` |

Gezählt wird je Bildschirm von links nach rechts, dann zeilenweise von oben. Das aktive Fenster
bleibt aktiv; Fensterung, Fadenkreuz und Spine-Labels bleiben unberührt. Serien, die über
mehrere Bildschirme verteilt sind, können dabei den Bildschirm wechseln. **⌘H blendet SekhVet
nicht mehr aus;** „Hide SekhVet“ steht weiter im SekhVet-Menü, ohne Kürzel, ⌥⌘H (Hide Others)
bleibt. Eine andere Taste: Systemeinstellungen › Tastatur › Tastaturkurzbefehle ›
App-Tastaturkurzbefehle, Menütitel „Swap / Rotate Windows (MPR with their 2D series, else 2D
series)“.

### 5.18 Import aus anderen Datenbanken (Einstellungen › Database › Import from Other Databases… oder Vet Tools › Import)

Für den Umstieg von Horos, OsiriX, HorliX oder Miele-LXIV: Die Studien einer anderen
Datenbank werden in die SekhVet-Datenbank kopiert. In der Symbolleiste der Datenbank heisst der
Knopf **Import Databases** (Horos: „Migration Assistant“).

- **Gefunden werden** automatisch jeder Ordner in `~/Documents` mit einem `DATABASE.noindex`
  (z. B. „OsiriX Data", „Horos Data") und die eigenen Speicherorte aus den Einstellungen von
  OsiriX und Horos. Eine Datenbank anderswo (externe Platte) über **Choose Folder…** wählen.
- **Importieren** kopiert alle Bilder der markierten Datenbank; der Fortschritt steht im
  Aktivitätsfenster, man kann weiterarbeiten. Die **Quelle wird nur gelesen**, nie verändert.
- Bilder, die schon in SekhVet liegen, werden erkannt (SOPInstanceUID) und **nicht doppelt**
  angelegt — ein zweiter Import derselben Datenbank holt nur Neues.
- ROIs, die als DICOM (SR) in der Datenbank liegen, kommen mit. **Nicht** übernommen werden
  Alben und Berichte; Einstellungen holt der eigene Dialog in 5.27.
- Beim ersten Start mit gefundener Fremddatenbank weist SekhVet einmal darauf hin.
- Warum „SekhVet Data" und nicht „Horos Data": SekhVet ist ein eigenständiger Fork; der
  eigene Datenordner hält die Horos-Datenbank unberührt (und die Marke „Horos" aus SekhVet heraus).

*Die Idee stammt von Hiroaki Inomata (PHORLIX) — herzlichen Dank für die freundliche
Zustimmung zu dieser eigenen Umsetzung.*

### 5.19 Suche nach Besitzer, Tier und Beschreibung

**Name** *(seit 1.2.1)*. Der Suchtyp **Patient Name** (Vorgabe) findet das erste Suchwort am Anfang
**jedes** Namensteils, nicht mehr nur am Anfang des ganzen Namens.
Bei Namen der Form „Besitzer^Tier“ findet also der Nachname des Besitzers die Studie ebenso wie der
Name des Tiers: „Bello“ und „Muster“ finden beide „Muster^Bello“, „Mus“ findet auch „Anna Muster“.
Als Grenze zwischen Namensteilen zählen Leerzeichen, ^, Komma, Bindestrich, / und Punkt. Mitten im
Wort sucht Patient Name nicht („max“ findet nicht „Almaxo“); dafür ein * voranstellen („*max“).
Weitere Wörter dürfen wie bisher irgendwo im Namen stehen. Die Suche über **alle Felder** findet
Besitzer und Tier ebenso; ab drei Zeichen trifft sie dort wie bisher auch mitten im Wort. Abfragen an
ein PACS suchen weiter nach dem Namensanfang.
**Display only this patient** (Kontextmenü der Datenbankliste) zeigt *seit 1.2.1* nur die Studien
dieses Patienten (Name, Patienten-ID und Geburtsdatum, wie bei den früheren Studien). Tiere mit
ähnlichem oder vertauschtem Namen („Bello^Max“ zu „Max^Bello“) erscheinen nicht mehr. Tippt man danach
etwas anderes ins Suchfeld, gilt wieder die Namenssuche.

**Beschreibung.** Im Datenbankfenster sucht der Suchtyp **Description** (früher „Study Description") in der
Studien- **und** in der Serienbeschreibung — „lat", „VD" oder „Thorax" finden die Studie auch,
wenn die Projektion nur in der Serie steht. Die Suche über **alle Felder** (ab drei Zeichen)
schliesst die Serien ebenfalls ein. PACS-Abfragen suchen weiter nur auf Studienebene.

### 5.20 Overlay: Serien überlagern (Knopf „Overlay“ im 2D-Viewer)

Nativ, Kontrastmittel und Knochenkern **derselben Untersuchung im selben Fenster** betrachten:
Schicht, Zoom und Ausschnitt bleiben beim Umschalten stehen, als blättere man zwischen Folien.
Nur CT und MRT in Graustufen, nur im 2D-Viewer; die Serien brauchen denselben Frame of Reference
(sonst Meldung, kein Overlay). Höchstens vier Serien; jede weitere Serie wird auf das Raster
der Serie im Fenster umgerechnet (trilinear geglättet, etwa 0,4 GB Speicher je CT-Serie).

- **Knopf „Overlay“** in der Viewer-Symbolleiste (neben „Swap“) sucht die passenden Serien
  von selbst: gleiche Modalität, mindestens zehn Bilder, kein Topogramm, gleiche Region, bei MRT
  dieselbe Ebene. Vorgeschlagen werden nur Serien, die mindestens die Hälfte der Schichten der
  Serie im Fenster abdecken. Reihenfolge je Kern (Weichteil, Knochen, Lunge): Native · Arterial ·
  Venous · Contrast · Delayed, z. B. „Native · Arterial · Venous“ oder „Native · Contrast ·
  Native bone · Contrast bone“. Als Kontrast gelten Serien mit „KM“, „contrast“, „post“, „T1+C“ …
  und *seit 1.1* auch „arteriell“, „venös“, „portal“, „spät“ / „delayed“; ohne solches Wort
  entscheidet das DICOM-Feld *Contrast/Bolus Agent*. „pre KM“, „vor KM“, „ohne KM“, „without /
  non contrast“, „plain“ gelten als nativ. Danach stehen in der Symbolleiste **Chips** je Serie,
  **▾** (Auswahl) und **✕** (beenden).
- **Findet der Knopf nichts**, bleibt er gedrückt und wartet: die nächste Serie, die Sie aus der
  Serienleiste aufs Bild ziehen, wird überlagert (eine Meldung sagt das; ein zweiter Klick
  schaltet den Knopf wieder aus).
- **Serie aufs Bild ziehen** fragt nicht mehr nach: Overlay aus → die Serie wird gezeigt wie in
  Horos; Overlay an → die Serie kommt dazu; liegt sie schon im Overlay → es wird nur
  umgeschaltet. *Seit 1.1.4:* Passt die Serie nicht ins Overlay (andere Untersuchung oder
  Modalität, schon vier Serien, anderer Bezugsrahmen), beendet SekhVet das Overlay und zeigt die
  gezogene Serie — ohne Meldung, das Fenster muss nicht mehr geschlossen werden. Messungen bleiben
  an der Bezugsserie gespeichert; ein offenes MPR- oder 3D-Fenster dieser Serie wird dabei
  geschlossen. Ein Klick auf eine Miniatur zeigt die Serie immer normal und beendet das Overlay.
- **▾ Auswahl** *(neu gestaltet in 1.1, Auswahlfenster neu in 1.2)*: Ein Klick auf **▾** öffnet ein
  kleines Fenster, das **offen bleibt**, während Sie mehrere Serien an- und abhaken; jede Änderung
  wirkt sofort, ein Klick daneben schliesst es. Oben steht je Kern ein **Ein-Klick-Knopf**, z. B.
  „Soft tissue: Native · Arterial · Venous“ — er zeigt genau diese Serien. Darunter alle Serien
  der Untersuchung, gruppiert nach **Soft tissue / Bone / Lung**, mit einem Haken je Serie. Die
  Serie, von der aus Sie gestartet haben, trägt „(base series)“. Auch sie lässt sich abhaken
  *(neu in 1.2)*: Sie verschwindet dann aus Chips und Durchschalten, bleibt aber die Bezugsserie
  (ihr Raster gilt für alle Serien, die Messungen werden an ihr gespeichert) und belegt weiter
  einen der vier Plätze. Ein Ein-Klick-Knopf ohne die Bezugsserie blendet sie ebenso aus. Eine
  Serie bleibt immer sichtbar; zum Beenden **✕**. Das Ausblenden der Bezugsserie wird nicht gemerkt.
  Deckt eine Serie nur einen Teil davon ab, steht dahinter „· covers 37 %“. Abgewählte Serien
  bekommen keinen Chip und werden übersprungen (bleiben geladen). Sind schon vier Serien geladen,
  baut SekhVet das Overlay beim Anhaken neu auf, ohne die abgewählten. Bei CT merkt sich SekhVet die
  abgewählte **Art** (z. B. „Contrast bone“) und lädt sie beim nächsten Overlay gar nicht erst;
  im Auswahlfenster wieder anhakbar. Das Abwählen einer Serie, die nur einen Teil abdeckt, wird nicht gemerkt.
- **Serie ohne Bilder an dieser Stelle** *(neu in 1.1)*: Reicht die sichtbare Serie nicht bis zur
  aktuellen Schicht (z. B. ein KM-Thorax zu einem nativen Ganzkörper-CT), steht oben im Bild
  „Contrast: no images at this level“ statt einer leeren grauen Fläche.
- **Tasten:** `<` nächste Serie, `y` vorige (umstellbar in Vet Tools › Display, Zeile „Overlay“).
  Sie wirken nur, solange ein Overlay läuft und das Bild den Fokus hat. `y` ist in Horos das
  Fadenkreuz-Werkzeug des Orthogonal-MPR; während eines Overlays schaltet es die Serie.
- **Fensterung je Serie** wird gemerkt: die Knochenserie bleibt im Knochenfenster, die
  Weichteilserie im Weichteilfenster, auch im MPR.
- **Messungen sind geteilt:** eine Länge oder ein Oval steht in allen Serien des Overlays an
  derselben Stelle; gespeichert wird sie nur an der Serie, von der aus das Overlay gestartet
  wurde. Frühere, eigene Messungen der anderen Serien sind währenddessen ausgeblendet (Chip
  „(n hidden)“) und bleiben gespeichert.
- **Flächen-ROI (Oval, Rechteck, Polygon, Stift):** Mean und SD gelten für die gerade sichtbare
  Serie. Dazu kommt die Zeile **„Native 42 · Contrast 168 · Δ +126 HU“** (nur zwischen Serien
  desselben Kerns; bei MRT das Enhancement in Prozent). Mit mehreren Phasen bekommt jede Phase ihr
  eigenes Δ gegenüber nativ: **„Native 42 · Arterial 180 (+138) · Venous 150 (+108) HU“**. Im MPR rechnet das Oval ebenfalls je
  Serie neu, die Δ-Zeile gibt es dort nicht.
- **Overlay im MPR:** Die MPR-Symbolleiste hat denselben Knopf **Overlay** mit Chips, **▾** und
  **✕**. Ein MPR aus dem Overlay-Fenster enthält alle Serien; `<`, `y` und die Chips schalten MPR
  und 2D gemeinsam. Starten Sie das Overlay im MPR, nehmen Sie über **▾** eine Serie dazu oder
  beenden Sie es mit **✕**, schliesst SekhVet das MPR kurz, ändert das Overlay im 2D-Fenster und
  öffnet das MPR an derselben Stelle wieder: gleiche Ebenen, gleicher Zoom, gleiche Fensterlage,
  gleiche sichtbare Serie. Das dauert je nach Serie ein paar Sekunden. **Schneller geht es, wenn
  Sie das Overlay im 2D-Fenster starten und erst danach das MPR öffnen.** Ein minimiertes MPR oder
  ein offenes Volume Rendering derselben Serie sperrt das weiterhin (Meldung).
- Während eines Overlays sind Revert, LUT, SUV und DICOM-Overlays nicht verfügbar („post
  processed“), der 4D-Regler und Play sind grau. Eine Bezugsserie mit gemischten Bildgrössen
  oder nicht parallelen Schichten wird abgelehnt.
- Grenzen: höchstens vier Serien gleichzeitig; die Phase kommt nur aus dem Seriennamen bzw. dem
  Feld *Contrast/Bolus Agent*, nicht aus Bolus-Tracking oder Zeitstempeln.

### 5.21 Lupe (Messlupe und freie Lupe)

- **Messlupe:** beim Ziehen einer **Längenmessung** (auch beim Nachziehen eines Endpunkts)
  erscheint in der Ecke, die am weitesten vom Zeiger entfernt ist, ein vergrössertes Feld; die
  Ecke bleibt während der Messung stehen. Nur bei der Länge, nicht bei Oval & Co. Abschaltbar
  unter Vet Tools › Display › Measurements, Häkchen „Magnified view in a corner while measuring“.
  Mit **Länge mit zwei Klicks** (5.14) steht sie vom ersten bis zum zweiten Klick.
- **Freie Lupe:** **Hochstelltaste** halten, das Feld folgt neben dem Zeiger; der echte Zeiger
  bleibt im Bild sichtbar. Geht auch mit aktivem Messwerkzeug, ausser der Zeiger steht gerade
  auf einer Messung.
- **Zoom** mit `+`/`−`, `→`/`←` oder dem Scrollrad (1,5- bis 12-fach, Vorgabe 3-fach); **Grösse**
  mit `↑`/`↓` oder dem Popup „Magnifier size (of the shorter side)“, 25–75 %, Vorgabe 55 %.
- Gilt im 2D-Viewer und in den MPR-Ansichten (dort ohne Fadenkreuz in der Lupe).

### 5.22 Fusion und Subtraktion (Horos-Funktion, in SekhVet repariert)

Zieht man das Bild eines Viewers auf einen anderen, bietet Horos **Subtraction** und
**Multiply** an. SekhVet verrechnet dabei jede Zielschicht mit der Maskenschicht **am selben
Ort** (gleicher Frame of Reference oder dieselbe Untersuchung), nicht mehr mit der Schicht
gleicher Nummer; Zielschichten ausserhalb der Maske werden geleert. Ein Sync der Fenster ist
nicht nötig, die Fensterreihenfolge spielt keine Rolle. **Ctrl** beim Wählen verrechnet Bild
für Bild nach Nummer, **Option** liefert den Betrag der Differenz. Stammen beide Serien aus
Untersuchungen ohne gemeinsame Koordinaten, wird bei gleicher Schichtzahl nach Nummer, sonst
anteilig zugeordnet.

### 5.23 Freies Drehen (Werkzeug „Rotate“)

Mit dem Werkzeug **Rotate** (auch ⌘⌥-Ziehen) folgt das Bild der Maus um die Mitte der Ansicht.
Nahe der Mitte ist die Drehung gedämpft, damit kleine Mausbewegungen kleine Winkel ergeben;
weiter aussen dreht das Bild genau mit der Maus. Gilt im 2D-Viewer, im 3D-MPR und im Curved
MPR; im MPR dreht jede Ansicht um ihre eigene Mitte. Doppelklick mit dem Werkzeug dreht um 90°
(mit Hochstelltaste) oder 180° (mit Option), die Pfeiltasten drehen in 3°-Schritten.

### 5.24 Messungen-Navigator (Knopf „Measurements“ im 2D-Viewer) *(neu in Build 167)*

Sobald eine Serie Messungen (ROIs) hat, erscheint am unteren Bildrand eine Leiste mit einem
Vorschaubild je Schicht mit Messung — Fensterung, Drehung und Spiegelung wie im Viewer, die
Messungen in ihrer Farbe. Darunter steht die Schichtnummer (wie in der Bildecke), bei mehreren
Messungen auch deren Zahl; der Tooltip nennt die Namen. Die angezeigte Schicht ist gelb umrandet.

- **Klick** auf ein Vorschaubild springt auf diese Schicht; synchronisierte Viewer ziehen mit wie beim
  Scrollen.
- **Papierkorb** rechts in der Leiste (oder Symbolleisten-Knopf **Delete All**) löscht nach
  Rückfrage alle Messungen der Serie (der Symbolleisten-Knopf die des Viewers, in den zuletzt geklickt
  wurde; die Rückfrage nennt die Serie); gesperrte bleiben, **⌘Z** holt alles zurück (dasselbe wie
  Horos' ROI › Delete All ROIs).
- **x** links blendet den Navigator aus. Wieder ein: Symbolleisten-Knopf **Measurements** oder
  Vet Tools › Display, Häkchen **Measurement navigator: thumbnails of the images with
  measurements** (Vorgabe an).

Die Leiste liegt über dem Bild, das Bild verschiebt sich nicht. Gezeigt werden bis zu 400
Schichten mit Messung; bei mehr als in die Breite passen, lässt sich die Leiste seitlich rollen.

### 5.25 Studien-Datenbanken (File › New Database Folder…) *(neu in Build 175)*

Für eine Studie oder Fallsammlung lässt sich eine eigene Datenbank anlegen, z. B. auf einer
externen SSD — die Arbeitsdatenbank bleibt frei davon.

- **Anlegen:** File › **New Database Folder…**, Ordner wählen (z. B. `/Volumes/SSD/Studie-CT`).
  SekhVet legt darin `SekhVet Data` an; die Datenbank erscheint links unter **Sources**.
- **Wechseln:** Klick auf den Eintrag unter Sources; der Fenstertitel nennt die gezeigte Datenbank.
- **Füllen:** bei gezeigter Studien-Datenbank Dateien/Ordner ins Fenster ziehen oder File › Import.
  Damit die Bilder wirklich auf der SSD liegen, in den Einstellungen › Database das Kopieren in den
  Datenbankordner eingeschaltet lassen. Auch Vet Tools › Import › Import Image / PDF as DICOM schreibt in die
  gezeigte Datenbank.
- **Auswerfen** *(neu in Build 179)*: Studien-Datenbanken auf einer externen Platte haben unter Sources
  rechts ein ⏏. Ein Klick zeigt wieder die Haupt-Datenbank, schliesst deren Viewer, gibt die
  Studien-Datenbank frei und wirft die Platte aus — SekhVet muss dafür nicht beendet werden. Läuft
  noch ein Import auf die Platte, sagt SekhVet das und wirft nicht aus. Ist die Platte nicht
  angeschlossen, meldet ein Klick auf den Eintrag genau das.
- **Wieder öffnen:** File › **Open Database Folder…**; eine SSD mit `SekhVet Data` direkt im obersten
  Ordner erscheint beim Einstecken von selbst unter Sources.
- **Eingänge bleiben in der Haupt-Datenbank:** Was vom PACS kommt (DICOM-Listener, Query/Retrieve,
  DICOMweb samt Auto-Retrieve), landet immer in der Haupt-Datenbank, auch während eine
  Studien-Datenbank gezeigt wird. Schalter: Einstellungen › Listener, **Incoming and shared files are
  always linked to the default database** (Vorgabe an seit Build 175).

- **Roter Eintrag unter Sources:** der Datenträger ist nicht angeschlossen — nicht kaputt. Nach dem
  Einstecken ist der Eintrag wieder normal.
- **Eintrag entfernen:** Einstellungen › Locations, Kasten „Local – SekhVet Databases files /
  folder“, Zeile wählen, **⌫**. Das entfernt nur den Verweis; die Daten bleiben auf der Platte und
  lassen sich über „Add a local path“ wieder einbinden.
- **Eintrag umbenennen:** in derselben Liste die Spalte **Description** doppelklicken — **nicht
  „Local Path“**. Wer den Pfad überschreibt, findet die Datenbank nicht mehr; dann den Pfad auf den
  echten Ordner zurückstellen.
- **Wo Messungen landen:** Messungen (ROIs), Berichte und 3D-Zustände werden in der Datenbank
  gespeichert, aus der die Studie geöffnet wurde. Wer an Studien auf der externen Platte misst,
  schreibt auf diese Platte — sie gehört also mit in die Sicherung.
- **Welche Platte:** In einem Test mit rund 31 600 Bildern dauerte der Import auf eine externe SSD
  (APFS) 3 Minuten, auf einen USB-Stick (APFS) 16 Minuten und auf eine USB-Festplatte (exFAT)
  rund 2 Stunden. Für Arbeitsdatenbanken eine SSD mit APFS; kein Netzlaufwerk, kein Sync-Ordner.

Keine Datenbank in einen Dropbox-/iCloud-Ordner legen: die Synchronisation verträgt sich nicht mit
der laufenden Datenbank.

**In einem Schritt aus einem Ordner** *(neu in Build 176)*: Vet Tools › **New Study Database from
Folder…** — zuerst den Ordner mit den Studien wählen (er wird nur gelesen), dann Ort und Namen der
Studien-Datenbank (z. B. auf der externen Platte). SekhVet legt die Datenbank an, zeigt sie unter
Sources, kopiert jedes Bild einmal hinein (doppelte Bilder in der Quelle nur einmal) und prüft am
Ende jedes Bild der Quelle anhand seiner SOPInstanceUID. Das Ergebnis („COMPLETE“ oder die Liste
der fehlenden Bilder) steht in einer Meldung und im Bericht `Import report <Datum>.txt` neben der
Datenbank. Nochmals in denselben Ordner ausgeführt, ergänzt es nur, was fehlt.
Auf externen Platten läuft die Datenbank im WAL-Modus (Build 177, viel schnelleres Indexieren). Bilder
werden ohne Zusatzattribute (z. B. von Dropbox) kopiert (Build 178). Seit Build 178 zeigt die
Aktivitätsliste die Restzeit, am Ende kommt eine Mitteilung und das Ergebnis erscheint am
Datenbankfenster, ohne SekhVet anzuhalten; der Bericht fasst doppelte Bilder je Ordnerpaar zusammen.
Hinweis: auf exFAT legt macOS neben jeder neuen Datei eine versteckte `._`-Datei an — für
Studien-Datenbanken ist eine APFS-formatierte Platte schneller und dank Journal robuster.

**Mac bleibt wach:** Während SekhVet Dateien importiert oder Studien in eine andere Datenbank kopiert,
schläft der Mac nicht ein (der Bildschirm darf dunkel werden). Zugeklappt schläft ein Mac-Laptop nur
mit externem Bildschirm und Netzteil nicht.

### 5.26 Vet-Einstellungen sichern, exportieren, in der Praxis verteilen (Vet Tools › Vet Settings) *(neu in 1.1)*

Damit eine Einrichtung bei einem Update nicht verloren geht und mehrere Rechner einer Praxis gleich
eingestellt sind. Die Einstellungen sind in Gruppen geteilt, die man einzeln anhakt: **Opening
protocols**, **Hanging protocols & orientation**, **Window rules & WL/WW presets**, **Display &
annotations**, **Overlay & keys**, **Measurement tools**, **Network targets** (DICOM- und
DICOMweb-Knoten) und *(neu in 1.2)* **Practices & report sending** (Praxen mit Stichworten,
Mailadresse, Vorlagenname und Ordner sowie die Versand-Einstellungen; der eigene Basisordner und die
Vorlagendateien selbst bleiben auf dem Rechner). Netzwerkziele und Praxen muss man beim Übernehmen
eigens anhaken.

**Nie enthalten:** Passwörter (sie bleiben im Schlüsselbund), Routing-Regeln, DICOM-Listener,
Bonjour, Datenbankfreigabe, Web-Portal, Plugins, Datenbankorte, Bildschirmbereiche und
Fensterpositionen. Unbekannte Einträge in einer Datei werden verworfen.

- **Sicherung:** Beim ersten Start jeder neuen SekhVet-Version und vor jeder Übernahme legt SekhVet
  eine Sicherung aller Gruppen an (`~/Library/Application Support/SekhVet/Settings Backups`, die
  letzten 20 bleiben). **Restore Settings Backup…** holt einen früheren Stand zurück.
- **Export / Import:** **Export Vet Settings…** schreibt die angehakten Gruppen in eine Datei
  (`.sekhvet-settings`), etwa für einen neuen Mac. **Import Vet Settings…** zeigt je Gruppe, was sich
  ändern würde („3 → 9 entries, new: CT spine …“). Jede angehakte Gruppe ersetzt die eigene als
  Ganzes.
- **Praxis-Einstellungsordner:** Unter **Practice Settings Folder…** wählt jeder Rechner einmal
  einen gemeinsamen Ordner, z. B. auf dem NAS der Praxis. Wer die Praxis-Einstellungen ändern darf,
  braucht dort Schreibrecht — das regelt der Ordner, nicht SekhVet. **Publish Practice Settings…**
  legt die angehakten Gruppen dieses Rechners dort ab (die vorige Fassung bleibt daneben). Die
  anderen Rechner sehen beim Start und immer, wenn SekhVet in den Vordergrund kommt, nach, zeigen
  die Änderungen und fragen **Apply / Later / Reject**. Ab Werk wird immer gefragt; je Rechner lässt
  sich „ohne Rückfrage übernehmen“ einschalten (Netzwerkziele und Praxen nie automatisch). Es wird kein
  Netzwerkport geöffnet und kein Dienst angekündigt.
- **Neue Vorgaben bei Updates:** Bringt eine neue Version neue eingebaute Einstellungen für eine
  Gruppe, die Sie selbst geändert haben, fragt SekhVet einmal: **Replace / Not Now / View…**.
  Ersetzen sichert vorher.
- Einige Änderungen (Hanging-Protokolle, Tasten, Symbolleisten) wirken vollständig erst nach einem
  Neustart von SekhVet.

**Klinik-Profil — alle Macs einer Klinik gleich einrichten** *(neu in 1.2)*

Für Kliniken mit vielen Macs und mehreren Benutzern je Mac. Ein Klinik-Profil ist eine
**signierte** Einstellungsdatei, die ein Administrator einmal je Mac installiert; danach übernimmt
SekhVet jede neuere Fassung **beim Start von selbst**, für jeden Benutzer, ohne Rückfrage — auch
Netzwerkziele und Praxen, weil die Signatur belegt, dass das Profil von der Klinik kommt.

- **Profil erstellen:** Auf einem fertig eingerichteten Rechner **Export Vet Settings…**, dann mit
  dem Skript `SekhVet/klinik/sekhvet-klinikprofil.py` aus dem Quellcode signieren:
  `schluessel` (einmal je Klinik; der private Schlüssel bleibt beim Verantwortlichen und gehört
  nie auf einen Klinik-Mac), `signieren --revision N` (jede neue Fassung braucht eine höhere
  Revision), `paket` (Installationspaket mit Profil, öffentlichem Schlüssel, optional der
  Bezugsadresse und SekhVet selbst).
- **Installieren:** Das Paket legt alles unter `/Library/Application Support/SekhVet/Clinic` ab.
  SekhVet vertraut dem Ordner nur, wenn er root gehört und für niemand anderen beschreibbar ist.
  Für viele Macs am einfachsten aus der Ferne: `sudo installer -pkg <Paket>.pkg -target /` per
  ssh, Apple Remote Desktop oder MDM. Ein Paket ohne Installer-Signatur („Developer ID
  Installer“) sperrt macOS nach einem Download beim Doppelklick; über `installer` gibt es diese
  Sperre nicht.
- **Bezugsadresse (optional):** Ein Pfad (z. B. NAS) oder eine `http(s)`-Adresse (z. B. am
  Orthanc). Beim Start liest SekhVet sie im Hintergrund (2 s Zeitlimit) und übernimmt eine neuere
  gültige Revision. Adresse und Schlüssel stehen nur im installierten Paket; ein Profil kann sie
  nicht ändern. Ist der Server nicht erreichbar oder stimmt die Signatur nicht, bleibt alles, wie es
  ist — der Start wird nie aufgehalten.
- **Verwaltete Einträge:** Knoten und Praxen aus dem Profil ersetzen gleichnamige Einträge; eigene
  Einträge der Benutzer bleiben. Fehlt ein früher verwalteter Eintrag in einer neuen Revision, wird
  er entfernt. Die übrigen Gruppen im Profil ersetzen die eigene Gruppe als Ganzes. Nach jeder
  Übernahme zeigt SekhVet, was sich geändert hat; vorher wird gesichert.
- **Nie im Profil:** dieselbe Liste wie oben — kein Passwort, kein Listener, kein AE-Titel (er kommt
  vom Rechnernamen), keine Netzdienste, keine Plugins. Wer per C-MOVE oder C-GET aus einem PACS
  abholt, schaltet den Listener darum in jedem Benutzerkonto selbst ein (Abschnitt 3); DICOMweb
  (5.12) braucht ihn nicht.
- **Update-Prüfung:** Das Paket kann sie abschalten (`--update-check off`), wenn die Klinik ihre
  Macs selbst aktualisiert.
- **Vet Tools › Vet Settings › Clinic Profile…** zeigt Klinik, Bezugsadresse, Revision und das
  Ergebnis der letzten Prüfung; **Check Now** prüft sofort.

### 5.27 Einstellungen aus Horos / OsiriX übernehmen (File › Import oder Vet Tools › Import) *(neu in 1.1.2)*

Für den Umstieg auf einem Rechner, auf dem Horos oder OsiriX schon eingerichtet ist: Der Dialog
**Import Settings from Horos / OsiriX…** liest deren Einstellungen und ergänzt SekhVet damit.
Beim ersten Start öffnet er sich von selbst, wenn SekhVet noch keinen eigenen DICOM-Knoten hat,
eine Quelle gefunden wird und kein Klinik-Profil (5.26) installiert ist; später jederzeit über **File › Import** oder **Vet Tools › Import**.

- **Quellen:** Horos (`org.horosproject.horos`, ältere Builds `com.horosproject.horos`), OsiriX und
  OsiriX Lite. Mehrere Treffer stehen in der Liste **Source**, die zuletzt geänderte zuerst.
- **Gruppen** (alle vorangehakt): DICOM-Knoten · Listener (AE-Titel, Port) · Tastenkürzel ·
  Fenster-/CLUT-/Deckkraft-Presets · Anzeige (ROI-Farben, Annotationen, Hanging Protocols,
  Standardwerkzeug) · Query/Retrieve-Einstellungen · Befundvorlagen. Der Datenbank-Ort und
  „Horos Data“ werden nie verändert; Studien holt 5.18.
- **Befundvorlagen**: Pages- und Word-Vorlagen (`PAGES TEMPLATES`, `WORD TEMPLATES`), die
  HTML-Vorlagen (`HTML_TEMPLATES`) und `ReportTemplate.rtf/.odt` werden aus dem Datenordner der
  Quelle („Horos Data“ / „OsiriX Data“, auch an einem eigenen Datenbank-Ort) in den
  SekhVet-Datenordner kopiert. Eine Pages- oder Word-Vorlage mit gleichem Namen, aber anderem Inhalt
  kommt als „<Name> (from Horos)“ daneben, es geht nichts verloren; HTML- und RTF/ODT-Vorlagen haben
  feste Namen und werden nur mit **Overwrite** ersetzt (die bisherigen kommen in den
  Sicherungsordner). Die Vorlagen stehen danach am Knopf **Report** der Datenbank, wenn Pages bzw.
  Word als Berichtstyp gewählt ist. Bereits geschriebene Befunde bestehender Studien gehören nicht dazu.
- **Ergänzen, nicht ersetzen:** Was Sie in SekhVet schon selbst eingestellt haben, bleibt. Nur
  Fehlendes wird gefüllt; Listen werden gemischt (Knoten gleich bei AE + Adresse + Port, Tasten
  je Funktion, Presets je Name). Der Haken **Overwrite existing SekhVet settings** (ab Werk aus)
  kehrt das um.
- **DICOM-Knoten:** Jeder Knoten der Quelle wird im Hintergrund angesprochen (TCP, 3 s, dann
  C-ECHO) und das Ergebnis steht in der Spalte **Check**: *echo OK*, *port open, echo rejected*
  oder *no answer*. Tote Knoten sind vorangehakt, Sie können sie abwählen.
- **Listener — die Frage, die über den Parallelbetrieb entscheidet:**
  - **New AE title and port:** SekhVet bekommt einen eigenen AE-Titel (Vorschlag: der Horos-Titel
    plus „SV“, höchstens 16 Zeichen) und einen eigenen Port (Vorschlag: Horos-Port + 1). Horos oder
    OsiriX können weiterlaufen. **Das PACS kennt den neuen AE-Titel nicht:** dort muss dieser Mac
    mit neuem Titel und Port als zweites Ziel eingetragen werden, sonst scheitert der Abruf
    (C-MOVE), obwohl die Abfrage geht.
  - **Same as the source:** AE-Titel und Port kommen 1:1 aus Horos/OsiriX, das PACS braucht keine
    Änderung — aber Horos/OsiriX und SekhVet dürfen **nie gleichzeitig** laufen, der zweite kann
    den Port nicht öffnen.
  - Die Antwort hier hat Vorrang vor der Ergänzen-Regel. **Die Listener-Werte greifen erst nach
    einem Neustart von SekhVet:** die Meldung nach der Übernahme bietet „Quit and reopen SekhVet“
    an (SekhVet öffnet sich danach von selbst); mit „Later“ bleibt der alte Port offen, bis Sie
    SekhVet beenden. Kontrolle: Preferences › Listener. Hat Horos keinen eigenen AE-Titel
    gesetzt (es nimmt dann den Rechnernamen), übernimmt SekhVet bei „Same as the source“
    ebenfalls den Rechnernamen.
- **Sicherung:** Vor dem Schreiben legt SekhVet seine bisherigen Einstellungen als
  `~/Library/Application Support/SekhVet/prefs-vor-import-<Datum>.plist` ab; der Pfad steht in der
  Meldung nach der Übernahme. Zurück geht es im Terminal mit
  `defaults import vet.kappa1.sekhvet.horos <Datei>` bei beendetem SekhVet. Kann die Sicherung
  nicht geschrieben werden, wird nichts übernommen.
- Gibt es keine Quelle, sagt der Dialog „Nothing to take over“. Der Erststart-Dialog kommt nur
  einmal; über das Menü ist er jederzeit wieder da.

### 5.28 Studien als ZIP archivieren (File › Archive Studies to ZIP… oder Vet Tools) *(neu in 1.1.3)*

Für alte Fälle, die vom Rechner sollen: jede Studie wird **eine ZIP-Datei** auf einem Laufwerk Ihrer
Wahl, nach Jahr in Ordner sortiert, mit dem Namen `JJJJ-MM-TT_<Patient>_<ID>_<Modalität>_<Studie>.zip`.
Darin ist jede Serie ein Ordner `S001_<Serie>` mit `IM00001.dcm` … Die ZIPs lassen sich jederzeit
wieder in SekhVet, Horos oder OsiriX einlesen (entpacken, Ordner ins Datenbankfenster ziehen).

- **Quelle:** *This SekhVet database*, SekhVet läuft dabei weiter, oder *Other database folder* —
  „Horos Data“ oder „OsiriX Data“, **nur lesend** (gelesen wird eine Kopie der `Database.sql`, dort
  wird nichts geschrieben und nie etwas gelöscht).
- **Studien:** *All*, *Examined more than 1 / 2 / 5 years ago* oder *Examined from … to …* (nach
  dem Untersuchungsdatum). *Only the studies selected in the database* nimmt genau die im Datenbankfenster markierten Studien
  (Cmd-Klick für mehrere), das Datum gilt dann nicht und ist ausgegraut; die Zahl der markierten
  Studien steht hinter dem Häkchen.
- **Ziel:** ein Ordner, meist auf einer externen Festplatte. Sie muss **exFAT oder APFS** sein; auf
  FAT32 lässt sich eine Studie über 4 GB nicht schreiben (beim Wählen rot angezeigt). *One folder per
  year* ist vorgewählt; *Compress* macht kleinere ZIPs, dauert aber länger.
- **Count** zeigt Anzahl Studien, Dateien und GB und die ersten Dateinamen, ohne zu schreiben.
  **Export…** fragt noch einmal, mit dem freien Platz des Ziels.
- Jedes ZIP entsteht als `.part`, wird **vollständig nachgelesen** (Zahl der Einträge und jede
  Prüfsumme) und bekommt erst dann seinen Namen. `export_protokoll.csv` (öffnet in Excel/Numbers)
  hat eine Zeile je Studie: *ok*, *unvollstaendig* (Bilder, die die Datenbank kennt, die aber nicht
  mehr auf der Platte liegen; sie stehen in `fehlende_dateien.txt`) oder *fehler*.
- **Später weiter:** ein zweiter Lauf überspringt alles schon Exportierte und macht dort weiter, wo
  der erste aufhörte (Stop, Platte ab, Strom weg); liegengebliebene `.part`-Dateien werden entfernt.
  Das Format ist dasselbe wie beim separaten Skript `horos_export.py`, beide können dasselbe Archiv
  weiterführen.
- **Danach aus SekhVet löschen** (ab Werk aus, nur für die eigene SekhVet-Datenbank): nach dem Lauf
  fragt SekhVet *„Delete n exported studies (x GB)?“*. Angeboten werden nur Studien mit Status *ok*,
  deren ZIP vollständig nachgelesen ist; unmittelbar vor dem Löschen wird die Bildzahl noch einmal
  verglichen (eine Studie, die inzwischen neue Bilder bekam, bleibt). Gelöscht wird mit der normalen
  SekhVet-Löschfunktion (gesperrte Studien bleiben; Alben und verknüpfte Dateien fragen wie
  gewohnt). Gelöschte Studien stehen in `geloescht_protokoll.txt` neben dem Protokoll.
  Ist nichts löschbar, sagt das Fenster es ausdrücklich (*„Nothing deleted …“*).
- **Leere Einträge:** Studien, deren Bilder beim Import nur **verknüpft** (nicht in die Datenbank
  kopiert) wurden, verlieren ihre Bilder, wenn der Ursprungsordner (etwa in Downloads) gelöscht wird;
  in der Liste stehen sie weiter. Der Export meldet dann *„the images were only linked from … and are
  no longer there“*. Ist *Danach aus SekhVet löschen* angehakt, fragt SekhVet zusätzlich *„Remove n
  empty entries?“* — nur für Studien, bei denen keine einzige Datei mehr da ist; das wird direkt vor
  dem Entfernen noch einmal geprüft. Bilder gehen dabei keine verloren, Kommentare und
  Befund-Verknüpfungen des Eintrags schon. Die Einträge stehen als *leer* in `geloescht_protokoll.txt`.
- Das Fenster darf während des Exports geschlossen werden; der Mac schläft während des Laufs nicht ein.

### 5.29 Anonymisieren (Knopf „Anonymize“ oder Kontextmenü) *(neu in 1.1.3)*

In Horos ersetzte „Anonymize“ nur die Felder, die im Dialog angehakt waren. Alles andere blieb in
der Datei: Praxis und Adresse, Gerätename und Seriennummer, das Geburtsdatum (wenn nicht angehakt),
die Original-UIDs des Geräts, alle privaten Tags und alles in Sequenzen. Der Exportordner trug sogar
die echte Patienten-ID im Namen.

SekhVet wendet nach den Feldern aus dem Dialog **immer** ein festes Profil nach DICOM PS3.15
Anhang E an, beim Speichern als Ordner, bei *Add* und *Replace* und beim Brennen:

- **Entfernt:** Institution, Adresse, Abteilung, Stationsname, Seriennummern und Geräte-IDs,
  Ärzte und Bedienpersonen, Besitzer (*Responsible Person/Organization*), weitere Patienten-IDs
  und -Namen, Kommentare, Anforderungs- und Ablaufdaten, Overlays, Vorschaubilder im Kopf, den
  Inhalt von SR-Dokumenten (z. B. Dosisbericht) und **alle privaten Tags** (z. B. Siemens-CSA).
- **Geleert:** Name, ID, Geburtsdatum, Accession Number, Study ID, überweisender Arzt, sofern
  nicht im Dialog ein Wert gesetzt ist. Was im Dialog steht, gilt.
- **Neu vergeben:** alle UIDs (Studie, Serie, Bild, Frame of Reference, Verweise). Dieselbe
  Original-UID ergibt auf diesem Rechner immer dieselbe neue UID. Serien bleiben dadurch
  zusammen, Lokalizer-Verweise und MPR funktionieren, auch über mehrere Exporte. Zurückrechnen
  lässt sich das ohne den Schlüssel des Rechners nicht.
- **Bleibt:** Geschlecht, Alter, Gewicht, Tierart, Rasse, Kastration, Untersuchungsdaten (ausser
  im Dialog ersetzt), Hersteller, Modell, Software-Version, alle Aufnahmeparameter. Studien- und
  Serienbeschreibung sowie Protokollname bleiben auch, aber Wörter aus Patientenname, ID und
  Besitzername werden daraus entfernt.
- Die Dateien tragen *Patient Identity Removed = YES* und die Methode. Die Ordner heissen nach
  der ID aus dem Dialog, sonst „Anonymized“.
- **Eingebrannter Text:** Das Profil ändert nur die Kopfdaten. Bei Bildern, die den Namen in den
  Pixeln tragen können (Dosisbild „Patient Protocol“, Bildschirmfotos, Ultraschall, Fotos),
  erscheint am Ende ein Hinweis mit den Seriennamen. Diese Bilder vor dem Weitergeben ansehen
  oder weglassen.
- Private Tags behalten (nur für Sonderfälle, ab Werk aus):
  `defaults write vet.kappa1.sekhvet.horos SekhmetAnonymizeKeepPrivateTags -bool YES`.

### 5.30 Befund senden und ablegen (Knopf „Send Report“, Kontextmenü oder Vet Tools) *(neu in 1.2)*

Für alle, die ihre Befunde mit den Vorlagen am Knopf **Report** schreiben (Pages, Word, RTF): ein Klick
macht aus dem Befund der gewählten Studie ein PDF, legt es im Ordner der überweisenden Praxis ab und
öffnet eine fertige Mail an die Praxis. Abgeschickt wird nie automatisch.

- **Praxen einrichten:** Vet Tools › *Report Sending Settings…* (oder *Settings…* im Dialog). Je Praxis:
  Name, **Match words** (Stichworte, mit `;` getrennt, z. B. Praxisname und Name der Tierärztin), Adressen
  (*To*, *Cc*), ein eigener Ordner und mehrere **Texte** (Titel, Betreff, Text); einer davon ist die
  Vorgabe (*Use as Default*). Eine neue Praxis bekommt eine Kopie der allgemeinen Texte.
- **Allgemein:** ein Ordner, in dem jede Praxis ihren Unterordner bekommt (wenn sie keinen eigenen hat),
  das Muster für Unterordner (ab Werk `«year»`) und Dateinamen (ab Werk `«name» «studyDate» Report`),
  welche Häkchen vorgewählt sind und ob der Versand in einem Kommentarfeld der Studie vermerkt wird.
  Platzhalter für Ordner und Dateinamen: `«name» «patientID» «studyDate» «year» «month» «practice»
  «today» «modality» «accession»`. Mail-Texte kennen die Platzhalter der Befundvorlagen (`«name»`,
  `«date»`, `«referringPhysician»`, `«DICOM_FIELD:…»` …) und `«practice»`.
- **Welche Praxis?** SekhVet vergleicht die Stichworte mit *Referring Physician* und *Institution* der
  Studie. Vorgewählt wird nur, was eindeutig ist: genau eine Praxis passt, oder Sie haben für denselben
  Zuweiser schon einmal gewählt und *Remember this practice* angehakt. Passen mehrere oder keine, wählen
  Sie selbst — ein Befund an die falsche Praxis ist der Fehler, der nicht passieren darf. Das Häkchen
  setzt sich nie von selbst: Eine von Hand gewählte Praxis gilt nur für diesen Befund, ausser Sie haken es an.
- **Im Dialog** stehen Adresse, Betreff und Text fertig da und lassen sich ändern. Häkchen: *PDF
  ablegen*, *Kopie des Befunddokuments ablegen* (die Pages-/Word-Datei wird **kopiert**, die Studie behält
  ihren Befund), *PDF als DICOM-Serie in die Studie*. **File Only** legt nur ab, **File and Open Mail**
  legt ab und öffnet die Mail.
- **Eine Praxis, mehrere Adressen** (z. B. zwei Standorte, die gemeinsam abrechnen): mehrere Adressen
  in *To*, mit `;` getrennt. Der Dialog zeigt dann unter *To* je Adresse ein Häkchen; die Mail geht nur
  an die angehakten. Vorgewählt ist, was Sie für diese Institution zuletzt geschickt haben; beim ersten
  Mal die Adresse, deren Name zur *Institution* der Studie passt (orange: bitte prüfen), sonst alle.
  Das Feld *To* bleibt massgeblich und lässt sich weiter von Hand ändern; die Häkchen folgen ihm.
- **Gleicher Name schon da:** nichts wird überschrieben, die neue Datei heisst `…_2.pdf`, `…_3.pdf`.
- **Laufwerk nicht da** (NAS, externe Platte): SekhVet sagt es und legt nichts an.
- **Mail-Programm:** ab Werk das Standard-Mailprogramm des Macs; ein anderes wählt man in *Report Sending
  Settings* › *General* › **Mail program** (z. B. Proton Mail nur für Befunde, ohne den Mac umzustellen).
  Der Dialog zeigt unten, welches Programm benutzt wird. **Apple Mail** und **Microsoft Outlook** (klassisch) bekommen Adressen, Betreff,
  Text und das PDF als Anhang. Jedes andere Programm (z. B. Proton Mail, Spark, Gmail im Browser) kann
  von aussen keinen Anhang übernehmen: es öffnet sich mit Adresse, Betreff und Text, und daneben erscheint
  oben rechts das kleine Fenster **Report PDF**, das über allen Programmen schwebt. Das PDF darin in den
  Entwurf ziehen — danach schliesst es sich von selbst (oder *Close*; *Show in Finder* zeigt die Datei). Das
  PDF liegt zusätzlich in der Zwischenablage. Kann Mail oder Outlook den Entwurf nicht anlegen (nicht
  erlaubt, keine Antwort), folgt derselbe Weg: die Mail öffnet sich mit Adresse, Betreff und Text, das PDF
  wartet in diesem Fenster.
- **Erster Einsatz:** macOS fragt, ob SekhVet Pages bzw. Mail steuern darf — *OK*. Ist der Befund in
  Pages offen und nicht gesichert, bittet SekhVet zuerst um Cmd-S (sonst wären PDF und Kopie verschieden).
- **Vermerk:** jede Ablage und jede vorbereitete Mail steht im Protokoll
  (`~/Library/Application Support/SekhVet/Report Sending/log.plist`); der Dialog zeigt beim nächsten Mal
  „Already done for this study …“. Ab Werk schreibt SekhVet zusätzlich „Report sent <Datum> <Praxis>“ in
  das Feld *Comment 4* der Studie (als Spalte einblendbar) — nur wenn es leer ist oder schon einen solchen
  Vermerk trägt, eigener Text wird nie überschrieben.
- Die Praxisliste bleibt auf diesem Mac; sie gehört nicht zum Export der Vet-Einstellungen.
- RTF-Befunde (TextEdit) werden von SekhVet selbst in PDF umgewandelt; Word- und ODT-Befunde ohne Word
  bzw. LibreOffice ebenfalls, dann mit einfachem Layout.

### 5.31 Befundvorlagen in Pages: Patientendaten automatisch *(neu in 1.2)*

Der Knopf **Report** legt den Befund aus einer Pages-Vorlage an (Ordner `PAGES TEMPLATES` im
SekhVet-Datenordner, Auswahl am Knopf). Seit 1.2 füllt SekhVet dabei **Vorlagen des heutigen
Pages** aus: Pages öffnet die Kopie, SekhVet ersetzt die Platzhalter und sichert. Ein Wert übernimmt
die Schrift und Farbe seines Platzhalters — wie der Platzhalter in der Vorlage aussieht, so sieht der
Wert im Befund aus. Die Vorlage selbst bleibt unverändert (früher ersetzte Horos eine solche Vorlage
beim ersten Gebrauch durch den eingebauten „Horos Basic Report“).

- **Platzhalter** schreibt man in die Vorlage in `«…»` (die Zeichen « » am einfachsten aus dieser Tabelle kopieren):

  | Platzhalter (deutsch / englisch) | Inhalt, z. B. |
  |---|---|
  | `«Patient»` / `«PatientLine»` | Huber «Minka», BKH, mk., 6M, 4,2 kg |
  | `«Besitzer»` `«Tier»` `«Rasse»` `«Tierart»` | Huber · Minka · BKH · Katze |
  | `«Geschlecht»` `«Alter»` `«Gewicht»` `«Geburtsdatum»` | mk. · 6M · 4,2 kg · 12.05.2026 |
  | `«Untersuchungsdatum»` / `«StudyDate»` | 12.11.2026 |
  | `«Untersuchungszeitpunkt»` | 12.11.2026 (Tierklinik Beispiel) |
  | `«Modalität»` `«Region»` `«Untersuchung»` | CT · Thorax · CT. Thorax |
  | `«Praxis»` `«Zuweiser»` `«Anamnese»` | Institution · Dr. Anna Muster · Feld *Additional Patient History* |
  | `«PatientID»` `«Accession»` `«Heute»` | |
  | `«Sequenzen»` / `«Sequences»` *(neu in 1.2)* | MRT: Nativ- und Kontrastsequenzen: T2W sagittal und transversal, FLAIR dorsal, T1W transversal; Kontrastsequenzen: T1W transversal, 3D SST1 dorsal |

  Englische Namen: `«Owner» «Animal» «Breed» «Species» «Sex» «Age» «Weight» «BirthDate»
  «StudyDateAndPlace» «Modality» «StudyDescription» «Examination» «Institution» «ReferringPhysician»
  «History» «Today»`. Die Platzhalter der Horos-Vorlagen gelten weiter (`«name»`, `«patientID»`,
  `«date»`, `«DICOM_FIELD:0010,2297»` …).
- **Besitzer und Tier** kommen aus dem DICOM-Patientennamen, meist `Besitzer^Tier`
  („Nachname,Vorname“ oder „Nachname Vorname“ vor dem `^`, Rasse oder Tierart dahinter, ein Name in
  Anführungszeichen ist der Rufname), der Besitzer sonst aus *Responsible Person* (0010,2297).
  Geschlecht m./mk./w./wk. aus *Patient's Sex* und *Sex Neutered*, Alter am Untersuchungstag (unter
  2 Jahren in Monaten), Gewicht aus *Patient's Weight*.
- **Was fehlt, fällt weg:** in `«Patient»` samt Komma; ein einzelner Platzhalter ohne Wert verschwindet,
  der Rest wird von Hand nachgetragen. Ein unbekannter Platzhalter (Tippfehler) bleibt sichtbar stehen.
- **`«Sequenzen»`** listet bei MRT-Studien die Sequenzen aus den Seriennamen: Gewichtung in der
  üblichen Schreibweise (T2W, T1W, T2*, STIR, FLAIR, GE T2W, DWI, ADC; Gerätenamen wie 3D SST1 oder
  3D HYCE bleiben), dahinter die Ebenen (sagittal, transversal, dorsal) — nur wenn sie im Seriennamen
  stehen. Gleiche Sequenzen in mehreren Ebenen stehen zusammen. Nativ und nach Kontrastmittel werden
  getrennt (aus dem Seriennamen, z. B. „post KM“, sonst aus dem Kontrastmittel-Feld des DICOM-Kopfs).
  Übersichten (Localizer), Subtraktionen und Berichtsobjekte zählen nicht; einen unbekannten Namen
  übernimmt SekhVet ohne Gerätekürzel, statt ihn wegzulassen. `«Sequences»` ist dieselbe Liste
  englisch. Bei CT, Röntgen und Ultraschall bleibt der Platzhalter leer und verschwindet. Bitte im
  Befund kurz prüfen — die Liste ist so gut wie die Seriennamen am Gerät.
- **Studie ohne Beschreibung** *(neu in 1.2)*: Manche Geräte (z. B. das Esaote-MRT) schreiben keine
  Studienbeschreibung; Horos zeigt dann „Unnamed“. Dieses Wort kommt nie in den Befund — `«Region»` und
  `«Untersuchung»` nehmen dann die Region aus den Serien- und Protokollnamen (z. B. „Brain Small Coil“ →
  Kopf, „HWSBWS“ → HWS-BWS, zwei Regionen „Kopf und HWS“). Ist keine erkennbar, steht nur die Modalität da
  („MRT“). Eine vorhandene Studienbeschreibung geht immer vor.
- Die **Mailtexte** von *Send Report* (5.30) kennen dieselben Platzhalter (ohne `«Sequenzen»`).
- Beim ersten Mal fragt macOS, ob SekhVet Pages steuern darf — *OK*. Ohne diese Erlaubnis legt SekhVet
  den Befund trotzdem an, nur ohne Patientendaten, und sagt es.
- Vorlagen im alten Format (Pages '09) und Word/RTF/ODT gehen den bisherigen Weg.

**Vorlage je Praxis** *(neu in 1.2, freiwillig)*: Haben überweisende Praxen ein eigenes
Befundblatt, bekommt jede ihre Vorlage. Neue Vorlagen legt man einfach als `.pages`-Datei in
`PAGES TEMPLATES`; der Name darf Punkte enthalten („Dr. Muster Befund“). Danach unter Vet Tools ›
**Report Sending Settings…** › *Practices* bei der Praxis **Report template** wählen.

- Ein **neuer** Befund mit dem Knopf **Report** nimmt dann die Vorlage der Praxis, zu der die Studie
  gehört — gefunden wie bei *Send Report* (5.30): ein Stichwort passt nur auf diese Praxis, oder die
  Praxis wurde beim Senden für diesen Zuweiser gemerkt. Gemerkt wird erst beim Senden; bei einem
  neuen Zuweiser ohne eindeutiges Stichwort greift die Praxisvorlage also ab dem zweiten Befund.
- Passt keine oder mehr als eine Praxis, hat die Praxis keine Vorlage oder wurde die Vorlage gelöscht,
  gilt wie bisher die Standardvorlage. Eine am Knopf **Report** im Menü gewählte Vorlage geht immer vor.
- Ein schon angelegter Befund bleibt, wie er ist — ausser man wählt beim Öffnen **New from Template**
  (siehe unten).
- Abschalten für alle Praxen: *General* › **Report templates** („A new report uses the template of
  the study's practice“), ab Werk an — ohne Vorlage bei einer Praxis ändert sich ohnehin nichts.
- Es gelten die Vorlagen des in den Horos-Einstellungen gewählten Berichtstyps (Pages oder Word).

**Praxis einrichten, direkt von der Studie aus** *(neu in 1.2)*: Rechtsklick auf eine Studie ›
**Set Up Practice for This Study…** öffnet ein kleines Fenster für die Institution (oder den Zuweiser)
dieser Studie:

- **Name** und **Match words** sind vorbelegt mit dem markantesten Wort der Institution — aus
  „Muster Clinica Veterinaria“ wird „Muster“; allgemeine Wörter wie Clinica, Tierklinik, Praxis, AG,
  GmbH zählen nicht. Ein kurzes Wort findet die Klinik auch, wenn ihr Name einmal anders geschrieben
  ankommt.
- Darunter steht sofort, was die Wörter finden: „Matches 8 studies: Muster Clinica Veterinaria (8).“
  Passt ein Wort auch auf eine andere Praxis, warnt die Zeile — solche Studien bekommen keine Praxis.
- Gibt es schon eine Praxis mit ähnlichem Namen, ist **Add to practice** vorgewählt: dann kommt nur das
  Stichwort dazu, statt einer doppelten Praxis.
- **To** (Mailadresse) und **Report template** gleich mit. **Add…** wählt ein Pages- oder Word-Dokument
  irgendwo auf dem Mac; SekhVet legt eine **Kopie** in den richtigen Vorlagenordner der offenen
  Datenbank, das Original bleibt, wo es ist.
- SekhVet prüft die gewählte Vorlage ohne Pages: „SekhVet fills in: «Heute» «Patient» …“ — oder, in
  Orange, dass sie **keine Platzhalter** hat und darum nichts ausgefüllt werden kann. **Copy Placeholders**
  legt die Liste in die Zwischenablage; einfügen muss man sie selbst in Pages.

**Nachfrage, wenn keine Praxis erkannt wird:** Gibt es schon Praxen, erkennt SekhVet aber zu einer
Studie keine, fragt es beim **neuen** Befund (Knopf **Report**, Vorlage je Praxis an) und bei **Send
Report**: **Set Up…** (das Fenster oben), **Later** (weiter wie bisher, Standardvorlage) oder **Don’t Ask
Again** für diese Institution. Ohne Praxen fragt SekhVet nie. Zurücksetzen: *General* › **Ask Again**.

**Befund schon da, Praxis hat eine andere Vorlage:** Wurde ein Befund mit einer anderen Vorlage
angelegt, als die Praxis jetzt hat, fragt der Knopf **Report**: **Open Report** (wie bisher) oder **New
from Template**. Beim Neuanlegen kommt der alte Befund zuerst in den Ordner `REPORTS REPLACED` neben
`REPORTS` im Datenordner; nur wenn diese Kopie geprüft da ist, wird er ersetzt. Zurückholen geht über
den Finder. Nach **Open Report** fragt SekhVet bei diesem Befund nicht mehr. Befunde, die vor dieser Funktion angelegt wurden, fragen
nie.

**Wenn Pages die Felder nicht übernimmt**, sagt SekhVet warum: Darf SekhVet Pages nicht steuern, führt
**Open System Settings** direkt zu *Datenschutz & Sicherheit › Automation*; sonst hat Pages das Dokument
nicht rechtzeitig gemeldet — dann von Hand ausfüllen. Der Befund wird in beiden Fällen in Pages nach
vorne geholt. Läuft Pages beim Klick auf **Report** noch nicht, startet SekhVet es, wartet, bis es bereit ist,
und versucht es bis zu dreimal — der erste Befund des Tages dauert deshalb ein, zwei Sekunden länger.

### 5.32 Leistungen erfassen und Monatsliste (Excel / Numbers) *(neu in 1.2)*

Wer seine Befunde verrechnet, hakt im Dialog **Send Report** (5.30) gleich an, was verrechnet wird.
Am Monatsende macht SekhVet daraus eine Liste je Praxis: welche Leistung wie oft, mit Patient und
Datum. Gezählt werden nur **Stückzahlen**, keine Preise.

- **Codes festlegen:** *Report Sending Settings* › **Billing** — ein Code pro Zeile, so wie er auf der
  Liste stehen soll (z. B. die Kategorien der eigenen Preisliste: `MRI 1`, `CT 2`, `X-ray 1`). Ab Werk
  stehen Beispiele da (`X-ray`, `CT`, `MRI`, `Ultrasound`, `Second opinion`).
- **Im Dialog** steht unter den Ablage-Häkchen die Tabelle **Billing**: Code anhaken, bei Bedarf die
  **Menge** eintragen (eine Zahl tippen hakt den Code an). Mehrere Codes je Studie sind möglich.
  **Not billed** für Fälle, die nichts kosten — sie erscheinen auf der Liste als „Not billed“.
- **Vorschlag:** SekhVet hakt an, was zuletzt bei derselben Praxis und Modalität gewählt war. Bitte
  prüfen — es ist nur ein Vorschlag.
- **Befunddatum entscheidet den Monat:** eine Studie zählt im Monat, in dem sie zum ersten Mal mit
  Leistung abgelegt oder gesendet wurde. Wird sie später noch einmal gesendet (Nachtrag, Korrektur),
  zeigt der Dialog die erfassten Codes („Recorded on …“); eine Änderung **korrigiert** den Eintrag, der
  Monat bleibt — so wird nichts doppelt verrechnet. Die Liste zeigt die Korrektur in der Spalte *Changed*.
- **Monatsliste:** Vet Tools › **Monthly Billing (Excel / Numbers)…**, der Knopf im Reiter *Billing*
  oder der Knopf **Billing** der Datenbank-Symbolleiste (Blatt mit Münzen; über *Symbolleiste anpassen…*
  hineinziehen), Monat wählen, speichern — die Datei (`.xlsx`) öffnet sich in Excel oder Numbers.
  - Blatt **Summary**: je Praxis jeder Code mit Menge und den Patienten (Befunddatum), danach
    *Not billed*, *No code recorded* und die Zahl der Studien.
  - Blatt **Details**: eine Zeile je Studie und Code — Befunddatum, Praxis, Patient (Besitzer «Tier»),
    Patienten-ID, Untersuchungsdatum, Modalität, Untersuchung, Code, Menge, Status, Korrektur, Study UID;
    mit Filter in der Kopfzeile.
- **Nichts geht verloren:** eine Studie, die ohne Code gesendet oder abgelegt wurde, steht auf der Liste
  als **No code recorded**. Wer den Code nie vergessen will: im Reiter *Billing* **Require a code**
  anhaken — dann geht es erst weiter, wenn ein Code oder *Not billed* gewählt ist.
- **Abschalten:** *Record billing codes* im Reiter *Billing* ausschalten — dann verschwindet die Tabelle
  aus dem Dialog.
- Die Einträge bleiben auf diesem Mac (`~/Library/Application Support/SekhVet/Report Sending/billing.plist`,
  je Studie einer); sie gehören nicht zum Export der Vet-Einstellungen und nicht in die Horos-Datenbank.
  Die Liste nimmt die heutigen Praxisnamen, auch wenn eine Praxis inzwischen umbenannt wurde.

### 5.33 DICOM Export mit eigenen Dateinamen (Knopf „DICOM Export“ oder Kontextmenü) *(neu in 1.2)*

Der Knopf **DICOM Export** in der Symbolleiste der Datenbank (gleich rechts neben dem Horos-Knopf
„Export“) legt die gewählten Bilder als DICOM-Dateien in **einen** Ordner, mit Namen, die man selbst
vergibt. Der Weg über Rechtsklick › *Export to DICOM File(s)* bleibt wie in Horos (Ordnerbaum
Patient/Studie/Serie, Dateien `IM-0001-0001.dcm`, DICOMDIR).

1. In der Datenbank eine oder mehrere Studien oder Serien wählen. Sind die Miniaturen aktiv (zuletzt
   hineingeklickt), gelten die dort gewählten Bilder.
2. **DICOM Export** klicken. Der Dialog zeigt je Serie eine Zeile mit Haken, alle angehakt.
   Haken weg = Serie bleibt draussen; *All* / *None* für alle.
3. **File name**: vorbelegt mit „Patient_Datum_Region“, z. B. `Muster Bello_2026-09-04_Thorax`. Die Region erkennt
   SekhVet wie bei den Befundvorlagen (5.31) aus Serie oder Studie; ohne erkennbare Region bleibt sie weg. Ergeben zwei
   Serien denselben Namen, hängt die Seriennummer an (`…_Thorax_3`).
   Doppelklick (bei der ersten Zeile sofort bereit) und überschreiben. Die Spalte *Becomes* zeigt,
   was entsteht:
   - Serie mit **einem** Bild: der Name ist der Dateiname, `Bello Thorax LL.dcm`.
   - Serie mit **mehreren** Bildern: `Name-0001.dcm`, `Name-0002.dcm` … in der Reihenfolge der
     Bildnummern.
   - „.dcm“ hängt SekhVet selbst an. Zeichen, die Mac oder Windows im Dateinamen nicht mögen
     (`/ \ : * ? " < > |`), werden zu „-“.
4. **Folder**: *Choose…* wählt den Zielordner. SekhVet merkt sich den letzten (ab Werk Schreibtisch).
   Alle Dateien liegen direkt darin, ohne Unterordner.
5. **Compression**: *As stored* = exakte Kopie aus der Datenbank (ab Werk), *Uncompressed* = für
   Empfänger mit älterer Software. Komprimiert gespeicherte Bilder (JPEG, JPEG-LS, JPEG 2000, RLE) werden dabei
   entpackt, mit denselben Pixelwerten wie in der Anzeige. Was sich nicht entpacken lässt, nennt SekhVet am Ende.
6. **Pack into one ZIP** *(neu in Build 243)*: Haken setzen, dann landen alle Dateien flach in **einer** ZIP-Datei
   (verlustfrei gepackt), Name vorbelegt mit „Patient_Datum“ und änderbar. Gibt es die ZIP schon, heisst die neue `…_2.zip`.
   SekhVet merkt sich, ob der Haken gesetzt war.
7. **Export**. Danach zeigt der Finder die Dateien bzw. die ZIP (Haken *Show in Finder afterwards*).

**Nie überschreiben:** Liegt schon eine Datei gleichen Namens im Ordner (oder vergibt man denselben
Namen zweimal), bekommt die neue `_2`, `_3` … Am Ende listet SekhVet, welche Dateien so umbenannt
wurden. Gelöscht wird nichts. *Cancel* während des Exports hält nach der laufenden Datei an. Was
schon kopiert ist, bleibt liegen.

Die internen Horos-Serien (ROI-, Befund- und Fensterzustand-SR) erscheinen nicht in der Liste.
Exportiert wird nur aus der lokalen Datenbank.

### 5.34 Lehrfälle exportieren (Knopf „Teaching Case“ oder Kontextmenü) *(neu in 1.2)*

Der Knopf **Teaching Case** in der Symbolleiste der Datenbank (rechts neben „DICOM Export“) legt einen Fall
mit wenigen Klicks als Lehrfall ab: **eine ZIP-Datei** mit allen Bildern, dem Befund und einem kurzen
Kommentar, einsortiert nach Modalität und Region.

1. In der Datenbank die Studie wählen. Mehrere Studien **eines** Patienten (z. B. Kopf + HWS am MRT)
   werden zusammen **ein** Fall; Studien verschiedener Patienten lehnt SekhVet ab.
2. **Teaching Case** klicken. Der Dialog zeigt oben Patient, Modalität, Datum und Bildzahl.
3. **Category**: Modalität (Radiography, CT, MRI, Ultrasound) und Region. SekhVet schlägt beides vor:
   die Modalität aus den DICOM-Daten, die Region aus Studien- und Serienbeschreibung wie bei den
   Befundvorlagen (5.31). Ohne erkannte Region steht „Choose…“, dann wartet der Knopf *Export*,
   bis eine Region gewählt ist.

   | Modalität | Regionen |
   |---|---|
   | Radiography | Thorax, Abdomen, Musculoskeletal, Head, Other |
   | CT | Neuro, Head, Thorax, Abdomen, Musculoskeletal, Other |
   | MRI | Neuro, Spine, Musculoskeletal, Other |
   | Ultrasound | Abdomen, Other |

4. **Species** / **Breed**: vorbelegt, soweit die DICOM-Daten sie kennen (die Rasse steht meist nur im
   Röntgen); sonst aus der Liste (Dog, Cat, Horse, Rabbit, Other) wählen oder tippen.
5. **Keywords**: Stichworte, mit Komma getrennt (`Lungenmetastasen, Osteosarkom`). Beim Tippen schlägt
   SekhVet frühere Stichworte vor.
6. **Comment**: ein paar Sätze zum Fall (landet als `comments.txt` im ZIP).
7. **Report**: Hat die Studie einen Befund (Knopf „Report“), kommt er mit, als PDF und im Original.
   Sonst mit **Add report PDF…** ein PDF (oder Pages/Word) wählen.
   **Attachments**: weitere PDFs zum Fall, z. B. ein Paper oder die Krankengeschichte. Einfach aus dem
   Finder (oder vom Schreibtisch) in die Liste ziehen oder mit **Add PDF…** wählen; **Remove** nimmt
   markierte wieder heraus. Nur echte PDFs werden angenommen (SekhVet prüft den Inhalt, nicht nur die
   Endung). Gleichnamige Dateien bekommen eine Nummer („Paper 2.pdf“).
8. **Folder**: beim ersten Mal den eigenen Lehrfall-Ordner wählen, z. B. `TeachingCases/<Name>` auf der
   Synology. SekhVet legt darin die Unterordner `<Modalität>/<Region>` selbst an.
9. **Export**. Der Dialog schliesst sich, wenn die ZIP geschrieben **und nachgeprüft** ist.

**Was entsteht:** `TeachingCases/<Name>/CT/Thorax/2026-11_CT-Thorax_Dog-Labrador_Lungenmetastasen.zip`
(Monat, Kategorie, Tier, erstes Stichwort). Im ZIP: `comments.txt`, `case.json`, `report/report.pdf`,
die Anhänge unter `attachments/` und `DICOM/S001 <Serie>/IM0001.dcm …` (bei mehreren Studien je Studie ein Unterordner). Neben der ZIP
liegt dieselbe `case.json` noch einmal, damit man Fälle durchsuchen kann, ohne jede ZIP zu öffnen. Die
Bilder sind **verlustfrei** gepackt und **nicht anonymisiert**: der Lehrfall-Ordner ist für den
eigenen Bestand. Darauf weist der Dialog unten hin: den Ordner nur mit berechtigten Kollegen teilen. Zum
Weitergeben an Kurse vorher anonymisieren (Horos-Knopf *Anonymize*).

**In der Datenbank wiederfinden:** Die Studie bekommt in **Comments 3** einen Vermerk
`TC: CT Thorax · Dog, Labrador · Lungenmetastasen` und erscheint im Album **Teaching Cases** (legt
SekhVet beim ersten Export an). Das Suchfeld der Datenbank findet die Stichworte. Steht in Comments 3
schon ein eigener Text, bleibt er stehen (das Album zeigt die Studie dann nicht).

**Nochmals exportieren:** Ist die Studie schon ein Lehrfall, fragt SekhVet „Update it?“ und füllt den
Dialog mit den früheren Angaben. Die bisherigen Anhänge stehen schon in der Liste; so lässt sich später
noch ein Paper nachreichen. Die ZIP wird ersetzt; ändert sich Kategorie oder Stichwort, wandert sie in
den neuen Ordner. Hat der Fall mehrere Studien und Sie haben nur einen Teil gewählt, fragt SekhVet zuerst:
**Take … More Along** schreibt den Fall mit allen seinen Studien neu, **Only the Selected** behält nur
Ihre Auswahl. Studien des Falls, die nicht in dieser Datenbank sind, werden genannt; sie fielen so oder so weg.

**Sicherheit:** Fehlt eine Bilddatei, ist die Synology nicht verbunden oder zu wenig Platz frei, wird
nichts abgelegt und nichts markiert. Halbe ZIP-Dateien bleiben nicht liegen.

### 5.35 Lehrfälle durchsuchen und öffnen (Vet Tools › „Teaching Case Browser…“) *(neu in 1.2)*

Der **Teaching Case Browser** zeigt alle Lehrfälle aus dem eigenen Lehrfall-Ordner **und** aus den
Ordnern daneben, z. B. `Teaching Cases/Anna` und `Teaching Cases/Ben`. Man sieht also auch die
Fälle der anderen. Öffnen: Knopf **Case Browser** in der Symbolleiste der Datenbank (Doktorhut mit Lupe, rechts neben
„Teaching Case“), Menü **Vet Tools › Teaching Case Browser…** oder Rechtsklick in der Datenbank. Die SekhVet-Knöpfe der
Symbolleiste (DICOMweb, Send DICOMweb, DICOM Export, Teaching Case, Case Browser, Send Report, Billing) haben
farbige Symbole im Stil der Horos-Knöpfe; die DICOMweb-Knöpfe tragen eine kleine Weltkugel.

1. Beim ersten Mal **Your Folder…** klicken und den **eigenen** Ordner wählen (`Teaching Cases/<Name>`),
   nicht den Ordner aller Personen. Wer schon einen Lehrfall exportiert hat (5.34), hat ihn bereits:
   Export und Browser teilen diese Einstellung. Liegt der Ordner auf der Synology, verbindet SekhVet sie
   selbst, auch unterwegs über Tailscale.
2. Die Liste zeigt Studiendatum, Person, Kategorie, Tierart/Rasse, Stichworte, Patient und ob der Fall
   schon in dieser Datenbank ist (**In DB** ✓). **◐** heisst: ein Import dieses Falls wurde nicht fertig
   (Platte voll, SekhVet beendet); **Open in Database** importiert dann den Rest. Ein Klick auf eine
   Spalte sortiert.
3. **Suchen**: alle Wörter im Suchfeld müssen vorkommen, in Kategorie, Tier, Rasse, Stichworten,
   Kommentar, Patient, Studienbeschreibung oder Namen der Anhänge. Gross/klein und Akzente spielen keine Rolle
   (`muller pleuraerguss` findet „Müller … Pleuraerguss“). Daneben filtern nach Person und Modalität.
4. Unten steht der Kommentar zum gewählten Fall; **Show in Finder** zeigt die ZIP-Datei. Hat der Fall
   Anhänge (Spalte 📎), öffnet **Open Attachments** sie in Vorschau. Das sind Kopien in
   `~/Library/Caches/SekhVet/`; der Fall auf der Synology bleibt unverändert. Anhänge kommen nie als
   Serie in die Datenbank.
5. **Open in Database** (oder Doppelklick):
   - Ist der Fall schon in der Datenbank (die eigenen Fälle immer), wählt SekhVet die Studie dort aus.
   - Sonst wird die ZIP entpackt und die Bilder werden importiert. Danach trägt die Studie den Vermerk
     `TC: …` in Comments 3 (Album **Teaching Cases**) und, wenn sie noch keinen Bericht hat, den Bericht
     aus der ZIP. Der Import läuft im Hintergrund; der Browser meldet, wenn er fertig ist.

Ein importierter Fall ist eine normale Studie: Entfernen wie jede andere Studie (Löschen in der
Datenbank). Die ZIP auf der Synology bleibt davon unberührt.

**Schlagwortkatalog und Bildpool** *(privater Testbau)*: Liegen im Ordner aller Personen
(`Teaching Cases/`) die Dateien `katalog.json` und `bildpool-index.json`, sucht der Browser mit dem
Katalog und zeigt zusätzlich die Fälle aus dem Bildpool (Person **Bildpool**).
- Ein Suchwort findet seinen Begriff samt allen Synonymen und Kürzeln **und alle Begriffe darunter**:
  `Trauma` findet auch „Fraktur, Tibia“, `Meningeom` auch „Meningiom“. Tierart und Modalität werden
  erkannt: `Katze` heisst Tierart Katze (auch Kt/Kz im Ordnernamen), `Rö` heisst Röntgen. Unter dem
  Suchfeld steht, wie die Suche erweitert wurde, z. B. „Trauma → trauma + fracture, luxation …“.
- Neben dem Suchfeld filtern **Person**, **Tierart** (Hund, Katze, Pferd, Nutztiere, Exoten, unbekannt) und
  **Modalität**. Jeder Eintrag zeigt, wie viele Treffer der aktuellen Suche er hat, z. B. „Cat (9)“: einfach
  `Osteosarkom` suchen und dann eingrenzen.
- Kurze Kürzel zählen nur als ganzes Wort, manche nur in genau dieser Schreibweise (`HD` =
  Hüftgelenksdysplasie, `Hd` = Hund).
- Fälle, in denen der Begriff nur im Bericht steht oder verneint ist („kein Ileus“, „Ileus NEIN“),
  kommen zuletzt, mit Vermerk in der Spalte **Note**.
- Bildpool-Fälle bleiben auf der Synology. **Open in Database** importiert eine **Kopie** der DICOM-Bilder
  (ohne `TC:`-Vermerk); der Ordner im Bildpool wird nur gelesen. Fälle ohne DICOM (JPG, Präsentationen)
  zeigt der Knopf im Finder.
- Den Index baut ein Skript über den ganzen Bildpool neu. Neue Ordner kommen bis dahin nicht vor.

### 5.36 Text direkt ins Bild schreiben (⌘T oder Text-Werkzeug) *(neu in 1.2)*

Eine Textanmerkung schreibt man jetzt direkt ins Bild, ohne den Umweg über Doppelklick und ROI-Fenster:

- **⌘T** (Vet Tools › Add Text Annotation): Der Text entsteht dort, wo der Mauszeiger über dem Bild steht.
  Steht er nicht über einem Bild, landet er in der Mitte des vordersten 2D-Viewers. Steht er neben dem Bild
  (schwarzer Rand), rückt der Text an den Bildrand, damit er beim Export nicht abgeschnitten wird.
  Das Werkzeug bleibt, wie es war.
- **Text-Werkzeug**, ein Klick ins Bild: An der Klickstelle öffnet sich sofort ein Eingabefeld.
- **Doppelklick auf einen bestehenden Text**: Das Feld öffnet sich mit dem bisherigen Text markiert.
  Tippen ersetzt ihn.

Im Feld tippen, dann:

| Taste / Aktion | Wirkung |
|---|---|
| ↩ (oder ⇥) | Text übernehmen |
| Esc | abbrechen; ein neuer Text verschwindet wieder, ein bestehender bleibt unverändert |
| Klick daneben, Mausrad | Text übernehmen, Feld schliesst |
| ↩ bei leerem Feld | ein neuer Text verschwindet; ein geleerter bestehender Text wird gelöscht |

So bleiben keine leeren Texte und keine „Double-Click to edit“-Reste in der Studie zurück.
Für alle anderen ROI-Arten öffnet der Doppelklick das ROI-Fenster wie bisher.

**Schrift, Stil, Grösse und Farbe** *(seit 1.2.1)*. Rechts am Eingabefeld sitzt der Knopf **Aa**. Er
öffnet daneben das kleine Fenster **Text Style**:

- **Farbe:** acht Farbfelder; **…** öffnet die Farbauswahl von macOS für jede andere Farbe.
- **Schrift:** Helvetica (Vorgabe), Arial, Avenir, Menlo, Times.
- **B / I / U:** fett, kursiv, unterstrichen, beliebig kombinierbar.
- **Grösse:** 14 bis 52 Punkt in Zweierschritten.

Jede Änderung zeigt das Feld sofort, und der Cursor bleibt im Feld: einfach weitertippen und mit ↩
übernehmen. SekhVet merkt sich die Wahl, der nächste Text sieht gleich aus, auch nach einem Neustart.
Auch bei einem bestehenden Text (Doppelklick) gilt die Wahl für diesen und für die nächsten Texte;
**Esc** stellt den alten Stil dieses Textes wieder her, die gemerkte Wahl für neue Texte bleibt. Der Stil wird mit der Studie gespeichert.
Das ROI-Fenster (ROI › ROI Info…, ⌘I) geht weiterhin.

**Pfeile behalten ihre Farbe** *(seit 1.2.1)*. Ein neuer Pfeil hat die Farbe des letzten: färbt man
einen Pfeil im ROI-Fenster um, kommen die nächsten Pfeile in dieser Farbe. Die anderen Messungen
wechseln ihre Farbe wie bisher.

**Auch im MPR.** Klick mit dem Text-Werkzeug, Doppelklick und ⌘T wirken in den drei MPR-Ansichten genauso (⌘T: in
der Ansicht unter dem Mauszeiger; steht er sonstwo auf dem MPR-Fenster, in der gewählten Ansicht). Der Doppelklick
auf einen Text braucht im MPR ein ROI-Werkzeug (etwa das Text-Werkzeug); mit einem anderen Werkzeug vergrössert er die
Ansicht wie bisher. Ein MPR-Text gehört zu der Schnittebene, auf der er geschrieben wurde: Verschiebt
sich die Ebene (Mausrad, Fadenkreuz), verschwindet er wie in Horos. Ein offenes Feld schliesst dann mit.

**⌘T war in Horos „Tile 2D Viewer Windows“.** Das Nebeneinanderlegen der 2D-Fenster liegt jetzt auf **⌃⌘T**
(Menü Window). ⇧⌘T (3D-Fenster) und ⌥⌘T (verdeckte Symbolleisten-Knöpfe, 5.14) bleiben.

### 5.37 Screenshot mit Messwerten (Knopf „Screenshot“, ⌃⌘3 / ⌃⌘4) *(neu in 1.2)*

**Bildschirmfotos behalten jetzt die Messwerte.** Horos blendete die Zahlen der Messungen aus, solange ⌘ und ⇧
gedrückt sind. Jedes Bildschirmfoto-Kürzel von macOS (⇧⌘3, ⇧⌘4, ⇧⌘5) beginnt mit diesen beiden Tasten, deshalb
zeigte das Bild nur die Linie oder den Kreis, ohne Zahl. In SekhVet bleiben die Werte stehen. Wer das alte Verhalten
will (Zahlen kurz ausblenden, um das Bild darunter zu sehen), schaltet es unter *Vet Tools › Display… › Measurements*
ein: „Hide the measurement values while Cmd-Shift is held (Horos)“.

Schneller geht es mit dem eigenen Screenshot von SekhVet. Das Bild kommt dabei aus dem Betrachter selbst, nicht vom
Bildschirm: Messwerte und Beschriftungen sind immer dabei, macOS fragt nicht nach der Freigabe „Bildschirmaufnahme“,
und andere Fenster darüber stören nicht.

- **Knopf „Screenshot“** in der Symbolleiste des 2D-Viewers und des MPR (erscheint je einmal von selbst hinter
  „Export“). Ein Klick macht, was eingestellt ist, ab Werk **Bereich**: Über dem Bild erscheint ein abgedunkelter
  Rahmen, mit der Maus den Ausschnitt aufziehen, loslassen speichert. **Esc** oder ein blosser Klick bricht ab. Während
  des Aufziehens steht die Grösse in Pixeln am Rahmen.
  - **⌄ neben dem Knopf**: *Select Area…* (gestricheltes Rechteck) oder *Whole Image* (Sucherecken) = ganzes Bild der
    Ansicht, bei mehreren Kacheln alle Kacheln. Die Wahl macht sofort ein Bild und **bleibt am Knopf**, das Symbol zeigt
    sie an. Im selben Menü: *Screenshot Folder…*.
  - **Im MPR** nimmt „ganzes Bild“ alle sichtbaren Ansichten so, wie sie im Fenster angeordnet sind; der Bereich wird
    über allen Ansichten aufgezogen. Die farbigen Schnittlinien und die Messungen sind dabei, die rote Umrandung der
    aktiven Ansicht nicht.
- **Tastatur** (Menü *Vet Tools*): **⌃⌘3** ganzes Bild, **⌃⌘4** Bereich, angelehnt an ⇧⌘3/⇧⌘4 von macOS, immer fest,
  unabhängig von der Wahl am Knopf. Sie wirken auf das vorderste Betrachterfenster, also auch auf ein MPR. Andere
  Kürzel legt man unter *Systemeinstellungen › Tastatur › Tastaturkurzbefehle › App-Kurzbefehle* fest: Programm SekhVet,
  Menütitel genau wie im Menü („Screenshot of the Image (with Measurements)“ bzw. „Screenshot of an Area…“).
- **Ablage**: PNG mit dem Namen `SekhVet Screenshot 2026-12-02 at 12.43.52.png`. Nichts wird überschrieben, ein
  zweites Bild derselben Sekunde heisst `… (2).png`. Unten im Viewer erscheint kurz „Screenshot saved: …“.
- **Ordner**: ab Werk der Bildschirmfoto-Ordner von macOS (dort, wo auch ⇧⌘4 ablegt; sonst der Schreibtisch).
  Ändern über *Vet Tools › Screenshot Folder…* oder ⌄ am Knopf (auch Rechtsklick): *Choose Folder…* oder zurück
  *Use the macOS Screenshot Folder*.

Das Bild hat die Pixel des Bildschirms (auf einem Retina-Bildschirm doppelt so viele wie Punkte), die rote Umrandung der
aktiven Kachel ist nicht dabei. Für ein Bild in Originalauflösung oder als DICOM bleibt der Knopf „Export“ von Horos.

## 6. Bedienung, die anders ist als in Horos

| Thema | Horos | SekhVet |
|---|---|---|
| Randbuchstaben | A/P, S/I | Cr/Cd, D/V (schaltbar) |
| Hängung | Rows/Columns je Modalität | Presets mit Orientierungsregeln, Keywords, DX-Regeln, Öffnungsprotokolle |
| Fenster aktiv machen | Rechtsklick/Scrollrad | auch Linksklick |
| Messtext | Geneva 12 in ROI-Farbe | Helvetica Bold 14, weiss mit Kontur (umstellbar, 5.14) |
| ROI-Werte im MPR | bleiben beim Umschalten des Schnittbilds stehen | rechnen bei jedem neuen Schnittbild neu |
| Serie aufs Bild ziehen | ersetzt die Serie | ebenso; bei laufendem Overlay wird sie überlagert, passt sie nicht, ersetzt sie das Overlay (5.20) |
| Taste `y` | Fadenkreuz im Orthogonal-MPR | ebenso; bei laufendem Overlay vorige Serie |
| Hochstelltaste halten | — | freie Lupe, auch mit Messwerkzeug (5.21) |
| Werkzeug Rotate | springt nahe der Bildmitte | gedämpft, folgt der Maus (5.23) |
| Subtraktion | Schicht gleicher Nummer | Schicht am selben Ort (5.22) |
| ⌥-Klick auf Sync (2D, gleiche Studie) | nur aus dem Aus-Zustand: relativ nach Bildnummer; bei laufendem Sync schaltet er aus | koppelt mit Versatz in mm, auch bei laufendem Sync; Knopf zeigt **Offset Sync** (5.10) |
| DICOM-Listener | an, Port 11112 | ab Werk aus; einschalten unter Preferences › Listener (Abschnitt 3) |
| Erscheinungsbild | folgt System | Dark als Vorgabe; hell unter Vet Tools › Display… › Appearance (5.14) |
| Gewählte Studie, wenn die Vorschau den Fokus hat | blassgrau markiert | bleibt blau (Abschnitt 4) |
| Datenbanksuche nach Namen | nur am Anfang des ganzen Namens | am Anfang jedes Namensteils: Besitzer und Tier (5.19) |
| Längenmessung | ziehen | ziehen, wahlweise auch zwei Klicks (5.14) |
| Propagate settings | je nach Protokoll wieder an | bleibt aus, bis man es einschaltet |
| Magnetische Fenster | an | aus |
| Thick Slab | MIP | Mean |
| Dünne MPR-Schicht, Ebene fast achsparallel | schwarze Streifen möglich | mindestens 4 Proben je Schicht, keine Streifen |
| MPR als Film / DICOM-Bildschirmfoto exportieren | oft nur ein Streifen bzw. mittiges Quadrat | ganze Ansicht wie eingestellt |
| Serie öffnen | Regler mit einem Strich je Bild (langsam bei grossen Serien) | ohne Striche, deutlich schneller |
| Update-Prüfung | stündlich gegen Horos-Server | wahlweise, einmal täglich gegen GitHub; nur Hinweis |
| Horos Cloud | Plugin | entfernt |
| Datenordner | Horos Data | SekhVet Data |
| Hilfe-Menü | Horos-Hilfe, Foren | Handbuch DE/EN als PDF, „Report a bug“ |
| ⌘H | blendet das Programm aus | tauscht / rotiert Fenster (5.17) |
| Text ins Bild | Klick setzt „Double-Click to edit“, Doppelklick öffnet das ROI-Fenster | Klick mit Text-Werkzeug oder ⌘T an der Maus, sofort tippen, ↩ (5.36) |
| ⌘T | Tile 2D Viewer Windows | Text ins Bild (5.36); Tile 2D liegt auf ⌃⌘T |
| Schrift und Farbe eines Textes | im ROI-Fenster | Knopf **Aa** am Eingabefeld: Schrift, B/I/U, Grösse, Farbe; wird gemerkt (5.36) |
| Farbe eines neuen Pfeils | wechselt bei jedem Pfeil | wie der letzte Pfeil (5.36) |
| ⌘⇧ halten | blendet die Messwerte aus (auch bei ⇧⌘3/4/5) | Messwerte bleiben; altes Verhalten schaltbar, eigener Screenshot ⌃⌘3/⌃⌘4 (5.37) |

Alle SekhVet-Fenster öffnen sich innerhalb der Viewer-Fläche. Alle Toolbar-Knöpfe von SekhVet
lassen sich über **Customize Toolbar** verschieben oder entfernen; neue Knöpfe erscheinen einmal
automatisch, entfernt man sie, bleiben sie weg.

## 7. Stand 1.2.1, Grenzen und bekannte Einschränkungen

**Neu in 1.2.1, erst an wenigen Geräten geprüft:**

- **Vet-Tools-Menü in Gruppen** (Abschnitt 4): jeder Eintrag automatisch mit 1.2 verglichen, gleiche
  Aktion und gleiches Tastenkürzel (Dezember 2026).
- **Textstil** und **Pfeilfarbe** (5.36), **Länge mit zwei Klicks** (5.14), **Suche nach Besitzer und
  Tier** (5.19) und die **blaue Markierung** der gewählten Studie (Abschnitt 4): an einem Gerät
  geprüft (Dezember 2026).
- **Lungenfenster nur bei Serienname Lunge** (5.4): an Testserien geprüft, noch nicht im
  Praxisalltag (Dezember 2026).
- **Videos der Klassen Video Photographic und Video Microscopic** (Abschnitt 3): an einem Gerät mit
  Clips aus Modalizer+ geprüft (Dezember 2026).
- **Hinweis bei gesperrtem Datenbankordner** (Abschnitt 3): mit automatischen Tests geprüft, noch
  nicht an einem Kundengerät (Dezember 2026).

**Neu in 1.2, erst an wenigen Geräten geprüft:**

- **Befund senden und ablegen** (5.30) und **Pages-Vorlagen mit Patientendaten** (5.31): an einem
  Gerät geprüft, auch mit Proton Mail (November 2026).
- **Leistungen mit Monatsliste** (5.32): noch nicht im Praxisalltag erprobt.
- **Lehrfälle** (5.34, 5.35): an einem Gerät mit einer Lehrfallsammlung auf einem NAS geprüft
  (November 2026).
- **Klinik-Profil** (5.26): in einer Testinstallation unter macOS 27 mit zwei Standardkonten und
  einem Administratorkonto geprüft, noch nicht in einer Klinik (Dezember 2026).
- **DICOM-Videos über das Netz** und **C-GET mit Rollenauswahl** (Abschnitt 3): im Testlabor gegen
  dcm4chee-arc-light 5.34.2 und Orthanc geprüft (Dezember 2026).
- **Einrasten an den Bildschirmkanten** (5.10), **Text direkt ins Bild** (5.36) und **Screenshot mit
  Messwerten** (5.37): an einem Gerät geprüft (November/Dezember 2026).

**Neu in 1.1.3, erst an wenigen Geräten geprüft:**

- **Studien als ZIP archivieren** (5.28): an einem Gerät mit einer exFAT-Platte geprüft, mit und
  ohne anschliessendes Löschen, und gegen das separate Skript `horos_export.py` (November 2026).
- **Anonymisieren** (5.29), neu nach DICOM PS3.15 Annex E: an CT-Studien von Siemens geprüft
  (November 2026). In die Pixel eingebrannter Text wird nicht entfernt, siehe 5.29.
- **Don't use this screen** (5.14): an einem Klinikrechner mit mehreren Monitoren und an einem
  Laptop geprüft (November 2026).
- **MPR-Sync mit Versatz** (5.10, ⌥-Klick auf MPR-Sync): an einem Gerät geprüft (November 2026).
- **Schräge Ebenen im Hanging Protocol** (5.2), **Pferde-Bilder in der Werkzeugleiste** und der
  Streifen **More** (5.14): an einem Gerät geprüft (November 2026).
- **Befundvorlagen** beim Übernehmen der Einstellungen (5.27) und der vereinfachte **Bildimport**
  (5.13): an einem Gerät geprüft (Oktober/November 2026).

**Neu in 1.1.2, erst an wenigen Geräten geprüft:**

- **Einstellungen aus Horos / OsiriX übernehmen** (5.27): an einem Klinikrechner mit Horos 4
  (drei DICOM-Knoten, 41 Tastenkürzel) und an einem frisch installierten SekhVet geprüft
  (Oktober 2026). Der Datenbank-Import (5.18) findet jetzt auch Horos-Installationen, die ihre
  Einstellungen unter `org.horosproject.horos` ablegen (Horos 3 und 4).
- **Double MPR: Ansichtsgrössen im Gleichlauf** (5.10, Vet Tools › Display, Vorgabe aus): an einem
  Gerät geprüft (Oktober 2026).
- **MPR-Verbesserungen** (5.11): keine Streifen bei schrägen dünnen Schichten, Messwerte wieder in HU,
  Film- und DICOM-Bildschirmfoto-Export zeigen die ganze Ansicht — an CT-Studien eines Geräts
  geprüft (Oktober 2026).

**Neu in 1.1, erst an wenigen Geräten geprüft:**

- **Studien-Datenbanken** (5.25) mit WAL-Modus und Auswerfen: an einem Gerät mit externer SSD,
  USB-Stick und USB-Festplatte geprüft (Oktober 2026).
- **Overlay mit mehreren Kontrastphasen** und neue Auswahl (5.20) sowie die Phasenerkennung der
  Öffnungsprotokolle (5.3): an CT-Studien von Siemens und Canon geprüft (Oktober 2026).
- **Vet-Einstellungen sichern, exportieren, in der Praxis verteilen** (5.26): an einem Rechner
  geprüft (Oktober 2026).
- **Komprimiert laden per DICOMweb** (5.12, Punkt 7): gegen Orthanc 1.13 geprüft (Oktober 2026);
  andere Server können die Umwandlung ablehnen — dann lädt SekhVet unkomprimiert.
- **Arbeitsplätze — mehrere Monitore** (5.14): mit nachgebildeten Monitor-Kombinationen geprüft,
  noch nicht an zwei echten Monitoren (Oktober 2026).

**Neu in 1.0, erst an wenigen Geräten geprüft.** Diese Funktionen laufen in einer Praxis, sind
aber jung. Mit kritischem Blick benutzen und Auffälligkeiten melden:

- **Overlay** (5.20): seit Ende September 2026 an CT und MRT eines Geräts im Einsatz.
- **Subtraktion nach Ort** (5.22): an CT und MRT geprüft (Oktober 2026).
- **Messungen-Navigator** (5.24) sowie **Institutionsfilter und automatisches Aktualisieren**
  bei DICOMweb (5.12): seit Oktober 2026 an einem Gerät geprüft.
- **Ultraschall-Kalibrierung vom Nachbarbild** (5.16): an einem Gerät geprüft, darum ab Werk nur
  für Mindray aktiv.
- **Update-Prüfung** (Abschnitt 3): seit 1.0 im Einsatz. Ein Fehler, durch den Versionen ohne
  Build-Nummer im Dateinamen kein Update angeboten bekamen, ist seit 1.2 behoben.
- **macOS 27:** in einer Testinstallation geprüft, auch Double MPR mit grossem CT und der
  Doppelklick-Zoom; der Alltag läuft unter macOS 26.

**Im Alltag bewährt:** Randbuchstaben, Hanging Protocol in 2D und MPR (auch Curved und
Orthogonal), Öffnungsprotokolle samt Röntgen-Zweiebenen, Fensterungs-Presets, Spine Labeling,
Norberg-Winkel, Distraktionsindex, Point-Werkzeug, Double MPR, Faltungsfilter, Lupe, freies
Drehen, DICOMweb-Suche, -Abruf (mit Warteschlange) und -Senden, Bild- und PDF-Import, Patient
umbenennen, Import aus anderen Datenbanken, Display-Einstellungen samt CT-Eckinformation,
Feedback- und Beitragsfenster.

**Allgemeine Grenzen:**

- **Kein zertifiziertes Medizinprodukt** (siehe oben). Keine formale Validierung der Messungen.
  Geräte für den Veterinärbereich fallen weder unter die EU-Verordnung 2017/745 noch unter die
  Schweizer MepV; beide gelten für Produkte am Menschen. Für veterinärmedizinische Bildsoftware
  gibt es in keinem der beiden Rechtsräume ein Zertifizierungsverfahren.
- **Nur Apple Silicon**, macOS 12 oder neuer; praktisch getestet unter macOS 26 und 27.
- **Empfang ab Werk aus:** der DICOM-Listener muss einmal eingeschaltet werden (Abschnitt 3).
- **Alter Kern:** SekhVet ist ein Pflegefork ohne Modernisierung (OpenGL, kein Metal, kein
  Swift). Bekannte Horos-Eigenheiten bleiben. Dafür bleibt es kompatibel mit Horos-Plugins
  und der Horos-Bedienung.
- **Befunde:** SekhVet nutzt den Berichtsweg von Horos. Der Knopf **Report** öffnet Pages mit
  der Vorlage aus dem Ordner `PAGES TEMPLATES` der Datenbank (Vorgabe); umstellbar auf Word,
  TextEdit (RTF) oder LibreOffice. Einen eigenen Berichtseditor gibt es nicht.
- **DICOMweb:** nur Basic Auth (kein OAuth/Token), kein QIDO auf Instanzebene, Knotenliste
  ohne Import aus den Horos-Locations.
- **HD-Messungen:** kein Flückiger-Panel, kein HD-Grad; der Distraktionsindex ist eine
  Praxismessung, kein amtlicher PennHIP-Wert.
- **Patient umbenennen:** Umlaute hängen am Zeichensatz der Dateien; ein PACS, das die Studie
  schon hat, behält den alten Namen.
- **Spine Labeling** ist für CT und MRT gedacht, nicht für Röntgen.
- **Sprache:** Oberfläche Englisch unter jeder Systemsprache, keine deutsche Lokalisierung. Die veralteten japanischen Ressourcen aus Horos sind seit Build 107 entfernt; sie überdeckten auf japanischen Systemen die gepflegten englischen Dateien (defekte Symbolleisten).
- **Keine automatische Installation von Updates**; SekhVet kann einmal täglich auf GitHub nachsehen und meldet eine neue Version, das DMG lädt und installiert man selbst.

## 8. Lizenz, Quellcode, Beitrag

SekhVet ist freie Software unter der GNU Lesser General Public License 3.0 und basiert auf
Horos (Horos Project) und OsiriX (Pixmeo SARL). Der vollständige Quellcode dieser Version,
einschliesslich aller Änderungen an Horos, liegt unter https://github.com/3v3nFloW/sekhvet
(auch hinter „Source code“ im About-Fenster).

Wer SekhVet nützlich findet, kann die Weiterentwicklung mit einem freiwilligen Beitrag
mittragen: **Vet Tools › Help & About › Contribute to SekhVet…** Der Betrag ist frei wählbar, es gibt keine
Gegenleistung und keine Zusatzfunktionen dafür.

SekhVet® ist eine in der Schweiz eingetragene Marke der Kappa1-VRS GmbH (Nr. 861124). Der Quellcode
ist frei, der Name nicht: Wer SekhVet verändert weitergibt, gibt der eigenen Fassung bitte einen
eigenen Namen.

© 2026 Kappa1-VRS GmbH, Zürich. Horos und OsiriX sind Marken ihrer jeweiligen Inhaber.
