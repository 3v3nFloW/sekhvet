#!/bin/zsh
# SekhVet Paket GP — Protected Mode after a crashed startup must keep plugins out, headless on the Studio.
# Needs a build WITH Testhaken (SekhVet-Testhaken.xcconfig). Usage:
#   zsh SekhVet/diagnose/protected-plugins-e2e.sh [path to SekhVet binary]
# Default binary: ~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
#
# A throw-away database folder in ~/Projects/sekhvet-gp-e2e (never Horos Data, never ~/Documents) with a "Loading" file
# (= the previous start crashed) and a throw-away plugin "GPTest" in ~/Library/Application Support/SekhVet/Plugins
# (removed again at the end; the script stops if one is already there).
#   A  SEKHVET_ABSTURZ_ANTWORT=protected -> "Protected mode chosen", "Protected mode: plugin not loaded, not asked: GPTest",
#      no "Loaded: GPTest", the plugin stays in its folder (not moved to "Plugins Disabled"), its approval is not stored
#   B  positive control, SEKHVET_ABSTURZ_ANTWORT=normal -> "Loaded: GPTest" (the plugin is loadable at all)
# Knockout: run A against a build from before Paket GP (the question came after the plugins loaded) -> A fails.
# The preferences file is backed up before and restored after. Ends with "ERGEBNIS n/2".
set -u
APP="${1:-$HOME/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet}"
[ -x "$APP" ] || { echo "kein Testbau: $APP"; exit 2; }
strings "$APP" | grep -q SEKHVET_SKIP_DISCLAIMER || { echo "Bau ohne Testhaken"; exit 2; }
pgrep -x SekhVet >/dev/null && { echo "eine SekhVet-Instanz laeuft schon - abgebrochen (nie neben einer anderen App testen)"; exit 2; }

PLUGDIR="$HOME/Library/Application Support/SekhVet/Plugins"
PLUG="$PLUGDIR/GPTest.osirixplugin"
DISABLED="$HOME/Library/Application Support/SekhVet/Plugins Disabled/GPTest.osirixplugin"
[ -e "$PLUG" ] && { echo "$PLUG gibt es schon - abgebrochen"; exit 2; }

BASE=$HOME/Projects/sekhvet-gp-e2e
DB="$BASE/SekhVet Data"
PREFS=$HOME/Library/Preferences/vet.kappa1.sekhvet.horos.plist
rm -rf "$BASE"; mkdir -p "$DB" "$BASE/plugin"
BASE=$(cd "$BASE" && pwd -P); DB="$BASE/SekhVet Data"
cp -p "$PREFS" "$BASE/prefs-vorher.plist" 2>/dev/null

# --- throw-away plugin (does nothing; only has to load)
cat > "$BASE/plugin/GPTest.m" <<'EOF'
#import <Foundation/Foundation.h>
@interface GPTestPlugin : NSObject
@end
@implementation GPTestPlugin
- (void) initPlugin { NSLog( @"GPTest: initPlugin"); }
- (long) filterImage:(NSString*) menuName { return 0; }
@end
EOF
mkdir -p "$PLUG/Contents/MacOS"
clang -fno-objc-arc -bundle -framework Foundation "$BASE/plugin/GPTest.m" -o "$PLUG/Contents/MacOS/GPTest" || { echo "Plugin baut nicht"; rm -rf "$PLUG"; exit 2; }
cat > "$PLUG/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>GPTest</string>
<key>CFBundleIdentifier</key><string>vet.kappa1.sekhvet.gptest</string>
<key>CFBundlePackageType</key><string>BNDL</string>
<key>CFBundleVersion</key><string>1</string>
<key>NSPrincipalClass</key><string>GPTestPlugin</string>
<key>pluginType</key><string>other</string>
<key>MenuTitles</key><array><string>GP Test</string></array>
</dict></plist>
EOF
codesign -s - --force "$PLUG" >/dev/null 2>&1

ARGS=(-DATABASELOCATION 1 -DATABASELOCATIONURL "$DB" -DEFAULT_DATABASELOCATION 1 -DEFAULT_DATABASELOCATIONURL "$DB")
ok=0

