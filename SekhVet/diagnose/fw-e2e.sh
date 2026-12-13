#!/bin/zsh
# SekhVet Paket FW — Gegenprobe der Fangschaltung fuer Fensterungs-Spruenge im MPR, headless auf dem Studio.
# Aufruf: fw-e2e.sh <PatientID einer CT-Studie mit zwei Volumenserien>. Braucht build-test/ (~/Projects/horos-vet-bau-test.sh).
# Erwartet: Schritt 1 = 0 FW-Zeilen; nach Schritt 3 Fensterung aller drei Ansichten UNVERAENDERT (vor dem Schutz: 0/0);, Schritt 2 >= 1 "WL/WW jump", Schritt 3 >= 1 "mouseDragged without", Schritt 4 >= 1 "mouseUp without".
PID_PAT=${1:?PatientID angeben}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
LOG=~/Projects/sekhvet-fw-e2e.log
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
sleep 3
pgrep -f "horos-vet/build.*MacOS/SekhVet" >/dev/null && { echo "laeuft noch eine Instanz - abgebrochen"; exit 1; }
defaults write ~/Library/Preferences/vet.kappa1.sekhvet.horos.plist CloseAllWindowsBeforeXMLRPCOpen -bool NO
rm -f $LOG
SEKHVET_MPR_TEST=all SEKHVET_FW_TEST=1 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
sleep 20
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" >/dev/null
sleep 90
kill -0 $APID 2>/dev/null && LAEUFT=1 || LAEUFT=0
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
grep -E "SekhVet FW" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //" | cut -c1-400
awk '/FW-Test Schritt/{s=$0; sub(/.*Schritt /,"",s); n=substr(s,1,1); next} /SekhVet FW /{c[n]++} END{
  ok=0
  if(c[1]+0==0){print "Schritt 1 OK (0 Zeilen)"; ok++} else print "Schritt 1 FEHLER ("c[1]" Zeilen)"
  if(c[2]+0>=1){print "Schritt 2 OK"; ok++} else print "Schritt 2 FEHLER (keine Zeile)"
  if(c[3]+0>=1){print "Schritt 3 OK"; ok++} else print "Schritt 3 FEHLER (keine Zeile)"
  if(c[4]+0>=1){print "Schritt 4 OK"; ok++} else print "Schritt 4 FEHLER (keine Zeile)"
  if(c[5]+0>=1){print "Schritt 5 OK (Mittelklick laesst den Schutz an)"; ok++} else print "Schritt 5 FEHLER (keine Zeile: Mittelklick hat den Schutz ausgeschaltet)"
  print "ERGEBNIS " ok "/5"}' $LOG
grep -q "Fensterung nach Ziehen ohne mouseDown: UNVERAENDERT" $LOG && echo "Schutz OK: Fensterung unveraendert" || echo "Schutz FEHLER: Fensterung veraendert"
grep -q "FW-Test ENDE" $LOG || echo "FEHLER: Test lief nicht zu Ende"
[ $LAEUFT = 1 ] && echo "App lief bis zum Ende (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
