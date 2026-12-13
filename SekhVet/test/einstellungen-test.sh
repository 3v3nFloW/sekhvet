#!/bin/bash
# SekhVet Paket DZ: unit test of the settings groups, the blocked keys, the take-over and the file check.
# Call from the repository root: bash SekhVet/test/einstellungen-test.sh
set -e
cd "$(dirname "$0")/../.."
out="${TMPDIR:-/tmp}/sekhvet-einstellungen-test"
# SekhVet Paket GE: the clinic profile fixtures come from the real signing script, freshly each run
fx="${TMPDIR:-/tmp}/sekhvet-ge-fixtures"
rm -rf "$fx" && mkdir -p "$fx"
skript=SekhVet/klinik/sekhvet-klinikprofil.py
python3 "$skript" schluessel --clinic "Example Clinic" --out "$fx" >/dev/null
python3 "$skript" schluessel --clinic Fremd --out "$fx" >/dev/null
python3 - "$fx/einst.sekhvet-settings" <<'PY'
import plistlib, sys, datetime
g = {"network": {"SERVERS": [{"Description": "PACS Main", "Address": "10.20.0.11", "Port": 104, "AETitle": "ORTHANC"}],
                 "httpXMLRPCServer": True, "AETITLE": "BOESE"},
     "opening": {"SekhmetOpeningProtocols": [{"name": "Klinik CT"}]}}
plistlib.dump({"SekhVetSettings": 1, "Version": "1.2", "Build": 287, "Date": datetime.datetime.now(), "Computer": "Test", "ID": "x", "Groups": g},
              open(sys.argv[1], "wb"))
PY
python3 "$skript" signieren --key "$fx/Example Clinic.key.pem" --clinic "Example Clinic" --revision 5 --in "$fx/einst.sekhvet-settings" --out "$fx/ok-r5.sekhvet-clinic" >/dev/null
python3 "$skript" signieren --key "$fx/Fremd.key.pem" --clinic "Example Clinic" --revision 9 --in "$fx/einst.sekhvet-settings" --out "$fx/fremder-schluessel.sekhvet-clinic" >/dev/null
python3 "$skript" signieren --key "$fx/Example Clinic.key.pem" --clinic Andere --revision 9 --in "$fx/einst.sekhvet-settings" --out "$fx/andere-klinik.sekhvet-clinic" >/dev/null
cp "$fx/einst.sekhvet-settings" "$fx/unsigniert.sekhvet-settings"
python3 - "$fx/ok-r5.sekhvet-clinic" "$fx/manipuliert.sekhvet-clinic" <<'PY'
import sys
b = bytearray(open(sys.argv[1], "rb").read())
i = b.rindex(b"10.20.0.11")
b[i:i + 13] = b"10.66.6.66"          # same length: a redirected PACS address
open(sys.argv[2], "wb").write(bytes(b))
PY
python3 "$skript" pruefen --key "$fx/Example Clinic.key.pem" --clinic "Example Clinic" --in "$fx/ok-r5.sekhvet-clinic" >/dev/null
export GE_FIXTURES="$fx"
export GE_PUB="$(python3 -c "import subprocess,base64,sys; d=subprocess.run(['openssl','ec','-in',sys.argv[1],'-pubout','-outform','DER'],capture_output=True).stdout; print(base64.b64encode(d[-65:]).decode())" "$fx/Example Clinic.key.pem")"
clang -fno-objc-arc -Wall -DSEKHVET_LOGIC_TEST=1 -framework Foundation -framework Security -I Horos/Sources \
    Horos/Sources/SekhmetEinstellungen.m SekhVet/test/einstellungen-test.m -o "$out"
"$out"
