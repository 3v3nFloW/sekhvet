# SekhVet Paket EN: Auswertung von hp-schief-e2e.sh. Liest die "MPR-Test ... Ansicht"-Zeilen (debugMPRLog) und vergleicht
# die Kameras (Blickrichtung, Aufwaertsvektor, Spiegelung, Fadenkreuzwinkel) zwischen den Zeitpunkten.
import re, sys, math
pat = re.compile(r"MPR-Test \[(.*)\] Ansicht (\d): .*?\| normal .*? \| Kamera (\S+) (\S+) (\S+) up (\S+) (\S+) (\S+) rot (\S+) xf (\d) yf (\d) amp (\S+)")
def read(path):
    ev = []
    for line in open(path, errors="replace"):
        m = pat.search(line)
        if m:
            g = m.groups(); ev.append(("v", int(g[1]), dict(title=g[0], n=[float(x) for x in g[2:5]], up=[float(x) for x in g[5:8]], rot=float(g[8]), xf=int(g[9]), yf=int(g[10]), amp=float(g[11]))))
        elif "MPR-Take:" in line: ev.append(("take", line.strip(), None))
        elif "HP-Wechsel-Test Schritt" in line: ev.append(("step", int(re.search(r"Schritt (\d+)", line).group(1)), None))
        elif "tilted layout" in line: ev.append(("obl", line.strip(), None))
    return ev
def last_triple(ev, start=0, end=None):
    end = len(ev) if end is None else end
    t = {}
    for k in range(start, end):
        if ev[k][0] == "v": t[ev[k][1]] = ev[k][2]
    return t if len(t) == 3 else None
def idx(ev, kind, val=None):
    for k, e in enumerate(ev):
        if e[0] == kind and (val is None or e[1] == val): return k
    return None
def ang(a, b):
    la = math.sqrt(sum(x*x for x in a)); lb = math.sqrt(sum(x*x for x in b))
    if la == 0 or lb == 0: return 999
    return math.degrees(math.acos(max(-1, min(1, sum(x*y for x, y in zip(a, b)) / (la*lb)))))
def tilt(t):   # groesster Winkel einer Blickrichtung zur naechsten Volumenachse
    return max(math.degrees(math.acos(min(1, max(abs(x) for x in v["n"]) / math.sqrt(sum(x*x for x in v["n"]))))) for v in t.values())
def same(a, b, tol=0.5):
    worst = 0; flips = True
    for i in range(3):
        worst = max(worst, ang(a[i]["n"], b[i]["n"]), ang(a[i]["up"], b[i]["up"]), abs(a[i]["amp"] - b[i]["amp"]))
        flips = flips and a[i]["xf"] == b[i]["xf"] and a[i]["yf"] == b[i]["yf"]
    return worst <= tol and flips, worst, flips
ok = 0; n = 0
def check(name, cond, detail=""):
    global ok, n
    n += 1; ok += bool(cond)
    print(f"Schritt {n} {name}: {detail} -> {'OK' if cond else 'FEHLER'}")
e1 = read(sys.argv[1]); e2 = read(sys.argv[2])
kt = idx(e1, "take"); k1 = idx(e1, "step", 1); k2 = idx(e1, "step", 2)
taken = last_triple(e1, 0, kt) if kt is not None else None
check("Drehung vor der Uebernahme", taken and tilt(taken) > 10, f"Neigung {tilt(taken):.1f} Grad" if taken else "keine Kameras")
take = e1[kt][1] if kt is not None else ""
check("Take from screen nimmt die schiefen Ebenen", "tilted up to" in take, take[take.find("Preset"):][:160])
other = last_triple(e1, k1, k2) if k1 is not None and k2 is not None else None
check("Positivkontrolle: anderes Protokoll stellt gerade", other and tilt(other) < 1, f"Neigung {tilt(other):.2f} Grad" if other else "keine Kameras")
back = last_triple(e1, k2) if k2 is not None else None
s = same(taken, back) if taken and back else (False, 999, False)
check("zurueck aufs Protokoll = uebernommene Kameras (nach Kopplungsprobe)", s[0], f"groesste Abweichung {s[1]:.2f} Grad, Spiegelung gleich {s[2]}")
check("Fenstertitel nennt die Neigung", back and "tilted" in back[0]["title"], back[0]["title"] if back else "")
k21 = idx(e2, "step", 1)
bopen = last_triple(e2, 0, k21) if k21 is not None else last_triple(e2)
s = same(taken, bopen) if taken and bopen else (False, 999, False)
check("Pferd B geht mit denselben Kamerarichtungen auf", s[0], f"groesste Abweichung {s[1]:.2f} Grad, Spiegelung gleich {s[2]}")
bend = last_triple(e2, k21) if k21 is not None else None
s = same(taken, bend) if taken and bend else (False, 999, False)
check("Pferd B nach Protokollwahl + Kopplungsprobe unveraendert", s[0], f"groesste Abweichung {s[1]:.2f} Grad")
print(f"ERGEBNIS {ok}/{n}")
