#!/bin/zsh
# lauf.sh <App> <label> — Menüsonde gegen eine Kopie der App (eigene Bundle-ID, eigene Prefs, eigene DB). Nur Studio.
# Beendet nur die eigene PID. Nie neben einer echten SekhVet-Instanz.
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
T=~/Projects/gv-menuetest; SRC=$1; L=$2; ID=vet.kappa1.sekhvet.menutest
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "eine SekhVet-Instanz laeuft schon - abgebrochen"; exit 1; }
A="$T/host/$L/SekhVet Menutest.app"; rm -rf "$T/host/$L"; mkdir -p "$T/host/$L" "$T/db-$L" "$T/aus"; ditto "$SRC" "$A"
PL="$A/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $ID" -c "Set :CFBundleName SekhVet Menutest" "$PL"
codesign -d --entitlements :- "$SRC" > $T/host/$L/ent.plist 2>/dev/null
codesign --force -s - --options runtime --entitlements $T/host/$L/ent.plist "$A" > /dev/null 2>&1
defaults delete $ID >/dev/null 2>&1
for k in "SekhmetDisclaimerAccepted -int 1" "SekhVetUpdateConsentAsked -bool YES" "CheckHorosUpdates -bool NO" \
         "SekhmetSettingsImportOffered -bool YES" "SekhmetDatenbankImportHinweisGezeigt -bool YES" "SekhmetContributeAsked -int 1" \
         "DoNotDeleteCrashingPlugins -bool YES" "DATABASELOCATION -int 1" "DATABASELOCATIONURL $T/db-$L" \
         "DEFAULT_DATABASELOCATION -int 1" "DEFAULT_DATABASELOCATIONURL $T/db-$L" "STORESCP -int 0"; do
  eval defaults write $ID $k
done
defaults write $ID SekhmetSettingsDefaultsSeen -dict opening -int 2 hanging -int 1 window -int 2 display -int 1 overlay -int 1 measure -int 1 network -int 1
LOG=$T/aus/$L.log
SVMENU_AUS=$T/aus/$L SEKHVET_SKIP_DISCLAIMER=1 "$A/Contents/MacOS/SekhVet" --LoadPlugin "$T/sonde/SVMenueSonde.osirixplugin" > $LOG 2>&1 < /dev/null &
P=$!
for i in {1..120}; do grep -q "SVMenueSonde fertig" $LOG && break; kill -0 $P 2>/dev/null || { echo "APP BEENDET"; break; }; sleep 1; done
grep -a "SVMenueSonde fertig" $LOG | sed -E 's/^.*SVMenueSonde/SVMenueSonde/'
kill $P 2>/dev/null; sleep 2; kill -0 $P 2>/dev/null && kill -9 $P
defaults delete $ID >/dev/null 2>&1; true
