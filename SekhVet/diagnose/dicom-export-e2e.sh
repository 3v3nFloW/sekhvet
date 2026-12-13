#!/bin/zsh
# SekhVet Paket FF — DICOM Export, headless against the real database.
# Aufruf: dicom-export-e2e.sh <ID wenige Bilder unkomprimiert> <ID Serie mit vielen Bildern> <ID JPEG 2000> <ID JPEG-LS>
# (Patienten-IDs lokaler Teststudien; sie stehen bewusst nicht im Repository)
# Braucht den Bau MIT Testhaken in build-test/. Schreibt nur in einen eigenen Arbeitsordner (danach geloescht),
# die Datenbank wird nur gelesen. Erwartet "DICOM-Export-Test ERGEBNIS 20/20", danach den neuen Knopf in der
# gespeicherten Symbolleiste direkt hinter "Export.pdf" und byte-gleiche Prefs nach dem Zurueckspielen.

APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-dicom-export-e2e; rm -rf $W; mkdir -p $W/arbeit; LOG=$W/lauf.log
[[ $# == 4 ]] || { echo "vier Patienten-IDs noetig, siehe Kopf"; exit 2; }
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
DBV=$(ls -laT ~/Documents/SekhVet\ Data/Database.sql | awk '{print $6,$7,$8,$9,$5}')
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
defaults delete $PREFS SekhmetDICOMExportToolbarInserted 2>/dev/null
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_DICOM_EXPORT_TEST=$W/arbeit SEKHVET_DICOM_EXPORT_PID=$1 SEKHVET_DICOM_EXPORT_PID2=$2 SEKHVET_DICOM_EXPORT_PID3=$3 SEKHVET_DICOM_EXPORT_PIDLS=$4 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..120}; do grep -q "DICOM-Export-Test ERGEBNIS" $LOG && break; sleep 1; done
grep -E "DICOM-Export-Test|SekhVet DICOM Export" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
ls $W/arbeit/out1 | head -8; echo "out1: $(ls $W/arbeit/out1 | wc -l) Dateien, out5: $(ls $W/arbeit/out5 2>/dev/null | wc -l) Dateien"
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
sleep 3
defaults export $PREFS - | plutil -convert xml1 -o - - | python3 -c "
import sys,plistlib
p=plistlib.loads(sys.stdin.buffer.read())
ids=p.get('NSToolbar Configuration DicomDatabase Toolbar Identifier',{}).get('TB Item Identifiers',[])
i=ids.index('SekhmetDICOMExport') if 'SekhmetDICOMExport' in ids else -1
print('Symbolleiste:', ids[max(0,i-1):i+1] if i>=0 else 'KNOPF FEHLT', '-> direkt hinter Export.pdf' if i>0 and ids[i-1]=='Export.pdf' else '')"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
for i in {1..10}; do kill -0 $APID 2>/dev/null || break; sleep 1; done
DBN=$(ls -laT ~/Documents/SekhVet\ Data/Database.sql | awk '{print $6,$7,$8,$9,$5}')
echo "Database.sql vorher: $DBV / nachher: $DBN"
