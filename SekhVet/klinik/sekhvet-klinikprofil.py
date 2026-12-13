#!/usr/bin/env python3
"""SekhVet Paket GE -- clinic profile: key, signing, check, installer package.

  schluessel  --clinic NAME --out DIR          new ECDSA P-256 key pair (DIR/<NAME>.key.pem, keep it secret, 0600)
  signieren   --key KEY --clinic NAME --revision N --in X.sekhvet-settings --out Y.sekhvet-clinic
  pruefen     --key KEY --clinic NAME --in Y.sekhvet-clinic          (signature, clinic, revision; prints the groups)
  paket       --key KEY --clinic NAME --profile Y.sekhvet-clinic --out Z.pkg
              [--source URL_OR_PATH] [--update-check off] [--app SekhVet.app] [--sign "Developer ID Installer: ..."]

The settings file comes from SekhVet (Vet Tools > Vet Settings > Export Vet Settings...) on the reference Mac.
File format (must match SekhmetEinstellungen.m): b"SEKHVET-CLINIC-1\\n", 2-byte big-endian signature length,
ECDSA-SHA256 signature in X9.62 DER over the payload, payload = XML plist of the settings file plus Clinic and Revision.
The private key never goes into a package; the package carries only the public key (raw 65 bytes, base64).
Only the system's openssl, pkgbuild, productbuild and productsign are used.
"""
import argparse, base64, datetime, os, plistlib, re, shutil, struct, subprocess, sys, tempfile

MAGIE = b"SEKHVET-CLINIC-1\n"
# The package installs only "Clinic" into this folder, so it never touches the owner or mode of /Library itself.
ORT = "/Library/Application Support/SekhVet"


def lauf(*cmd, eingabe=None):
    r = subprocess.run(cmd, input=eingabe, capture_output=True)
    if r.returncode != 0:
        sys.exit(f"{cmd[0]} failed: {r.stderr.decode(errors='replace').strip()}")
    return r.stdout


def oeffentlich_roh(key):
    der = lauf("openssl", "ec", "-in", key, "-pubout", "-outform", "DER")
    roh = der[-65:]
    if len(roh) != 65 or roh[0] != 4:
        sys.exit("not an uncompressed P-256 public key")
    return roh


def oeffentlich_pem(key, ordner):
    p = os.path.join(ordner, "pub.pem")
    lauf("openssl", "ec", "-in", key, "-pubout", "-out", p)
    return p


def schluessel(a):
    os.makedirs(a.out, exist_ok=True)
    k = os.path.join(a.out, f"{a.clinic}.key.pem")
    if os.path.exists(k):
        sys.exit(f"{k} exists already -- a new key means a new clinic package on every Mac")
    alt = os.umask(0o077)
    try:
        lauf("openssl", "ecparam", "-name", "prime256v1", "-genkey", "-noout", "-out", k)
    finally:
        os.umask(alt)
    os.chmod(k, 0o600)
    print(f"key: {k}\npublic key (goes into the package): {base64.b64encode(oeffentlich_roh(k)).decode()}")


def signieren(a):
    with open(a.input, "rb") as f:
        p = plistlib.load(f)
    if not isinstance(p, dict) or p.get("SekhVetSettings") != 1 or not isinstance(p.get("Groups"), dict):
        sys.exit("not a SekhVet settings file (version 1)")
    if a.revision <= 0:
        sys.exit("revision must be > 0")
    p["Clinic"] = a.clinic
    p["Revision"] = a.revision
    p["Date"] = datetime.datetime.now()
    nutzlast = plistlib.dumps(p, fmt=plistlib.FMT_XML)
    with tempfile.TemporaryDirectory() as t:
        n = os.path.join(t, "payload")
        with open(n, "wb") as f:
            f.write(nutzlast)
        sig = lauf("openssl", "dgst", "-sha256", "-sign", a.key, n)
    with open(a.out, "wb") as f:
        f.write(MAGIE + struct.pack(">H", len(sig)) + sig + nutzlast)
    print(f"{a.out}: clinic {a.clinic!r}, revision {a.revision}, groups {', '.join(sorted(p['Groups']))}")


def lese_profil(pfad, key, clinic):
    with open(pfad, "rb") as f:
        roh = f.read()
    if not roh.startswith(MAGIE):
        sys.exit("not a signed clinic profile")
    n = struct.unpack(">H", roh[len(MAGIE):len(MAGIE) + 2])[0]
    sig = roh[len(MAGIE) + 2:len(MAGIE) + 2 + n]
    nutzlast = roh[len(MAGIE) + 2 + n:]
    with tempfile.TemporaryDirectory() as t:
        for name, inhalt in (("sig", sig), ("payload", nutzlast)):
            with open(os.path.join(t, name), "wb") as f:
                f.write(inhalt)
        r = subprocess.run(["openssl", "dgst", "-sha256", "-verify", oeffentlich_pem(key, t), "-signature",
                            os.path.join(t, "sig"), os.path.join(t, "payload")], capture_output=True)
        if r.returncode != 0:
            sys.exit("signature does NOT match this key")
    p = plistlib.loads(nutzlast)
    if p.get("Clinic") != clinic:
        sys.exit(f"profile is for clinic {p.get('Clinic')!r}, not {clinic!r}")
    return p


