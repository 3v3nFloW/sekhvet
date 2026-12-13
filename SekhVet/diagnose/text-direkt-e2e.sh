#!/bin/zsh
# SekhVet Paket FR -- Text-Annotation direkt schreiben (Cmd-T an der Maus, Klick mit Text-Werkzeug, Doppelklick), headless.
# Aufruf: text-direkt-e2e.sh <PatientID einer CT-Studie> [knockout]
# Braucht den Bau MIT Testhaken in build-test/. Tastatur ueber [NSApp postEvent:] (Fokus wird mitgeprueft).
# Erwartet "Text-Test 1..12 OK" und "fertig: 0 FAIL". Ist kein Fenster key moeglich (Studio-Bildschirm gesperrt,
# ioreg CGSSessionScreenIsLocked), gehen Klicks direkt an die Ansicht und die Fokus-Pruefungen melden SKIP (1, 2, 5, 9):
# die sind dann nur am echten Geraet geprueft. Mit "knockout" laeuft das alte Verhalten: FAIL in 1-8, 10-12 bestehen.
# SEKHVET_TEXT_TEST_PURGE=1 entfernt vorher Texte frueherer Laeufe (nur die Namen dieses Tests).
# Bildschirmfoto mit offenem Feld in ~/Projects/sekhvet-text-test/ (nur bei entsperrtem Bildschirm).
PID_PAT=${1:?PatientID angeben}
KO=${2:-}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-text-e2e; rm -rf $W; mkdir -p $W ~/Projects/sekhvet-text-test; LOG=$W/lauf.log
MARK=${TMPDIR:-/tmp}/sekhvet-text-test-feld-offen; rm -f $MARK
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
restore() {
  pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  for k in $(python3 -c 'import plistlib,subprocess,sys; v=plistlib.load(open(sys.argv[1],"rb")); n=plistlib.loads(subprocess.run(["defaults","export",sys.argv[2],"-"],capture_output=True).stdout); print(" ".join(k for k in n if k not in v))' $W/prefs-vorher.plist $PREFS); do defaults delete $PREFS $k; done
  defaults export $PREFS - | plutil -convert xml1 -o $W/prefs-nachher.xml -
  plutil -convert xml1 -o $W/prefs-vorher.xml $W/prefs-vorher.plist
  cmp -s $W/prefs-vorher.xml $W/prefs-nachher.xml && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $W"
}
trap restore EXIT
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
if [[ $KO == knockout ]]; then export SEKHVET_TEXT_KNOCKOUT=1; fi
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_TEXT_TEST=45 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!; sleep 20
# die per ssh gestartete Instanz ist sonst nicht die aktive App (kein Schluesselfenster) -- nach vorne holen per PID, nie per Bundle-ID (gleiche ID wie die echte App)
osascript -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $APID) to true" 2>&1 | head -2
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" >/dev/null
for i in {1..60}; do [[ -f $MARK ]] && break; sleep 1; done
[[ -f $MARK ]] && screencapture -x ~/Projects/sekhvet-text-test/feld-offen${KO:+-$KO}.png 2>/dev/null
for i in {1..60}; do grep -q "Text-Test fertig" $LOG && break; sleep 1; done
grep -E "Text-Test" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
for i in {1..10}; do kill -0 $APID 2>/dev/null || break; sleep 1; done
ls -la ~/Projects/sekhvet-text-test/
