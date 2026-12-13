#!/bin/zsh
# SekhVet Diagnose 08.11.2026 — "im Overlay verpixelt das Bild beim Scrollen".
# Oeffnet die Studie, MPR der Serie "WT nativ" ohne Overlay, blaettert mit echten Mausrad-Ereignissen,
# protokolliert Bildgroesse/LOD/Rechenzeit/Feinzeichnung je Ereignis; dann dasselbe mit Overlay (und Serie 2).
# Aufruf: overlay-schaerfe-test.sh <PatientID>      (Testbau MIT Testhaken)
# Bilder: /tmp/sv-schaerfe/neu-*.png|.f32; mit SEKHVET_LOWRES_ALT=1 vorangestellt alt-* (Fix aus, wie Build 209)
PID_PAT=${1:?PatientID angeben}
APP=~/Projects/horos-vet/build/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
LOG=/tmp/sekhvet-overlay-schaerfe.log
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
sleep 3
defaults write vet.kappa1.sekhvet.horos CloseAllWindowsBeforeXMLRPCOpen -bool YES
rm -f $LOG
SEKHVET_OVERLAY_SCHAERFE_TEST=1 nohup $APP > $LOG 2>&1 &
APID=$!
echo "gestartet, PID $APID"
sleep 10
sleep 8
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" >/dev/null
echo "--- warte 125 s ---"
sleep 140
grep -E "SekhVet Schaerfe|SekhVet Overlay:" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV|crash" $LOG | head -5
kill -0 $APID 2>/dev/null && echo "App laeuft noch" || echo "APP BEENDET/ABGESTUERZT"
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
