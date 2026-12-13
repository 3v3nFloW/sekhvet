#!/bin/zsh
# SekhVet Paket FN - Bericht-Sync: ein offener Bericht (Pages/Word) darf nach dem Speichern NICHT aus dem DICOM SR
# zurueckgeschrieben werden (vorher: neuer Inode, mtime auf ganze Sekunde -> Pages "von einem anderen Programm geaendert").
# Braucht den Bau MIT Testhaken in build-test/. Erwartet "Bericht-Sync-Test ERGEBNIS 2/2". Legt auf einer Studie ohne
# Bericht (bevorzugt FG-4711) einen Testbericht an und entfernt ihn wieder (es bleibt ein leeres Report-SR).
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-fn-e2e; rm -rf $W; mkdir -p $W; LOG=$W/lauf.log
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
restore() { pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2; defaults import $PREFS $W/prefs-vorher.plist; }
trap restore EXIT
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_REPORT_SYNC_TEST=1 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..60}; do grep -q "Bericht-Sync-Test ERGEBNIS" $LOG && break; sleep 1; done
grep -E "Bericht-Sync-Test|DICOM SR|Report ->" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
