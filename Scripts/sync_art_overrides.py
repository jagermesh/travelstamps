#!/usr/bin/env python3
"""Check of the named art (Art/places/wd_Q<digits>.png) against the catalog. Offline, no network. Seasonal variants (wd_Q169962_fall.png ...)
are ignored. Prints (info, exit 0) the named-art places that are not `rps_featured` in roampass.sqlite (the app's featured flag is computed
from the ratings, there is no override any more: owner decision 2026-12-23) and FAILS (exit 1) for art whose id is not a catalog place and
not a merged alias (rename the file). Scripts/art_not_featured.json lists owner exceptions that are not reported.
Usage: python3 Scripts/sync_art_overrides.py"""
import json
import os
import re
import sqlite3
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import catalog_io

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OVERRIDES = os.path.join(ROOT, "Scripts", "overrides.json")
DB = os.path.join(ROOT, "Roampass", "Resources", "roampass.sqlite")
ART = os.path.join(ROOT, "Art", "places")
EXCEPTIONS = os.path.join(ROOT, "Scripts", "art_not_featured.json")   # owner exceptions: art but not featured


def find():
    """(named-art places that are not rps_featured [(id, name)], ids with art but not in the catalog)"""
    cat = {p["id"]: p for p in catalog_io.load_places()}
    conn = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    try:
        featured = {i for (i,) in conn.execute("SELECT id FROM places WHERE rps_featured = 1")}
    finally:
        conn.close()
    skip = set(json.load(open(EXCEPTIONS, encoding="utf-8"))["ids"]) if os.path.exists(EXCEPTIONS) else set()
    not_featured, unknown = [], []
    for f in sorted(os.listdir(ART)):
        m = re.fullmatch(r"wd_(Q\d+)\.png", f)
        if not m:
            continue
        i = "wd:" + m.group(1)
        p = cat.get(i)
        if p is None:
            unknown.append(i)
        elif i in skip:
            continue
        elif i not in featured:
            not_featured.append((i, p["name"]))
    return not_featured, unknown


def check():
    """Returns True when every named-art id is a catalog place (or a merged alias); prints the rest as information."""
    not_featured, unknown = find()
    aliases = json.load(open(OVERRIDES, encoding="utf-8")).get("aliases", {})
    merged = [i for i in unknown if i in aliases]   # owner-approved duplicate merges: the art stays under the alias id (the app is not changed here)
    unknown = [i for i in unknown if i not in aliases]
    if merged:
        print("sync_art_overrides: named art kept under merged alias ids (info):", ", ".join(f"{i}->{aliases[i]}" for i in merged), file=sys.stderr)
    if unknown:
        print("sync_art_overrides: named art for ids that are not catalog places (alias? rename the file):", ", ".join(unknown), file=sys.stderr)
    if not_featured:
        print(f"sync_art_overrides: {len(not_featured)} named-art places are not rps_featured (info only, best RPS below the threshold or unrated):", file=sys.stderr)
        for i, n in not_featured:
            print(f"  {i} {n}", file=sys.stderr)
    return not unknown


def main():
    return 0 if check() else 1


if __name__ == "__main__":
    sys.exit(main())
