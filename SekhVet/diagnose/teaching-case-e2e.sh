#!/bin/zsh
# SekhVet Paket FI — Teaching Cases, headless against the real (Studio) database.
# Aufruf: teaching-case-e2e.sh <Patienten-ID kleine Studie, z. B. DX> <Patienten-ID zweiter Patient mit CT> <Patienten-ID mit zwei Studien>
# (Patienten-IDs lokaler Teststudien; sie stehen bewusst nicht im Repository)
# Braucht den Bau MIT Testhaken in build-test/. Schreibt die Faelle in einen eigenen Arbeitsordner (danach geloescht).
# In der Datenbank setzt der Test Comments 3 der Teststudien und legt das Album "Teaching Cases" an; beides spielt er
# am Ende zurueck (Album nur, wenn er es selbst angelegt hat). Erwartet "Teaching-Case-Test ERGEBNIS 28/28" (mit Paket FM).

APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-teaching-case-e2e; rm -rf $W; mkdir -p $W/arbeit; LOG=$W/lauf.log
[[ $# == 3 ]] || { echo "drei Patienten-IDs noetig, siehe Kopf"; exit 2; }
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
restore() {
  pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  for k in $(python3 -c "import plistlib,subprocess,sys; v=plistlib.load(open(sys.argv[1],\"rb\")); n=plistlib.loads(subprocess.run([\"defaults\",\"export\",sys.argv[2],\"-\"],capture_output=True).stdout); print(\" \".join(k for k in n if k not in v))" $W/prefs-vorher.plist $PREFS); do defaults delete $PREFS $k; done
  defaults export $PREFS - | plutil -convert xml1 -o $W/prefs-nachher.xml -
  plutil -convert xml1 -o $W/prefs-vorher.xml $W/prefs-vorher.plist
  cmp -s $W/prefs-vorher.xml $W/prefs-nachher.xml && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $W"
  rm -rf $W/arbeit
}
trap restore EXIT
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
defaults delete $PREFS SekhmetTeachingCaseToolbarInserted 2>/dev/null
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_TEACHING_CASE_TEST=$W/arbeit SEKHVET_TEACHING_CASE_PID=$1 SEKHVET_TEACHING_CASE_PID2=$2 SEKHVET_TEACHING_CASE_PID3=$3 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..900}; do grep -q "Teaching-Case-Test ERGEBNIS" $LOG && break; kill -0 $APID 2>/dev/null || break; sleep 1; done
grep -E "Teaching-Case-Test|SekhVet Teaching Case" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
echo "--- Faelle im Arbeitsordner:"; (cd $W/arbeit && find TeachingCases -type f | sed 's/^/   /' | head -20)
Z=$(find $W/arbeit/TeachingCases -name "*.zip" | head -1); [[ -n $Z ]] && { echo "--- Inhalt $(basename $Z):"; zipinfo -1 $Z | head -6; unzip -p $Z comments.txt; }
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
sleep 3
defaults export $PREFS - | plutil -convert xml1 -o - - | python3 -c "
import sys,plistlib
p=plistlib.loads(sys.stdin.buffer.read())
ids=p.get('NSToolbar Configuration DicomDatabase Toolbar Identifier',{}).get('TB Item Identifiers',[])
i=ids.index('SekhmetTeachingCase') if 'SekhmetTeachingCase' in ids else -1
print('Symbolleiste:', ids[max(0,i-1):i+1] if i>=0 else 'KNOPF FEHLT', '-> direkt hinter DICOM Export' if i>0 and ids[i-1]=='SekhmetDICOMExport' else '')"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
for i in {1..10}; do kill -0 $APID 2>/dev/null || break; sleep 1; done
