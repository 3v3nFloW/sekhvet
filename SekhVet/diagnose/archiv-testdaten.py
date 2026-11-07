# SekhVet Paket ER: drei kuenstliche Studien fuer archiv-e2e.sh (Untersuchungsdatum 2001-02-03, Patient "Archiv^Test A/B/C").
# Aufruf: archiv-testdaten.py <Quellserie (Ordner mit DICOM)> <Ausgabeordner> -> schreibt Dateien und uids.txt
import os, sys, pydicom
from pydicom.uid import generate_uid
src, out = sys.argv[1], sys.argv[2]
files = sorted(f for f in os.listdir(src) if not f.startswith("."))[:12]
plan = {"A": [("Serie eins", files[:4])], "B": [("Thorax", files[:3]), ("Schädel ü", files[3:6])], "C": [("Serie C", files[:5])]}
os.makedirs(out, exist_ok=True)
uids = {}
for key, serien in plan.items():
    st = generate_uid()
    uids[key] = st
    for nr, (desc, fl) in enumerate(serien, 1):
        se = generate_uid()
        for k, f in enumerate(fl, 1):
            d = pydicom.dcmread(os.path.join(src, f))
            d.StudyInstanceUID, d.SeriesInstanceUID = st, se
            d.SOPInstanceUID = generate_uid(); d.file_meta.MediaStorageSOPInstanceUID = d.SOPInstanceUID
            d.PatientName, d.PatientID = f"Archiv^Test {key}", f"ARCHTEST-{key}"
            d.StudyDate = d.SeriesDate = d.AcquisitionDate = d.ContentDate = "20010203"   # Horos nimmt das Datum aus der Aufnahme
            d.StudyDescription = "Archivtest"; d.SeriesDescription = d.ProtocolName = desc   # Horos nimmt den Seriennamen aus ProtocolName
            if "AcquisitionDateTime" in d: del d.AcquisitionDateTime
            d.SeriesNumber, d.InstanceNumber = nr, k
            d.save_as(os.path.join(out, f"{key}{nr}_{k:03d}.dcm"))
open(os.path.join(out, "uids.txt"), "w").write("\n".join(f"{k} {v}" for k, v in uids.items()) + "\n")
print(uids)
