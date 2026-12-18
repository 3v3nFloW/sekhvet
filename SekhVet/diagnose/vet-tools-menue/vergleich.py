#!/usr/bin/env python3
"""vergleich.py vorher-flach.tsv nachher-flach.tsv — jeder alte Eintrag genau einmal und unverändert (Titel, Aktion, Ziel,
Kürzel, Tag, Untermenü, aktiv, Zustand); neu dürfen nur die Gruppenüberschriften und die neuen Untermenüs sein."""
import sys, collections
NEU_KOPF = {"Image & View", "Measure", "Data", "Report"}
NEU_UNTER = {"Hip Dysplasia", "DICOMweb", "Import", "Help & About"}
def lies(p):
    z = [l.rstrip("\n") for l in open(p, encoding="utf-8") if l.strip()]
    return [l for l in z if not l.startswith("#KOPF")], [l.split("\t")[1] for l in z if l.startswith("#KOPF")]
va, vk = lies(sys.argv[1]); na, nk = lies(sys.argv[2])
cv, cn = collections.Counter(va), collections.Counter(na)
fehler = 0
for e, n in cv.items():
    if cn[e] != n:
        fehler += 1; print(f"FEHLER: alter Eintrag {cn[e]}x statt {n}x: {e.split(chr(9))[0]}  [{e}]")
for e in cn:
    if e in cv: continue
    t = e.split("\t")
    if t[0] in NEU_UNTER and t[5] == "UNTERMENUE" and t[1] in ("-", "submenuAction:"): continue
    fehler += 1; print(f"FEHLER: unerwartet neu: {t[0]}  [{e}]")
for k in nk:
    if k not in NEU_KOPF: fehler += 1; print(f"FEHLER: unerwartete Ueberschrift {k}")
if set(nk) != NEU_KOPF: fehler += 1; print(f"FEHLER: Ueberschriften {nk}")
print(f"alt {len(va)} Eintraege, neu {len(na)} ({len(na)-len(va)} neue Untermenues), Ueberschriften {len(nk)}: {' · '.join(nk)}")
print("ERGEBNIS:", "GRUEN" if fehler == 0 else f"ROT ({fehler} Fehler)")
sys.exit(1 if fehler else 0)
