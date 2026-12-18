<p><img src="sekhvet-wordmark.svg" alt="SekhVet" width="240"></p>

# SekhVet — User Guide (English)

Version 1.2.1 · 18 December 2026

> **SekhVet is a veterinary DICOM viewer and is not a certified medical device.**
> It is not cleared by the FDA, not CE-marked and has not undergone any formal validation.
> It is intended for use in veterinary medicine, research and education only and must not be
> used for the diagnosis or treatment of humans. Measurements and orientation aids are tools;
> the interpretation of images and the diagnosis remain the responsibility of the
> veterinarian. SekhVet is provided "as is", without warranty of any kind (GNU LGPL v3).

> **Version 1.2.1.** New: **text style** – font, bold/italic/underline, size and colour of a text
> annotation via the **Aa** button next to the entry field, and SekhVet remembers the choice; **arrows
> keep their colour** (both 5.36); **length with two clicks** instead of dragging, optional (5.14); the
> **database search finds owner and animal**, i.e. every part of the name (5.19); the selected study
> stays **highlighted in blue** when you click into the preview (section 4). Also: CT lung kernels open
> in the bone window unless the series is named lung (5.4); videos of the classes Video Photographic
> and Video Microscopic show up as a series (section 3); if macOS blocks the database folder, SekhVet
> says so at launch and leads to the right setting (section 3). The **Vet Tools** menu is arranged in
> groups, with rarely used entries in submenus (section 4, item 4). To switch between **light and dark**:
> section 4, item 5.

> **Version 1.2.** New: **send and file reports** straight from SekhVet with the mail program of
> your choice (5.30); **report templates in Pages** fill in the patient line, the examination and, for
> MRI, the **sequence list** themselves, optionally with a **template per practice** (5.31); **billing
> codes** with a monthly list for Excel and Numbers (5.32); **DICOM Export** with your own file names
> into one folder (5.33); **teaching cases** to file, search and open (5.34, 5.35); **text straight onto
> the image** (5.36) and **screenshots with the measurement values** (5.37); a **clinic profile** that
> sets up every Mac of a clinic alike (5.26). Also the patient query via DICOMweb (5.12), DICOM videos
> over the network and C-GET with strictly standard PACS (section 3), snapping MPR windows at the screen
> edges (5.10) and 2D sync with an offset (Option-click on Sync). Safer: three unprotected servers
> inherited from Horos are disabled, and new plugins load only after a question (section 3). From 1.2
> on, SekhVet is signed with a Developer ID and notarised by Apple.

> **Version 1.1.3.** New: **archive studies to ZIP** (5.28) and **anonymize** following DICOM
> PS3.15 Annex E (5.29); also "Don't use this screen" per monitor (5.14), MPR sync with an offset
> (5.10), tilted planes in hanging protocols (5.2), report templates in the settings import (5.27)
> and this manual as PDF in the Help menu.

> **Version 1.1.** New since 1.0 (build 174): separate **study databases** on external disks,
> including ejecting them from within SekhVet (5.25), **overlay with several contrast phases**
> and a simpler selection (5.20), and **opening protocols** that recognise arterial, venous and
> delayed phases (5.3), and **backing up, exporting and sharing the vet settings** (5.26). SekhVet 1.0 was the first regular release after the public beta (builds
> 45–149). The Horos core and the veterinary tools are in daily use in one practice; section 7
> lists what has been tested on few devices so far. Please report what you find (section 5.15).

## 1. What SekhVet is

SekhVet is a fork of Horos 4.0 (horosproject.org), which in turn is based on OsiriX. The
Horos core is unchanged: database, 2D viewer, 3D MPR, volume rendering, CPR, fusion,
subtraction, key images, export, DICOM networking (C-STORE, C-FIND, C-MOVE, WADO-URI),
plugins. Everything you know from Horos works the same way.

On top of that sits a layer of veterinary functions, collected in the **Vet Tools** menu,
plus a number of usability improvements. The SekhVet user interface is English.

Developed and maintained by Kappa1-VRS GmbH, Zurich, Switzerland. Licensed under the GNU
LGPL-3.0, source code on GitHub. Horos has seen almost no maintenance since 2025; SekhVet is
an independent maintenance fork, not an upstream contribution.

## 2. System requirements

| | |
|---|---|
| Mac | Apple Silicon (M1 or later). No Intel build. |
| macOS | 12 Monterey or later. Tested on macOS 26 Tahoe (daily use) and macOS 27 (test installation, double MPR with a large CT). |
| Display | Any display; the "Screen Area" feature is designed for wide monitors. |
| Network | For DICOMweb, a server with QIDO-RS/WADO-RS (e.g. Orthanc with the DICOMweb plugin). |

## 3. Installation

1. Download `SekhVet-<version>-build<N>-macOS.dmg` from the releases page,
   https://github.com/3v3nFloW/sekhvet/releases, and open it. The zip file on the same page
   contains the same app, for those who prefer it.
2. In the window that opens, drag SekhVet onto the Applications folder, then eject the disk
   image. If an older SekhVet copy is already there, **quit it first**, then replace it. If two copies with the DICOM
   listener enabled run at the same time, the second one reports "DICOM Listener Error" because the receive port is already taken.
3. **Gatekeeper:** since 1.2 SekhVet is signed with the Developer ID of Kappa1-VRS GmbH and
   notarised by Apple; macOS opens it at first launch without a workaround (only the usual question
   whether to open an app downloaded from the internet). *Up to 1.1.3 SekhVet was only ad-hoc signed
   and needed "Open Anyway" or `xattr`.* Coming from an older version: because the signature has
   changed, macOS asks once more for its permissions (Documents folder, local network) and, on the
   first access to saved passwords, for the keychain ("Always Allow").
4. On first access to your Documents folder macOS asks for permission. Click "Allow",
   otherwise the database window stays empty.
5. **On first launch** SekhVet shows a one-time notice that it is not a certified medical
   device. "I understand" confirms it, "Quit" leaves the program. The notice returns only if
   its wording changes. Right after it, SekhVet asks once whether it may check GitHub for
   updates once a day ("SekhVet can check GitHub once a day …"): **Check for Updates** or
   **Don't Check**; you can change this later in Preferences › General.
6. Checksum (optional): `shasum -a 256 SekhVet-<version>-build<N>-macOS.dmg` (or the zip) must
   match the value shown on the releases page.

**SekhVet next to Horos or OsiriX:** SekhVet has its own database (`~/Documents/SekhVet Data`),
its own preferences and its own plugin folder (`~/Library/Application Support/SekhVet/Plugins`).
Horos and OsiriX remain untouched and can stay installed side by side. Links of the
form `sekhvet://` open SekhVet but run no command *(since 1.2; before, only with the XML-RPC
server switched on)*; `horos://` stays with Horos.

**Inherited servers disabled** *(since 1.2)*: the HTTP XML-RPC server (remote control, port 8080),
the web portal (port 3333) and Bonjour database sharing ("Activate database sharing", port 8780)
are no longer part of SekhVet. They come from Horos and lacked adequate protection: no login, a
command that deletes the whole database, a password that was never checked. Their switches and
the "Web Server" tab are hidden; if one was on in an older version, SekhVet switches it off at
start. The DICOM listener, sending and finding other DICOM nodes via Bonjour are unchanged. A
C-MOVE retrieve now only goes to nodes entered under **Preferences › Locations**, no longer to
nodes that announced themselves via Bonjour. SekhVet no longer writes the database search text, report file
names or the patient ID of the DICOMweb window to the macOS system log, and temporary files with patient data (SR view, report
zip, unpacked zips) live in the user's private temporary folder instead of the world-readable
`/tmp`.

**Plugins: a question for new and changed plugins** *(since 1.2)*: SekhVet stays open to Horos
plugins, including your own and unsigned ones. A plugin runs with SekhVet's rights, however, and
can read and change every study. SekhVet therefore no longer loads a plugin unnoticed: if a new
plugin lies in the plugin folder at start, or a known one has changed since it was approved,
SekhVet asks, showing its folder and signature. **Load** approves this plugin on this Mac.
**Don't Load** moves it to "Plugins Disabled"; you can switch it on again in the Plugin Manager,
which approves it. There is no question for plugins already installed at the first start with
1.2 and for plugins you install by double-click and confirm.
Approvals apply per Mac and are not taken over by the settings import.

**Network: the DICOM listener is off by default.** A fresh installation receives nothing, does
not announce itself via Bonjour and answers neither C-FIND nor C-GET; its identity on the
network is a random UUID. Sending to other nodes works right away, as does DICOMweb (5.12). To
receive: **Preferences › Listener**, enable the listener, set the port (suggested 11113; Horos
uses 11112, so both can run at the same time) and the AE title, then restart SekhVet. Without a
listener there is no classic query/retrieve (the query says so). "Reset preferences" switches
the listener off again. SekhVet does not check for plugin updates; the web tab of the plugin
manager is empty.

**DICOM videos** (e.g. endoscopy; MPEG-2, MPEG-4 AVC/H.264, HEVC) are received and sent unchanged
in their original form, whatever compression is set *(since 1.2; before, only MPEG-2, and received
HEVC videos were silently lost)*. SekhVet itself can only display MPEG-2 (via VLC); H.264 and HEVC
videos stay black in the viewer. When the receiver does not accept a video format, SekhVet leaves out
only that clip, sends everything else and says so in a notification. **Retrieving** a study with clips from a PACS
(C-MOVE or C-GET) brings the clips along *(since 1.2; before, C-GET of such a study failed as a whole)*.
When another computer (a PACS, a
colleague) **retrieves** a study from SekhVet (C-MOVE/C-GET), the clips do not come along yet; send the
study from SekhVet instead *(retrieving with clips is planned for 1.3)*. *Since 1.2.1* videos of the
classes **Video Photographic** and **Video Microscopic** (e.g. from Modalizer+) also show up as a series
with a thumbnail, like endoscopy videos; before, they were stored but hidden. Playback works as
described above.

**C-GET with strictly standard PACS** *(since 1.2)*: for a C-GET, SekhVet now states that it receives the images
itself (SCP role selection), as the DICOM standard requires. Before, PACS that insist on it (e.g. dcm4chee)
delivered not a single image by C-GET; C-MOVE and DICOMweb were not affected.

**Updates:** SekhVet can check GitHub once a day for a new release (asked at first start,
switchable in Preferences › General). It checks at most every 24 hours, about 15 seconds after
launch, and only against regular releases. If a newer version exists, a dialog shows the release
notes and offers **Download** (opens the DMG address in your browser), **Release Notes**,
**Later** and the checkbox **Skip this version**. SekhVet never installs anything itself: you
download the DMG and install it by hand; copy the new build over the old one (quit it first),
database and settings are kept. **SekhVet › Check for Updates** checks immediately and reports
"up-to-date (build N)" or "No Internet connection". A release is compared by its build number
when the disk image carries one, otherwise by its version (tag `v1.2` against the version in
**About SekhVet**); only if neither is known, SekhVet says it cannot tell whether it is newer and
offers **Open Releases Page**.

