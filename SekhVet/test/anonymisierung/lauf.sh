#!/bin/zsh
# SekhVet Paket ES: Anonymisierungsprofil ohne App pruefen.
# Aufruf: lauf.sh <Serienordner>...   (Kopien echter Serien, z. B. aus SekhVet Data; Werte werden nie ausgegeben)
#   PY=<python mit pydicom+numpy> (Vorgabe ~/Projects/sekhvet-pferde/venv/bin/python)
# Erwartet je Ordner "ERGEBNIS OK" und beim Beschreibungstest dreimal PASS.
H=${0:A:h}; R=$H/../../..; PY=${PY:-~/Projects/sekhvet-pferde/venv/bin/python}
G=$R/build-test/Build/Intermediates.noindex/Horos.build/Release/GDCM.build/Install
W=${TMPDIR:-/tmp}/sekhvet-anon-test; rm -rf $W; mkdir -p $W
xcrun clang++ -std=c++17 -fno-objc-arc -Wall -Wno-unused-function -I$G/include -I$R/Horos/Sources -x objective-c++ $H/anonymisierung-test.mm -x none \
  -o $W/anonymisierung-test $G/lib/*.a -framework Foundation 2>&1 | grep -v "object file\|newer" ; [ -x $W/anonymisierung-test ] || exit 1
n=0; for d in "$@"; do n=$((n+1)); cp -R "$d" $W/ein-$n; $W/anonymisierung-test $W/ein-$n $W/aus-$n | sed "s/^/$n: /"
  (cd $W && $PY -I $H/pruefe.py ein-$n aus-$n | grep -v "^PASS\|^INFO" | sed "s/^/$n: /"); done
cp -R $W/ein-1 $W/ein-7 2>/dev/null; (cd $W && $PY -I $H/desc.py)
