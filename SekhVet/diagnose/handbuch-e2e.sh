#!/bin/zsh
# SekhVet Paket EM — Handbuecher im Programmpaket: Menueeintraege (Help + Vet Tools) und die schreibgeschuetzte Kopie, die
# geoeffnet wird (ohne Vorschau zu starten). Headless auf dem Studio, Bau MIT Testhaken in build-test/.
# Erwartet: vier Zeilen "Menue" (Help EN/DE mit [NSApp helpMenu], Vet Tools EN/DE mit Ziel AppController), zwei Zeilen
# "-> .../SekhVet Manual|Anleitung <Version> (build N).pdf" mit Modus 444 und Kopf %PDF-, "Prefs byte-gleich zur Sicherung".
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-handbuch-e2e; rm -rf $W; mkdir -p $W
LOG=$W/run.log
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
restore() {   # wie arbeitsplatz-e2e.sh
  pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  for k in $(python3 -c 'import plistlib,subprocess,sys; v=plistlib.load(open(sys.argv[1],"rb")); n=plistlib.loads(subprocess.run(["defaults","export",sys.argv[2],"-"],capture_output=True).stdout); print(" ".join(k for k in n if k not in v))' $W/prefs-vorher.plist $PREFS); do defaults delete $PREFS $k; done
  defaults export $PREFS - | plutil -convert xml1 -o $W/prefs-nachher.xml -
  plutil -convert xml1 -o $W/prefs-vorher.xml $W/prefs-vorher.plist
  cmp -s $W/prefs-vorher.xml $W/prefs-nachher.xml && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $W"
}
trap restore EXIT
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_MANUAL_TEST=1 $APP > $LOG 2>&1 < /dev/null &
t=0; until grep -q "Manual-Test fertig" $LOG; do sleep 2; t=$((t+2)); [ $t -ge 90 ] && { echo "TIMEOUT"; break; }; done
grep -E "Manual-Test|manual" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
