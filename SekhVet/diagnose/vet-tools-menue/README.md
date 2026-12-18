# Vet-Tools-Menü prüfen (Paket GV, 1.2.1)

Gleiches Instrument für die App vor und nach einem Umbau des Menüs: die Sonde `SVMenueSonde.m` wird als Plugin
mit `--LoadPlugin` in eine **Kopie** der App geladen (eigene Bundle-ID `vet.kappa1.sekhvet.menutest`, eigene Prefs,
eigene DB) und schreibt das Menü „Vet Tools“ nach 25 s als Baum (`<label>-baum.txt`) und flache Liste
(`<label>-flach.tsv`: Titel, Aktion, Ziel, Kürzel, Tag, Untermenü, aktiv, Zustand). Nur am Studio, nie neben einer
echten SekhVet-Instanz.

    cd ~/Projects/gv-menuetest
    B=sonde/SVMenueSonde.osirixplugin; mkdir -p $B/Contents/MacOS; cp Info.plist $B/Contents/
    xcrun clang -fobjc-arc -target arm64-apple-macos12.0 -bundle -framework Cocoa SVMenueSonde.m -o $B/Contents/MacOS/SVMenueSonde
    codesign --force -s - $B
    zsh lauf.sh ~/sekhvet-release-1.2-build300/SekhVet.app vorher
    zsh lauf.sh <neuer Bau>/Horos.app nachher
    python3 vergleich.py aus/vorher-flach.tsv aus/nachher-flach.tsv   # GRUEN = jeder alte Eintrag genau einmal, unverändert

Gemessen 18.12.2026: 1.2 Build 300 → GV: 44/44 alte Einträge gleich, 4 neue Untermenüs, 4 Überschriften, GRUEN.
Knockout (ein Eintrag per `if(0)` weggelassen, neu gebaut): ROT, genau dieser Eintrag. Fotos des Menüs gehen so nicht
(Popup-Menüs stehen nicht in `NSApp.windows`, `screencapture` über ssh scheitert an TCC).
