#!/usr/bin/env python3
"""The optional catalog key `noLandmarks` (owner decision 2026-12-25): the place does not belong to the computed Landmarks category.
The ids live in Scripts/landmarks_exclusions.json and nowhere else. `apply(places)` runs after catalog_fixes (build_catalog.build()
and Scripts/apply_catalog_fixes.py): it sets the key on the listed places and removes it from every other one, so it is idempotent.
The key is set only when the computed category is landmarks and the place keeps another category (`requiresSkiResorts` ids also need
skiResorts); the other listed ids are skipped and reported. Core mirror: Place.kindCategory; RPS mirror: rps_import.base_group."""
import json
import sys
from pathlib import Path

from rps_import import base_group

TABLE = Path(__file__).resolve().parent / "landmarks_exclusions.json"
KEY = "noLandmarks"


def apply(places, table=None):
    """Mutates `places` in place; returns [(id, reason)] for the listed ids that were not applied."""
    t = table or json.loads(TABLE.read_text(encoding="utf-8"))
    ids, ski = set(t["ids"]), set(t["requiresSkiResorts"])
    skipped, seen = [], set()
    for p in places:
        pid = p["id"]
        why = None
        if pid in ids or pid in ski:
            seen.add(pid)
            if base_group(p["kind"], p["subtype"]) != "landmarks":
                why = "the computed category is not landmarks"
            elif pid in ski and "skiResorts" not in p.get("interests", []):
                why = "no skiResorts on the card"
            elif not p.get("interests"):
                why = "would be left without a category"
            else:
                p[KEY] = True
                continue
            skipped.append((pid, why))
        p.pop(KEY, None)
    skipped += [(pid, "not in the catalog") for pid in sorted((ids | ski) - seen)]
    for pid, why in skipped:
        print(f"  landmarks exclusions: SKIPPED {pid}: {why}", file=sys.stderr)
    return skipped
