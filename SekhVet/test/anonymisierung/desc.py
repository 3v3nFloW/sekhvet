import os, sys, subprocess, pydicom
src = "ein-7"; f = os.listdir(src)[0]
d = pydicom.dcmread(os.path.join(src, f))
name = str(d.PatientName); words = [w for w in name.replace("^", " ").split() if len(w) >= 3]
d.StudyDescription = f"CT Thorax {words[0].lower()}"
d.SeriesDescription = f"Topogramm {d.PatientID} Kopf"
d.ProtocolName = "Thorax Routine"
os.makedirs("desc-ein", exist_ok=True); d.save_as("desc-ein/x.dcm")
subprocess.run(["./anonymisierung-test", "desc-ein", "desc-aus"], check=True, capture_output=True)
a = pydicom.dcmread("desc-aus/x.dcm")
print("StudyDescription  ->", "PASS" if a.StudyDescription == "CT Thorax" else "FAIL")
print("SeriesDescription ->", "PASS" if a.SeriesDescription == "Topogramm Kopf" else "FAIL")
print("ProtocolName      ->", repr(a.ProtocolName), "PASS" if a.ProtocolName == "Thorax Routine" else "FAIL")