def pruefen(a):
    p = lese_profil(a.input, a.key, a.clinic)
    print(f"OK: signature, clinic {p['Clinic']!r}, revision {p.get('Revision')}")
    for g, w in sorted(p["Groups"].items()):
        print(f"  {g}: {', '.join(sorted(w))}")


def paket(a):
    p = lese_profil(a.profile, a.key, a.clinic)
    rev = int(p.get("Revision", 0))
    if a.update_check not in (None, "on", "off"):
        sys.exit("--update-check: on or off")
    if a.source and not (a.source.startswith("/") or re.match(r"^https?://", a.source)):
        sys.exit("--source: an absolute path or an http/https address")
    konf = {"Clinic": a.clinic, "PublicKey": base64.b64encode(oeffentlich_roh(a.key)).decode()}
    if a.source:
        konf["Source"] = a.source
    if a.update_check:
        konf["UpdateCheck"] = a.update_check
    kennung = "vet.kappa1.sekhvet.clinic." + (re.sub(r"[^A-Za-z0-9]+", "-", a.clinic).strip("-").lower() or "x")
    with tempfile.TemporaryDirectory() as t:
        wurzel = os.path.join(t, "root")
        ordner = os.path.join(wurzel, "Clinic")
        os.makedirs(ordner)
        with open(os.path.join(ordner, "clinic.plist"), "wb") as f:
            plistlib.dump(konf, f, fmt=plistlib.FMT_XML)
        shutil.copyfile(a.profile, os.path.join(ordner, "clinic.sekhvet-clinic"))
        for w, _, dateien in os.walk(wurzel):
            os.chmod(w, 0o755)
            for d in dateien:
                os.chmod(os.path.join(w, d), 0o644)
        skripte = os.path.join(t, "scripts")
        os.makedirs(skripte)
        with open(os.path.join(skripte, "postinstall"), "w") as f:
            # SekhVet trusts the clinic folder only when it and its parent belong to root and nobody else can write
            f.write('#!/bin/sh\nfor o in "/Library/Application Support/SekhVet" "/Library/Application Support/SekhVet/Clinic"; do\n'
                    '  chown root:wheel "$o" && chmod 755 "$o"\ndone\n'
                    'chown root:wheel "/Library/Application Support/SekhVet/Clinic/"* && chmod 644 "/Library/Application Support/SekhVet/Clinic/"*\nexit 0\n')
        os.chmod(os.path.join(skripte, "postinstall"), 0o755)
        teile = []
        profil_pkg = os.path.join(t, "profil.pkg")
        lauf("pkgbuild", "--root", wurzel, "--install-location", ORT, "--identifier", kennung, "--version", str(rev),
             "--ownership", "recommended", "--scripts", skripte, profil_pkg)
        teile.append(profil_pkg)
        if a.app:
            # Not relocatable: otherwise Installer updates whichever copy with the same bundle id it finds (backups
            # like SekhVet.app.alt-... or ~/SekhVet-backup) instead of /Applications/SekhVet.app.
            app_wurzel = os.path.join(t, "app-root")
            os.makedirs(app_wurzel)
            lauf("ditto", a.app, os.path.join(app_wurzel, "SekhVet.app"))
            komp = os.path.join(t, "komponenten.plist")
            lauf("pkgbuild", "--analyze", "--root", app_wurzel, komp)
            with open(komp, "rb") as f:
                liste = plistlib.load(f)
            for e in liste:
                e["BundleIsRelocatable"] = False
            with open(komp, "wb") as f:
                plistlib.dump(liste, f)
            app_pkg = os.path.join(t, "app.pkg")
            lauf("pkgbuild", "--root", app_wurzel, "--component-plist", komp, "--install-location", "/Applications",
                 "--identifier", "vet.kappa1.sekhvet.app", app_pkg)
            teile.append(app_pkg)
        unsigniert = os.path.join(t, "alles.pkg")
        args = ["productbuild"]
        for x in teile:
            args += ["--package", x]
        lauf(*args, unsigniert)
        if a.sign:
            lauf("productsign", "--sign", a.sign, unsigniert, a.out)
        else:
            shutil.copyfile(unsigniert, a.out)
    print(f"{a.out}: clinic {a.clinic!r}, revision {rev}, source {a.source or '(local copy only)'}, "
          f"update check {a.update_check or 'as set in SekhVet'}, app {'yes' if a.app else 'no'}, "
          f"{'signed: ' + a.sign if a.sign else 'NOT signed (notarise before handing it out)'}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="befehl", required=True)
    s = sp.add_parser("schluessel"); s.add_argument("--clinic", required=True); s.add_argument("--out", required=True)
    s = sp.add_parser("signieren")
    for x in ("--key", "--clinic", "--out"):
        s.add_argument(x, required=True)
    s.add_argument("--in", dest="input", required=True); s.add_argument("--revision", type=int, required=True)
    s = sp.add_parser("pruefen")
    for x in ("--key", "--clinic"):
        s.add_argument(x, required=True)
    s.add_argument("--in", dest="input", required=True)
    s = sp.add_parser("paket")
    for x in ("--key", "--clinic", "--profile", "--out"):
        s.add_argument(x, required=True)
    s.add_argument("--source"); s.add_argument("--update-check"); s.add_argument("--app"); s.add_argument("--sign")
    a = ap.parse_args()
    {"schluessel": schluessel, "signieren": signieren, "pruefen": pruefen, "paket": paket}[a.befehl](a)


if __name__ == "__main__":
    main()
