# SekhVet Paket ER: Auswertung von archiv-e2e.sh
# Aufruf: archiv-auswertung.py <Arbeitsordner> <horos_export.py> <Teststudien danach in der Datenbank>
import csv, json, os, sys, zipfile, importlib.util
w, hx, left_db = sys.argv[1], sys.argv[2], int(sys.argv[3] or 0)
ziel = os.path.join(w, "ziel")
uids = dict(l.split() for l in open(os.path.join(w, "testdaten", "uids.txt")) if l.strip())
A, B, C = uids["A"], uids["B"], uids["C"]
r = json.load(open("/tmp/sekhvet-archive-test.json"))
ok = n = 0
def check(name, cond, detail=""):
    global ok, n
    n += 1; ok += bool(cond)
    print(f"Schritt {n} {name}: {detail} -> {'OK' if cond else 'FEHLER'}")

f = r["fenster"]
check("Fenster: markiert + Zeitraum 2023-2025 -> nur markierte zaehlen, Datum ausgegraut (Positivkontrolle ohne Haekchen = 0)",
      f["rows"] == 3 and f["ohne"] == 0 and f["mit"] == 3 and f["grau"] and f["wieder"] and "(3 selected" in f["titel"], f)
check("Export: A und B ok, C unvollstaendig", r["run1"] == {"ok": 2, "unvollstaendig": 1, "fehler": 0, "uebersprungen": 0}, r["run1"])
g = r["geist"]
check("Studie ohne Dateien: Fehler nennt den verschwundenen Ordner, nicht loeschbar",
      "ERROR: the images were only linked from /Volumes/Weg/Downloads/Verschwunden 5J and are no longer there" in g["zeile"] and g["loeschbar"] == 0, g)
check("drei ZIPs unabhaengig nachgelesen", r["zipsVerified"] == 3, r["zipsVerified"])
check("zweiter Lauf ueberspringt alles", r["run2"] == {"ok": 0, "unvollstaendig": 0, "fehler": 0, "uebersprungen": 3}, r["run2"])
check("loeschbar nur A und B (C unvollstaendig = Positivkontrolle)", sorted(r["deletable"]) == sorted([A, B]), len(r["deletable"]))
check("geloescht genau A und B", sorted(r.get("deleted", [])) == sorted([A, B]), len(r.get("deleted", [])))
check("C stand nach dem Loeschen noch in der Datenbank", r.get("left") == [C], r.get("left"))
l = r.get("leer", {})
check("leere Eintraege: C mit Dateien verweigert (Positivkontrolle), ohne Dateien entfernt", l == {"mitDateien": 0, "ohneDateien": 1, "noch": 0}, l)
check("nach dem Aufraeumen keine Teststudie mehr in der Datenbank", left_db == 0, left_db)

# Namen wie das Python-Skript (--probe vor dem Lauf)
py = [l.strip() for l in open(os.path.join(w, "py-probe.txt")) if l.startswith("  ")]
check("ZIP-Namen identisch mit horos_export.py", sorted(py) == sorted(r["zip_rel"]), f"SekhVet {sorted(r['zip_rel'])} / Skript {sorted(py)}")

# Inhalt: B mit Umlaut-Serie, Namen in UTF-8, Eintraege wie im Skript
zb = [z for z in r["zip_rel"] if "Test B" in z or "Test-B" in z][0]
with zipfile.ZipFile(os.path.join(ziel, zb)) as zf:
    names = sorted(zf.namelist())
    flags = {i.filename: i.flag_bits & 0x800 for i in zf.infolist()}
want = sorted([f"S001_Thorax/IM0000{k}.dcm" for k in (1, 2, 3)] + [f"S002_Schädel ü/IM0000{k}.dcm" for k in (1, 2, 3)])
check("Inhalt von B (Serienordner, Nummern, Umlaut lesbar)", names == want, names)
check("Dateinamen im ZIP als UTF-8 markiert", all(flags.values()), sum(1 for v in flags.values() if v))

# Protokoll: vom Skript lesbar (gleiche Wiederaufnahme)
spec = importlib.util.spec_from_file_location("hx", hx); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
erledigt = m.lies_protokoll(os.path.join(ziel, "export_protokoll.csv"))
check("export_protokoll.csv vom Skript gelesen: A, B, C erledigt", set([A, B, C]) <= set(erledigt), len(erledigt))
rows = list(csv.DictReader(open(os.path.join(ziel, "export_protokoll.csv"), encoding="utf-8-sig"), delimiter=";"))
check("Protokoll-Spalten wie im Skript", list(rows[0].keys()) == m.SPALTEN, list(rows[0].keys()))
fehl = open(os.path.join(ziel, "fehlende_dateien.txt")).read().strip().splitlines()
check("fehlende_dateien.txt nennt genau die Datei von C", len(fehl) == 1 and fehl[0].startswith(C), fehl)
gel = open(os.path.join(ziel, "geloescht_protokoll.txt")).read().strip().splitlines() if os.path.exists(os.path.join(ziel, "geloescht_protokoll.txt")) else []
exp = [l for l in gel if "\tleer " not in l]; leer = [l for l in gel if "\tleer " in l]
check("geloescht_protokoll.txt: A, B exportiert geloescht, C als leer", len(exp) == 2 and {l.split("\t")[1] for l in exp} == {A, B} and [l.split("\t")[1] for l in leer] == [C], len(gel))
check("ZIPs nach dem Loeschen noch da", all(os.path.exists(os.path.join(ziel, z)) for z in r["zip_rel"]), "")
if "foreignStudies" in r:
    check("fremde Datenbank gelesen, Database.sql unveraendert", r["foreignStudies"] >= 0 and r["foreignUntouched"], f"{r['foreignStudies']} Studien")
print(f"ERGEBNIS {ok}/{n}")
