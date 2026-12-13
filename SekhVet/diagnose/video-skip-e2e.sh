#!/bin/zsh
# SekhVet 1.2 (Pruefung R4-1): a receiver without the video transfer syntax must get everything but the clip.
# Aufruf: video-skip-e2e.sh            (Bau MIT Testhaken in build-test/; Testmedien in ~/Projects/sekhvet-medien-test/dicom)
# storescp ohne Video-Syntax (nur unkomprimiert) auf 127.0.0.1:11205; SekhVet sendet Foto, H.264-Clip, zweites Foto.
# Erwartet: "files 3 sent 2 skipped 1 errors 1 exception none" und beide Fotos bei storescp.
# Gegenprobe (alter Stand): sent 1, Ausnahme, das zweite Foto fehlt.
# Positivkontrolle: video-skip-e2e.sh mit-video -> storescp nimmt alles (+xa): sent 3 skipped 0, Clip kommt an.
B=/opt/homebrew/bin; Q=~/Projects/sekhvet-medien-test/dicom
APP=${APP:-~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet}
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-video-skip; rm -rf $W; mkdir -p $W/empfang; LOG=$W/lauf.log
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
cp $Q/foto-vlphoto-jpeg.dcm $W/foto1.dcm; cp $Q/foto-vlphoto-jpeg.dcm $W/foto2.dcm; cp $Q/video-h264-mp4.dcm $W/clip.dcm
$B/dcmodify -nb -gin $W/foto2.dcm >/dev/null 2>&1   # second photo: a new SOP Instance UID
XA=(); [[ ${1:-} == mit-video ]] && XA=(+xa)
$B/storescp $XA -aet STORESCP -od $W/empfang 11205 > $W/storescp.log 2>&1 & SCP=$!
restore() {
  kill $APID $SCP 2>/dev/null; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  # keys the app added (e.g. verbose_dcmtkStoreScu) go one by one: defaults import merges and keeps them
  python3 -I - $W/prefs-vorher.plist <<'PY'
import plistlib, subprocess, sys
vorher = plistlib.load(open(sys.argv[1], "rb"))
jetzt = plistlib.loads(subprocess.run(["defaults", "export", "vet.kappa1.sekhvet.horos", "-"], capture_output=True).stdout)
for k in jetzt:
    if k not in vorher: subprocess.run(["defaults", "delete", "vet.kappa1.sekhvet.horos", k])
PY
  defaults export $PREFS - | plutil -convert xml1 -o $W/prefs-nachher.xml -
  plutil -convert xml1 -o $W/prefs-vorher.xml $W/prefs-vorher.plist
  cmp -s $W/prefs-vorher.xml $W/prefs-nachher.xml && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $W"
}
trap restore EXIT
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_VIDEO_SKIP_TEST="11205|$W/foto1.dcm|$W/clip.dcm|$W/foto2.dcm" nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..90}; do grep -q "Video-Skip-Test:" $LOG && break; sleep 1; done
sleep 2
grep -E "Video-Skip-Test|video clip|receiver does not accept" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //" | head -5
echo "bei storescp angekommen: $(ls $W/empfang | wc -l | tr -d ' ') Datei(en): $(ls $W/empfang | cut -c1-2 | sort | uniq -c | tr '\n' ' ')"
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
# verdict (Fable review: the script only printed): default = clip skipped, both photos there; mit-video = all three there
Z=$(grep -m1 "Video-Skip-Test:" $LOG); N=$(ls $W/empfang | wc -l | tr -d ' ')
if [[ ${1:-} == mit-video ]]; then SOLL="files 3 sent 3 skipped 0 errors 0 exception none"; NSOLL=3
else SOLL="files 3 sent 2 skipped 1 errors 1 exception none"; NSOLL=2; fi
if [[ $Z == *"$SOLL"* && $N == $NSOLL ]] && kill -0 $APID 2>/dev/null; then echo "ERGEBNIS 1/1 ($SOLL, $N bei storescp)"; exit 0
else echo "ERGEBNIS 0/1 FAIL (erwartet '$SOLL' und $NSOLL bei storescp)"; exit 1; fi
