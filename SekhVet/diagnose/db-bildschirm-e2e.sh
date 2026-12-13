#!/bin/bash
# SekhVet Paket FQ: database screen and part areas with TWO screens (one series per run, screen 1 left, 2 right). Needs the build WITH test hooks in build-test/ and a second
# NSScreen; the simulated EDID of arbeitsplatz-e2e.sh gives only one. On the Studio: virtueller-monitor.m supplies it.
# Call: bash SekhVet/diagnose/db-bildschirm-e2e.sh
# NOT on a machine someone is working at, and never while SekhVet runs. CFFIXED_USER_HOME does NOT isolate a test run:
# ~/Documents follows it, NSUserDefaults does not (cfprefsd), a run beside the real app writes into its prefs. So: real
# prefs domain, saved before and restored afterwards, as in arbeitsplatz-e2e.sh. Screen 1 = with the menu bar.
export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin
APP=~/Projects/horos-vet/build-test/Build/Products/Release/Horos.app/Contents/MacOS/SekhVet
PREFS=~/Library/Preferences/vet.kappa1.sekhvet.horos.plist
W=${TMPDIR:-/tmp}/sekhvet-db-bildschirm; rm -rf "$W"; mkdir -p "$W"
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

F="Full screen"; H="Right half"
# Control, Horos behaviour kept: full screens only, the screen of the database window stays free
run 1 "popup:1 $F|popup:2 $F|dbon:1|open|tile|tile|show"
expect 1.1 "window DB .* on screen 1" "control: database window on screen 1"
expect 1.1 "window VIEWER .* on screen 2" "control: full screens only -> viewer off the database screen"
nothing 1.1 "window VIEWER .* on screen 1" "control: no viewer on the database screen"

# The case of 27.11.2026: half on the left monitor, full screen on the right, database window on the full screen.
# Before FQ: the right monitor was reserved for the database window, the viewer went into the half.
run 2 "popup:1 $H|popup:2 $F|dbon:2|open|tile|tile|show"
expect 2.1 "screen 1 .* mode 2 " "screen 1 right half"
expect 2.1 "window DB .* on screen 2" "database window on the full-screen monitor"
expect 2.1 "window VIEWER .* on screen 2 .* frame \\{\\{2030, 0\\}, \\{1810, " "viewer on the full-screen monitor, full width (minus the thumbnails)"
nothing 2.1 "window VIEWER .* on screen 1" "not in the half"

# Database window in the free half of the left monitor: the viewer still goes onto the full screen
run 3 "popup:1 $H|popup:2 $F|dbon:1|open|tile|tile|show"
expect 3.1 "window VIEWER .* on screen 2" "viewer on the full-screen monitor"
nothing 3.1 "window VIEWER .* on screen 1" "not in the half"

# Mirrored: full screen on the left (with the database window), half on the right -> full screen first, not the half
run 4 "popup:1 $F|popup:2 $H|dbon:1|open|tile|tile|show"
expect 4.1 "window VIEWER .* on screen 1 .* frame \\{\\{110, 0\\}, \\{1810, " "viewer on the left full-screen monitor, full width"
nothing 4.1 "window VIEWER .* on screen 2" "not in the half on the right"
nothing 4.txt "Exception" "no exception"

echo; echo "$ok ok, $bad failed (logs in $W)"
[ $bad -eq 0 ]
