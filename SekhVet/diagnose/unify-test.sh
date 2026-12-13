#!/bin/bash
# SekhVet Paket FG: headless Unify-Test mit dem Testhaken-Build (build-test/). Aufruf: unify-test.sh "<SEKHVET_RENAME_TEST-Wert>" | import
# Testdaten: python3 unify-testdaten.py <eine DX-Datei> ~/fg-unify-test  (3 synthetische Studien FG-UNI-1..3, eigene UIDs), dann "unify-test.sh import".
# Ablauf 17.11.2026: "unify:FG-UNI-1,FG-UNI-2|Testunify^Bello Anna|FG-UNI-1|20150301" -> gewaehlte Studie bytegleich, andere umgeschrieben, gleiche patientUID;
# "unify:FG-UNI-1,FG-UNI-3|Testunify^Eigener Eintrag|FG-UNI-9" -> alle drei, Geburtsdatum leer; "FG-UNI-9|Testunify^Eigener Eintrag|FG-UNI-9" -> nichts umgeschrieben.
# Fenster (17.11.): "window:FG-4711,<Geraete-ID>|3" oeffnet das echte Unify-Fenster, protokolliert Eintraege/Vorwahl/Felder, waehlt Eintrag 3, Cancel; "window:rename:FG-4711" = Rename-Modus.
APP=$HOME/Projects/horos-vet/build-test/Build/Products/Release/Horos.app
LOG=/tmp/sekhvet-unify-test.log
kill_app() { curl -s -m 10 -X POST http://127.0.0.1:8085/ -H "Content-Type: text/xml" --data '<?xml version="1.0"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>' >/dev/null 2>&1; sleep 4; pkill -f "horos-vet/build-test.*MacOS/SekhVet"; sleep 1; }
kill_app
if [ "$1" = import ]; then
  cp ~/fg-unify-test/fg-unify-*.dcm "$HOME/Documents/SekhVet Data/INCOMING.noindex/"
  nohup "$APP/Contents/MacOS/SekhVet" > "$LOG" 2>&1 < /dev/null &
  for i in $(seq 1 40); do ls "$HOME/Documents/SekhVet Data/INCOMING.noindex/" | grep -q fg-unify || break; sleep 2; done
  sleep 8; kill_app
  find "$HOME/Documents/SekhVet Data/DATABASE.noindex" -newer ~/fg-unify-test/marker -type f > ~/fg-unify-test/files.txt; wc -l < ~/fg-unify-test/files.txt; exit
fi
SEKHVET_RENAME_TEST="$1" nohup "$APP/Contents/MacOS/SekhVet" > "$LOG" 2>&1 < /dev/null &
for i in $(seq 1 60); do grep -q "Rename-Test: \(ok\|FEHLER\)" "$LOG" && break; sleep 2; done
sleep 3
grep "SekhVet Rename" "$LOG"
kill_app
while read f; do shasum "$f" | cut -c1-12; done < ~/fg-unify-test/files.txt