**Database index:** if the index cannot be opened at launch, the dialog offers **Try Again**,
**Reveal in Finder**, **Reset SQL Index…** and **Quit SekhVet**; the old index is always backed
up before a rebuild. If macOS denies SekhVet access to the database folder (for example because
**Don't Allow** was chosen when macOS asked about the Documents folder), the dialog says so and
offers **Open Privacy Settings**, **Try Again** and **Quit SekhVet**, but no rebuild. To fix it,
open **System Settings › Privacy & Security › Files & Folders › SekhVet**, switch on the folder,
then choose **Try Again** or reopen SekhVet. macOS asks again whenever a differently signed copy
of SekhVet starts, for example the first time after updating to 1.2 or when SekhVet is started
directly from the disk image.

## 4. First steps

1. Bring in studies as in Horos: drag files into the window, **File › Import**, DICOM receive
   (after enabling the listener, section 3), via DICOMweb (section 5.12) or from a Horos/OsiriX
   database (5.18). While data is arriving, the Dock shows the SekhVet emblem with an arrow.
2. Double-click a study to open it. Which series open and how they hang is decided by the
   opening protocols (5.3) and the hanging protocol (5.2). Radiograph studies with exactly two
   views hang VD on the left, lateral on the right (5.3).
3. In the viewer's series bar and in the database preview the thumbnails carry **badges**: for
   MR the sequence (T1, T2, FLAIR, STIR …), for CT and MR **KM** for a contrast series and SUB
   for subtractions. The series name is shown in up to three lines below the thumbnail, the full
   name as a tooltip.
4. SekhVet's own windows open inside the viewer area and live in the **Vet Tools** menu. It is
   arranged in groups *(since 1.2.1)*: **Image & View** (hanging protocol, opening protocols, window
   presets, display, text, screenshot, hidden toolbar buttons), **Measure** (spine labeling, submenu
   **Hip Dysplasia** with Norberg angle and distraction index), **Data** (submenus **DICOMweb** and
   **Import**, ZIP archive, study database, teaching cases, rename patient) and **Report** (send report,
   sending settings, monthly billing); below them **Vet Settings** and **Help & About** (manuals,
   feedback, contribution, VoiceInk, About). Shortcuts such as ⌘H, ⌘T or ⌃⌘3 stay the same. The
   **Help** menu holds this manual as PDF – **SekhVet Manual (English)** and **SekhVet Manual
   (German)**, also under Vet Tools › Help & About – and **Report a bug** (opens the SekhVet issues page). The PDFs
   ship inside the app, so they work offline and always belong to the installed build.
5. **Light or dark:** SekhVet starts dark. Switch it under **Vet Tools › Display (Screen Area,
   Annotations, MPR)… › Appearance**: **Light** = always light, **Dark** = always dark, **System** =
   like macOS (System Settings › Appearance). Applies at once to all windows (5.14).
6. When you click into the preview of the database window, the selected study stays highlighted in
   the macOS selection colour (**blue** by default) in the list, as it is while the list has the focus *(since 1.2.1; before, pale grey and
   barely visible in dark mode)*. The same holds for the list of earlier studies.

## 5. Vet Tools in detail

### 5.1 Veterinary orientation letters

Horos writes A/P, S/I, R/L at the image edges. SekhVet writes **Cr/Cd** (cranial/caudal),
**D/V** (dorsal/ventral) and **R/L**; in 2D, in the MPR and on the orientation cube of the 3D
windows.

The mapping is A → V, P → D, S → Cr, I → Cd; R and L stay as they are.

The letters are on out of the box. To get the Horos letters back, type in Terminal:
```
defaults write vet.kappa1.sekhvet.horos VetOrientationLetters -bool NO
```
and restart SekhVet.

### 5.2 Hanging Protocol (Vet Tools › Hanging Protocol…)

A hanging protocol decides **how a series is turned on screen**: which anatomical direction
points up and which points left, in 2D windows and in the three planes of the 3D MPR. It is
purely a display transformation (rotation and flip); pixel data is never modified. Which
series open, and in which grid, is a different matter — see opening protocols (5.3).

**The protocols.** SekhVet ships with *Head / Spine*, *Hindlimbs*, *Forelimbs*, *Custom 1* and
*Custom 2*, plus **Off**. With Off, SekhVet behaves like Horos and restores the last saved
orientation. The list on the left of the panel is yours to edit:

| You want to … | Do this |
|---|---|
| add a protocol | **+** below the list; type a name. It starts with the rules of Head / Spine. |
| rename a protocol | double-click its name. |
| change the order | drag the row. The popups in the viewer and MPR toolbars follow this order. |
| delete a protocol | select it, **−**. Its rules, MPR layout and keywords go with it; studies that used it fall back to the keyword or default protocol. The three built-in ones (Head / Spine, Hindlimbs, Forelimbs) can be renamed and moved but not deleted. |

Renaming and reordering never breaks anything: keywords, rules, MPR layouts and the choice
remembered per study are tied to the protocol itself, not to its name or position. The panel
can be resized; it remembers its size.

**Rules of the selected protocol** (right side of the panel; select a protocol first). The four
rule switches apply to protocols **without an MPR layout of their own** ("Standard layout"); if
a protocol has a layout ("Take from screen", see below), the layout decides the orientation per
plane and the switches have no effect.

| Rule | On | Off |
|---|---|---|
| Transverse: dorsal up | dorsal at the top | ventral at the top |
| Sagittal: cranial left | cranial on the left, dorsal up | cranial/proximal at the top (limbs) |
| Dorsal plane: cranial up | cranial at the top | cranial on the left |
| Patient left on the right side of the image | radiological convention | left is left |
| Limb: proximal = caudal (forelimb) | for a forelimb stretched forward: caudal (= proximal) at the top | — |

**Which protocol a study gets**, in this order:

1. what you chose for this study in the **Hanging Protocol popup** of the viewer or MPR toolbar
   (remembered per study, also after a restart). The first entry of the popup, **Automatic (by
   keywords)**, cancels that choice again;
2. the **keyword** found in the study or series description (table "Keywords": text →
   protocol; e.g. "elbow", "shoulder", "carpus" → Forelimbs). If several match, the longest wins;
   short keywords only count as whole words ("head" does not match "headrest");
3. the **default protocol** at the top of the panel.

**3D MPR.** The three planes are turned so the letters are right (for Head / Spine: sagittal Cr
left, transverse D up, dorsal Cr up), even if the planes were oblique before. To decide *which
plane sits in which of the three views*: arrange one MPR window the way you want it, select the
protocol in the list and press **Take from screen**. Every MPR window opened with or switched
to this protocol is then arranged like that. **Standard layout** removes the arrangement again.
The last straightened position of a series is remembered per protocol; it is only used as long
as the protocol's rules are unchanged. The MPR window title shows the state, e.g. "HP: Head /
Spine" or "HP: Head / Spine (not applied: oblique)"; **Off** restores the plain title. SekhVet
asks before "Reset".

**Tilted planes in a protocol.** Take from screen also keeps a tilted crosshair: rotate the
crosshair until the planes follow the anatomy (e.g. along the third metacarpal bone or a joint
surface), then press **Take from screen**. The tilt is stored as it is, measured against the
patient axes of the scan, and every MPR window opened with or switched to this protocol starts
with the same tilt; the title then shows e.g. "HP: Forelimbs (tilted 35°)". It fits other patients
as far as they lie alike in the scanner, so correct the crosshair by hand where needed. Left and
right limbs are not mirrored: for a protocol that serves both sides, take the side that is
scanned more often. The 2D windows and the orthogonal MPR keep straight planes. **Standard
layout** removes the tilt together with the arrangement.

**An MPR layout also applies in 2D and in the orthogonal MPR.** If a protocol has a layout, it
decides the orientation per plane not only in the 3D MPR but also in the 2D windows and in the
2D Orthogonal MPR. Example, stifle MR: the sagittal series sits in the 2D window the way it does
in the MPR (caudal up, dorsal left), even when freshly dragged into a window. The "Hanging
Protocol" popup is also available in the **Curved MPR** and the **2D Orthogonal MPR**; there the
planes are oriented as in the 3D MPR (in the curved MPR the axis arrangement is left as it is).

**Radiographs (DX/CR)** have no planes; they get a rule per source instead: text found in
StationName or modality → rotation and flips. Images from a device that "always comes in
wrong" then hang correctly from the first opening.

**Apply to open viewers** (button, and Vet Tools › Apply Hanging Protocol to Open Viewers)
applies the current settings to all open windows. Localizers and oblique series are flagged,
not rotated. Window/level is not touched here (see 5.4).

**Two MPR windows side by side.** With "Tile 3D windows automatically when opened" (Vet Tools ›
Display) the MPR windows are arranged in the order of their 2D source series: the MPR of the
series on the left sits on the left, even if you had dragged a window elsewhere. Switch the
option off to place MPR windows yourself; an MPR then opens over its own 2D window.

### 5.3 Opening protocols (Vet Tools › Opening Protocols (which series open)…)

Defines per modality and body region **which series** open on double-click, in which layout
and with which window/level. If a protocol matches, it does everything; if none matches, Horos
opens the study as usual.

- **Detection** from the first file of each series: region from series name, protocol name
  and body part; for CT the window rule (e.g. Soft tissue, Bone) from the convolution kernel
  and the contrast phase (native / contrast as a whole word; *since 1.1* also "arterial",
  "venous", "portal venous", "delayed" and their German forms). If the series name names no
  phase, the DICOM field *Contrast/Bolus Agent* decides: if it is filled, the series counts as
  contrast — this also covers scanners that name native and contrast series alike. For MR the
  sequence name.
- **Templates** for MR head (2×2: T2 sag · T2 tra · T1 tra · T1 tra post contrast), spine (1×2)
  and stifle (1×4). For CT *since 1.1* one protocol each for **spine, head, pelvis/hip, fore- and
  hindlimb, limbs/joints, abdomen and thorax** plus one for all other CT, each 1×3: **bone native ·
  soft tissue contrast · soft tissue native**, for the thorax **lung** instead of bone. SekhVet
  recognises the region from English and German words in the study, series and protocol name and
  the body part (e.g. "Spine", "Cervical", "Wirbelsäule", "Head", "Brain", "Nasal", "Bulla",
  "Dental", "Pelvis", "Hip joint", "Shoulder", "Elbow", "Stifle", "Tarsus", "Abdomen", "Liver",
  "Kidney", "Shunt", "Thorax", "Lung", "Metastasis" …). Everything is editable. Empty tiles can be
  filled black.
- **Order matters:** the first matching protocol from the top wins. A protocol without a region
  applies to every study of its modality — so it belongs at the end of the list, otherwise the
  protocols below it never get their turn. For examinations covering several regions (e.g.
  thorax and abdomen) also write the region as a keyword into the positions, so that each
  position only takes series of that region.
- **Take from screen:** open the study the way it should look, then press the button; the
  positions of the selected protocol are filled from the open windows.
- **Two-view radiographs:** if a study contains exactly two radiographs of the same body part,
  the VD/DV view hangs on the left and the lateral view on the right. Switch and side choice
  ("lateral on the left") in the same panel.

### 5.4 Window presets (Vet Tools › Window Presets (WL/WW)…)

The panel has two parts.

**Rules on opening.** Rules "modality + description contains … → window values" (e.g.
Bone (vet), Soft tissue) that apply when a series opens. The first matching rule from the top
wins. For a CT with a convolution kernel in the header **only the kernel** decides (bone kernel →
bone window), not the series name. *Since 1.1* the Canon kernel `BODY_SHARP` counts as a soft
tissue kernel (in the practice's Canon studies the soft tissue series "WT …" use it). If you have
saved the rules before, your list is kept; then remove `BODY_SHARP` from the rule "Bone (vet)" by
hand. A window you adjusted yourself and saved with the series is
kept when the series is reopened; the rules only apply on the first opening. The opening
protocols (5.3) use the same rule names.

*Since 1.2.1* a lung kernel on its own opens in the **bone window**; the lung window applies only
when the **series name** says lung ("Lung", "Lunge", "Pulmo", "Thorax-Lunge" …), as in SekhVet
To-Go. A bone or soft tissue kernel keeps its window even if the series is called "Lung". The
opening protocols still sort by the kernel: a lung-kernel series fills the "Lung" position of a
thorax protocol but opens there in the bone window unless its name says lung. MR opens with
**1000/2500** by default (before 400/800); a saved rule list keeps its values. The lung
condition applies to saved lists too: every CT rule with WL below −200 counts as a lung rule.

**Global WL/WW presets.** The table below lists the presets of the WL/WW menu in every viewer,
for example "CT - Bone" or "CT - Abdomen". Name, WL and WW can be edited directly; **+** adds a
preset, **−** deletes the selected one, **Reset presets to defaults** restores the SekhVet
values. Open viewers pick up changes immediately. The keys 1–9 apply the presets in the
alphabetical order shown in the table.

### 5.5 Spine Labeling (Vet Tools › Spine Labeling…)

Count vertebrae by clicking, in CT (2D or MPR) and MR. Not meant for radiographs.

**Where to click — this matters.** Place every point **in the centre of the vertebral body**,
on a sagittal image close to the midline. SekhVet derives the level of every other slice from
these points: along the line from one vertebral centre to the next, the first 40 % belong to
the first vertebra, the last 40 % to the next one, and the **middle 20 % are shown as the disc
space** ("L3-L4"). Centres placed consistently give disc labels that sit on the disc; a point
on an end plate shifts the disc zone by that amount. Beyond the first and last labelled
vertebra the level is shown for half a vertebra's distance, then nothing. Special cases: C1 —
click the centre of the atlas ring at the level of the dens; sacrum — one point per segment, or
only S1; a block vertebra or transitional vertebra — see "Formula" below.

**Step by step**

1. Press **Spine Labeling** in the toolbar of the 2D or MPR window (or the menu). The panel
   opens and labeling starts; the point tool is selected.
2. **Species** sets the vertebral formula (**Dog / Cat 7-13-7-3**, **Rabbit 7-12-7-4**,
   **Horse 7-18-6-5** = C-T-L-S). **Formula:** change a number if this animal differs — e.g. L = 6
   or 8, T = 12 or 14 for a transitional vertebra. The changed formula is stored with the study;
   counting and renumbering follow it (with L = 6, S1 follows L6).
3. **Start at:** the vertebra you will click first, e.g. L1 — choose one you can identify with
   certainty (last rib → T13, sacrum → L7, C2).
4. Click the first vertebra, then the neighbouring one. With **Direction: Automatic** SekhVet
   takes the counting direction from these first two clicks (towards the tail = counting up,
   towards the head = counting down). Set the direction by hand if the animal lies unusually.
   The next label is shown in the panel and at the top of the active image ("Spine ▸ next: L3").
5. Keep clicking; transitions C7→T1, T13→L1, L7→S1, S3→Cd1 are automatic.
6. **Disc labels:** click **between** two labelled neighbours and the point becomes "L3-L4"
   without advancing the counter; between two vertebrae that are not neighbours (L2 and L5)
   there is no disc label. **Alt-click** forces a disc label between the last and the next
   vertebra while you are still counting.
7. **⌫** removes the last label; if a measurement is selected in the list, ⌫ deletes that one,
   also while labeling. **Esc**, **Stop** or closing the panel ends labeling; the toolbar tool
   you had before comes back in every window. Counting towards the head ends at C1.

**Label colour** (colour well in the row of "Delete label") sets the colour of the level display,
the projected markers and the names of the label points. Default: the green used so far.

**What you see afterwards**

- **Transverse images** — any series of the study with the same frame of reference, and the
  transverse MPR view — show the level in large green type at the top: "L3", between two
  vertebrae "L3-L4". This works while scrolling and needs no points in that series. The level
  continues across series: with a thorax and an abdomen series, the abdomen series shows L1,
  L2 … rather than "T13" all the way to the pelvis.
- The **dorsal MPR view** shows the level at the position of the crosshair in the same way.
- The **sagittal view** shows the points with their names; in other sagittal series of the
  study they appear as small circles with a leader line.
- **Show the label points** (checkbox in the panel) hides and shows all points at once; the
  level display stays. Starting to label switches the points on again.
- **… also in the transverse and dorsal views** is off by default, so the points do not clutter
  those views. Switch it on when you want to see or **drag** a point there, e.g. to centre it
  left–right.

**Correcting**

- **Drag** a point to move it; the level display follows.
- **Rename with recount:** double-click a label in the panel's list (or the point itself) and
  type the right name, e.g. L1 → T13. All labels caudal to it are renumbered, disc labels
  included, using this study's formula. This is the way to fix a miscount at the start.
- The **list** in the panel shows all labels of the study. Click one to jump all 2D windows of
  the study to that slice. **Delete label** removes one, **Delete all** removes every label of
  the study. Renaming and deleting need the series in which the label was set to be open.

Labels are ordinary point ROIs, stored with the series by the database as in Horos. In
addition SekhVet keeps the 3D positions per study in the folder `SPINE` of the data folder;
this is what lets other series show the level.

### 5.6 Norberg angle (Vet Tools › Hip Dysplasia › Norberg Angle (Hip Dysplasia) — Place / Reset)

Hip dysplasia assessment on the VD pelvis (extended view). The **Norberg Angle** toolbar button
is a **toggle**: pressed means the measurement is on the image. One click places two femoral
head circles (R blue, L red) and two points for the cranial acetabular rim in the frontmost 2D
window; a second click removes the measurement again (**⌘Z** brings it back). The button follows
the image: scroll to a view that has a measurement and it is pressed.

- **Move a circle:** grab it at the centre and drag (large hit zone).
- **Change the radius:** drag the yellow grip outside the circle, or use the **mouse wheel**
  over the circle (locked circles ignore the wheel).
- **Acetabular rim:** drag the point onto the cranial acetabular edge.
- The angle is drawn live (arm, arc, value at 10 o'clock for R, 2 o'clock for L) and stored in
  the point's name ("Norberg R: 104.3°"). It stays in the database and returns the next time
  the study is opened.
- **Reset:** **Vet Tools › Hip Dysplasia › Norberg Angle (Hip Dysplasia) — Place / Reset** places the
  measurement afresh in the centre of the window. **Delete Norberg Measurement** in the same
  menu removes it. Placing, reset and delete can be undone with ⌘Z. Deleting a femoral head
  circle by hand removes the rest of the measurement with it.
- Screen left = patient right (VD convention). Flipping the image does not change the
  assignment. If the device shows the pelvis mirrored, **Vet Tools › Hip Dysplasia › Hip Measurement: Exchange
  Sides R ↔ L** swaps the labels; geometry and values stay.

The angle measured is the inner angle between the line connecting the two centres and the
line centre → acetabular rim, in millimetres via the image's pixel spacing, rounded to 0.1°.
A rim point placed caudally instead of cranially yields the same inner angle; the point belongs
on the cranial rim. **Not included:** Flückiger score and automatic hip grade. Grading
according to FCI or another scheme is done by the veterinarian.

### 5.7 Distraction index (Vet Tools › Hip Dysplasia › Distraction Index (PennHIP) — Place / Reset)

Laxity measurement on the **distraction view** using the PennHIP formula. Like the Norberg
button, the **Distraction Index** toolbar button is a toggle (pressed = measurement on the
image, second click removes it, ⌘Z brings it back). It places two circles per hip: the femoral
head circle (R blue, L red, shared with the Norberg angle) and a yellow circle for the
acetabulum.

- **Femoral head circle:** fit it to the femoral head; radius via the yellow grip outside or the
  mouse wheel.
- **Acetabular circle:** fit it to the acetabulum; grip on the inner side, mouse wheel over the
  circle. Where the two circles overlap, the one whose centre is nearer to the pointer responds.
- **DI** = distance between the two centres divided by the femoral head radius. A red line joins
  the centres; the value is shown below the femoral head ("DI 0.65") and stored in the name of
  the acetabular circle.
- **Show DI Risk Level** (checkmark under Vet Tools › Hip Dysplasia) adds the level to the label, based
  on the displayed, rounded number: < 0.30 low · 0.30–0.70 moderate · > 0.70 high. These are
  practice cut-offs; the breed-related interpretation according to PennHIP remains a matter of
  judgement.
- **Vet Tools › Hip Dysplasia › Distraction Index (PennHIP) — Place / Reset** places the measurement afresh,
  **Delete Distraction Index** removes the acetabular circles; both can be undone.
- Norberg angle and distraction index share the femoral head circles. Both measurements can sit
  on the same image; resetting or deleting one keeps the circles as long as the other needs them.

An official PennHIP DI requires certification and submission; SekhVet measures with the same
formula for practice use.

### 5.8 Point tool "show this point in all other series"

Toolbar button **Point** (crosshair icon): a click into the image shows the same location in
all other open series of the study and jumps to the matching slice there (in Horos only
reachable via Alt-double-click). The markers disappear when you scroll on or change the tool.

### 5.9 Rename patient (Rename Patient (DICOM)…)

In the database context menu (below "Unify patient identity") and in **Vet Tools**. Writes
name (Owner^Animal), patient ID, birth date and sex into the DICOM files of one or more selected
studies; the previous values go into Other Patient Names/IDs, as with Horos' "Unify". The
**Take identity from** popup copies the data of an existing patient, so that a radiograph
registered as "emergency" ends up under the right animal. Open viewers are closed first. Per
study it is **all or nothing**: SekhVet makes a backup copy of the files before writing, and the
database is changed only after every file has been written; if one fails, the backup is
restored. **Linked studies** (imported with "Copy links", files still e.g. in Downloads) are first
copied into the database folder after confirmation — as with *Copy Linked Files to Database
Folder* — and only the copies are rewritten; the originals stay untouched (button "Copy and
Rename" or "Copy and Unify"). Refused are studies from remote databases, names with characters the
files' character set cannot hold, missing files (including linked ones whose original was moved) and
insufficient free space (the message says why). A PACS that already holds the study keeps the old name.

**Unify patient identity.** Select several studies, right-click › *Unify patient identity*. The
same window opens in unify mode: the **Take identity from** popup first lists the identities of
the selected studies (name · ID · birth date, study description), with the last clicked one
preselected, then every patient of the database. The fields stay editable, so you can also make
your own entry, e.g. the name from one study and the patient ID from the other. All selected
studies get exactly this identity; an empty birth date removes it, so that they then appear as
**one** patient. The confirmation lists every study with its current identity. Studies that
already carry the chosen identity are not rewritten. Horos' "Database only" variant is gone:
SekhVet always writes files and database, otherwise the old name comes back on reindexing or
sending.

### 5.10 Double MPR

Two MPR windows of the same study (e.g. native and contrast) stay in sync: crosshair point,
plane position, slab thickness, rotation/flip and the zoom per view (sagittal ↔ sagittal
etc.). Requires the same study and the same Frame of Reference.

- **MPR-Sync** switch in the MPR toolbar (on by default).
- **Couple with offset: ⌥-click MPR-Sync.** For two series that do not lie on top of each other,
  e.g. a spine flexed and extended. First switch MPR-Sync off and set both series by hand to the
  same structure (crosshair on the same vertebra, angle as needed), then ⌥-click. Every window
  keeps its position, nothing jumps; the button now reads **Offset Sync**. From then on each
  window follows the movement of the other along its own axes: scrolling 5 mm in one series is
  5 mm in the other, turning the crosshair turns both by the same angle, zoom keeps its ratio.
  Flip and window level stay per window. Because the curvature differs between the series, this
  fits well around the aligned spot and drifts further away: align again there (MPR-Sync off,
  align, ⌥-click). A plain click switches off, the next one couples absolutely again. An MPR
  window opened afterwards does not follow until you ⌥-click again. Changing the hanging protocol
  preset makes the resulting position the new offset.
- **The same in the 2D series: ⌥-click Sync** (2D viewer toolbar, windows of the same study), e.g.
  a plain and a contrast series that do not lie exactly on top of each other. Switch Sync off
  (plain click), set the same structure in each series, then ⌥-click **Sync**: every window keeps
  its slice and the button now reads **Offset Sync**. From then on each series follows the other
  by the same **millimetres**, not by the same number of images. This also works with different
  slice thickness: 15 mm in a 0.5 mm series (30 images) are 15 mm in a 0.8 mm series (19 images).
  ⌥-clicking while Sync is already on also couples the slices as they stand; a plain click switches
  off, the next one couples absolutely again. A hanging protocol that sets Sync anew ends the
  offset. Windows opened afterwards, or loaded with another series, follow absolutely until you
  ⌥-click again. Between windows of different studies Horos behaviour is unchanged (there Sync
  always couples with the offset present when it is switched on).
- **WL/WW** switch in the MPR toolbar (after Zoom, off by default): on = window level/width
  follows between all MPR windows of the same modality — by mouse, key or the WL/WW menu; also
  between two examinations (prior and follow-up). When switched on, the window you click in
  gives the window level; a newly opened MPR adopts it. Off = every window keeps its own window
  level (e.g. bone kernel next to soft-tissue kernel). The same switch is in **Vet Tools ›
  Display** (5.14).
- **View sizes** (Vet Tools › Display, off by default): on = dragging a divider between the views of
  one MPR window gives the other MPR windows the same split – as a proportion, so it also fits
  windows of different size. When switched on, the front MPR window gives the split; a newly opened
  one adopts it. The double-click zoom of a single view stays in its own window.
- New MPR windows open above their 2D series and are tiled inside the viewer area; they remain
  freely movable.
- A second MPR adopts the position of the first when it opens.
- **Double-click a view** to enlarge it to the whole window; a second double-click restores the
  three views. The other MPR window is not affected.
- **One click** into a 2D series makes it the active series: the MPR button then builds the MPR
  from this series (no second click or scroll needed).
- **Swap sides:** **⌘H** or the **Swap** toolbar button lets the two MPR windows change sides,
  together with their 2D series underneath; each MPR ends up over its own series again (5.17).
- **Snap at the screen edges** *(new)*: drag an MPR or 3D window by its title bar to an edge; a blue
  frame shows where it will land, releasing puts it there. **Bottom middle** (with some room around
  the seam between the two MPRs) = the whole viewer area, e.g. the full 2/3; **bottom left / bottom
  right** = the left / right half of the viewer area, i.e. the Double MPR places. If the other MPR
  window sits there, it moves to the free half. So one MPR goes onto the whole area and back with
  "bottom left" or "bottom right". Dragging a window snapped this way by its title bar gives it
  its size from before at once (as in Magnet), and it can be put down anywhere. **Top** = the whole screen, **left / right edge** = half the
  screen. There is no zone under the database part of the screen. Setting under **Vet Tools ›
  Display**, "Snap MPR windows at the screen edges": **Automatic** (default) pauses while Magnet,
  Rectangle, BetterSnapTool or Moom is running, so that two programs do not snap at the same time;
  "paused: Magnet is running" then shows next to it. **Always** snaps even then: let the other app
  ignore SekhVet (in Magnet: "Ignore SekhVet" in its menu) and SekhVet keeps the zones that know the
  viewer area. **Off** switches snapping off. If macOS "Drag windows
  to screen edges to tile" is on (System Settings › Desktop & Dock), top, sides and corners stay with
  macOS; the bottom zones stay with SekhVet. **⇧⌘T** tiles all 3D windows as on opening.

### 5.11 Further MPR improvements

- **Convolution filter (SekhVet):** popup in the MPR toolbar; Gaussian, Sharpen, Unsharp Mask,
  Highpass on all three planes.
- **Thick Slab** defaults to Mean (Horos: MIP). The mode (MIP/Mean) applies per MPR window, not
  to all open MPRs.
- **No stripes on oblique planes:** Horos samples a thin MPR slab with only one or two samples per
  pixel; with the plane almost, but not exactly, axis-aligned (after rotating in one view only) the
  image breaks up into black rows. SekhVet takes at least four samples per slab thickness. Geometry
  and measurements are unchanged.
- **Movie export shows the whole view:** in Horos a QuickTime movie of an MPR view (3D rotation or
  batch) is often only a strip in the middle, because the co-rotated neighbouring view imposes its
  size; with export size 512 or 768 a square is cut out as well. SekhVet exports crop, zoom and
  rotation exactly as set in the view; 512/768 scale down the whole view (long side) and keep the
  aspect ratio (since build 196). The same applies to DICOM screen-capture export (MPR, CPR) at
  512/768: whole view instead of a square, pixel spacing converted accordingly (since build 197).
- **Zoom** (checkbox in the MPR toolbar): couples the zoom of the three views of one window.
  Off by default; between windows the zoom always follows per view. The button can be removed
  via Customize Toolbar.
- **Right-click without dragging** opens the tool menu in every MPR view, as in the 2D viewer
  (with **3D Rotate** since build 175); dragging with the right button zooms as in Horos. A left
  click next to the menu closes it and at once grabs the crosshair or starts the chosen tool —
  before build 175 the window level jumped there (very dark/very grey).
- **Icons:** the orientation buttons (Axial, Coronal, Sagittal and their opposite) show a
  vertebral CT in a bone window, "3D MPR" a dorsal MR slice with a crosshair, "2D Orthogonal MPR"
  three strips of a stifle CT; the functions are those of Horos.
- **Crosshair hit zones** larger than in Horos (centre 18 px, lines 12 px), adjustable in
  Vet Tools › Display.
- **Quiet cursor:** Horos changes the pointer depending on position; SekhVet keeps the arrow
  (can be switched off in Display).
- CT with a very large value range is clipped to −1024…7168 HU without asking (the Horos
  "High Dynamic Values" dialog is gone).

### 5.12 DICOMweb (Vet Tools › DICOMweb › DICOMweb Query (QIDO-RS / WADO-RS)…)

Horos only speaks DIMSE (C-FIND/C-MOVE) and WADO-URI. SekhVet has its own DICOMweb window
that works against Orthanc, dcm4chee and other servers.

1. **Add a node:** **+** creates "New node"; URL up to `/dicom-web` (e.g.
   `http://pacs.local:8042/dicom-web`) and user name. The password is requested on first
   retrieval and stored in the keychain (Basic Auth); if you change the URL or the user, SekhVet
   asks for it again. A node with `http://` (unencrypted), a password and a target outside the
   local network is confirmed once with a warning. Switching the node clears the result list.
2. **Search** by name, ID, date, modality; date popup (default **Today**; Any date, Yesterday,
   **Last 2 days** (yesterday and today), Last 3 days, Last 4 days, Last week, Last month) or
   your own range in the fields "from YYYYMMDD" / "to YYYYMMDD". Results show series, image
   count, time and institution. A ball in front of the name shows whether the study is already
   fully (green) or partially (orange) in the local database, as in the Horos Q/R window.
   Images (instances) are counted as the server counts them: a US cine loop counts as one image,
   not as its frames *(fixed in build 187 — before, a single loop could turn an incomplete US
   study green)*.
   *Layout (new in 1.2):* the rows read from top to bottom **Node** · **Patient** (name, patient ID,
   modality, institution, **Clear**, the blue **Search** button) · **Period** (popup and the two
   date fields) · **Auto-refresh**. Return in any field searches as well; **Clear** empties name,
   ID and modality and sets the period to Today. "The node may have more" now appears only when
   the server really cut the list (300 studies or its warning 299).
3. **Retrieve:** load selected studies or single series via WADO-RS; images go into the
   database. Large studies are streamed, not held in memory in full. If part of the selection
   is already here (green or orange ball), SekhVet asks: **Only missing parts** (skips
   everything green and retrieves only incomplete series), **Download everything again**, or
   Cancel. Alt-click on Retrieve downloads everything without asking.
   **Retrieve stays available while a download is running:** further studies are added to a
   queue (no duplicates; the status line shows "Added to the queue: N — M waiting"). A failed
   retrieve no longer stops the queue; failures are listed at the end. The queue does not
   remember the node: switching the node during a download retrieves the rest from the new one.
   **Stop** next to Retrieve cancels the running retrieve together with the queue.
   **Sorting:** click a column header to sort the studies (date/time newest first on the first
   click, click again to reverse); the choice is remembered.
   Structured reports (dose report, examination report) are imported as their own series and
   open as a rendered page. Report types the database cannot take (e.g. key object selections)
   are marked "report — not in the database" and do not keep a study from turning green.
4. **Send from the database (STOW-RS):** select studies or series in the database window, then
   either press the **Send DICOMweb** toolbar button or right-click and choose **Send via
   DICOMweb ›**; both show the list of your nodes (and "DICOMweb Nodes…" to add one). Sending
   runs in the background, progress is shown in the Activity window where it can be cancelled;
   a notification appears at the end. If the server does not explicitly confirm receipt, the
   result reads "NOT confirmed" — check in the PACS. **Vet Tools › DICOMweb › Send Selected
   Studies via DICOMweb ›** and the **Send** button in the DICOMweb window do the same.

5. **Filter by institution** *(new in build 167)*: field **Institution (partial; a; b)** in the
   search row — shows only studies whose institution contains the text (upper/lower case and
   accents do not matter; separate several names with ";"). In addition, **each node has its list
   of referring institutions:** **Choose…** reads all institutions of the server (with their number
   of studies; "(none)" = studies without an institution), you tick the ones to show (**All** /
   **None**) and **Save**. The checkbox **Only the N chosen institutions** switches the filter on
   and off (on by default). The list can also be edited by hand in the column **Institutions
   filter (a; b; …)** of the node list below. The filter works in SekhVet,
   not on the server; the status line says how many studies it hid ("… hidden by the institution
   filter"). The server returns at most 300 studies per search, so search with a period.
6. **Automatic refresh (auto Q/R)** *(new in build 167)*: popup **Auto-refresh** (Off, Every
   1 / 3 / 5 / 10 / 15 / 30 min.) repeats the search with the current fields — also while the
   window is closed and after a restart (then with period Today, node and institution as last
   time, name/ID/modality empty). Expanded studies and the selection stay; the status line shows
   the time and new results ("Auto-refresh 14:05, 2 new: …"). Checkbox **Retrieve new studies
   automatically** then retrieves every listed study that is not (completely) here via WADO-RS —
   only with a period set. *From build 187:* SekhVet waits until the image count on the server
   has stood still for about 45 seconds (status line "N still arriving"), then retrieves; if the
   study is still not complete afterwards — broken download, network error, images sent later —
   SekhVet tries again after 3 and after 10 minutes (only the missing series), at most three
   times per image count. New images on the server start the count afresh. The tooltip of the
   ball shows what is pending ("Auto-retrieve failed (try 1 of 3) — next try at 09:06", "… gave
   up after 3 tries — use Retrieve"). **Stop** takes the stopped studies out of the automatic
   retrieve until the server has more images of them; switching auto-retrieve off and on again
   resets all tries.
7. **Compressed transfer** *(new in build 184)*: checkbox **Compressed transfer (JPEG-LS,
   lossless)** right above **Retrieve** (on by default, remembered). SekhVet asks the server to
   pack the images as lossless JPEG-LS before sending: a CT needs about a third of the data
   (measured against Orthanc 1.13: 72 → 27 MB per series), noticeably faster on slow or mobile
   networks. Pixel values stay bit-identical. Applies only to studies or series made of CT, MR,
   DX, CR, MG, PX, IO (plus SR/KO/PR); **ultrasound**, angiography or an unknown modality always
   come uncompressed — the server would have to unpack cine loops completely in its memory, which
   can crash it. If the server cannot compress (error answer or broken stream), SekhVet retrieves
   the same job once uncompressed; the status line says so. Automatic retrieve (6) follows the
   checkbox as well.
8. **Query a patient** *(new in 1.2)*: like Horos' "Query Selected Patient from Q&R Window", but
   via DICOMweb — every study of one patient on the server, of any date, ready to retrieve.
   - **From the database:** select a study (or one of its series), right-click → **Query Selected
     Patient via DICOMweb…**; also under **Vet Tools › DICOMweb › DICOMweb: Query Selected Patient…** or with
     **Shift-click** on the **DICOMweb** toolbar button. The node selected in the DICOMweb window
     is asked.
   - **In the result list:** right-click a study → **All Studies of This Patient**. The same menu
     offers **Retrieve (WADO-RS)** and **Copy Patient ID**.
   - SekhVet searches by **patient ID** with period **Any date**; the window title reads
     "— Patient <ID>", the status line "Patient <ID>: N studies". A study without a patient ID is
     searched by name instead; without ID and name nothing is searched.
   - **Several names under one ID** (two practices giving the same number) are flagged in the
     status line: "careful: 2 different patient names under this ID". Check the Name column before
     retrieving. The institution filters (5) stay on.
   - Your list (fields and period, e.g. Today) is kept: **◀ Back to the List** next to the node
     restores it and searches again. **Auto-refresh (6) pauses while a patient is shown**, so it
     neither replaces the patient list nor, with automatic retrieve, downloads the whole history
     of the patient; the status line says "auto-refresh paused". Typing a search for someone
     else, or closing the window, returns to the list as well.

Toolbar buttons **DICOMweb** (query) and **Send DICOMweb** in the database next to "Query".
The classic Horos Locations (DIMSE) remain fully usable.

### 5.13 Image / PDF as DICOM (Vet Tools › Import › Import Image / PDF as DICOM…)

Put photos, screenshots, lab reports and referral letters into the study.

- Formats: JPG, PNG, TIFF, GIF, BMP, HEIC, PDF.
- **With a study selected** the dialog shows only the file, the target study, series description
  and modality (OT, XC, ES, DX, US): Return imports, Esc cancels. The window closes and the series
  appears in the study. Patient data and Study UID come from the study.
- **Dragging directly onto a study row:** that study gets selected and becomes the target.
- **New patient** is for images that belong to no study: a name is enough, the fields start
  empty. The patient ID is generated (`IMP-` plus date and
  time), so each such import is a patient of its own. For more images of the same animal, select
  the study and attach. **More details…** reveals ID, birth date, sex, study description (for
  example the region), date, series description and modality; all of it is optional.
- **PDF page by page as images** (150 dpi) or as Encapsulated PDF; the choice only appears when a
  PDF is among the files. Images are written as Secondary Capture (RGB).
- Files of these types dropped into the database or chosen via **File › Import** are routed
  to this dialog automatically.

### 5.14 Display (Vet Tools › Display (Screen Area, Annotations, MPR)…)

- **Screen Area:** define per display which part the viewer windows occupy (fractions such as
  "right 2/3" or a pixel rectangle). Open viewers are re-tiled at once. Replaces Magnet and
  similar tools on wide monitors. *(Since 1.2 only here; the **Screen** popup in the viewer
  toolbar is gone, it did not always show the setting in force.)*
- **Workplaces — several monitors** *(new in build 188)*: the viewer area belongs to the
  **combination of connected monitors**. Example 2 × 27": monitor 1 whole, on monitor 2 only the
  left half, the right half stays free for the report (e.g. Pages or Word). On the laptop alone
  or at the 49-inch monitor the areas chosen there apply again. SekhVet recognises monitors by
  vendor, model and serial number, not by the order macOS lists them in; two identical monitors
  without a serial number are told apart by their place (left/right). Per workplace SekhVet
  also remembers **Screens used for viewers** (Preferences › Viewers) and where the database
  window stands. When monitors are connected or disconnected, SekhVet switches by itself and
  retiles open viewers.
  - New combination of monitors: at first every monitor uses its whole area. SekhVet asks once
    whether to set it up (**Set Up Screens…** opens this window).
  - The window lists the monitors by name and place ("2 · DELL U2723QE (right)"), with the
    recognised workplace above them.
  - **Don't use this screen** (last entry of a monitor's popup): SekhVet leaves this monitor out
    in this combination. No viewers and no new windows open there; the database window and other
    open windows move to a monitor in use. Any other entry of the popup brings the monitor back.
    At least one monitor stays in use, so the entry is disabled on the last one. A window dragged
    there by hand stays; viewers return at the next tiling. It is the same list as **Screens
    used for viewers**, except that that setting does not move any windows.
  - **Part area and database window** *(new in 1.2)*: Horos keeps the monitor free that the
    database window stands on. When a monitor of the workplace has a part area (a half, a third,
    a pixel rectangle), that no longer applies: the rest of that monitor is the place for the
    database window, and every monitor takes viewers. With fewer series open than monitors, they
    go onto the monitors with the whole area first, then onto those with a part area, left to
    right within each. Example: on the left a monitor with its right half, on the right one whole
    — a single series opens full size on the right one. The database window belongs in the free
    half; dragged there, it stays there per workplace. With whole areas only, everything works as
    in Horos.
  - **Identify Screens** shows number, name and viewer area on every monitor for a few seconds;
    the area is tinted blue, a monitor left out grey.
  - **Use Front Viewer's Place**:
    drag and size a viewer window to where viewers should go, then click. Close to a half or a
    third, SekhVet snaps to it; otherwise the exact rectangle applies.
  - After the update the first workplace takes over the areas chosen before.
- **Annotations:** font, size (default Helvetica Bold 14; "Classic (1 px shadow)" and
  "classic: Geneva 12" restore the Horos look), text colour (default white, "ROI color
  (classic)" = each measurement in its own colour), outline/box for measurement text, corner
  text and the values of the hip measurements: a popup with the Horos original, **Outline**
  (outline only, the **default**), "Semi-transparent box" and "Outline and box"; box colour and
  opacity stay adjustable. Changes take effect immediately. Text in the image is drawn in full
  colour and opacity on every display.
- **Measurements:** checkbox **Measurement navigator: thumbnails of the images with measurements**
  (measurement navigator, 5.24), checkbox **Magnified view in a corner while measuring** (measuring magnifier,
  5.21), popup **Magnifier size (of the shorter side)** 25–75 % (default 55 %) and **Line width
  (px)** separately for lines, areas and arrows (1–10) with an **Apply to open** button. Checkbox
  **Length with two clicks (click start, click end; Esc cancels)** *(since 1.2.1, default off)*: one
  click sets the start, the line follows the mouse with the running length, a second click sets the
  end. Esc, another tool or another image cancels. Dragging still works; the length is computed the
  same way as when dragging. 2D viewer only.
- **Overlay:** the keys for the next and the previous series in an overlay (5.20); default `<`
  and `y`.
- **Corner information (Preferences › Annotations):** the default layout shows top
  left image size, WL/WW and mouse position; top centre orientation and patient orientation;
  top right patient ID, study and series description; bottom right MR data, acquisition date
  and acquisition duration. **CT** has its own entry that shows kVp, mA and mAs at the bottom left;
  CBCT studies are stored as modality CT and get the same. A layout you saved yourself is kept.
- **Appearance (light/dark, dark mode):** System / Light / Dark, default Dark. **Light** keeps
  SekhVet light at all times, **System** follows macOS (System Settings › Appearance). Applies
  at once to all windows.
- **Toolbar pictures:** Small animal / Equine. The pictures of the 3D and MPR buttons and of the
  axial, dorsal and sagittal buttons, from small-animal CT (default) or from equine CT (fetlock,
  digit, head, cervical spine). Changes at once, also in open windows.
- **Modality colours:** study and series rows in the database tinted by modality (CT blue, MR
  violet, radiographs green, US orange …). Can be switched off.
- **Magnetic windows:** off by default; windows stay freely movable.
- **Buttons that do not fit (More):** on a small screen or with two MPR windows side by side the toolbar
  hides buttons behind ». **More** at the left end of the 2D and MPR toolbars (or Vet Tools › Show Hidden
  Toolbar Buttons, **⌥⌘T**) opens them as a strip below the toolbar, fully usable (popups, sliders,
  switches). Esc, a click into the image or **More** again closes it; the toolbar itself stays as it is.
- **MPR:** hit zones, static cursor, MPR sync, tiling, snapping at the screen edges (5.10), zoom sync, WL/WW sync, view sizes.
- The display rows (Screen Area) follow newly connected displays automatically; the values
  belong to the current workplace (see above).

### 5.15 Feedback and contribution

The three entries are under **Vet Tools › Help & About**.

- **Send Feedback…** opens an e-mail to the SekhVet mailbox with a filled-in template (build,
  macOS, what happened). Crop or anonymise images with patient data first.
- **Contribute to SekhVet…** shows two payment QR codes (Swiss QR bill in CHF, GiroCode in EUR)
  with the IBAN to copy. No payment provider in between, amount free, nothing in return.
- **Dictate with VoiceInk** leads to the partner link of the dictation software.
- **GitHub:** bug reports and feature requests can also be filed as issues at
  https://github.com/3v3nFloW/sekhvet/issues. The same rule applies: no screenshots with owner
  or animal names.

### 5.16 Ultrasound: calibration from a neighbouring image *(experimental)*

Some ultrasound devices write single frames without calibration data (no ultrasound region
and no pixel spacing), so length measurements on such an image only show pixels. SekhVet then
borrows the calibration from another image of the same series, provided both are the same size
and show the same scale-like depth scale on the right edge (checked by comparing the scale
strips). The measurement text carries the note "US calibration from image N" (for multi-frame
files "image N, frame M") so the origin stays visible. Cine loops are never used as a source.
**Enabled by default for Mindray devices only**, the one manufacturer tested so far (Vetus 9).
For other manufacturers the fallback can be enabled in Terminal, e.g. for Esaote:
```
defaults write vet.kappa1.sekhvet.horos SekhmetUSCalibrationFallbackVendors -array Mindray Esaote
```
and switched off completely with
```
defaults write vet.kappa1.sekhvet.horos SekhmetUSCalibrationFallback -bool NO
```
If a borrowed calibration is wrong for your device, switch it off and report the device model.

### 5.17 Swap / rotate windows (⌘H)

**⌘H**, the **Swap** toolbar button (in the 2D viewer next to Point and in the MPR window next
to Zoom sync and WL/WW) or **Vet Tools › Swap / Rotate Windows** rearranges the open windows:

| Open | Result |
|---|---|
| two MPR windows | they change sides together with their 2D series; each MPR sits over its own series again |
| three or more MPR windows | every MPR moves one place on, together with its series |
| no or one MPR, two 2D series | the two 2D windows change places |
| no or one MPR, three or more 2D series | every window moves one place to the right, the last one comes to the front: `[A][B][C]` → `[C][A][B]` |

Places are counted per display from left to right, then row by row from the top. The active
window stays active; window/level, crosshair and spine labels are not affected. Series spread
over several displays can move to another display. **⌘H no longer hides SekhVet;** "Hide
SekhVet" stays in the SekhVet menu without a shortcut, ⌥⌘H (Hide Others) is unchanged. To use a
different key: System Settings › Keyboard › Keyboard Shortcuts › App Shortcuts, menu title
"Swap / Rotate Windows (MPR with their 2D series, else 2D series)".

### 5.18 Import from other databases (Preferences › Database › Import from Other Databases… or Vet Tools › Import)

For switching from Horos, OsiriX, HorliX or Miele-LXIV: the studies of another database are
copied into the SekhVet database. In the database toolbar the button is called **Import
Databases** (Horos: "Migration Assistant").

- **Found automatically:** every folder in `~/Documents` that contains a `DATABASE.noindex`
  (e.g. "OsiriX Data", "Horos Data") and the custom database locations from the OsiriX and
  Horos settings. For a database elsewhere (external disk) use **Choose Folder…**.
- **Import** copies all images of the selected database; progress is shown in the Activity
  window and you can keep working. The **source is only read**, never changed.
- Images already in SekhVet are recognised (SOPInstanceUID) and **not duplicated** — importing
  the same database again only adds what is new.
- ROIs stored as DICOM (SR) in the database come along. Albums and reports are **not**
  imported; settings have their own dialog (5.27).
- On the first start after a foreign database is found, SekhVet points this out once.
- Why "SekhVet Data" and not "Horos Data": SekhVet is an independent fork; its own data folder
  leaves the Horos database untouched (and keeps the "Horos" trademark out of SekhVet).

*The idea comes from Hiroaki Inomata (PHORLIX) — many thanks for kindly agreeing to this
independent implementation.*

### 5.19 Searching by owner, animal and description

**Name** *(since 1.2.1)*. The search type **Patient Name** (the default) finds the first search word
at the start of **every** part of the name, no longer only at the start of the whole name. With names of the form "Owner^Animal" the owner's surname finds the study just like the
animal's name: "Bello" and "Muster" both find "Muster^Bello", "Mus" also finds "Anna Muster". Parts of
the name are separated by space, ^, comma, hyphen, / and full stop. Patient Name does not search in
the middle of a word ("max" does not find "Almaxo"); put a * in front for that ("*max"). Further words
may stand anywhere in the name, as before. The **all fields** search finds owner and animal as well;
from three characters on it also matches in the middle of a word there, as before. Queries to a PACS
still search by the start of the name.
**Display only this patient** (context menu of the database list) shows *since 1.2.1* only the studies
of this patient (name, patient ID and date of birth, as for the prior studies). Animals with a similar or swapped
name ("Bello^Max" for "Max^Bello") no longer appear. Typing something else into the search field
brings back the name search.

**Description.** In the database window the search type **Description** (formerly "Study Description") looks in
the study **and** the series description — "lat", "VD" or "thorax" find the study even when the
projection is only stored in the series. The **all fields** search (three characters or more)
includes the series as well. PACS queries still search at study level only.

### 5.20 Overlay: stacking series ("Overlay" button in the 2D viewer)

View native, contrast and bone kernel **of the same examination in the same window**: slice,
zoom and pan stay put while you switch, as if flipping between transparencies. CT and MR in
greyscale only, 2D viewer only; the series need the same frame of reference (otherwise a
message, no overlay). At most four series; every added series is resampled onto the grid of the
series in the window (trilinear, about 0.4 GB of memory per CT series).

- **"Overlay" button** in the viewer toolbar (next to "Swap") finds the matching series by
  itself: same modality, at least ten images, no localizer, same region, for MR the same plane.
  Only series covering at least half of the slices of the series in the window are suggested.
  Order per kernel (soft tissue, bone, lung): Native · Arterial · Venous · Contrast · Delayed,
  e.g. "Native · Arterial · Venous" or "Native · Contrast · Native bone · Contrast bone". Series
  named "KM", "contrast", "post", "T1+C" … and *since 1.1* "arterial", "venous", "portal",
  "delayed" (also the German words) count as contrast; without such a word the DICOM field
  *Contrast/Bolus Agent* decides. "pre KM", "vor KM", "ohne KM", "without / non contrast",
  "plain" count as native. Afterwards the toolbar shows **chips**, one per series, **▾** (selection) and
  **✕** (end).
- **If the button finds nothing**, it stays pressed and waits: the next series you drag from the
  series bar onto the image is overlaid (a message says so; a second click switches the button
  off again).
- **Dragging a series onto the image** no longer asks: overlay off → the series is shown as in
  Horos; overlay on → the series is added; if it is already in the overlay → it is just shown.
  *Since 1.1.4:* if the series does not fit the overlay (other study or modality, four series
  already, other frame of reference), SekhVet ends the overlay and shows the dragged series — no
  message, no need to close the window. Measurements stay saved on the base series; an open MPR or
  3D window of this series is closed. Clicking a thumbnail always shows the series normally and
  ends the overlay.
- **▾ selection** *(redesigned in 1.1, selection window new in 1.2)*: a click on **▾** opens a
  small window that **stays open** while you tick and untick several series; every change applies
  at once, a click outside closes it. At the top there is a **one-click button** per kernel,
  e.g. "Soft tissue: Native · Arterial · Venous" — it shows exactly these series. Below are all
  series of the examination, grouped as **Soft tissue / Bone / Lung**, with a checkbox each. The
  series you started from carries "(base series)". It can be unticked too *(new in 1.2)*: it then
  leaves the chips and the switching but stays the base series (its grid applies to all series,
  measurements are saved with it) and keeps one of the four places. A one-click button without
  the base series hides it as well. One series always stays visible; to end the overlay, click
  **✕**. Hiding the base series is not remembered. A series that covers
  only part of it shows "· covers 37 %". Deselected series get no chip and are skipped (they stay
  loaded). If four series are already loaded, ticking another one rebuilds the overlay without
  the deselected ones. For CT SekhVet remembers the deselected **kind** (e.g. "Contrast bone")
  and does not load it at all for the next overlay; it can be ticked again in the selection window.
  Deselecting a series that covers only part is not remembered.
- **Series without images at this position** *(new in 1.1)*: if the visible series does not
  reach the current slice (e.g. a contrast thorax next to a native whole-body CT), the image shows
  "Contrast: no images at this level" at the top instead of an empty grey area.
- **Keys:** `<` next series, `y` previous (adjustable in Vet Tools › Display, row "Overlay").
  They only work while an overlay is running and the image has the focus. In Horos `y` is the
  crosshair tool of the orthogonal MPR; during an overlay it switches the series.
- **Window/level per series** is remembered: the bone series stays in the bone window, the soft
  tissue series in the soft tissue window, also in the MPR.
- **Measurements are shared:** a length or an oval sits in all series of the overlay at the same
  place; it is stored with the series you started the overlay from only. Earlier measurements of
  the other series are hidden meanwhile (chip "(n hidden)") and stay stored.
- **Area ROIs (oval, rectangle, polygon, pencil):** mean and SD apply to the series currently
  shown. In addition there is the line **"Native 42 · Contrast 168 · Δ +126 HU"** (only between
  series of the same kernel; for MR the enhancement in percent). With several phases each phase
  gets its own Δ against native: **"Native 42 · Arterial 180 (+138) · Venous 150 (+108) HU"**. In the MPR the oval also
  recalculates per series; the Δ line is not available there.
- **Overlay in the MPR:** the MPR toolbar has the same **Overlay** button with chips, **▾** and
  **✕**. An MPR opened from the overlay window contains all series; `<`, `y` and the chips switch
  MPR and 2D together. If you start the overlay in the MPR, add a series via **▾** or end it with
  **✕**, SekhVet briefly closes the MPR, changes the overlay in the 2D window and reopens the MPR
  in the same place: same planes, same zoom, same window position, same visible series. Depending
  on the series this takes a few seconds. **It is quicker to start the overlay in the 2D window
  and open the MPR afterwards.** A minimised MPR or an open volume rendering of the same series
  still blocks it (message).
- During an overlay Revert, LUT, SUV and DICOM overlays are not available ("post processed"), the
  4D slider and Play are greyed out. A reference series with mixed image sizes or non-parallel
  slices is refused.
- Limits: at most four series at a time; the phase comes from the series name or the field
  *Contrast/Bolus Agent* only, not from bolus tracking or time stamps.

### 5.21 Magnifier (measuring magnifier and free magnifier)

- **Measuring magnifier:** while dragging a **length measurement** (also when dragging an end
  point afterwards) a magnified view appears in the corner farthest from the pointer; the corner
  stays fixed during the measurement. Length only, not oval & co. Can be switched off under
  Vet Tools › Display › Measurements, checkbox "Magnified view in a corner while measuring".
  With **length with two clicks** (5.14) it shows from the first to the second click.
- **Free magnifier:** hold **Shift**; the view follows next to the pointer and the real pointer
  stays visible in the image. Also works with a measurement tool active, unless the pointer is
  on a measurement.
- **Zoom** with `+`/`−`, `→`/`←` or the scroll wheel (1.5× to 12×, default 3×); **size** with
  `↑`/`↓` or the popup "Magnifier size (of the shorter side)", 25–75 %, default 55 %.
- Works in the 2D viewer and in the MPR views (there without the crosshair inside the magnifier).

### 5.22 Fusion and subtraction (Horos feature, repaired in SekhVet)

When you drag the image of one viewer onto another, Horos offers **Subtraction** and
**Multiply**. SekhVet combines each target slice with the mask slice **at the same location**
(same frame of reference or the same examination), no longer with the slice of the same number;
target slices outside the mask are blanked. No window sync is needed and the window order does
not matter. **Ctrl** while choosing combines image by image by number, **Option** gives the
absolute difference. If both series come from examinations without shared coordinates, slices
are matched by number if the counts are equal, otherwise proportionally.

### 5.23 Free rotation ("Rotate" tool)

With the **Rotate** tool (also ⌘⌥-drag) the image follows the mouse around the centre of the
view. Close to the centre the rotation is damped so that small mouse movements give small
angles; further out the image turns exactly with the mouse. Works in the 2D viewer, the 3D MPR
and the curved MPR; in the MPR every view turns around its own centre. A double-click with the
tool turns by 90° (with Shift) or 180° (with Option); the arrow keys turn in 3° steps.

### 5.24 Measurement navigator ("Measurements" button in the 2D viewer) *(new in build 167)*

As soon as a series has measurements (ROIs), a bar at the bottom of the image shows one
thumbnail per image with a measurement — window level, rotation and flip as in the viewer, the
measurements in their colour. Below each is the image number (as in the image corner) and, with
several measurements, their count; the tooltip lists their names. The image on screen has a
yellow frame.

- **Click** a thumbnail to go to that image; synchronised viewers follow as when scrolling.
- The **trash can** at the right of the bar (or the toolbar button **Delete All**) deletes all
  measurements of the series after asking (the toolbar button those of the viewer clicked last; the
  question names the series); locked ones stay, **⌘Z** brings everything back (same
  as Horos' ROI › Delete All ROIs).
- **x** at the left hides the navigator. To show it again: toolbar button **Measurements** or
  Vet Tools › Display, checkbox **Measurement navigator: thumbnails of the images with
  measurements** (on by default).

The bar lies over the image; the image does not move. Up to 400 images with measurements are
shown; when there are more than fit, the bar scrolls sideways.

### 5.25 Study databases (File › New Database Folder…) *(new in build 175)*

A study or case collection can have its own database, e.g. on an external SSD — the working
database stays free of it.

- **Create:** File › **New Database Folder…**, choose a folder (e.g. `/Volumes/SSD/Study-CT`).
  SekhVet creates `SekhVet Data` in it; the database appears on the left under **Sources**.
- **Switch:** click its entry under Sources; the window title names the database shown.
- **Fill:** with the study database shown, drag files/folders into the window or use File › Import.
  To keep the images on the SSD, leave copying into the database folder on (Preferences ›
  Database). Vet Tools › Import › Import Image / PDF as DICOM also writes into the database shown.
- **Eject** *(new in build 179)*: study databases on an external disk have a ⏏ on the right under
  Sources. A click shows the main database again, closes its viewers, lets go of the study database
  and ejects the disk — no need to quit SekhVet. While an import into the disk is running, SekhVet
  says so and does not eject. If the disk is not connected, clicking the entry says exactly that.
- **Reopen:** File › **Open Database Folder…**; an SSD with `SekhVet Data` at its top level appears
  under Sources by itself when plugged in.
- **Incoming stays in the main database:** everything from a PACS (DICOM listener,
  query/retrieve, DICOMweb including auto-retrieve) always goes to the main database, also while a
  study database is shown. Switch: Preferences › Listener, **Incoming and shared files are always
  linked to the default database** (on by default since build 175).

- **Red entry under Sources:** the disk is not connected — not broken. After plugging it in the
  entry is normal again.
- **Remove an entry:** Preferences › Locations, box "Local – SekhVet Databases files / folder",
  select the row, **⌫**. This only removes the reference; the data stay on the disk and can be
  added again via "Add a local path".
- **Rename an entry:** in the same list double-click the **Description** column — **not "Local
  Path"**. If you overwrite the path, the database is no longer found; then set the path back to
  the real folder.
- **Where measurements go:** measurements (ROIs), reports and 3D states are stored in the
  database the study was opened from. Measuring studies on the external disk writes to that disk —
  so include it in your backup.
- **Which disk:** in a test with about 31,600 images the import took 3 minutes onto an external
  SSD (APFS), 16 minutes onto a USB stick (APFS) and about 2 hours onto a USB hard disk (exFAT). For
  working databases use an SSD with APFS; no network drive, no sync folder.

Do not put a database into a Dropbox/iCloud folder: syncing does not go together with a running
database.

**In one step from a folder** *(new in build 176)*: Vet Tools › **New Study Database from
Folder…** — first choose the folder with the studies (it is only read), then place and name of the
study database (e.g. on the external disk). SekhVet creates the database, shows it under Sources,
copies every image into it once (duplicate images in the source only once) and at the end checks
each image of the source by its SOPInstanceUID. The result ("COMPLETE" or the list of missing
images) appears in a message and in the report `Import report <date>.txt` next to the database.
Run again into the same folder, it only adds what is missing.
On external disks the database runs in WAL mode (build 177, much faster indexing). Images are copied
without extended attributes (e.g. from Dropbox) (build 178). Since build 178 the activity list shows
the time left, a notification comes at the end and the result appears on the database window
without halting SekhVet; the report sums up duplicate images per pair of folders.
Note: on exFAT macOS puts a hidden `._` file next to every new file — for study databases an
APFS-formatted disk is faster and, thanks to its journal, more robust.

**The Mac stays awake:** while SekhVet imports files or copies studies into another database, the
Mac does not go to sleep (the display may turn off). A closed Mac laptop only stays awake with an
external display and power.

### 5.26 Back up, export and share vet settings across a practice (Vet Tools › Vet Settings) *(new in 1.1)*

So that an update does not lose your setup and several computers of a practice are set up alike.
The settings come in groups you tick one by one: **Opening protocols**, **Hanging protocols &
orientation**, **Window rules & WL/WW presets**, **Display & annotations**, **Overlay & keys**,
**Measurement tools**, **Network targets** (DICOM and DICOMweb nodes) and *(new in 1.2)* **Practices &
report sending** (practices with keywords, mail address, template name and folder, plus the sending
settings; your own base folder and the template files themselves stay on the computer). Network targets
and practices must be ticked on purpose when settings are taken over.

**Never included:** passwords (they stay in the keychain), routing rules, the DICOM listener, Bonjour,
database sharing, the web portal, plugins, database locations, screen areas and window positions.
Unknown entries in a file are dropped.

- **Backup:** on the first start of every new SekhVet version and before every take-over SekhVet backs
  up all groups (`~/Library/Application Support/SekhVet/Settings Backups`, the newest 20 stay).
  **Restore Settings Backup…** brings an earlier state back.
- **Export / Import:** **Export Vet Settings…** writes the ticked groups to a file (`.sekhvet-settings`),
  e.g. for a new Mac. **Import Vet Settings…** shows per group what would change ("3 → 9 entries, new:
  CT spine …"). Every ticked group replaces your own one as a whole.
- **Practice settings folder:** under **Practice Settings Folder…** every computer chooses a shared
  folder once, e.g. on the practice's NAS. Whoever may change the practice settings needs write access
  there — the folder decides, not SekhVet. **Publish Practice Settings…** puts the ticked groups of this
  computer there (the previous version is kept next to it). The other computers look at start and
  whenever SekhVet comes to the front, show the changes and ask **Apply / Later / Reject**. By default
  they always ask; "apply without asking" can be switched on per computer (never for network targets or practices).
  No network port is opened and no service is announced.
- **New defaults on updates:** if a new version brings new built-in settings for a group you have
  changed yourself, SekhVet asks once: **Replace / Not Now / View…**. Replacing makes a backup first.
- Some changes (hanging protocols, keys, toolbars) take full effect after SekhVet is restarted.

**Clinic profile — set up every Mac of a clinic alike** *(new in 1.2)*

For clinics with many Macs and several users per Mac. A clinic profile is a **signed** settings file
an administrator installs once per Mac; after that SekhVet takes over every newer version **by itself
at start**, for every user, without asking — network targets and practices included, because the
signature shows the profile comes from the clinic.

- **Making a profile:** on a Mac that is set up, **Export Vet Settings…**, then sign it with the script
  `SekhVet/klinik/sekhvet-klinikprofil.py` from the source code: `schluessel` (once per clinic; the
  private key stays with the person in charge and never goes onto a clinic Mac), `signieren --revision N`
  (every new version needs a higher revision), `paket` (installer package with the profile, the public
  key, optionally the source address and SekhVet itself).
- **Installing:** the package puts everything into `/Library/Application Support/SekhVet/Clinic`.
  SekhVet trusts the folder only when it belongs to root and nobody else can write to it.
  For many Macs the simplest way is remote: `sudo installer -pkg <package>.pkg -target /` via ssh,
  Apple Remote Desktop or MDM. A package without an installer signature ("Developer ID Installer")
  is blocked by macOS on double-click after a download; `installer` has no such block.
- **Source address (optional):** a path (e.g. the NAS) or an `http(s)` address (e.g. on the Orthanc).
  At start SekhVet reads it in the background (2 s time-out) and takes over a newer valid revision.
  Address and key are only in the installed package; a profile cannot change them. If the server cannot
  be reached or the signature does not match, everything stays as it is — the start is never held up.
- **Managed entries:** nodes and practices from the profile replace entries of the same name; the users'
  own entries stay. If an entry the profile managed before is missing in a new revision, it is removed.
  The other groups in the profile replace your own group as a whole. After each take-over SekhVet shows
  what changed; a backup is made first.
- **Never in a profile:** the same list as above — no password, no listener, no AE title (it comes from
  the computer name), no network services, no plugins. Whoever retrieves from a PACS by C-MOVE or C-GET
  therefore switches the listener on in each user account (section 3); DICOMweb (5.12) does not need it.
- **Update check:** the package can switch it off (`--update-check off`) when the clinic updates its
  Macs itself.
- **Vet Tools › Vet Settings › Clinic Profile…** shows clinic, source, revision and the result of the
  last check; **Check Now** checks at once.

### 5.27 Import settings from Horos / OsiriX (File › Import or Vet Tools › Import) *(new in 1.1.2)*

For switching on a Mac where Horos or OsiriX is already set up: the dialog
**Import Settings from Horos / OsiriX…** reads their settings and adds them to SekhVet. At the
first start it opens by itself when SekhVet has no DICOM node of its own yet, a source is
found and no clinic profile (5.26) is installed; later it is always available via **File › Import** or **Vet Tools › Import**.

- **Sources:** Horos (`org.horosproject.horos`, older builds `com.horosproject.horos`), OsiriX and
  OsiriX Lite. Several hits are listed under **Source**, the most recently changed one first.
- **Groups** (all checked by default): DICOM nodes · listener (AE title, port) · hotkeys ·
  window / CLUT / opacity presets · display (ROI colours, annotations, hanging protocols, default
  tool) · query/retrieve settings · report templates. The database location and "Horos Data" are
  never changed; studies are copied by 5.18.
- **Report templates**: the Pages and Word templates (`PAGES TEMPLATES`, `WORD TEMPLATES`), the HTML
  templates (`HTML_TEMPLATES`) and `ReportTemplate.rtf/.odt` are copied from the data folder of the
  source ("Horos Data" / "OsiriX Data", also at its own database location) into the SekhVet data
  folder. A Pages or Word template with the same name but other content is added beside it as
  "<name> (from Horos)", so nothing is lost; HTML and RTF/ODT templates have fixed names and are
  only replaced with **Overwrite** (the previous ones go to the backup folder). The templates then
  appear at the **Report** button of the database when Pages or Word is the report type. Reports
  already written for existing studies are not part of this.
- **Add, do not replace:** whatever you have already set in SekhVet stays. Only what is missing
  is filled in; lists are merged (nodes equal by AE + address + port, keys per function, presets
  per name). The checkbox **Overwrite existing SekhVet settings** (off by default) turns this
  around.
- **DICOM nodes:** every node of the source is contacted in the background (TCP, 3 s, then
  C-ECHO) and the result appears in the **Check** column: *echo OK*, *port open, echo rejected*
  or *no answer*. Dead nodes stay checked; you can uncheck them.
- **Listener — the question that decides whether both can run side by side:**
  - **New AE title and port:** SekhVet gets its own AE title (suggested: the Horos title plus
    "SV", at most 16 characters) and its own port (suggested: Horos port + 1). Horos or OsiriX can
    keep running. **Your PACS does not know the new AE title:** register this Mac with the new
    title and port there as a second destination, otherwise retrieve (C-MOVE) fails although the
    query works.
  - **Same as the source:** AE title and port are taken 1:1 from Horos/OsiriX, the PACS needs no
    change — but Horos/OsiriX and SekhVet must **never run at the same time**; the second one
    cannot open the port.
  - This answer takes precedence over the add-only rule. **The listener values take effect only
    after SekhVet is restarted:** the message after the import offers "Quit and reopen SekhVet"
    (SekhVet opens again by itself); with "Later" the old port stays open until you quit SekhVet.
    Check: Preferences › Listener. If Horos has no AE title of its own (it then uses the computer
    name), SekhVet takes the computer name as well with "Same as the source".
- **Backup:** before writing, SekhVet saves its previous settings as
  `~/Library/Application Support/SekhVet/prefs-vor-import-<date>.plist`; the path is shown in the
  message after the import. To go back, quit SekhVet and run
  `defaults import vet.kappa1.sekhvet.horos <file>` in Terminal. If the backup cannot be written,
  nothing is imported.
- Without a source the dialog says "Nothing to take over". The first-start dialog appears once;
  via the menu it is always available.

### 5.28 Archive studies to ZIP (File › Archive Studies to ZIP… or Vet Tools) *(new in 1.1.3)*

For old cases that should leave the computer: every study becomes **one ZIP file** on a disk of
your choice, sorted into one folder per year, named `YYYY-MM-DD_<patient>_<ID>_<modality>_<study>.zip`.
Inside, every series is a folder `S001_<series>` with `IM00001.dcm` … The ZIPs can be read into
SekhVet, Horos or OsiriX again at any time (unpack, drag the folder into the database window).

- **Source:** *This SekhVet database*, while SekhVet keeps running, or *Other database folder* —
  "Horos Data" or "OsiriX Data", **only read** (a copy of `Database.sql` is read, nothing is written
  there and nothing is ever deleted there).
- **Studies:** *All*, *Examined more than 1 / 2 / 5 years ago*, or *Examined from … to …* (by the
  date of the examination). *Only the studies selected in the database* takes exactly the studies selected in the database
  window (Cmd-click for several); the dates then do not apply and are greyed out, and the number of
  selected studies is shown after the checkbox.
- **Target:** a folder, usually on an external disk. It must be **exFAT or APFS**; on FAT32 a study
  above 4 GB cannot be written (shown in red when you choose the folder). *One folder per year* is
  on by default; *Compress* makes smaller ZIPs but takes longer.
- **Count** shows the number of studies, files and GB and the first file names, without writing.
  **Export…** asks once more with the free space of the target.
- Every ZIP is written as `.part`, then **read back completely** (number of entries and every
  checksum) and only then gets its name. `export_protokoll.csv` (opens in Excel/Numbers) has one line
  per study: *ok*, *unvollstaendig* (images that the database knows but that are gone from the
  disk; they are listed in `fehlende_dateien.txt`) or *fehler*.
- **Continue later:** a second run skips everything already exported and continues where the first
  one stopped (Stop, disk removed, power gone); leftover `.part` files are removed. The format is the
  same as that of the separate script `horos_export.py`, so both can continue the same archive.
- **Then delete from SekhVet** (off by default, only for this SekhVet database): after the run
  SekhVet asks *"Delete n exported studies (x GB)?"*. Only studies with status *ok* whose ZIP was
  read back completely are offered; just before deleting, the number of images is compared once
  more (a study that got new images meanwhile stays). Deletion is the normal SekhVet deletion
  (locked studies stay; albums and linked files ask as usual). Deleted studies are listed in
  `geloescht_protokoll.txt` next to the protocol. If nothing can be deleted, the window says so
  (*"Nothing deleted …"*).
- **Empty entries:** studies whose images were only **linked** at import (not copied into the
  database) lose their images when the original folder (e.g. in Downloads) is deleted; they stay in
  the list. The export then reports *"the images were only linked from … and are no longer there"*.
  With *Then delete from SekhVet* checked, SekhVet also asks *"Remove n empty entries?"* — only for
  studies with not a single file left, checked again right before removing. No images are lost, but
  the entry's comments and report links go too. The entries are listed as *leer* in
  `geloescht_protokoll.txt`.
- The window can be closed while the export runs; the Mac does not go to sleep during the run.

### 5.29 Anonymize (toolbar button "Anonymize" or context menu) *(new in 1.1.3)*

In Horos, "Anonymize" only replaced the fields ticked in the dialog. Everything else stayed in the
file: practice name and address, station name and serial number, the birth date (if not ticked),
the device's original UIDs, all private tags and anything inside sequences. The export folder even
carried the real patient ID in its name.

After the dialog's fields, SekhVet **always** applies a fixed profile following DICOM PS3.15
Annex E, when saving to a folder, for *Add* and *Replace*, and when burning a disc:

- **Removed:** institution, address, department, station name, serial numbers and device IDs,
  physicians and operators, owner (*Responsible Person/Organization*), other patient IDs and
  names, comments, request and scheduling data, overlays, header icons, the content of SR
  documents (e.g. the dose report) and **all private tags** (e.g. Siemens CSA).
- **Emptied:** name, ID, birth date, accession number, study ID, referring physician, unless the
  dialog sets a value. What the dialog says wins.
- **New UIDs:** all UIDs (study, series, image, frame of reference, references). The same original
  UID always gives the same new UID on this computer, so series stay together, localizer
  references and MPR keep working, also across several exports. Without this computer's key the
  new UIDs cannot be traced back.
- **Kept:** sex, age, weight, species, breed, neutered status, examination dates (unless replaced
  in the dialog), manufacturer, model, software version, all acquisition parameters. Study and
  series description and protocol name stay too, with any words from the patient name, ID and
  owner name cut out.
- The files carry *Patient Identity Removed = YES* and the method. Folders are named after the ID
  from the dialog, otherwise "Anonymized".
- **Burned-in text:** the profile only changes the header. For images that may show the name in
  the pixels (dose screen "Patient Protocol", screenshots, ultrasound, photos) a notice with the
  series names appears at the end. Look at those images before passing them on, or leave them out.
- Keep private tags (special cases only, off by default):
  `defaults write vet.kappa1.sekhvet.horos SekhmetAnonymizeKeepPrivateTags -bool YES`.

### 5.30 Send and file reports (toolbar button "Send Report", context menu or Vet Tools) *(new in 1.2)*

For everyone who writes reports with the templates of the **Report** button (Pages, Word, RTF): one click
turns the report of the selected study into a PDF, files it in the folder of the referring practice and
opens a ready mail to the practice. Nothing is ever sent automatically.

- **Set up practices:** Vet Tools › *Report Sending Settings…* (or *Settings…* in the dialog). Per
  practice: name, **match words** (separated by `;`, e.g. practice name and vet's name), addresses (*To*,
  *Cc*), an own folder and several **texts** (title, subject, text), one of them the default (*Use as
  Default*). A new practice starts with a copy of the general texts.
- **General:** a folder in which every practice gets its subfolder (unless it has its own), the pattern
  for subfolders (default `«year»`) and file names (default `«name» «studyDate» Report`), which boxes are
  ticked by default and whether sending is noted in a comment field of the study. Placeholders for
  folders and file names: `«name» «patientID» «studyDate» «year» «month» «practice» «today» «modality»
  «accession»`. Mail texts know the placeholders of the report templates (`«name»`, `«date»`,
  `«referringPhysician»`, `«DICOM_FIELD:…»` …) and `«practice»`.
- **Which practice?** SekhVet compares the match words with *Referring Physician* and *Institution* of
  the study. It pre-selects only what is unambiguous: exactly one practice matches, or you chose one for
  the same referrer before and ticked *Remember this practice*. If several or none match, you choose — a
  report to the wrong practice is the mistake that must not happen. The box never ticks itself: a
  practice chosen by hand counts for this report only, unless you tick it.
- **In the dialog** address, subject and text are filled in and can be changed. Boxes: *File the report
  as PDF*, *File a copy of the report document* (the Pages/Word file is **copied**, the study keeps its
  report), *Add the PDF to the study as a DICOM series*. **File Only** only files, **File and Open Mail**
  files and opens the mail.
- **One practice, several addresses** (two sites that are billed together, say): put several addresses
  in *To*, separated by `;`. The dialog then shows one box per address under *To*; the mail goes only to
  the ticked ones. Ticked are the addresses you sent to last time for this institution; the first time,
  the address whose name matches the study's *Institution* (orange: please check), otherwise all.
  The *To* field still counts and can be changed by hand; the boxes follow it.
- **Same name already there:** nothing is overwritten, the new file is called `…_2.pdf`, `…_3.pdf`.
- **Disk not connected** (NAS, external disk): SekhVet says so and creates nothing.
- **Mail program:** by default the default mail program of the Mac; another one is chosen in *Report
  Sending Settings* › *General* › **Mail program** (e.g. Proton Mail only for reports, without changing the
  Mac). The dialog shows at the bottom which program is used. **Apple Mail** and **Microsoft Outlook** (classic) get addresses, subject, text and the
  PDF attached. Any other program (e.g. Proton Mail, Spark, Gmail in the browser) cannot take an
  attachment from another app: it opens with address, subject and text, and next to it the small window
  **Report PDF** appears in the upper right corner, floating above all programs. Drag the PDF from it into
  the draft — the window then closes by itself (or *Close*; *Show in Finder* shows the file). The PDF is on
  the clipboard as well. When Mail or Outlook cannot make the draft (not allowed, not answering), the
  same way follows: the mail opens with address, subject and text, and the PDF waits in that window.
- **First use:** macOS asks whether SekhVet may control Pages or Mail — *OK*. If the report is open in
  Pages with unsaved changes, SekhVet first asks you to press Cmd-S (else PDF and copy would differ).
- **Note:** every filing and every prepared mail is logged
  (`~/Library/Application Support/SekhVet/Report Sending/log.plist`); next time the dialog shows "Already
  done for this study …". By default SekhVet also writes "Report sent <date> <practice>" into the field
  *Comment 4* of the study (can be shown as a column) — only if it is empty or already holds such a note,
  your own text is never overwritten.
- The practice list stays on this Mac; it is not part of the Vet Settings export.
- RTF reports (TextEdit) are turned into PDF by SekhVet itself; so are Word and ODT reports when Word or
  LibreOffice is missing, then with a plain layout.

### 5.31 Report templates in Pages: patient data filled in *(new in 1.2)*

The **Report** button makes the report from a Pages template (folder `PAGES TEMPLATES` in the SekhVet data
folder, chosen at the button). Since 1.2 SekhVet fills **templates of today's Pages**: Pages opens
the copy, SekhVet replaces the placeholders and saves. A value takes the font and colour of its
placeholder — the way the placeholder looks in the template is the way the value looks in the report. The
template itself stays unchanged (Horos used to replace such a template with its built-in "Horos Basic
Report" on first use).

- **Placeholders** are written in `«…»` (easiest: copy « » from this table):

  | Placeholder (English / German) | Content, e.g. |
  |---|---|
  | `«PatientLine»` / `«Patient»` | Huber «Minka», BKH, mk., 6M, 4,2 kg |
  | `«Owner»` `«Animal»` `«Breed»` `«Species»` | Huber · Minka · BKH · Katze |
  | `«Sex»` `«Age»` `«Weight»` `«BirthDate»` | mk. · 6M · 4,2 kg · 12.05.2026 |
  | `«StudyDate»` / `«Untersuchungsdatum»` | 12.11.2026 |
  | `«StudyDateAndPlace»` / `«Untersuchungszeitpunkt»` | 12.11.2026 (Tierklinik Beispiel) |
  | `«Modality»` `«StudyDescription»` `«Examination»` | CT · Thorax · CT. Thorax |
  | `«Institution»` `«ReferringPhysician»` `«History»` | institution · Dr. Anna Muster · *Additional Patient History* |
  | `«PatientID»` `«Accession»` `«Today»` | |
  | `«Sequences»` / `«Sequenzen»` *(new in 1.2)* | MRI: Native and contrast-enhanced sequences: T2W sagittal and transverse, FLAIR dorsal, T1W transverse; contrast-enhanced sequences: T1W transverse, 3D SST1 dorsal |

  German names: `«Besitzer» «Tier» «Rasse» «Tierart» «Geschlecht» «Alter» «Gewicht» «Geburtsdatum»
  «Modalität» «Region» «Untersuchung» «Praxis» «Zuweiser» «Anamnese» «Heute»`. The placeholders of the
  Horos templates still work (`«name»`, `«patientID»`, `«date»`, `«DICOM_FIELD:0010,2297»` …). Sex,
  age and weight use the German short forms of the reports (m./mk./w./wk., 6M = 6 months, 9J = 9 years).
- **Owner and animal** come from the DICOM patient name, mostly `Owner^Animal`
  ("Last,First" or "Last First" before the `^`, breed or species after it, a name in quotes is the call
  name), the owner otherwise from *Responsible Person* (0010,2297). Sex from *Patient's Sex* and *Sex
  Neutered*, age on the study day (under 2 years in months), weight from *Patient's Weight*.
- **What is missing drops out:** in `«PatientLine»` with its comma; a single placeholder without a value
  disappears, the rest is typed by hand. An unknown placeholder (typo) stays visible.
- **`«Sequences»`** lists the sequences of an MRI study from the series names: weighting in the usual
  notation (T2W, T1W, T2*, STIR, FLAIR, GE T2W, DWI, ADC; device names such as 3D SST1 or 3D HYCE are
  kept), followed by the planes (sagittal, transverse, dorsal) — only when the series name states them.
  The same sequence in several planes is listed once. Native and post-contrast sequences are separated
  (from the series name, e.g. "post KM", otherwise from the contrast agent field of the DICOM header).
  Localizers, subtractions and report objects do not count; an unknown name is kept without the site
  code instead of being left out. `«Sequenzen»` is the same list in German. For CT, radiography and
  ultrasound the placeholder stays empty and disappears. Please check it in the report — the list is
  as good as the series names on the scanner.
- **Study without description** *(new in 1.2)*: some devices (e.g. the Esaote MRI) write no study
  description; Horos then shows "Unnamed". That word never goes into the report — `«StudyDescription»` and
  `«Examination»` then take the region from the series and protocol names (e.g. "Brain Small Coil" →
  Kopf, "HWSBWS" → HWS-BWS, two regions "Kopf und HWS"). If none is recognisable, only the modality is
  written ("MRT"). An existing study description always wins.
- The **mail texts** of *Send Report* (5.30) know the same placeholders (without `«Sequences»`).
- The first time, macOS asks whether SekhVet may control Pages — *OK*. Without that permission SekhVet
  still makes the report, just without patient data, and says so.
- Templates in the old format (Pages '09) and Word/RTF/ODT go the old way.

**Template per practice** *(new in 1.2, optional)*: when referring practices have their own report
layout, each gets its template. Add a template by putting a `.pages` file into `PAGES TEMPLATES`; its
name may contain dots ("Dr. Muster Report"). Then choose **Report template** for the practice under
Vet Tools › **Report Sending Settings…** › *Practices*.

- A **new** report made with the **Report** button then uses the template of the study's practice,
  found as in *Send Report* (5.30): a match word fits only this practice, or the practice was remembered
  for the referrer when sending. It is remembered only when sending, so for a new referrer without a
  clear match word the practice template applies from the second report on.
- When no practice or more than one fits, the practice has no template, or its template was deleted,
  the default template is used as before. A template chosen in the menu of the **Report** button always
  wins.
- A report that already exists stays as it is — unless you choose **New from Template** when opening it
  (see below).
- Switch it off for all practices: *General* › **Report templates** ("A new report uses the template of
  the study's practice"), on by default — without a template in a practice nothing changes anyway.
- The templates of the report type chosen in the Horos preferences (Pages or Word) are offered.

**Set up a practice right from the study** *(new in 1.2)*: right-click a study › **Set Up Practice for
This Study…** opens a small window for the institution (or the referrer) of this study:

- **Name** and **Match words** are filled with the most distinctive word of the institution — "Muster
  Clinica Veterinaria" gives "Muster"; general words such as Clinica, clinic, practice, Ltd, AG do not
  count. A short word finds the clinic even when its name arrives spelled differently.
- Right below you see what the words find: "Matches 8 studies: Muster Clinica Veterinaria (8)." When a
  word also fits another practice, the line warns — such studies get no practice.
- When a practice with a similar name exists, **Add to practice** is preselected: only the match word is
  added instead of a duplicate practice.
- Fill in **To** (mail address) and **Report template** at the same time. **Add…** picks a Pages or Word
  document anywhere on the Mac; SekhVet puts a **copy** into the template folder of the open database,
  the original stays where it is.
- SekhVet checks the chosen template without Pages: "SekhVet fills in: «Heute» «Patient» …" — or, in
  orange, that it has **no placeholders**, so nothing can be filled in. **Copy Placeholders** puts the
  list on the clipboard; you paste them into the template in Pages yourself.

**Question when no practice is recognised:** when there are practices but none fits a study, SekhVet
asks for a **new** report (**Report** button, template per practice on) and for **Send Report**:
**Set Up…** (the window above), **Later** (go on as before, default template) or **Don't Ask Again**
for this institution. Without practices it never asks. Undo: *General* › **Ask Again**.

**Report exists, the practice has another template:** when a report was made from another template
than the practice has now, the **Report** button asks: **Open Report** (as before) or **New from
Template**. The old report is first copied to the folder `REPORTS REPLACED` next to `REPORTS` in the
data folder; it is replaced only when that copy is there and checked. Get it back with the Finder.
After **Open Report** SekhVet does not ask again for that report. Reports made before this feature never ask.

**When Pages does not take the fields**, SekhVet says why: if SekhVet may not control Pages, **Open
System Settings** goes straight to *Privacy & Security › Automation*; otherwise Pages did not report the
document in time — fill it in by hand. Either way the report is brought to the front in Pages. If Pages is not
running yet when you click **Report**, SekhVet starts it, waits until it is ready and tries up to three times — so the
first report of the day takes a second or two longer.

### 5.32 Billing codes and the monthly list (Excel / Numbers) *(new in 1.2)*

If you bill your reports, tick in the **Send Report** dialog (5.30) what is billed. At the end of the
month SekhVet turns that into a list per practice: which service how often, with patient and date. Only
**quantities** are counted, no prices.

- **Set up the codes:** *Report Sending Settings* › **Billing** — one code per line, as it should appear
  on the list (e.g. the categories of your price list: `MRI 1`, `CT 2`, `X-ray 1`). Examples are there
  out of the box (`X-ray`, `CT`, `MRI`, `Ultrasound`, `Second opinion`).
- **In the dialog**, below the filing boxes, the **Billing** table: tick a code, enter a **quantity** if
  needed (typing a number ticks the code). Several codes per study are fine. **Not billed** for cases
  that cost nothing — they appear on the list as "Not billed".
- **Suggestion:** SekhVet ticks what was chosen last time for the same practice and modality. Please
  check it — it is only a suggestion.
- **The report date decides the month:** a study counts in the month it was first filed or sent with a
  billing choice. When it is sent again later (addendum, correction), the dialog shows the codes recorded
  ("Recorded on …"); a change **corrects** the record and the month stays — nothing is billed twice. The
  list shows the correction in the column *Changed*.
- **Monthly list:** Vet Tools › **Monthly Billing (Excel / Numbers)…**, the button in the *Billing* tab
  or the **Billing** button of the database toolbar (sheet with coins; drag it in with *Customize Toolbar…*),
  choose the month, save — the file (`.xlsx`) opens in Excel or Numbers.
  - Sheet **Summary**: per practice every code with its quantity and the patients (report date), then
    *Not billed*, *No code recorded* and the number of studies.
  - Sheet **Details**: one row per study and code — report date, practice, patient (owner «animal»),
    patient ID, study date, modality, study, code, quantity, status, correction, study UID; with a filter
    in the header row.
- **Nothing gets lost:** a study filed or sent without a code is on the list as **No code recorded**. To
  never forget the code: tick **Require a code** in the *Billing* tab — then the dialog only goes on with
  a code or *Not billed*.
- **Switch off:** untick *Record billing codes* in the *Billing* tab — the table leaves the dialog.
- The records stay on this Mac (`~/Library/Application Support/SekhVet/Report Sending/billing.plist`, one
  per study); they are not part of the export of the vet settings and not in the Horos database. The list
  uses today's practice names, also when a practice was renamed in the meantime.

### 5.33 DICOM Export with your own file names (button "DICOM Export" or context menu) *(new in 1.2)*

The **DICOM Export** button in the database toolbar (right next to the Horos "Export" button) puts
the selected images as DICOM files into **one** folder, under names you choose. Right-click ›
*Export to DICOM File(s)* stays as in Horos (folder tree patient/study/series, files
`IM-0001-0001.dcm`, DICOMDIR).

1. Select one or more studies or series in the database. When the thumbnails have the focus (last
   clicked into), the images selected there are used.
2. Click **DICOM Export**. The dialog shows one row per series with a tick, all ticked. Untick a
   series to leave it out; *All* / *None* for all of them.
3. **File name**: filled in as "patient_date_region", e.g. `Muster Bello_2026-09-04_Thorax`. SekhVet finds the region
   as for the report templates (5.31), from the series or the study; without a recognisable region it is left out. When
   two series end up with the same name, the series number is added (`…_Thorax_3`).
   Double-click (the first row is ready right away) and type over it. The column *Becomes* shows
   the result:
   - Series with **one** image: the name is the file name, `Bello Thorax LL.dcm`.
   - Series with **several** images: `Name-0001.dcm`, `Name-0002.dcm` … in instance number order.
   - SekhVet adds ".dcm" itself. Characters that Mac or Windows do not accept in file names
     (`/ \ : * ? " < > |`) become "-".
4. **Folder**: *Choose…* picks the target folder. SekhVet remembers the last one (Desktop at first).
   All files go directly into it, no subfolders.
5. **Compression**: *As stored* = exact copy from the database (default), *Uncompressed* = for
   recipients with older software. Images stored compressed (JPEG, JPEG-LS, JPEG 2000, RLE) are decompressed,
   with the same pixel values as on screen. Anything that cannot be decompressed is named at the end.
6. **Pack into one ZIP** *(new in build 243)*: tick it and all files go flat into **one** ZIP file (packed losslessly);
   the name is filled in as "patient_date" and can be changed. When that ZIP exists, the new one is `…_2.zip`. SekhVet
   remembers whether the tick was set.
7. **Export**. The Finder then shows the files or the ZIP (tick *Show in Finder afterwards*).

**Never overwritten:** if a file of the same name is already in the folder (or the same name is
given twice), the new one gets `_2`, `_3` … At the end SekhVet lists the files renamed this way.
Nothing is deleted. *Cancel* during the export stops after the current file; what is already
copied stays.

Horos' internal series (ROI, report and window-state SR) are not listed. Export works from the
local database only.

### 5.34 Export teaching cases (button "Teaching Case" or context menu) *(new in 1.2)*

The **Teaching Case** button in the database toolbar (right of "DICOM Export") files a case as a teaching
case in a few clicks: **one ZIP file** with all images, the report and a short comment, sorted by
modality and region.

1. Select the study in the database. Several studies of **one** patient (e.g. head + cervical spine on
   MRI) become **one** case; studies of different patients are refused.
2. Click **Teaching Case**. The dialog shows patient, modality, date and number of images at the top.
3. **Category**: modality (Radiography, CT, MRI, Ultrasound) and region. SekhVet proposes both: the
   modality from the DICOM data, the region from study and series descriptions as for the report
   templates (5.31). Without a recognised region it shows "Choose…", and *Export* waits until a region
   is chosen.

   | Modality | Regions |
   |---|---|
   | Radiography | Thorax, Abdomen, Musculoskeletal, Head, Other |
   | CT | Neuro, Head, Thorax, Abdomen, Musculoskeletal, Other |
   | MRI | Neuro, Spine, Musculoskeletal, Other |
   | Ultrasound | Abdomen, Other |

4. **Species** / **Breed**: filled in as far as the DICOM data know them (the breed is mostly only in
   radiographs); otherwise pick from the list (Dog, Cat, Horse, Rabbit, Other) or type.
5. **Keywords**: separated by commas (`lung metastases, osteosarcoma`). While you type, SekhVet proposes
   earlier keywords.
6. **Comment**: a few sentences on the case (goes into the ZIP as `comments.txt`).
7. **Report**: when the study has a report (button "Report"), it is included, as PDF and as the
   original. Otherwise choose a PDF (or Pages/Word file) with **Add report PDF…**.
   **Attachments**: further PDFs for the case, e.g. a paper or the clinical history. Drag them from the
   Finder (or the desktop) into the list or choose them with **Add PDF…**; **Remove** takes selected
   ones out again. Only real PDFs are taken (SekhVet checks the content, not just the extension). Files
   with the same name get a number ("Paper 2.pdf").
8. **Folder**: the first time, choose your own teaching case folder, e.g. `TeachingCases/<name>` on the
   NAS. SekhVet makes the subfolders `<modality>/<region>` itself.
9. **Export**. The dialog closes when the ZIP is written **and checked**.

**What you get:** `TeachingCases/<name>/CT/Thorax/2026-11_CT-Thorax_Dog-Labrador_lung metastases.zip`
(month, category, animal, first keyword). Inside: `comments.txt`, `case.json`, `report/report.pdf`, the
attachments under `attachments/` and `DICOM/S001 <series>/IM0001.dcm …` (one subfolder per study when there are several). The same
`case.json` also sits next to the ZIP, so cases can be searched without opening every ZIP. The images
are packed **losslessly** and are **not anonymised**: the teaching case folder is your own collection.
The dialog says so at the bottom: share the folder only with authorised colleagues. Anonymise before
passing a case on to a course (Horos button *Anonymize*).

**Finding it in the database:** the study gets a note in **Comments 3**,
`TC: CT Thorax · Dog, Labrador · lung metastases`, and shows up in the album **Teaching Cases** (made
by SekhVet with the first export). The database search field finds the keywords. When Comments 3
already holds your own text, it stays (the album then does not show the study).

**Exporting again:** when the study already is a teaching case, SekhVet asks "Update it?" and fills
the dialog with the earlier entries. The earlier attachments are already in the list, so a paper can
be added later. The ZIP is replaced; when category or keyword change, it moves to the new folder.
When the case holds several studies and you selected only some of them, SekhVet asks first: **Take …
More Along** writes the case again with all its studies, **Only the Selected** keeps only your
selection. Studies of the case that are not in this database are named; they would drop out either way.

**Safety:** when an image file is missing, the NAS is not connected or there is not enough space,
nothing is filed and nothing is marked. No half-written ZIP files are left behind.

### 5.35 Browse and open teaching cases (Vet Tools › "Teaching Case Browser…") *(new in 1.2)*

The **Teaching Case Browser** lists all teaching cases in your own teaching case folder **and** in the
folders next to it, e.g. `Teaching Cases/Anna` and `Teaching Cases/Ben`, so you also see the
cases of the others. Open it with the **Case Browser** button in the database toolbar (mortarboard with a magnifier, right of
"Teaching Case"), **Vet Tools › Teaching Case Browser…** or a right click in the database. The SekhVet toolbar buttons
(DICOMweb, Send DICOMweb, DICOM Export, Teaching Case, Case Browser, Send Report, Billing) have colour symbols in the
style of the Horos buttons; the DICOMweb buttons carry a small globe.

1. The first time, click **Your Folder…** and choose **your own** folder (`Teaching Cases/<name>`), not
   the folder of all people. If you have exported a teaching case before (5.34), it is already set:
   export and browser share this setting. When the folder is on the NAS, SekhVet connects it by itself,
   also on the road through Tailscale.
2. The list shows study date, person, category, species/breed, keywords, patient and whether the case
   is already in this database (**In DB** ✓). **◐** means that an import of this case did not finish
   (disk full, SekhVet quit during the import); **Open in Database** then imports the rest. Click a
   column to sort.
3. **Search**: every word in the search field must appear, in category, species, breed, keywords,
   comment, patient, study description or the names of the attachments. Case and accents do not matter. Next to it, filter by
   person and modality.
4. The comment of the selected case is shown below; **Show in Finder** shows the ZIP file. When the case
   has attachments (column 📎), **Open Attachments** opens them in Preview. These are copies in
   `~/Library/Caches/SekhVet/`; the case on the NAS stays as it is. Attachments never become a series
   in the database.
5. **Open in Database** (or double click):
   - When the case is already in the database (your own cases always are), SekhVet selects the study there.
   - Otherwise the ZIP is unpacked and the images are imported. The study then gets the note `TC: …` in
     Comments 3 (album **Teaching Cases**) and, when it has no report yet, the report from the ZIP. The
     import runs in the background; the browser tells you when it is done.

An imported case is a normal study: remove it like any other study (delete in the database). The ZIP on
the NAS is not touched.

**Keyword catalogue and Bildpool** *(private test build)*: when the folder of all people (`Teaching Cases/`)
holds `katalog.json` and `bildpool-index.json`, the browser searches with the catalogue and also lists the
cases of the image pool (person **Bildpool**).
- A search word finds its term with all synonyms and abbreviations **and every term below it**: `Trauma`
  also finds "Fraktur, Tibia", `Meningeom` also "Meningiom". Species and modality are recognised: `Katze`
  means species cat (also Kt/Kz in the folder name), `Rö` means radiography. Below the search field the
  browser shows how the search was widened, e.g. "Trauma → trauma + fracture, luxation …".
- Next to the search field, filter by **person**, **species** (dog, cat, horse, farm animals, exotics, unknown)
  and **modality**. Each entry shows how many hits of the current search it has, e.g. "Cat (9)": just search
  `Osteosarkom` and then narrow it down.
- Short abbreviations count only as a whole word, some only in exactly that spelling (`HD` = hip
  dysplasia, `Hd` = dog).
- Cases where the term is only in the report or negated ("kein Ileus", "Ileus NEIN") come last, with a
  note in the column **Note**.
- Bildpool cases stay on the NAS. **Open in Database** imports a **copy** of the DICOM images (no `TC:`
  note); the Bildpool folder is only read. Cases without DICOM (JPG, presentations) are shown in the Finder.
- A script rebuilds the index over the whole pool. New folders appear only after that.

### 5.36 Typing text straight onto the image (⌘T or the Text tool) *(new in 1.2)*

You now write a text annotation straight onto the image, without the detour through a double-click and the ROI window:

- **⌘T** (Vet Tools › Add Text Annotation): the text appears where the mouse pointer rests on the image.
  If the pointer is not over an image, it goes to the centre of the front 2D viewer. If the pointer is beside the
  image (black border), the text moves to the image edge so that an export does not cut it off. The current tool
  does not change.
- **Text tool**, one click into the image: an entry field opens at once where you clicked.
- **Double-click on an existing text**: the field opens with the text selected. Typing replaces it.

Type into the field, then:

| Key / action | Effect |
|---|---|
| ↩ (or ⇥) | keep the text |
| Esc | cancel; a new text disappears again, an existing one stays as it was |
| Click elsewhere, mouse wheel | keep the text, the field closes |
| ↩ with an empty field | a new text disappears; an existing text that you emptied is deleted |

So no empty texts and no "Double-Click to edit" leftovers stay in the study. For every other ROI type a
double-click opens the ROI window as before.

**Font, style, size and colour** *(since 1.2.1)*. To the right of the entry field sits the **Aa**
button. It opens the small **Text Style** window next to it:

- **Colour:** eight swatches; **…** opens the macOS colour picker for any other colour.
- **Font:** Helvetica (default), Arial, Avenir, Menlo, Times.
- **B / I / U:** bold, italic, underline, in any combination.
- **Size:** 14 to 52 points in steps of two.

The field shows every change at once, and the cursor stays in the field: just keep typing and press ↩.
SekhVet remembers the choice, so the next text looks the same, also after a restart. For an existing
text (double-click) too, the choice applies to that text and to the next ones; **Esc** restores the old
style of that text, while the remembered choice for new texts stays. The style is saved with the study. The ROI window (ROI › ROI
Info…, ⌘I) still works.

**Arrows keep their colour** *(since 1.2.1)*. A new arrow gets the colour of the last one: recolour an
arrow in the ROI window and the next arrows come in that colour. The other measurements change their
colour as before.

**In the MPR as well.** Text tool click, double-click and ⌘T work the same in the three MPR views (⌘T: the
view under the mouse pointer; with the pointer elsewhere on the MPR window, the selected view). In the MPR the
double-click on a text needs an ROI tool (such as the Text tool); with another tool it zooms the view as before. An MPR text belongs to the plane it was written on: when the plane moves (mouse wheel,
cross lines), it disappears, as in Horos. The open field closes with it.

**In Horos ⌘T was "Tile 2D Viewer Windows".** Tiling the 2D windows now sits on **⌃⌘T** (Window menu).
⇧⌘T (3D windows) and ⌥⌘T (hidden toolbar buttons, 5.14) stay.

### 5.37 Screenshot with the measurement values ("Screenshot" button, ⌃⌘3 / ⌃⌘4) *(new in 1.2)*

**Screenshots now keep the measurement values.** Horos hid the numbers of the measurements while ⌘ and ⇧ were held.
Every macOS screenshot shortcut (⇧⌘3, ⇧⌘4, ⇧⌘5) starts with these two keys, so the picture showed only the line or
the circle, without the number. In SekhVet the values stay. If you want the old behaviour (hide the numbers for a moment
to see the image below them), switch it on under *Vet Tools › Display… › Measurements*: "Hide the measurement values
while Cmd-Shift is held (Horos)".

SekhVet's own screenshot is quicker. The picture comes from the viewer itself, not from the screen: measurement values
and annotations are always included, macOS does not ask for "Screen Recording" permission, and other windows on top do
not get in the way.

- **"Screenshot" button** in the toolbar of the 2D viewer and of the MPR (appears once by itself after "Export" in
  each). A click does what is chosen, by default **area**: a darkened frame appears over the image, drag the area with
  the mouse, releasing saves. **Esc** or a plain click cancels. While dragging, the size in pixels is shown at the frame.
  - **⌄ next to the button**: *Select Area…* (dashed rectangle) or *Whole Image* (viewfinder corners) = the whole picture
    of the view; with several tiles, all tiles. The choice takes a picture at once and **stays with the button**; the
    icon shows it. Same menu: *Screenshot Folder…*.
  - **In the MPR**, "whole image" takes all visible views as they are laid out in the window; the area is dragged over
    all views. The coloured slice lines and the measurements are included, the red frame of the active view is not.
- **Keyboard** (*Vet Tools* menu): **⌃⌘3** whole picture, **⌃⌘4** area, modelled on ⇧⌘3/⇧⌘4 of macOS, always fixed,
  whatever the button is set to. They act on the front viewer window, an MPR included. Other shortcuts
  are set under *System Settings › Keyboard › Keyboard Shortcuts › App Shortcuts*: application SekhVet, menu title
  exactly as in the menu ("Screenshot of the Image (with Measurements)" or "Screenshot of an Area…").
- **Saved as** PNG named `SekhVet Screenshot 2026-12-02 at 12.43.52.png`. Nothing is overwritten, a second picture in
  the same second is called `… (2).png`. "Screenshot saved: …" shows briefly at the bottom of the viewer.
- **Folder**: by default the screenshot folder of macOS (where ⇧⌘4 saves, otherwise the Desktop). Change it under
  *Vet Tools › Screenshot Folder…* or with ⌄ at the button (also right-click): *Choose Folder…* or back to *Use the macOS
  Screenshot Folder*.

The picture has the pixels of the screen (on a Retina display twice as many as points); the red frame of the active tile
is not included. For a picture in original resolution or as DICOM, Horos' "Export" button stays.

## 6. Behaviour that differs from Horos

| Topic | Horos | SekhVet |
|---|---|---|
| Orientation letters | A/P, S/I | Cr/Cd, D/V (switchable) |
| Hanging | rows/columns per modality | presets with orientation rules, keywords, DX rules, opening protocols |
| Making a window active | right-click/scroll wheel | left-click as well |
| Measurement text | Geneva 12 in ROI colour | Helvetica Bold 14, white with outline (adjustable, 5.14) |
| ROI values in the MPR | keep their value when the slice changes | recalculate with every new slice |
| Dragging a series onto the image | replaces the series | the same; during an overlay it is stacked, or replaces the overlay if it does not fit (5.20) |
| Key `y` | crosshair in the orthogonal MPR | the same; during an overlay previous series |
| Holding Shift | — | free magnifier, also with a measurement tool (5.21) |
| Rotate tool | jumps near the image centre | damped, follows the mouse (5.23) |
| Subtraction | slice of the same number | slice at the same location (5.22) |
| ⌥-click on Sync (2D, same study) | only from off: relative by image number; while Sync is on it switches off | couples with an offset in mm, also while Sync is on; button reads **Offset Sync** (5.10) |
| DICOM listener | on, port 11112 | off by default; enable under Preferences › Listener (section 3) |
| Appearance | follows system | Dark by default; light under Vet Tools › Display… › Appearance (5.14) |
| Selected study while the preview has the focus | pale grey | stays blue (section 4) |
| Database search by name | only at the start of the whole name | at the start of every part of the name: owner and animal (5.19) |
| Length measurement | drag | drag, optionally two clicks (5.14) |
| Propagate settings | re-enabled by protocols | stays off until you switch it on |
| Magnetic windows | on | off |
| Thick slab | MIP | Mean |
| Thin MPR slab, plane almost axis-aligned | black stripes possible | at least 4 samples per slab, no stripes |
| Exporting an MPR movie / DICOM screen capture | often only a strip or a centred square | whole view as set |
| Opening a series | slider with one tick per image (slow on large series) | no ticks, noticeably faster |
| Update check | hourly against the Horos server | optional, once a day against GitHub; notice only |
| Horos Cloud | plugin | removed |
| Data folder | Horos Data | SekhVet Data |
| Help menu | Horos help, forums | manual DE/EN as PDF, "Report a bug" |
| ⌘H | hides the program | swaps / rotates windows (5.17) |
| Text on the image | a click places "Double-Click to edit", a double-click opens the ROI window | click with the Text tool or ⌘T at the mouse, type at once, ↩ (5.36) |
| ⌘T | Tile 2D Viewer Windows | text on the image (5.36); Tile 2D sits on ⌃⌘T |
| Font and colour of a text | in the ROI window | **Aa** button next to the entry field: font, B/I/U, size, colour; remembered (5.36) |
| Colour of a new arrow | changes with every arrow | same as the last arrow (5.36) |
| Holding ⌘⇧ | hides the measurement values (also with ⇧⌘3/4/5) | values stay; old behaviour switchable, own screenshot ⌃⌘3/⌃⌘4 (5.37) |

All SekhVet windows open inside the viewer area. All SekhVet toolbar buttons can be moved or
removed via **Customize Toolbar**; new buttons appear once automatically, and stay away if you
remove them.

## 7. Status of 1.2.1, limitations and known restrictions

**New in 1.2.1, tested on few devices so far:**

- **Vet Tools menu in groups** (section 4): every entry compared automatically with 1.2, same action
  and same shortcut (December 2026).
- **Text style** and **arrow colour** (5.36), **length with two clicks** (5.14), **search by owner and
  animal** (5.19) and the **blue highlight** of the selected study (section 4): tested on one device
  (December 2026).
- **Lung window only for series named lung** (5.4): tested on test series, not yet in daily practice
  (December 2026).
- **Videos of the classes Video Photographic and Video Microscopic** (section 3): tested on one device
  with clips from Modalizer+ (December 2026).
- **Notice when the database folder is blocked** (section 3): tested with automated tests, not yet on
  a customer's device (December 2026).

**New in 1.2, tested on few devices so far:**

- **Send and file reports** (5.30) and **Pages templates with patient data** (5.31): tested on one
  device, including Proton Mail (November 2026).
- **Billing codes with the monthly list** (5.32): not yet tried in daily practice.
- **Teaching cases** (5.34, 5.35): tested on one device with a teaching case collection on a NAS
  (November 2026).
- **Clinic profile** (5.26): tested in a test installation on macOS 27 with two standard accounts and
  one administrator account, not yet in a clinic (December 2026).
- **DICOM videos over the network** and **C-GET with role selection** (section 3): tested in the lab
  against dcm4chee-arc-light 5.34.2 and Orthanc (December 2026).
- **Snapping at the screen edges** (5.10), **text straight onto the image** (5.36) and **screenshot with
  measurement values** (5.37): tested on one device (November/December 2026).

**New in 1.1.3, tested on few devices so far:**

- **Archive studies to ZIP** (5.28): tested on one device with an exFAT disk, with and without
  deleting afterwards, and against the separate script `horos_export.py` (November 2026).
- **Anonymize** (5.29), reworked after DICOM PS3.15 Annex E: checked on CT studies from Siemens
  (November 2026). Text burned into the pixels is not removed, see 5.29.
- **Don't use this screen** (5.14): tested on a clinic computer with several monitors and on a
  laptop (November 2026).
- **MPR sync with offset** (5.10, ⌥-click MPR-Sync): tested on one device (November 2026).
- **Tilted planes in a hanging protocol** (5.2), **equine toolbar pictures** and the **More**
  strip (5.14): tested on one device (November 2026).
- **Report templates** in the settings import (5.27) and the simpler **image import** (5.13):
  tested on one device (October/November 2026).

**New in 1.1.2, tested on few devices so far:**

- **Import settings from Horos / OsiriX** (5.27): tested on one clinic computer with Horos 4
  (three DICOM nodes, 41 hotkeys) and on a freshly installed SekhVet (October 2026). The database
  import (5.18) now also finds Horos installations that keep their settings under
  `org.horosproject.horos` (Horos 3 and 4).
- **Double MPR: view sizes in sync** (5.10, Vet Tools › Display, off by default): tested on one
  device (October 2026).
- **MPR improvements** (5.11): no stripes on oblique thin slabs, measurements in HU again, film and
  DICOM screen-capture export show the whole view — tested on CT studies of one device (October 2026).

**New in 1.1, tested on few devices so far:**

- **Study databases** (5.25) with WAL mode and eject: tested on one device with an external SSD,
  a USB stick and a USB hard disk (October 2026).
- **Overlay with several contrast phases** and the new selection (5.20) as well as the phase
  detection of the opening protocols (5.3): tested on CT studies from Siemens and Canon (October
  2026).
- **Backing up, exporting and sharing vet settings** (5.26): tested on one computer (October 2026).
- **Compressed transfer via DICOMweb** (5.12, item 7): tested against Orthanc 1.13 (October 2026);
  other servers may refuse to transcode — SekhVet then retrieves uncompressed.
- **Workplaces — several monitors** (5.14): checked with simulated monitor combinations, not yet
  at two real monitors (October 2026).

**New in 1.0, tested on few devices so far.** These functions run in one practice but are
young. Use them with a critical eye and report what you see:

- **Overlay** (5.20): in use on CT and MR of one device since late September 2026.
- **Subtraction by location** (5.22): checked on CT and MR (October 2026).
- **Measurement navigator** (5.24) and the **institution filter and automatic refresh** in
  DICOMweb (5.12): tested on one device since October 2026.
- **Ultrasound calibration from a neighbouring image** (5.16): one device tested, hence enabled
  for Mindray only by default.
- **Update check** (section 3): in use since 1.0. A fault that kept versions without a build
  number in the file name from being offered an update is fixed in 1.2.
- **macOS 27:** tested in a test installation, including double MPR with a large CT and the
  double-click zoom; daily use is on macOS 26.

**In daily use:** orientation letters, hanging protocol in 2D and MPR (also curved and
orthogonal), opening protocols including two-view radiographs, window presets, spine labeling,
Norberg angle, distraction index, point tool, double MPR, convolution filters, magnifier, free
rotation, DICOMweb query, retrieve (with queue) and send, image and PDF import, rename patient,
import from other databases, display settings including CT corner information, feedback and
contribution windows.

**General limitations:**

- **Not a certified medical device** (see above). No formal validation of measurements.
  Veterinary devices fall outside EU Regulation 2017/745 and the Swiss MepV, which apply to
  devices for human use. There is no certification scheme for veterinary imaging software in
  either jurisdiction.
- **Apple Silicon only**, macOS 12 or later; tested in practice on macOS 26 and 27.
- **Receiving is off by default:** the DICOM listener has to be enabled once (section 3).
- **Old core:** SekhVet is a maintenance fork without modernisation (OpenGL, no Metal, no
  Swift). Known Horos quirks remain. In return it stays compatible with Horos plugins and
  Horos habits.
- **Reports:** SekhVet uses the Horos report path. The **Report** button opens Pages with the
  template from the database's `PAGES TEMPLATES` folder (the default); it can be switched to
  Word, TextEdit (RTF) or LibreOffice. There is no built-in report editor.
- **DICOMweb:** Basic Auth only (no OAuth/token), no instance-level QIDO, node list not
  imported from Horos Locations.
- **Hip measurements:** no Flückiger panel, no hip grade; the distraction index is a practice
  measurement, not an official PennHIP value.
- **Rename patient:** non-ASCII characters depend on the character set of the files; a PACS
  that already holds the study keeps the old name.
- **Spine labeling** is meant for CT and MR, not for radiographs.
- **Language:** English UI under every system language. The outdated Japanese resources inherited from Horos were removed in build 107; they shadowed the maintained English files on Japanese systems (broken toolbars).
- **No automatic installation of updates**; SekhVet can check GitHub once a day and tell you about a new release, you download the DMG and install it yourself.

## 8. Licence, source code, contribution

SekhVet is free software under the GNU Lesser General Public License 3.0 and is based on
Horos (Horos Project) and OsiriX (Pixmeo SARL). The complete source code of this version,
including all changes to Horos, is at https://github.com/3v3nFloW/sekhvet (also behind
"Source code" in the About window).

If SekhVet is useful to you, a voluntary contribution helps keep development going:
**Vet Tools › Help & About › Contribute to SekhVet…** The amount is free to choose; there is no service or
extra feature in return.

SekhVet® is a trademark of Kappa1-VRS GmbH, registered in Switzerland (No. 861124). The source
code is free, the name is not: if you distribute a modified version, please give it a name of its
own.

© 2026 Kappa1-VRS GmbH, Zurich. Horos and OsiriX are trademarks of their respective owners.
