#!/bin/zsh
# SekhVet Paket EL — MPR-Sync mit Versatz (Option-Klick) zwischen zwei MPR-Fenstern, headless auf dem Studio.
# Aufruf: versatz-sync-e2e.sh <PatientID einer CT-Studie mit zwei Volumenserien desselben Frame of Reference>
# Braucht einen Bau MIT Testhaken in build-test/ (~/Projects/horos-vet-bau-test.sh).
# Prefs werden vorher gesichert und danach zurueckgespielt (Pruefung per cmp, siehe Karte feedback-testinstanz-nie-neben-echter-app).
# Erwartet: zwoelf Zeilen "Schritt n ... -> OK", "ERGEBNIS 12/12", "Prefs byte-gleich", keine Exception.
PID_PAT=${1:?PatientID angeben}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
LOG=~/Projects/sekhvet-versatz-sync-e2e.log
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-versatz-sync-e2e; rm -rf $W; mkdir -p $W

pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || { echo "Prefs-Sicherung gescheitert - abgebrochen"; exit 1; }
restore() {   # wie arbeitsplatz-e2e.sh: zurueck ueber cfprefsd, vom Lauf neu angelegte Schluessel loeschen, Vergleich als XML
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

rm -f $LOG
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_MPR_TEST=all SEKHVET_MPR_OFFSET_TEST=1 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
echo "gestartet, PID $APID"
sleep 20
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" | head -c 120
echo ""
echo "--- warte auf MPR (45 s nach Start) + Versatz-Test (25 s spaeter, ~33 s Dauer) ---"
sleep 110
echo "=================== Protokoll ==================="
grep -E "Offset-Sync|offset sync|MPR-Test: kein" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
echo "================================================="
grep -E "Exception|exception|SIGSEGV|crash|NaN" $LOG | head -5
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
for i in 1 2 3 4 5 6 7 8 9 10; do kill -0 $APID 2>/dev/null || break; sleep 1; done