lauf() { # $1 = name, $2 = answer to the crash question
  local name=$1 antwort=$2
  local log="$BASE/$name.log"
  echo "Loading" > "$DB/Loading"
  SEKHVET_ABSTURZ_ANTWORT=$antwort SEKHVET_SKIP_DISCLAIMER=1 "$APP" "${ARGS[@]}" > "$log" 2>&1 < /dev/null &
  local pid=$!
  # the plugins load in the first seconds; wait for the database window or 60 s
  for i in {1..30}; do grep -qE "Loaded: GPTest|plugin not loaded, not asked: GPTest|DicomDatabase|Database" "$log" && break; kill -0 $pid 2>/dev/null || break; sleep 2; done
  sleep 8
  if kill -0 $pid 2>/dev/null; then kill $pid; sleep 2; kill -9 $pid 2>/dev/null; else echo "$name: App hat sich selbst beendet (Absturz?)"; fi
  grep -E "Protected mode|Loaded: GPTest|GPTest|SekhVet plugins" "$log" | sed -E "s/^[0-9-]+ [0-9:.]+ SekhVet\[[0-9:a-f]+\] //" | sort -u
}

echo "--- A: Protected Mode gewaehlt"
A=$(lauf A protected)
echo "$A"
if echo "$A" | grep -q "Protected mode chosen" && echo "$A" | grep -q "Protected mode: plugin not loaded, not asked: GPTest" \
   && ! echo "$A" | grep -q "Loaded: GPTest" && [ -d "$PLUG" ] && [ ! -e "$DISABLED" ]; then echo "OK   A"; ok=$((ok+1)); else echo "FAIL A"; fi

echo "--- B: Positivkontrolle, normal weiter"
B=$(lauf B normal)
echo "$B"
echo "$B" | grep -q "Loaded: GPTest" && ! echo "$B" | grep -q "Protected mode chosen" && { echo "OK   B"; ok=$((ok+1)); } || echo "FAIL B"

rm -rf "$PLUG" "$DISABLED"
# SekhVet writes the database location from the arguments and, in run B, the approval of GPTest into its preferences;
# "defaults import" did NOT undo that (measured 17.12.2026 by Paket GS). Write the keys back one by one through
# cfprefsd and compare the file with the backup.
if [ -f "$BASE/prefs-vorher.plist" ]; then
  for k in DATABASELOCATION DATABASELOCATIONURL DEFAULT_DATABASELOCATION DEFAULT_DATABASELOCATIONURL SekhVetPluginFreigaben; do
    if ! /usr/libexec/PlistBuddy -c "Print :$k" "$BASE/prefs-vorher.plist" >/dev/null 2>&1; then
      defaults delete "$PREFS" $k 2>/dev/null
    else
      case $(plutil -type $k "$BASE/prefs-vorher.plist" 2>/dev/null) in
        *integer) defaults write "$PREFS" $k -int "$(plutil -extract $k raw -o - "$BASE/prefs-vorher.plist")" ;;
        *bool)    defaults write "$PREFS" $k -bool "$(plutil -extract $k raw -o - "$BASE/prefs-vorher.plist")" ;;
        *dictionary)
          d=(); for kk in $(plutil -extract $k json -o - "$BASE/prefs-vorher.plist" | /usr/bin/python3 -c "import json,sys;print(' '.join(json.load(sys.stdin)))"); do
            d+=("$kk" "$(plutil -extract "$k.$kk" raw -o - "$BASE/prefs-vorher.plist")"); done
          defaults delete "$PREFS" $k 2>/dev/null; [ ${#d[@]} -gt 0 ] && defaults write "$PREFS" $k -dict "${d[@]}" ;;
        *)        defaults write "$PREFS" $k -string "$(plutil -extract $k raw -o - "$BASE/prefs-vorher.plist")" ;;
      esac
    fi
  done
  sleep 1
  # every start counts itself (STARTCOUNT, SekhmetContribute*) and marks its build (SekhmetSettingsBackupBuild): not compared
  /usr/bin/python3 - "$PREFS" "$BASE/prefs-vorher.plist" <<'PY'
import plistlib, sys
nach, vor = (plistlib.load(open(f, "rb")) for f in sys.argv[1:3])
egal = {"STARTCOUNT", "SekhmetContributeLaunches", "SekhmetContributeNextAsk", "SekhmetSettingsBackupBuild"}
diff = sorted(k for k in set(nach) | set(vor) if k not in egal and nach.get(k) != vor.get(k))
print("Prefs = Stand vor dem Test (geprueft, ohne Startzaehler)" if not diff else "PREFS NICHT ZURUECK: " + ", ".join(diff))
PY
fi
echo "ERGEBNIS $ok/2"
