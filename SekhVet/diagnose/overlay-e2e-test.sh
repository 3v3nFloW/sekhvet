#!/bin/zsh
# SekhVet Paket CJ — Ueberlagern End-to-End, headless auf dem Studio.
# Oeffnet die Studie, stapelt den Vorschlag, setzt je ein Oval auf Gefaess (groesste KM-nativ-Differenz) und Knochen,
# liest die Enhancement-Zeile, schaltet mit < / y (Schicht, Zoom, Ausschnitt, Fenster je Serie), speichert die Messungen
# (nur an der Bezugsserie), schaltet im MPR und raeumt auf. Dazu der Selbsttest der Regeln und der Neuabtastung.
# Aufruf: overlay-e2e-test.sh <PatientID of a CT study with native/contrast series>      (z. B. 4 CT-Serien nativ/KM x Br40/Br64)
# Braucht einen Bau MIT Testhaken (-xcconfig SekhVet/SekhVet-Testhaken.xcconfig).
# Erwartet: Selbsttest "alle N ok"; Schritt 1b Drop-Entscheid 0, 1/JA, 0; 1c 2, 1, +1, 2; 1d curMovieIndex wie erwartet;
# Schritt 2 gestapelt JA, 4 Chips, ROI-Listen geteilt JA; Schritt 4 Gefaess Δ >> 0,
# Knochen |Δ| klein; Schritt 6 Schicht/Zoom/Ausschnitt gleich; Schritt 8 Fenster 111/777; 8b Taste ueber das Fenster wechselt die Serie; Schritt 9 Bezug JA, andere nein;
# Schritt 11 MPR-Taste JA, Mittelwert aendert sich; Schritt 12 gestapelt nein, Drop-Entscheid 0;
# 7b ROI rechnet auf der sichtbaren Serie; 11c MPR-Fenster = Soll der Knochenserie; 11d Taste y; 13 Knopf in der echten Leiste,
# 13b/13c Serie ab- und wieder anwaehlen; 14 Chip und X.
# Paket EU: 16 Drop-Entscheid fremde Untersuchung 3, Serie ausserhalb des vollen Stapels 3; 16b genommen JA; 17/19 maxMovieIndex 1, gestapelt nein,
# andere Serie, 3D-Fenster nein, postprocessed nein; 17a Messung an der Bezugsserie 1 (gespeichert); 19a aufgeraeumt;
# 21 Drop A mit MPR: +1, MPR wieder offen; 22 Drop B von staple: abgelehnt: ersetzt, MPR zu, keine Meldung (sonst fehlt "fertig").
# Paket FE: 13c Bezugsserie abwaehlbar JA, Segmente 5, nichts gemerkt; FE1 ausgeblendet JA, Bezug bleibt Eintrag 0, Durchschalten ohne 0;
# FE2 letzte sichtbare NEIN + Meldung; FE3 Auswahl ohne Bezug blendet ihn aus; FE3m neues MPR verlaesst den versteckten Bezug
# (Eintrag = 2D vorher), Durchschalten im MPR ohne 0; FE4 Umbau bei vollem Stapel behaelt das Ausblenden (nur mit 5. Serie);
# FE5/FE6 Auswahlfenster offen, nach Klick auf einen Haken noch offen und neu gebaut; FE8 nach dem Schliessen frei.
# FE3n Fenster der versteckten Bezugsserie bleibt beim MPR-Oeffnen (111/777). Schritt 17 (Fall des Inhabers, nur mit Native/Contrast/Native bone/Contrast bone):
# FF0 Native bone im Fenster; FF1 Soft tissue -> [Native, Contrast], Bezug aus, Fenster offen; FF2 Serie im Fenster ab/an -> offen;
# FF3 nicht geladene Serie anhaken -> +1, offen; FF4 dasselbe mit offenem MPR -> verzoegert gestapelt, Bezug aus, MPR + Auswahlfenster wieder offen.
# Patient 178 (6 CT-Serien) prueft FE4a/FE4b (Umbau bei vollem Stapel, Bezug bleibt aus); FF dort uebersprungen (kein Contrast bone).
# Bilder /tmp/sekhvet-fe-auswahl.png und -2.png. Knockout: SEKHVET_FE_KNOCKOUT=1 -> 13c, FE1, FE2, FE6 rot.
# Paket FU (nach FF4): MPR schmal, ▾ in der More-Leiste; FU2 Leiste zu -> Auswahl zu (NEIN); FU1 echter Mausklick auf Haken "Native" -> 3 geladen,
# MPR + Auswahl wieder offen. Knockout: SEKHVET_FU_KNOCKOUT=1 (exportiert) -> FU2 offen JA, FU1 bleibt bei 2 geladen.
# Startdialoge: SEKHVET_SKIP_DISCLAIMER + SekhmetSettingsImportOffered; Horos' "4D Player"-Hinweis schliesst der Testhaken selbst (lldb haengt sich nicht mehr an).
PID_PAT=${1:?PatientID angeben}
APP=${SEKHVET_APP:-$HOME/Projects/horos-vet/build/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet}   # Testbau: SEKHVET_APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
LOG=/tmp/sekhvet-overlay-e2e.log

curl -s -m 5 -X POST http://127.0.0.1:8085/ -d '<?xml version="1.0"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>' >/dev/null 2>&1
sleep 3
pgrep -f "horos-vet/build.*MacOS/SekhVet" >/dev/null && { pkill -f "horos-vet/build.*MacOS/SekhVet"; sleep 3; }
defaults write vet.kappa1.sekhvet.horos CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write vet.kappa1.sekhvet.horos SekhmetSettingsImportOffered -bool YES   # sonst blockiert das Import-Angebot beim ersten Start (seit 1.1.2)

rm -f $LOG
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_OVERLAY_TEST=1 SEKHVET_OVERLAY_E2E_TEST=1 nohup $APP > $LOG 2>&1 &
APID=$!
echo "gestartet, PID $APID"
sleep 10
lldb -p $APID --batch -o 'expression (void)[NSApp stopModalWithCode: 1]' -o detach >/dev/null 2>&1
sleep 8
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H 'Content-Type: text/xml' -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" | head -c 200
echo ""
echo "--- warte 290 s ---"
sleep 290
echo "=================== Protokoll ==================="
grep -E "Overlay" $LOG | sed -E 's/^[0-9-]+ [0-9:.]+ Horos\[[0-9:a-f]+\] //'
echo "================================================="
grep -E "Exception|exception|SIGSEGV|crash" $LOG | head -5
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d '<?xml version="1.0"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>' >/dev/null 2>&1
