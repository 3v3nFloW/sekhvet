#!/bin/zsh
# SekhVet Paket ER — eigener ZIP-Schreiber: Zip64 (Kopf-Positionen > 4 GB, Datei > 4 GB), UTF-8-Namen, Deflate, headless.
# Braucht den Bau MIT Testhaken. Schreibt ~10,7 GB nach $TMPDIR (danach geloescht). Erwartet "ERGEBNIS 4/4".
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-zip64-e2e; rm -rf $W; mkdir -p $W; LOG=$W/../sekhvet-zip64.log
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/../sekhvet-zip64-prefs.plist
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_ZIP64_TEST=$W nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..120}; do grep -q "Zip64-Test fertig" $LOG && break; sleep 3; done
grep -E "Zip64-Test" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2
defaults import $PREFS $W/../sekhvet-zip64-prefs.plist
/usr/bin/python3 - $W <<'PY'
import sys, zipfile, os
w = sys.argv[1]; ok = n = 0
def check(name, cond, d=""):
    global ok, n
    n += 1; ok += bool(cond); print(f"Schritt {n} {name}: {d} -> {'OK' if cond else 'FEHLER'}")
with zipfile.ZipFile(os.path.join(w, "zip64.zip")) as z:
    infos = {i.filename: i for i in z.infolist()}
    check("Namen (UTF-8, ohne die fehlende Datei)", sorted(infos) == sorted(["S001_Schädel/IM00001.dcm", "S001_Schädel/IM00002.dcm", "S001_Schädel/IM00003.dcm", "S002_gross/IM00001.dcm", "S003_ä ö ü/IM00001.dcm"]) and all(i.flag_bits & 0x800 for i in infos.values()), sorted(infos))
    check("Groessen und Positionen ueber 4 GB", infos["S002_gross/IM00001.dcm"].file_size == 4400 << 20 and infos["S003_ä ö ü/IM00001.dcm"].header_offset > 0xFFFFFFFF, f"{infos['S002_gross/IM00001.dcm'].file_size} / Offset {infos['S003_ä ö ü/IM00001.dcm'].header_offset}")
    bad = z.testzip()
    check("Python zipfile: jede Pruefsumme", bad is None and z.read("S003_ä ö ü/IM00001.dcm") == b"hallo", bad)
with zipfile.ZipFile(os.path.join(w, "deflate.zip")) as z:
    check("Deflate: Inhalt gleich", z.read("S001/IM00001.dcm") == open(os.path.join(w, "muster"), "rb").read() and z.getinfo("S001/IM00001.dcm").compress_type == 8 and z.testzip() is None, z.getinfo("S001/IM00001.dcm").compress_size)
print(f"ERGEBNIS {ok}/{n}")
PY
rm -rf $W
