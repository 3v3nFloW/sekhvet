#!/bin/zsh
# SekhVet Paket GA -- Text direkt im MPR (Klick mit dem Text-Werkzeug, Return, Doppelklick, Esc, Cmd-T, Mausrad, Ebenenwechsel), headless.
# Aufruf: text-mpr-e2e.sh <PatientID einer CT-Studie mit Volumenserie> [knockout]
# Braucht den Bau MIT Testhaken in build-test/. Klicks gehen direkt an die MPR-Ansicht, Tasten direkt an das Feld:
# laeuft auch bei gesperrtem Bildschirm. Erwartet "Text-MPR-Test 1..11 OK" und "fertig: 0 FAIL", Prefs byte-gleich.
# Mit "knockout" (SEKHVET_TEXT_KNOCKOUT=1) laeuft das alte Verhalten: 1-3, 5-7, 10 und 11 muessen FAIL sein (3: ROI-Info-Fenster
# offen, wie in der Rueckmeldung vom 05.12.), 4, 8 und 9 bleiben OK.
PID_PAT=${1:?PatientID angeben}
KO=${2:-}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
LOG=~/Projects/sekhvet-text-mpr-e2e.log
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
sleep 3
pgrep -f "horos-vet/build.*MacOS/SekhVet" >/dev/null && { echo "laeuft noch eine Instanz - abgebrochen"; exit 1; }
SICHER=$(mktemp /tmp/sekhvet-text-mpr-prefs.XXXXXX); cp $PREFS $SICHER || exit 1
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
rm -f $LOG
if [ "$KO" = knockout ]; then export SEKHVET_TEXT_KNOCKOUT=1; fi
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_MPR_TEST=all SEKHVET_TEXT_MPR_TEST=1 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
sleep 20
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" >/dev/null
for i in {1..60}; do grep -q "Text-MPR-Test fertig\|Text-MPR-Test: kein" $LOG && break; sleep 3; done
sleep 2
kill -0 $APID 2>/dev/null && LAEUFT=1 || LAEUFT=0
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
for i in {1..20}; do kill -0 $APID 2>/dev/null || break; sleep 1; done
grep -E "Text-MPR-Test" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //" | cut -c1-300
grep -c -i "exception" $LOG | sed "s/^/Exceptions im Log: /"
[ $LAEUFT = 1 ] && echo "App lief bis zum Ende (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
defaults import $PREFS $SICHER
python3 -c "import plistlib,subprocess,sys
v=plistlib.load(open(sys.argv[1],'rb')); n=plistlib.loads(subprocess.run(['defaults','export',sys.argv[2],'-'],capture_output=True).stdout)
for k in n:
    if k not in v: subprocess.run(['defaults','delete',sys.argv[2],k])" $SICHER $PREFS   # one call per key: names may hold spaces
defaults export $PREFS - | plutil -convert xml1 -o $SICHER.nachher -
plutil -convert xml1 -o $SICHER.vorher $SICHER
cmp -s $SICHER.vorher $SICHER.nachher && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $SICHER"
cmp -s $SICHER.vorher $SICHER.nachher && rm -f $SICHER $SICHER.vorher $SICHER.nachher
