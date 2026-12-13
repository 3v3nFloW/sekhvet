#!/bin/bash
# SekhVet Paket GE: end-to-end test of the clinic profile with the TEST build (build-test/, Testhaken).
# Prepares a clinic folder (clinic.plist + local copy revision 5) with the real script, serves revision 6 over http,
# starts the test build with SEKHVET_SETTINGS_TEST=1 and reads "SekhVet Settings-E2E 6/7" from its log.
# The user's settings domain is snapshotted by the test itself and put back at the end.
# Call from the repository root: bash SekhVet/test/klinikprofil-e2e.sh [path to SekhVet.app of build-test]
set -e
cd "$(dirname "$0")/../.."
app="${1:-build-test/Build/Products/Release/SekhVet.app}"
[ -d "$app" ] || app="build-test/Build/Products/Release/Horos.app"
t="${TMPDIR:-/tmp}/sekhvet-ge-e2e"; rm -rf "$t"; mkdir -p "$t/root/SekhVet/Clinic" "$t/www"
chmod 755 "$t/root" "$t/root/SekhVet" "$t/root/SekhVet/Clinic"
s=SekhVet/klinik/sekhvet-klinikprofil.py
python3 "$s" schluessel --clinic "E2E Klinik" --out "$t" >/dev/null
python3 - "$t/einst.sekhvet-settings" <<'PY'
import plistlib, sys, datetime
g = {"network": {"SERVERS": [{"Description": "Orthanc E2E", "Address": "127.0.0.1", "Port": 4242, "AETitle": "ORTHANC"}]}}
plistlib.dump({"SekhVetSettings": 1, "Groups": g, "ID": "e2e", "Date": datetime.datetime.now()}, open(sys.argv[1], "wb"))
PY
python3 "$s" signieren --key "$t/E2E Klinik.key.pem" --clinic "E2E Klinik" --revision 5 --in "$t/einst.sekhvet-settings" --out "$t/root/SekhVet/Clinic/clinic.sekhvet-clinic" >/dev/null
python3 "$s" signieren --key "$t/E2E Klinik.key.pem" --clinic "E2E Klinik" --revision 6 --in "$t/einst.sekhvet-settings" --out "$t/www/clinic.sekhvet-clinic" >/dev/null
port=18765
pub=$(python3 -c "import subprocess,base64,sys; d=subprocess.run(['openssl','ec','-in',sys.argv[1],'-pubout','-outform','DER'],capture_output=True).stdout; print(base64.b64encode(d[-65:]).decode())" "$t/E2E Klinik.key.pem")
python3 - "$t/root/SekhVet/Clinic/clinic.plist" "$pub" "http://127.0.0.1:$port/clinic.sekhvet-clinic" <<'PY'
import plistlib, sys
plistlib.dump({"Clinic": "E2E Klinik", "PublicKey": sys.argv[2], "Source": sys.argv[3], "UpdateCheck": "off"}, open(sys.argv[1], "wb"))
PY
chmod 644 "$t/root/SekhVet/Clinic/"*
(cd "$t/www" && exec python3 -m http.server $port --bind 127.0.0.1 >/dev/null 2>&1) & web=$!
trap 'kill $web 2>/dev/null' EXIT
sleep 1
log="$t/app.log"
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_SETTINGS_TEST=1 SEKHVET_CLINIC_DIR="$t/root/SekhVet/Clinic" SEKHVET_CLINIC_BAD_SOURCE="http://10.255.255.1:9/x" \
    "$app/Contents/MacOS/"* > "$log" 2>&1 & pid=$!
for i in $(seq 1 90); do grep -q "Settings-E2E: fertig" "$log" && break; sleep 1; done
kill $pid 2>/dev/null; sleep 2; kill -9 $pid 2>/dev/null || true
grep "SekhVet Settings-E2E" "$log" | sed 's/^.*SekhVet Settings-E2E/E2E/'
z5=$(grep "Settings-E2E 5:" "$log" || true); z6=$(grep "Settings-E2E 6:" "$log" || true); z7=$(grep "Settings-E2E 7:" "$log" || true)
ok=1
case "$z5" in *"Protokollen opening (erwartet"*) ;; *) echo "❌ neue Gruppe wird als neue Vorgabe angeboten (Praxen wuerden geloescht)"; ok=0;; esac
for w in "Klinik-Konfiguration JA" "lokale Kopie r5" "Quelle http r6" "Revision 6" "Klinik-Knoten JA" "eigener Knoten bleibt JA" "r5 danach abgelehnt JA" "andere Klinik beginnt bei 0 JA" "Update-Pruefung aus JA"; do
  case "$z6" in *"$w"*) ;; *) echo "❌ fehlt: $w"; ok=0;; esac
done
case "$z7" in *"nichts JA"*) ;; *) echo "❌ unerreichbare Quelle"; ok=0;; esac
sek=$(echo "$z7" | sed -n 's/.*nach \([0-9.]*\) s.*/\1/p'); [ -n "$sek" ] && awk "BEGIN{exit !($sek < 4)}" || { echo "❌ unerreichbare Quelle dauerte ${sek:-?} s"; ok=0; }
[ $ok = 1 ] && echo "▸ GRÜN" || { echo "▸ ROT"; exit 1; }
