import sys, pydicom
only = sys.argv[3:]  # optional: nur diese Nummern (1-basiert)
from pydicom.uid import generate_uid
src, out = sys.argv[1], sys.argv[2]
cases = [("Testunify^Bello Anna","FG-UNI-1","20150301","Untere Extremitaet"),
         ("Testunify^Bello","FG-UNI-2","","Thorax"),
         ("Testunify^Bella","FG-UNI-3","20160101","Abdomen"),
         # Fenster-Test (window:FG-4711,<Geraete-ID>): Praxisnummer gegen lange Geraete-ID wie im Praxisfall
         ("Muster^Bello Anna","FG-4711","20150301","Untere Extremitaet(Erwachsener)"),
         ("Muster^Bello","2026.01.02-10:11:12-STD-1.3.12.2.1107.5.99.3","","Thorax")]
for i,(n,pid,dob,desc) in enumerate(cases,1):
    if only and str(i) not in only: continue
    ds = pydicom.dcmread(src)
    ds.PatientName = n; ds.PatientID = pid; ds.PatientBirthDate = dob
    ds.StudyDescription = desc
    for t in ("OtherPatientNames","OtherPatientIDs"):
        if t in ds: delattr(ds,t)
    ds.StudyInstanceUID = generate_uid(); ds.SeriesInstanceUID = generate_uid()
    ds.SOPInstanceUID = generate_uid(); ds.file_meta.MediaStorageSOPInstanceUID = ds.SOPInstanceUID
    ds.save_as(f"{out}/fg-unify-{i}.dcm", enforce_file_format=True)
    print(pid, ds.get("SpecificCharacterSet"), ds.file_meta.TransferSyntaxUID.name)
