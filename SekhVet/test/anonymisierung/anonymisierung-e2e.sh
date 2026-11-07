#!/bin/zsh
# SekhVet Paket ES: Anonymisieren durch die App (Weg "Save As..."), headless auf dem Studio.
# Aufruf: anonymisierung-e2e.sh <Study Instance UID einer Studie in SekhVet Data>
#   PY=<python mit pydicom+numpy> (Vorgabe ~/Projects/sekhvet-pferde/venv/bin/python)
# Braucht den Bau MIT Testhaken in build-test/. Schreibt nur nach $TMPDIR, die Datenbank bleibt unveraendert.
# Erwartet "ERGEBNIS OK" und "Prefs byte-gleich". Werte der Studie werden nie ausgegeben.
UID_=${1:?Study Instance UID}; H=${0:A:h}
PY=${PY:-~/Projects/sekhvet-pferde/venv/bin/python}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-anon-e2e; rm -rf $W; mkdir -p $W/ziel; LOG=$W/lauf.log; rm -f /tmp/sekhvet-anonymize-test.json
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
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
defaults write $PREFS SekhmetAnonymizationUIDSalt -data $(printf 'testsalz-testsalz-testsalz-1234\0' | xxd -p | tr -d '\n')   # = Salz in pruefe.py
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_ANONYMIZE_TEST="$UID_|$W/ziel" nohup $APP > $LOG 2>&1 < /dev/null &
for i in {1..60}; do grep -q "Anonymisierungs-Test fertig" $LOG && break; sleep 3; done
grep "Anonymisierungs-Test:" $LOG | sed 's/.*SekhVet/SekhVet/'
grep -c "Warnung eingebrannt" $LOG | sed 's/^/Warnungen eingebrannter Text: /'
mkdir -p $W/ein $W/aus
$PY -I -c 'import json,os,sys; m=json.load(open("/tmp/sekhvet-anonymize-test.json")); [ (os.symlink(k, f"{sys.argv[1]}/ein/{i:05d}.dcm"), os.symlink(v, f"{sys.argv[1]}/aus/{i:05d}.dcm")) for i,(k,v) in enumerate(sorted(m.items())) ]; print("Paare:", len(m))' $W
(cd $W && $PY -I $H/pruefe.py ein aus ziel | grep -v "^INFO")
