#!/bin/bash
# SekhVet Paket EK: "Don't use this screen" with TWO screens. Needs the build WITH test hooks in build-test/ and a second
# NSScreen; the simulated EDID of arbeitsplatz-e2e.sh gives only one. On the Studio: virtueller-monitor.m supplies it.
# Call: bash SekhVet/diagnose/monitor-auslassen-e2e.sh
# NOT on a machine someone is working at, and never while SekhVet runs. CFFIXED_USER_HOME does NOT isolate a test run:
# ~/Documents follows it, NSUserDefaults does not (cfprefsd), a run beside the real app writes into its prefs. So: real
# prefs domain, saved before and restored afterwards, as in arbeitsplatz-e2e.sh. Screen 1 = with the menu bar.
export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-monitor-auslassen; rm -rf "$W"; mkdir -p "$W"
pgrep -f "MacOS/SekhVet" >/dev/null && { echo "SekhVet laeuft schon -- Abbruch"; exit 1; }
cp $PREFS "$W/prefs-vorher.plist"
restore() {
  pkill -f "build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet"; sleep 2
  defaults import $PREFS "$W/prefs-vorher.plist"   # merges: keys the run added stay, so delete them
  for k in $(python3 -c 'import plistlib,subprocess,sys; v=plistlib.load(open(sys.argv[1],"rb")); n=plistlib.loads(subprocess.run(["defaults","export",sys.argv[2],"-"],capture_output=True).stdout); print(" ".join(k.replace(" ","%20") for k in n if k not in v))' "$W/prefs-vorher.plist" $PREFS); do defaults delete $PREFS "${k//%20/ }"; done
  defaults export $PREFS - | plutil -convert xml1 -o "$W/prefs-nachher.xml" -
  plutil -convert xml1 -o "$W/prefs-vorher.xml" "$W/prefs-vorher.plist"
  cmp -s "$W/prefs-vorher.xml" "$W/prefs-nachher.xml" && echo "prefs restored (identical)" || echo "PREFS DIFFER after restore -- see $W"
}
trap restore EXIT
defaults write $PREFS SekhmetSettingsImportOffered -bool YES   # its window is modal and stops the steps
defaults write $PREFS NonViewerScreens -array

ok=0; bad=0
run() {   # run <name> <steps>
  local log="$W/$1.log"
  SEKHVET_ARBEITSPLATZ_TEST="$2" SEKHVET_SKIP_DISCLAIMER=1 $APP > "$log" 2>&1 & local pid=$!
  local t=0; until grep -q "Arbeitsplatz-Test: fertig" "$log"; do sleep 2; t=$((t+2)); [ $t -ge 180 ] && { echo "TIMEOUT $1"; bad=$((bad+1)); break; }; done
  kill $pid; wait $pid 2>/dev/null; sleep 2
  grep -E "Arbeitsplatz-Test|SekhVet workplace|Exception" "$log" | sed 's/^.*\] //' > "$W/$1.txt"
  # one file per "show": <run>.<n>
  awk -v f="$W/$1." "/Arbeitsplatz-Test: workplace '/{n++} n{print > (f n)}" "$W/$1.txt"
}
expect() {   # expect <file> <pattern> <what>
  if grep -qE "$2" "$W/$1" 2>/dev/null; then ok=$((ok+1)); echo "ok   $1: $3"; else bad=$((bad+1)); echo "FAIL $1: $3 -- no line '$2'"; sed 's/^/       /' "$W/$1" 2>/dev/null | cut -c1-150; fi
}
nothing() {  # nothing <file> <pattern> <what>
  if grep -qE "$2" "$W/$1"; then bad=$((bad+1)); echo "FAIL $1: $3"; grep -E "$2" "$W/$1" | sed 's/^/       /' | cut -c1-150; else ok=$((ok+1)); echo "ok   $1: $3"; fi
}

U="Don't use this screen"
# Control first: with screen 1 out everything stands on screen 2, so a later "on screen 1" is a real move
run 1 "show|popup:1 $U|open|tile|tile|window:2|show|popup:1 Full screen|show|popup:2 $U|show|leftout:1 1|show"
expect 1.1 "usedForViewers 2 " "two screens seen, both for viewers"
expect 1.1 "leftOut screen 2 = 0 " "start: nothing left out"
expect 1.2 "leftOut screen 1 = 1 popup '$U' entry disabled 0" "screen 1 left out, popup says so"
expect 1.2 "leftOut screen 2 = 0 popup '[^']*' entry disabled 1" "entry disabled on the last screen in use"
expect 1.2 "window VIEWER .* on screen 2" "control: viewer on screen 2"
expect 1.2 "window DB .* on screen 2" "control: database window on screen 2"
expect 1.2 "window OTHER 'Testfenster' on screen 2" "control: other window on screen 2"
nothing 1.2 "window .* on screen 1" "control: nothing on screen 1"
expect 1.3 "leftOut screen 1 = 0 popup 'Full screen' entry disabled 0" "other entry brings the monitor back"
expect 1.4 "leftOut screen 2 = 1 popup '$U' entry disabled 0" "screen 2 left out"
expect 1.4 "window VIEWER .* on screen 1" "open viewer tiled to screen 1"
expect 1.4 "window DB .* on screen 1" "database window moved to screen 1"
expect 1.4 "window OTHER 'Testfenster' on screen 1" "other window moved to screen 1"
expect 1.4 "window OTHER 'SekhVet — Display' on screen 1" "Display panel moved to screen 1"
nothing 1.4 "window .* on screen 2" "nothing left on screen 2"
expect 1.5 "leftout 1 1 -> 0|leftOut screen 1 = 0 " "the last screen cannot be left out"
expect 1.txt "leftout 1 1 -> 0" "refused"

run 2 "show|open|tile|tile|show"
expect 2.1 "leftOut screen 2 = 1 " "remembered after a restart"
expect 2.1 "window DB .* on screen 1" "database window on screen 1 after a restart"
expect 2.2 "window VIEWER .* on screen 1" "new viewer opens on screen 1"
nothing 2.2 "window .* on screen 2" "nothing on screen 2"

run 3 "popup:2 Full screen|popup:1 $U|open|tile|tile|show"
expect 3.1 "leftOut screen 1 = 1 " "the screen with the menu bar left out"
expect 3.1 "window VIEWER .* on screen 2" "viewer on screen 2 (Horos opens on the first screen)"
expect 3.1 "window DB .* on screen 2" "database window on screen 2"
nothing 3.1 "window .* on screen 1" "nothing on screen 1"
nothing 3.txt "Exception" "no exception"

echo; echo "$ok ok, $bad failed (logs in $W)"
[ $bad -eq 0 ]
