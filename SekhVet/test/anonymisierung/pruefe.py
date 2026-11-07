# Aufruf: pruefe.py <Original-Ordner> <Anonym-Ordner>  -> PASS/FAIL je Pruefung, Werte werden nie ausgegeben
import os, sys, hmac, hashlib, pydicom, numpy as np
SALT = b"testsalz-testsalz-testsalz-1234\0"
def mapuid(u):
    if u.startswith("1.2.840.10008."): return u
    v = int.from_bytes(hmac.new(SALT, u.encode(), hashlib.sha256).digest()[:16], "big")
    return "2.25." + str(v or 1)
src, dst = sys.argv[1], sys.argv[2]
files = sorted(f for f in os.listdir(src) if not f.startswith("."))
def secrets(ds):
    out = set()
    for kw in ["PatientName","PatientID","PatientBirthDate","InstitutionName","InstitutionAddress","StationName",
               "DeviceSerialNumber","ReferringPhysicianName","OperatorsName","PerformingPhysicianName","AccessionNumber",
               "ResponsiblePerson","OtherPatientIDs","StudyID","InstitutionalDepartmentName","StudyInstanceUID",
               "SeriesInstanceUID","SOPInstanceUID","FrameOfReferenceUID"]:
        v = str(ds.get(kw, "") or "").strip()
        if len(v) >= 4: out.add(v)
    return out
def pathrefs(d):
    out = []
    def rec(ds, path):
        for e in ds:
            if e.VR == "SQ":
                for it in e.value: rec(it, path + [e.keyword or str(e.tag)])
            elif e.keyword == "ReferencedSOPInstanceUID": out.append(("/".join(path), str(e.value)))
    rec(d, []); return out
def scan(path, sec):   # Byte-Suche im ganzen File; rein numerische Werte nur als ganze Zahl (nicht als Stueck einer neuen 2.25-UID)
    import re
    b = open(path, "rb").read()
    def hit(v):
        e = re.escape(v.encode("latin-1", "replace"))
        return re.search(rb"(?<![0-9.])" + e + rb"(?![0-9.])" if v.replace(".", "").isdigit() else e, b) is not None
    return sorted(s for s in sec if hit(s))
ok = True
def check(name, cond, extra=""):
    global ok; ok &= bool(cond); print(("PASS " if cond else "FAIL ") + name + (" " + extra if extra else ""))
o0 = pydicom.dcmread(os.path.join(src, files[0]))
sec = secrets(o0)
# Positivkontrolle: das Instrument findet die Werte im Original
check("Positivkontrolle: Originalwerte im Original gefunden", len(scan(os.path.join(src, files[0]), sec)) == len(sec), f"({len(sec)} Werte)")
print("INFO Original hat private Tags:", sum(1 for e in o0.iterall() if e.tag.is_private))
leaks, priv, siemensUID, metaok, pix, study, frame, series, sops = [], 0, 0, True, True, set(), set(), set(), set()
refs = []
for f in files:
    o = pydicom.dcmread(os.path.join(src, f)); a = pydicom.dcmread(os.path.join(dst, f))
    found = scan(os.path.join(dst, f), secrets(o))
    leaks += [k for k in found]
    priv += sum(1 for e in a.iterall() if e.tag.is_private)
    for e in a.iterall():
        if e.VR == "UI" and e.value:
            vals = e.value if isinstance(e.value, (list, pydicom.multival.MultiValue)) else [e.value]
            for v in vals:
                if str(v).startswith("1.3.12.2.1107"): siemensUID += 1
    orefs, arefs = pathrefs(o), pathrefs(a)
    refs += [(p, mapuid(v)) in orefs for p, v in [(p, v) for p, v in arefs]] if False else [any(op == p and mapuid(ov) == v for op, ov in orefs) for p, v in arefs]
    uidmap_ok = all(mapuid(str(o.get(k))) == str(a.get(k)) for k in ["StudyInstanceUID","SeriesInstanceUID","SOPInstanceUID","FrameOfReferenceUID"] if k in o)
    refs.append(uidmap_ok)
    metaok &= a.file_meta.MediaStorageSOPInstanceUID == a.SOPInstanceUID
    if "PixelData" not in o: pass
    else:
      try: pix &= np.array_equal(o.pixel_array, a.pixel_array)
      except Exception as ex: pix = False; print("Pixel", ex)
    study.add(a.StudyInstanceUID); series.add(a.SeriesInstanceUID); sops.add(a.SOPInstanceUID); frame.add(a.get("FrameOfReferenceUID",""))
check("keine Originalwerte (Name, ID, Geburt, Institution, Adresse, Station, Seriennr., UIDs) in den Bytes", not leaks, f"({len(leaks)} Treffer)")
check("keine privaten Tags", priv == 0, f"({priv})")
check("keine Siemens-UIDs (1.3.12.2.1107…)", siemensUID == 0, f"({siemensUID})")
check("Meta 0002,0003 = SOP Instance UID", metaok)
check("Pixel unverändert", pix)
ost = {(str(x.StudyInstanceUID), str(x.SeriesInstanceUID), str(x.get("FrameOfReferenceUID",""))) for x in (pydicom.dcmread(os.path.join(src, f), stop_before_pixels=True) for f in files)}
check("Studien/Serien/Frame of Reference wie im Original zusammengehalten", (len(study), len(series), len(frame)) == (len({x[0] for x in ost}), len({x[1] for x in ost}), len({x[2] for x in ost})), f"({len(study)}/{len(series)}/{len(frame)})")
check("SOP-UIDs eindeutig", len(sops) == len(files))
check("neue UIDs sind 2.25.*", all(u.startswith("2.25.") for u in study | series | sops))
check("UIDs und Verweise = HMAC des Originals (serienübergreifend gleich)", all(refs), f"({sum(refs)}/{len(refs)})")
a0 = pydicom.dcmread(os.path.join(dst, files[0]))
check("Name/ID wie im Dialog", str(a0.PatientName) == "ANONYMIZED" and a0.PatientID == "ANON-1")
check("Geburtsdatum leer", not a0.get("PatientBirthDate"))
check("Institution/Station/Seriennr. weg", all(k not in a0 for k in ["InstitutionName","InstitutionAddress","StationName","DeviceSerialNumber"]))
check("behalten: Geschlecht, Alter, Gewicht, Art, Hersteller, Modell, Studien-/Seriendatum, Beschreibung, kV",
      all(a0.get(k) == o0.get(k) for k in ["PatientSex","PatientAge","PatientWeight","PatientSpeciesDescription","Manufacturer","ManufacturerModelName","StudyDate","SeriesDate","SeriesDescription","KVP","PixelSpacing","SliceThickness"]))
check("PatientIdentityRemoved = YES", a0.get("PatientIdentityRemoved") == "YES")
if len(sys.argv) > 3:   # Zielordner der App: kein Originalwert in Ordner- und Dateinamen
    words = {w.lower() for v in sec for w in v.replace("^", " ").split() if len(w) >= 3 and not v.startswith(("1.", "2."))}
    hits = [p for d, ds_, fs in os.walk(sys.argv[3]) for p in ds_ + fs if any(w in p.lower() for w in words)]
    check("keine Originalwerte in Ordner-/Dateinamen", not hits, f"({len(hits)} Treffer)")
print("ERGEBNIS", "OK" if ok else "FEHLER")
