#!/bin/zsh
# SekhVet Paket GS — index dialog when macOS blocks the database folder, headless on the Studio.
# Needs a build WITH Testhaken (SekhVet-Testhaken.xcconfig). Usage:
#   zsh SekhVet/diagnose/ordnerzugriff-e2e.sh [path to SekhVet binary]
# Default binary: ~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
#
# Two runs against a throw-away database folder in ~/Projects/sekhvet-gs-e2e (never Horos Data, never ~/Documents):
#   A  folder denied by sandbox-exec (no data read, no write; metadata stays visible as with TCC)
#      -> expected "index dialog PRIVACY, buttons: Open Privacy Settings | Try Again | Quit SekhVet"
#   B  knockout: same folder without sandbox, Database.sql chmod 000 (EACCES)
#      -> expected "index dialog GENERAL" with Reset SQL Index..., never PRIVACY
# The database location comes in through the NSArgumentDomain (-DATABASELOCATIONURL ...); the preferences file is
# backed up before; SekhVet writes the location into its preferences, so the four keys are written back one by one
# and the file is compared with the backup at the end ("Prefs = Stand vor dem Test" or "PREFS NICHT ZURUECK").
# Ends with "ERGEBNIS n/2".
set -u
APP="${1:-$HOME/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet}"
[ -x "$APP" ] || { echo "kein Testbau: $APP"; exit 2; }
strings "$APP" | grep -q SEKHVET_INDEXFEHLER_ANTWORT || { echo "Bau ohne Paket GS oder ohne Testhaken"; exit 2; }
pgrep -x SekhVet >/dev/null && { echo "eine SekhVet-Instanz laeuft schon - abgebrochen (nie neben einer anderen App testen)"; exit 2; }

BASE=$HOME/Projects/sekhvet-gs-e2e
DB="$BASE/SekhVet Data"
PREFS=$HOME/Library/Preferences/vet.kappa1.sekhvet.horos.plist
rm -rf "$BASE"; mkdir -p "$DB"
BASE=$(cd "$BASE" && pwd -P); DB="$BASE/SekhVet Data"
echo "not a database" > "$DB/Database.sql"
cp -p "$PREFS" "$BASE/prefs-vorher.plist" 2>/dev/null
KEYS=(DATABASELOCATION DATABASELOCATIONURL DEFAULT_DATABASELOCATION DEFAULT_DATABASELOCATIONURL)
typeset -A VORHER TYP
for k in $KEYS; do
  if defaults read "$PREFS" $k >/dev/null 2>&1; then VORHER[$k]=$(defaults read "$PREFS" $k); TYP[$k]=$(defaults read-type "$PREFS" $k | awk '{print $3}'); else TYP[$k]=fehlt; fi
done
ARGS=(-DATABASELOCATION 1 -DATABASELOCATIONURL "$DB" -DEFAULT_DATABASELOCATION 1 -DEFAULT_DATABASELOCATIONURL "$DB")
ok=0

lauf() { # $1 = name, rest = command
  local name=$1; shift
  local log="$BASE/$name.log"
  SEKHVET_INDEXFEHLER_ANTWORT=quit SEKHVET_SKIP_DISCLAIMER=1 "$@" > "$log" 2>&1 < /dev/null &
  local pid=$!
  for i in {1..45}; do grep -q "SekhVet test: index dialog" "$log" && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
  sleep 2
  if kill -0 $pid 2>/dev/null; then
    echo "$name: App laeuft noch nach 90 s (anderer Dialog?) - beende pid $pid"; kill $pid; sleep 2; kill -9 $pid 2>/dev/null
  fi
  grep -E "SekhVet test: index dialog|privacy settings deny|Quit: " "$log" | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //"
}

echo "--- A: Ordner gesperrt (sandbox-exec, EPERM wie TCC)"
A=$(lauf A sandbox-exec -p "(version 1)(allow default)(deny file-read-data file-write* (subpath \"$DB\"))" "$APP" "${ARGS[@]}")
echo "$A"
echo "$A" | grep -q "index dialog PRIVACY, buttons: Open Privacy Settings | Try Again | Quit SekhVet" && ! echo "$A" | grep -q "GENERAL" && { echo "OK   A"; ok=$((ok+1)); } || echo "FAIL A"

echo "--- B: Knockout ohne Sperre, Database.sql chmod 000 (EACCES)"
chmod 000 "$DB/Database.sql"
B=$(lauf B "$APP" "${ARGS[@]}")
chmod 600 "$DB/Database.sql"
echo "$B"
echo "$B" | grep -q "index dialog GENERAL, buttons: Try Again | Reveal in Finder | Reset SQL Index... | Quit SekhVet" && ! echo "$B" | grep -q "PRIVACY" && { echo "OK   B"; ok=$((ok+1)); } || echo "FAIL B"

# SekhVet schreibt den Datenbankort aus dem Argument in seine Prefs (gemessen 17.12.2026); "defaults import" setzte
# ihn NICHT zurueck. Darum die vier Schluessel einzeln zuruecksetzen und am Ende gegen die Sicherung vergleichen.
for k in $KEYS; do
  case ${TYP[$k]} in
    fehlt)   defaults delete "$PREFS" $k 2>/dev/null ;;
    integer) defaults write "$PREFS" $k -int "${VORHER[$k]}" ;;
    boolean) defaults write "$PREFS" $k -bool "${VORHER[$k]}" ;;
    *)       defaults write "$PREFS" $k -string "${VORHER[$k]}" ;;
  esac
done
sleep 1
if [ -f "$BASE/prefs-vorher.plist" ]; then
  if diff <(plutil -convert xml1 -o - "$PREFS") <(plutil -convert xml1 -o - "$BASE/prefs-vorher.plist") >/dev/null; then
    echo "Prefs = Stand vor dem Test (geprueft)"
  else
    echo "PREFS NICHT ZURUECK - Unterschied:"; diff <(plutil -convert xml1 -o - "$PREFS") <(plutil -convert xml1 -o - "$BASE/prefs-vorher.plist") | head -20
  fi
fi
echo "ERGEBNIS $ok/2"
