#!/bin/zsh
# SekhVet Paket EW — Felder der Befundvorlagen aus echten Studien lesen (ohne Pages, nichts geschrieben, Buchstaben maskiert).
# Aufruf: befund-versand-e2e.sh
# Braucht den Bau MIT Testhaken in build-test/. Arbeitet nur in einem eigenen Arbeitsordner (danach geloescht).
# Erwartet "Befund-Felder-Test ERGEBNIS" mit Besitzer+Tier, Datum und Modalitaet je Studie.

APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-befund-felder-e2e; rm -rf $W; mkdir -p $W/arbeit; LOG=$W/lauf.log
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
restore() {
  pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  for k in $(python3 -c "import plistlib,subprocess,sys; v=plistlib.load(open(sys.argv[1],\"rb\")); n=plistlib.loads(subprocess.run([\"defaults\",\"export\",sys.argv[2],\"-\"],capture_output=True).stdout); print(\" \".join(k for k in n if k not in v))" $W/prefs-vorher.plist $PREFS); do defaults delete $PREFS $k; done
  defaults export $PREFS - | plutil -convert xml1 -o $W/prefs-nachher.xml -
  plutil -convert xml1 -o $W/prefs-vorher.xml $W/prefs-vorher.plist
  cmp -s $W/prefs-vorher.xml $W/prefs-nachher.xml && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $W"
  ls -R $W/arbeit/Ablage 2>/dev/null | head -20
  rm -rf $W/arbeit
}
trap restore EXIT
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_REPORT_FIELDS_TEST=1 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..60}; do grep -q "Befund-Felder-Test ERGEBNIS" $LOG && break; sleep 1; done
grep -E "Befund-Felder-Test|Pages fields" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
for i in {1..10}; do kill -0 $APID 2>/dev/null || break; sleep 1; done
