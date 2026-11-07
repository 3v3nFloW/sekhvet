#!/bin/zsh
# SekhVet Paket ER — Archiv-Export, headless auf dem Studio.
# Aufruf: archiv-e2e.sh <Ordner einer DICOM-Serie fuer die Testdaten> <horos_export.py> [<fremder Datenordner, nur lesen>]
#   PY=<python mit pydicom> (Vorgabe ~/Projects/sekhvet-pferde/venv/bin/python)
# Braucht den Bau MIT Testhaken in build-test/. Legt drei Teststudien an ("Archiv^Test A/B/C", 2001-02-03; B mit Umlaut-Serie,
# bei C fehlt nach dem Import eine Datei), exportiert, prueft, loescht (nur A und B duerfen gehen), raeumt C wieder weg.
# Erwartet "ERGEBNIS n/n" der Auswertung und "Prefs byte-gleich".
SRC=${1:?Ordner einer DICOM-Serie}; HX=${2:?Pfad zu horos_export.py}; FOREIGN=${3:-}
PY=${PY:-~/Projects/sekhvet-pferde/venv/bin/python}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
DATA=~/Documents/SekhVet\ Data
W=${TMPDIR:-/tmp}/sekhvet-archiv-e2e; rm -rf $W; mkdir -p $W/ziel; LOG0=$W/import.log; LOG=$W/lauf.log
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
kill_app() { curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
  for i in {1..15}; do kill -0 $1 2>/dev/null || return; sleep 1; done; kill $1; sleep 2; }
q() { sqlite3 -readonly "$DATA/Database.sql" "$1" 2>/dev/null; }

# --- Testdaten erzeugen und importieren
$PY $W/../archiv-testdaten.py "$SRC" $W/testdaten >/dev/null 2>&1 || $PY ~/Projects/horos-vet/SekhVet/diagnose/archiv-testdaten.py "$SRC" $W/testdaten || { echo "Testdaten scheitern"; exit 1; }
SEKHVET_SKIP_DISCLAIMER=1 nohup $APP > $LOG0 2>&1 < /dev/null &
APID=$!; sleep 15
cp -R $W/testdaten "$DATA/INCOMING.noindex/archivtest-$$"
rm -f "$DATA/INCOMING.noindex/archivtest-$$/uids.txt"
for i in {1..40}; do [ "$(q "select count(*) from ZSTUDY where ZPATIENTID like 'ARCHTEST-%'")" = 3 ] && break; sleep 3; done
sleep 8
echo "Teststudien in der Datenbank: $(q "select count(*) from ZSTUDY where ZPATIENTID like 'ARCHTEST-%'"), Bilder: $(q "select count(*) from ZIMAGE im join ZSERIES se on im.ZSERIES=se.Z_PK join ZSTUDY st on se.ZSTUDY=st.Z_PK where st.ZPATIENTID like 'ARCHTEST-%'")"
kill_app $APID
# bei C eine Bilddatei entfernen (Pfadregel wie im Skript)
N=$(q "select im.ZPATHNUMBER from ZIMAGE im join ZSERIES se on im.ZSERIES=se.Z_PK join ZSTUDY st on se.ZSTUDY=st.Z_PK where st.ZPATIENTID='ARCHTEST-C' and im.ZPATHNUMBER is not null limit 1")
F="$DATA/DATABASE.noindex/$(( (N / 10000 + 1) * 10000 ))/$N.dcm"
[ -f "$F" ] && rm "$F" && echo "Bei C entfernt: $F" || echo "C: Datei nicht gefunden ($F)"

# --- Vergleich: Namen aus dem Python-Skript
/usr/bin/python3 -I "$HX" "$DATA" $W/py-probe --probe --von 2001-02-03 --bis 2001-02-03 > $W/py-probe.txt 2>&1
UIDS=$(awk '{print $2}' $W/testdaten/uids.txt | paste -sd, -)
python3 - "$W" "$UIDS" "$FOREIGN" <<'PYEOF'
import plistlib, sys
w, uids, foreign = sys.argv[1], sys.argv[2].split(","), sys.argv[3]
t = {"uids": uids, "target": w + "/ziel", "delete": True, "cleanup": True}
if foreign: t["foreign"] = foreign
plistlib.dump(t, open(w + "/test.plist", "wb"))
PYEOF

# --- Lauf mit dem Testhaken
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_ARCHIVE_TEST=$W/test.plist nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..40}; do grep -q "Archiv-Test fertig" $LOG && break; sleep 3; done
sleep 10
grep -E "Archiv-Test|archive export|archive delete" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //" | cut -c1-220
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
kill_app $APID
echo "Teststudien danach in der Datenbank: $(q "select count(*) from ZSTUDY where ZPATIENTID like 'ARCHTEST-%'")"
python3 ~/Projects/horos-vet/SekhVet/diagnose/archiv-auswertung.py "$W" "$HX" "$(q "select count(*) from ZSTUDY where ZPATIENTID like 'ARCHTEST-%'")"
