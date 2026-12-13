#!/bin/zsh
# SekhVet Paket FL — Teaching Case Browser, headless against the real (Studio) database.
# Aufruf: lehrfall-browser-e2e.sh <Patienten-ID einer Teststudie>
# Braucht den Bau MIT Testhaken. Exportiert die Teststudie als eigenen Fall, baut einen fremden Fall (neue UIDs, mit einem ZIP-Eintrag,
# der aus dem Ordner will), sucht, importiert ihn, prueft TC:-Vermerk + Bericht und loescht die importierte Studie wieder.
# Erwartet "TC-Browser-Test ERGEBNIS 24/24" (mit Paket FM + FO + FP).
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-tc-browser-e2e; rm -rf $W; mkdir -p $W/arbeit; LOG=$W/lauf.log
[[ $# == 1 ]] || { echo "Patienten-ID angeben"; exit 2; }
pgrep -x SekhVet >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
restore() {
  pkill -x SekhVet; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  rm -rf $W/arbeit
}
trap restore EXIT
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
defaults delete $PREFS SekhmetTeachingCaseBrowserToolbarInserted 2>/dev/null   # Paket FP: like a first start, the button gets inserted
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_TC_BROWSER_TEST=$W/arbeit SEKHVET_TC_BROWSER_PID=$1 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..400}; do grep -q "TC-Browser-Test ERGEBNIS" $LOG && break; kill -0 $APID 2>/dev/null || break; sleep 1; done
grep -E "TC-Browser-Test|SekhVet Teaching Case" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
