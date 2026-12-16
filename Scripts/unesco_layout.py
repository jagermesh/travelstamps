#!/usr/bin/env python3
"""UNESCO as a collection (owner decision, variant C, 2026-12-14): tag `unesco` on every World Heritage place, and every one of
them also gets a normal type (kind / subtype) so it lands in a regular group.

Input: Scripts/unesco_layout.csv (the reviewed layout probe, columns id, proposedKind, proposedSubtype, confidence, flags ...).
Applied: rows with confidence high or medium, except rows flagged duplicate, data_issue or component (parts of a larger
inscription). Those and all low-confidence rows keep their current subtype (world_heritage) and are only tagged.
Living cities stay city / capital. Ids never change."""
import csv
import sys

import build_catalog as bc

CSV = bc.ROOT / "Scripts" / "unesco_layout.csv"
SKIP_FLAGS = {"duplicate", "data_issue", "component"}
UNTAGGED = {"wd:Q97626914"}   # Brasilia superquadra (component, no English article): owner 2026-12-15 removed it from the UNESCO list (id stays; not featured)
REPORT = {"retyped": [], "kept": [], "tagged": 0, "kind_changes": []}


def rows():
    with open(CSV, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def ids():
    return {r["id"] for r in rows()}


def apply(places):
    by = {p["id"]: p for p in places}
    for k in REPORT:
        REPORT[k] = [] if isinstance(REPORT[k], list) else 0
    for r in rows():
        p = by.get(r["id"])
        if p is None or r["id"] in UNTAGGED:
            continue  # dropped as a duplicate or retired
        tags = set(p.get("interests", [])) | {"unesco"}
        p["interests"] = [i for i in bc.INTEREST_ORDER if i in tags]
        REPORT["tagged"] += 1
        flags = set(r["flags"].split(";"))
        if p["subtype"] in ("city", "capital"):
            continue  # living cities stay city / capital
        if r["confidence"] == "low" or flags & SKIP_FLAGS:
            REPORT["kept"].append((p["id"], p["subtype"], r["confidence"], sorted(flags & SKIP_FLAGS)))
            continue
        old = (p["kind"], p["subtype"])
        new = (r["proposedKind"], r["proposedSubtype"])
        if new != old:
            if new[0] != old[0]:
                REPORT["kind_changes"].append((p["id"], old[0], new[0]))
            p["kind"], p["subtype"] = new
            REPORT["retyped"].append((p["id"], old[1], new[1]))
    for i in UNTAGGED:
        if i in by and "interests" in by[i]:
            by[i]["interests"] = [t for t in by[i]["interests"] if t != "unesco"]
            if not by[i]["interests"]:
                del by[i]["interests"]
    print(f"  unesco: {REPORT['tagged']} tagged, {len(REPORT['retyped'])} retyped, {len(REPORT['kept'])} kept as world_heritage, "
          f"{len(REPORT['kind_changes'])} kind changes", file=sys.stderr)
    return REPORT
