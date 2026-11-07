#!/bin/zsh
# SekhVet Paket EN — Hanging Protocol mit schiefem Fadenkreuz ("Take from screen" bei gedrehten Ebenen), headless.
# Aufruf: hp-schief-e2e.sh <PatientID A> <PatientID B> [Drehungen] [DICOM-Ordner A] [DICOM-Ordner B]
#   Drehungen wie SEKHVET_MPR_TILT_TEST, Vorgabe "35,0,v0;20,0,v2" (doppelt schief, wie am Pferde-Tarsus 06.11.2026)
#   DICOM-Ordner: fehlt eine Studie in der Datenbank, wird der Ordner ueber INCOMING.noindex eingelesen.
# Lauf 1: Studie A, MPR, Fadenkreuz drehen, Take from screen, Protokoll weg und zurueck -> dieselben Kameras.
# Lauf 2: Neustart, Studie B -> das MPR geht mit denselben Kamerarichtungen auf, die Kopplungsprobe aendert nichts.
# Braucht den Bau MIT Testhaken in build-test/. Prefs werden gesichert und byte-gleich zurueckgespielt.
PA=${1:?PatientID A}; PB=${2:?PatientID B}; TILT=${3:-35,0,v0;20,0,v2}; DA=${4:-}; DB=${5:-}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
DATA=~/Documents/SekhVet\ Data
W=${TMPDIR:-/tmp}/sekhvet-hp-schief-e2e; rm -rf $W; mkdir -p $W
LOG1=$W/lauf1.log; LOG2=$W/lauf2.log; LOG0=$W/import.log
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || { echo "Prefs-Sicherung gescheitert - abgebrochen"; exit 1; }
restore() {
  pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  for k in $(python3 -c "import plistlib,subprocess,sys; v=plistlib.load(open(sys.argv[1],\"rb\")); n=plistlib.loads(subprocess.run([\"defaults\",\"export\",sys.argv[2],\"-\"],capture_output=True).stdout); print(\" \".join(k for k in n if k not in v))" $W/prefs-vorher.plist $PREFS); do defaults delete $PREFS $k; done
  defaults export $PREFS - | plutil -convert xml1 -o $W/prefs-nachher.xml -
  plutil -convert xml1 -o $W/prefs-vorher.xml $W/prefs-vorher.plist
  cmp -s $W/prefs-vorher.xml $W/prefs-nachher.xml && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $W"
}
trap restore EXIT
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
defaults write $PREFS SekhmetMPRSync -bool NO   # ein Fenster je Lauf; kein Gleichlauf aus alten Fenstern
kill_app() { curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
  for i in {1..15}; do kill -0 $1 2>/dev/null || return; sleep 1; done; kill $1; sleep 2; }
display() { curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$1</string></value></member></struct></value></param></params></methodCall>" | head -c 100; echo; }
inDB() { [ "$(sqlite3 -readonly "$DATA/Database.sql" "select count(*) from ZSTUDY where ZPATIENTID='$1'" 2>/dev/null)" -gt 0 ]; }

# --- Import, falls noetig
if ! inDB $PA || ! inDB $PB; then
  SEKHVET_SKIP_DISCLAIMER=1 nohup $APP > $LOG0 2>&1 < /dev/null &
  APID=$!; sleep 15
  inDB $PA || { [ -n "$DA" ] && cp -R "$DA" "$DATA/INCOMING.noindex/hp-schief-A"; }
  inDB $PB || { [ -n "$DB" ] && cp -R "$DB" "$DATA/INCOMING.noindex/hp-schief-B"; }
  for i in {1..60}; do inDB $PA && inDB $PB && break; sleep 5; done
  sleep 20; kill_app $APID
fi
inDB $PA && inDB $PB || { echo "Studien nicht in der Datenbank - abgebrochen"; exit 1; }
P=$(defaults read $PREFS SekhmetVetOrientationPreset 2>/dev/null || echo 1); [ "$P" = 0 ] && P=1
OTHER=$(( P == 3 ? 2 : 3 ))
echo "Vorgabe-Protokoll $P, Wechsel ueber $OTHER und zurueck; Drehungen $TILT"

# --- Lauf 1: A drehen, uebernehmen, Protokoll weg und zurueck
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_MPR_TEST=1 SEKHVET_MPR_TILT_TEST="$TILT" SEKHVET_MPR_TAKE_TEST=1 SEKHVET_HP_SWITCH_TEST=$OTHER,$P nohup $APP > $LOG1 2>&1 < /dev/null &
APID=$!; sleep 20; display $PA; sleep 62
kill -0 $APID 2>/dev/null && echo "Lauf 1: App laeuft noch (kein Absturz)" || echo "LAUF 1: APP BEENDET/ABGESTUERZT"
kill_app $APID
defaults read $PREFS SekhmetMPRLayouts > $W/layouts.txt 2>&1

# --- Lauf 2: B mit dem gespeicherten Protokoll
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_MPR_TEST=1 SEKHVET_HP_SWITCH_TEST=$P nohup $APP > $LOG2 2>&1 < /dev/null &
APID=$!; sleep 20; display $PB; sleep 62
kill -0 $APID 2>/dev/null && echo "Lauf 2: App laeuft noch (kein Absturz)" || echo "LAUF 2: APP BEENDET/ABGESTUERZT"
kill_app $APID

python3 ~/Projects/horos-vet/SekhVet/diagnose/hp-schief-auswertung.py $LOG1 $LOG2
grep -hE "Exception|SIGSEGV|<-- NaN" $LOG1 $LOG2 | head -5
