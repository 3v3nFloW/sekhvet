#!/bin/zsh
# SekhVet Paket EJ — Import-Dialog fuer Bilder und PDFs, headless auf dem Studio.
# Braucht einen Bau MIT Testhaken in build-test/ (~/Projects/horos-vet-bau-test.sh).
# Legt eine Studie "SekhVet^UITest<Zahl>" in der Testdatenbank an und loescht sie am Ende. Fensterinhalte als PNG in ~/Projects/sekhvet-import-ui/.
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
AUS=~/Projects/sekhvet-import-ui
LOG=$AUS/lauf.log

curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
sleep 3
pgrep -f "horos-vet/build.*MacOS/SekhVet" >/dev/null && { echo "laeuft noch eine Instanz - abgebrochen"; exit 1; }

rm -rf $AUS; mkdir -p $AUS
sips -s format jpeg /System/Library/CoreServices/Finder.app/Contents/Resources/Finder.icns --out $AUS/quelle.jpg >/dev/null
sips -s format pdf $AUS/quelle.jpg --out $AUS/quelle.pdf >/dev/null

SEKHVET_IMPORT_UI_TEST="$AUS/quelle.jpg:$AUS/quelle.pdf:$AUS" nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
echo "gestartet, PID $APID"
for i in {1..80}; do grep -q "Import-UI: ENDE" $LOG && break; kill -0 $APID 2>/dev/null || break; sleep 2; done
grep "Import-UI" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -5
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
