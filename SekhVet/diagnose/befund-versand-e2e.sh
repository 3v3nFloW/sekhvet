#!/bin/zsh
# SekhVet Paket EV — Send / File Report, headless (RTF report, PDF via cupsfilter, mail only as dry run).
# Aufruf: befund-versand-e2e.sh
# Braucht den Bau MIT Testhaken in build-test/. Arbeitet nur in einem eigenen Arbeitsordner (danach geloescht).
# Erwartet "Befund-Senden-Test ERGEBNIS 87/87" (PDF + Kopie, _2, mailto, fehlendes Laufwerk, Protokoll, Einstellungsfenster, Dialog schliessen, schwebende Ablage, Mailprogramm-Wahl, Einstellungen aus dem Dialog,
#   Paket EY: Leistungssatz je Studie, Korrektur behaelt den Monat, xlsx-Export, Code-Tabelle im Dialog, Paket FA: Vorlage je Praxis, Paket FH: Praxis von der Studie einrichten, Vorschau, Platzhalter-Pruefung, Nachfragen, REPORTS REPLACED) und danach "xlsx-Pruefung ok".

APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-befund-versand-e2e; rm -rf $W; mkdir -p $W/arbeit; LOG=$W/lauf.log
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "laeuft schon eine SekhVet-Instanz - abgebrochen"; exit 1; }
cp $PREFS $W/prefs-vorher.plist || exit 1
restore() {
  pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2
  defaults import $PREFS $W/prefs-vorher.plist
  for k in $(python3 -c "import plistlib,subprocess,sys; v=plistlib.load(open(sys.argv[1],\"rb\")); n=plistlib.loads(subprocess.run([\"defaults\",\"export\",sys.argv[2],\"-\"],capture_output=True).stdout); print(\" \".join(k for k in n if k not in v))" $W/prefs-vorher.plist $PREFS); do defaults delete $PREFS $k; done
  defaults export $PREFS - | plutil -convert xml1 -o $W/prefs-nachher.xml -
  plutil -convert xml1 -o $W/prefs-vorher.xml $W/prefs-vorher.plist
  cmp -s $W/prefs-vorher.xml $W/prefs-nachher.xml && echo "Prefs byte-gleich zur Sicherung" || echo "PREFS WEICHEN AB -- siehe $W"
  ls -R $W/arbeit/Ablage 2>/dev/null | head -20
  rm -rf $W/arbeit
}
trap restore EXIT
defaults write $PREFS CloseAllWindowsBeforeXMLRPCOpen -bool NO
defaults write $PREFS SekhmetSettingsImportOffered -bool YES
SEKHVET_SKIP_DISCLAIMER=1 SEKHVET_REPORT_SEND_TEST=$W/arbeit nohup $APP > $LOG 2>&1 < /dev/null &
APID=$!
for i in {1..60}; do grep -q "Befund-Senden-Test ERGEBNIS" $LOG && break; sleep 1; done
grep -E "Befund-Senden-Test|Report Send" $LOG | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
grep -E "Exception|SIGSEGV" $LOG | head -3
kill -0 $APID 2>/dev/null && echo "App laeuft noch (kein Absturz)" || echo "APP BEENDET/ABGESTUERZT"
# SekhVet Paket EY: the workbook - zip without parent folder / resource forks, every part well-formed, LibreOffice reads both sheets
X=$W/billing-test.xlsx
if [[ -f $X ]]; then
  python3 -I - "$X" <<'PY'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); n = sorted(z.namelist())
print("xlsx Teile:", n)
schlecht = [x for x in n if x.startswith("__MACOSX") or "/._" in x or x.startswith("._") or x.startswith("x/") or x.endswith("/")]
print("erster Eintrag:", z.namelist()[0])
print("xlsx Zip sauber" if "[Content_Types].xml" in n and not schlecht and z.testzip() is None else "XLSX ZIP FEHLER %s" % schlecht)
PY
  rm -rf $W/xl; mkdir -p $W/xl; (cd $W/xl && unzip -q $X)
  F=0; for f in $(cd $W/xl && find . -name "*.xml" -o -name "*.rels"); do xmllint --noout "$W/xl/$f" || F=1; done
  [[ $F == 0 ]] && echo "xmllint ok" || echo "XMLLINT FEHLER"
  SO=/Applications/LibreOffice.app/Contents/MacOS/soffice
  if [[ -x $SO ]]; then
    rm -rf $W/csv; mkdir -p $W/csv
    $SO --headless -env:UserInstallation=file://$W/lo-profil --convert-to 'csv:Text - txt - csv (StarCalc):44,34,76,1,,0,false,true,false,false,false,-1' --outdir $W/csv $X >/dev/null 2>&1
    ls $W/csv; head -5 $W/csv/*Summary*.csv 2>/dev/null; head -3 $W/csv/*Details*.csv 2>/dev/null
    grep -q "MRI 2" $W/csv/*Summary*.csv 2>/dev/null && grep -q "No code recorded" $W/csv/*Summary*.csv && grep -q "Muster" $W/csv/*Details*.csv && echo "LibreOffice liest beide Blaetter" || echo "LIBREOFFICE FEHLER"
  fi
else echo "KEIN XLSX"; fi
curl -s -m 5 -X POST http://127.0.0.1:8085/ -d "<?xml version=\"1.0\"?><methodCall><methodName>KillOsiriX</methodName><params></params></methodCall>" >/dev/null 2>&1
for i in {1..10}; do kill -0 $APID 2>/dev/null || break; sleep 1; done
