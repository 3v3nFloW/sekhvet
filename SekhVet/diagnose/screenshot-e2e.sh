#!/bin/zsh
# SekhVet Paket FV -- Screenshot mit Messwerten, Cmd+Shift blendet nicht mehr aus. Headless.
# Aufruf: screenshot-e2e.sh <PatientID einer Studie> [knockout]
# Braucht den Bau MIT Testhaken in build-test/. Erwartet "Screenshot-Test 1..22 OK" (14-15 Knopf mit Wahl, 16-22 MPR) und "fertig: 0 FAIL".
# Mit "knockout" laeuft das alte Horos-Verhalten (Cmd+Shift blendet aus): Test 2 und 5 FAIL, der Rest besteht.
# Eigenes App-Kuerzel: vorher defaults write vet.kappa1.sekhvet.horos NSUserKeyEquivalents -dict "Screenshot of an Area…" "@~9",
# dann SEKHVET_SCREENSHOT_USERKEY="~@9" voranstellen (Test 10: Opt-Cmd-9 oeffnet den Rahmen, Ctrl-Cmd-4 frei); danach den Schluessel loeschen.
# Bilder zur Sichtpruefung: ~/Projects/sekhvet-screenshot-test/ (mit-messwerten, gegenprobe-ausgeblendet, ausschnitt).
PID_PAT=${1:?PatientID angeben}
KO=${2:-}
APP=${APP:-~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet}
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-screenshot-e2e; rm -rf $W; mkdir -p $W; LOG=$W/lauf.log
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
restore() {
  pkill -f "$APP"; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  for k in $(python3 -c 'import plistlib,subprocess,sys; v=plistlib.load(open(sys.argv[1],"rb")); n=plistlib.loads(subprocess.run(["defaults","export",sys.argv[2],"-"],capture_output=True).stdout); print(" ".join(k for k in n if k not in v))' $W/prefs-vorher.plist $PREFS); do defaults delete $PREFS $k; done
  defaults export $PREFS - | plutil -convert xml1 -o $W/prefs-nachher.xml -
  plutil -convert xml1 -o $W/prefs-vorher.xml $W/prefs-vorher.plist
  cmp -s $W/prefs-vorher.xml $W/prefs-nachher.xml && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $W"
}
trap restore EXIT
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
if [[ $KO == knockout ]]; then export SEKHVET_SCREENSHOT_KNOCKOUT=1; fi
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_SCREENSHOT_TEST=40 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!; sleep 20
osascript -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $APID) to true" 2>&1 | head -2
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" >/dev/null
for i in {1..120}; do grep -q "Screenshot-Test fertig" $LOG && break; sleep 1; done
grep -E "Screenshot-Test|Paket FV" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
