#!/bin/zsh
# SekhVet 1.2.1 Paket GT -- Schrift/Stil/Groesse/Farbe von Texten und gleichbleibende Pfeilfarbe, headless, ohne Studie.
# Aufruf: text-stil-e2e.sh <PatientID einer Studie> [knockout]   (Testbau MIT Testhaken in build-test/)
# Erwartet "Text-Stil-Test 1..11 OK" und "fertig: 0 FAIL". Knockout (Archiv ohne Stil): FAIL nur in 3.
# 8-11 treiben das Fenster "Text Style" ueber seine Aktionen (Studie per XML-RPC geoeffnet). Ob Klicks dort den Fokus
# im Feld lassen und der Farbwaehler das Feld offen laesst, ist hier NICHT geprueft -- nur am echten Geraet.
PID_PAT=${1:?PatientID angeben}
KO=${2:-}
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
DOM=vet.kappa1.sekhvet.horos
W=${TMPDIR:-/tmp}/sekhvet-text-stil-e2e; rm -rf $W; mkdir -p $W; LOG=$W/lauf.log
pgrep -x SekhVet >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
KEYS=(CloseAllWindowsBeforeXMLRPCOpen SekhmetSettingsImportOffered SekhmetTextStil SekhmetArrowColorR SekhmetArrowColorG SekhmetArrowColorB ROITextThickness ROITextColorR ROITextColorG ROITextColorB)
for k in $KEYS; do defaults read $DOM $k > $W/$k.vorher 2>/dev/null || echo "__fehlt__" > $W/$k.vorher
  defaults read-type $DOM $k 2>/dev/null | sed -E "s/^Type is //" > $W/$k.typ; done
[[ $KO == knockout ]] && export SEKHVET_TEXT_STIL_KNOCKOUT=1
defaults write $DOM CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $DOM SekhmetSettingsImportOffered -bool YES
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_TEXT_STIL_TEST=1 nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
sleep 20
curl -s -m 30 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" -d "<?xml version=\"1.0\"?><methodCall><methodName>DisplayStudy</methodName><params><param><value><struct><member><name>PatientID</name><value><string>$PID_PAT</string></value></member></struct></value></param></params></methodCall>" >/dev/null
for i in {1..150}; do grep -q "Text-Stil-Test fertig" $LOG && break; kill -0 $APID 2>/dev/null || break; sleep 1; done
grep -E "Text-Stil-Test" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
kill $APID 2>/dev/null; for i in {1..15}; do kill -0 $APID 2>/dev/null || break; sleep 1; done; kill -9 $APID 2>/dev/null
ab=0
for k in $KEYS; do
  v=$(defaults read $DOM $k 2>/dev/null || echo "__fehlt__")
  [[ "$v" == "$(cat $W/$k.vorher)" ]] || { echo "Pref $k: vorher $(cat $W/$k.vorher), nachher $v -- wird zurueckgesetzt"; ab=1
    if [[ "$(cat $W/$k.vorher)" == "__fehlt__" ]]; then defaults delete $DOM $k; else case $(cat $W/$k.typ) in boolean) t=-bool;; integer) t=-int;; float) t=-float;; *) t=-string;; esac
      defaults write $DOM $k $t "$(cat $W/$k.vorher)"; fi; }
done
[[ $ab == 0 ]] && echo "Prefs der Testschluessel = Stand vor dem Test"
