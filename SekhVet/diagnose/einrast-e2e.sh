#!/bin/zsh
# SekhVet Paket FX — Einrastzonen beim Ziehen eines MPR-Fensters (Double MPR), headless auf dem Studio.
# Aufruf: einrast-e2e.sh <PatientID einer CT-Studie mit zwei Volumenserien> [knockout]
# Braucht einen Bau MIT Testhaken in build-test/. Zieht das linke MPR-Fenster mit simulierter Maus durch die Zonen
# (Mitte = nichts, unten Mitte = ganze Flaeche, wegziehen = alte Groesse, unten rechts = Tausch, unten links = Retour, oben = Bildschirm, Shift-Cmd-T).
# Danach die drei Stellungen mit simuliertem Magnet (Automatic = Pause + Anzeige, Always = rastet ein, Off = nichts).
# Erwartet: "ERGEBNIS 17/17", keine "ENTARTET" (SEKHVET_FX_OHNE_MACOS=1: oben wird auch geprueft, wo macOS selbst kachelt).
# Mit "knockout" (SEKHVET_FX_KNOCKOUT=1, Einrasten aus) muessen die Einrast-Schritte 4, 7, 8, 11, 16 FEHLER zeigen (ERGEBNIS 12/17).
PID_PAT=${1:?PatientID angeben}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
LOG=~/Projects/sekhvet-einrast-e2e.log
KO=""
[[ "$2" == "knockout" ]] && KO=1
export SEKHVET_FX_OHNE_MACOS=1   # oben/Seiten auch pruefen, wenn macOS am Test-Mac selbst kachelt

curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
sleep 3
pgrep -f "horos-vet/build.*MacOS/SekhVet" >/dev/null && { echo "laeuft noch eine Instanz - abgebrochen"; exit 1; }
pgrep -f "/Applications/SekhVet.app" >/dev/null && { echo "echte SekhVet-App laeuft - abgebrochen"; exit 1; }
defaults write ~/Library/Preferences/vet.kappa1.sekhvet.horos.plist CloseAllWindowsBeforeXMLRPCOpen -bool NO

rm -f $LOG
if [[ -n "$KO" ]]; then
  SEKHVET_FX_KNOCKOUT=1 SEKHVET_MPR_TEST=all SEKHVET_EINRAST_TEST=1 nohup $APP > $LOG 2>&1 < /dev/null &
else
  SEKHVET_MPR_TEST=all SEKHVET_EINRAST_TEST=1 nohup $APP > $LOG 2>&1 < /dev/null &
fi
APID=$!
echo "gestartet, PID $APID ${KO:+(Knockout)}"
sleep 20
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" | head -c 120
echo ""
echo "--- warte auf MPR (45 s nach Start) + Einrast-Test (25 s spaeter, ~12 s Dauer) ---"
for i in {1..30}; do sleep 5; grep -q "FX Test ERGEBNIS\|FX Test: braucht" $LOG && break; done
sleep 2
echo "=================== Protokoll ==================="
grep -E "SekhVet FX|Double-MPR-Zoom FX|MPR-Test: kein" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
echo "================================================="
grep -c "ENTARTET" $LOG | sed 's/^/ENTARTET-Zeilen: /'
grep -E "Exception|exception|SIGSEGV|crash" $LOG | head -5
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
