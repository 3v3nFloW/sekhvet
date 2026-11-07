#!/bin/zsh
# SekhVet Paket EP — verdeckte Knoepfe als Streifen unter der Werkzeugleiste (MPR-Fenster schmal), headless.
# Aufruf: toolbar-more-e2e.sh <PatientID einer CT-Studie>
# Braucht den Bau MIT Testhaken in build-test/. Erwartet die Testschritte 1-6: "More" an Index 0, schmal = Knoepfe
# verdeckt, Streifen offen mit allen geliehenen Ansichten direkt unter der Leiste, Esc schliesst, breit = alle Ansichten
# zurueck in der Leiste, Klick ins Bild schliesst. PNGs je Schritt in ~/Projects/sekhvet-toolbar-more-test/, Prefs byte-gleich.
PID_PAT=${1:?PatientID angeben}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-toolbar-more-e2e; rm -rf $W ~/Projects/sekhvet-toolbar-more-test; mkdir -p $W; LOG=$W/lauf.log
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
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_MPR_TEST=1 SEKHVET_TOOLBAR_MORE_TEST=62 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!; sleep 20
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" >/dev/null
sleep 72
grep -E "Toolbar-More|Toolbar More" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
for i in {1..10}; do kill -0 $APID 2>/dev/null || break; sleep 1; done
ls ~/Projects/sekhvet-toolbar-more-test/
