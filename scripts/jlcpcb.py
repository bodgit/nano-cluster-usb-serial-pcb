#!/usr/bin/env python3
"""Build JLCPCB assembly files from KiCad's CSV position export and bom/lcsc.csv.

usage: jlcpcb.py POS_CSV LCSC_BOM CPL_OUT BOM_OUT

bom/lcsc.csv rows with no LCSC part number (e.g. the Samtec socket) are fitted
by hand, so they're left out of both files. SPARE rows are ignored.
"""
import csv
import sys

pos_csv, lcsc_bom, cpl_out, bom_out = sys.argv[1:5]

pos = {r["Ref"]: r for r in csv.DictReader(open(pos_csv, newline=""))}

assembled, hand_fit, rows = set(), set(), []
for r in csv.DictReader(open(lcsc_bom, newline="")):
    if r["Designator"] == "SPARE":
        continue
    refs = [x.strip() for x in r["Designator"].split(",")]
    if r["LCSC Part Number"].strip():
        assembled.update(refs)
        rows.append((r["Value"], refs, r["LCSC Part Number"].strip()))
    else:
        hand_fit.update(refs)

missing = sorted(set(pos) - assembled - hand_fit)
if missing:
    sys.exit(f"placed parts missing from {lcsc_bom}: {', '.join(missing)}")
unplaced = sorted(assembled - set(pos))
if unplaced:
    sys.exit(f"{lcsc_bom} parts not on the board: {', '.join(unplaced)}")

with open(cpl_out, "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["Designator", "Mid X", "Mid Y", "Layer", "Rotation"])
    for ref in sorted(assembled, key=lambda x: (x.rstrip("0123456789"), int(x[len(x.rstrip("0123456789")):]))):
        p = pos[ref]
        w.writerow([ref, f"{float(p['PosX']):.4f}mm", f"{float(p['PosY']):.4f}mm",
                    "Top" if p["Side"] == "top" else "Bottom", f"{float(p['Rot']):g}"])

with open(bom_out, "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["Comment", "Designator", "Footprint", "LCSC Part #"])
    for value, refs, lcsc in rows:
        w.writerow([value, ",".join(refs), pos[refs[0]]["Package"], lcsc])

print(f"{len(assembled)} placements for JLCPCB; hand-fit: {', '.join(sorted(hand_fit)) or 'none'}")
