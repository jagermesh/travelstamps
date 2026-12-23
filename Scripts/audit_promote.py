#!/usr/bin/env python3
"""External audit, promote rows (support/analyze/recheck/recommendations.csv, action promote, with a place id): prints the plan of existing places that the `ai_featured` rule leaves out but the phase 1 rules accept. Offline, no network.
Since 2026-12-23 there is no featured override to write (the app's flag is computed from the ratings), so this script only prints the plan.

Rules (same as phase 1, APPLIED.md section 3): protected areas and monuments rated 3.5+ (any rating in Iowa, Kansas, Mississippi, Connecticut,
Nebraska, North Dakota, Oklahoma, Rhode Island); state parks only in those states or rated 4.5+; cities only in those states or `pop` 90+ and
rated 4.2+; museums rated 4.4+ with `pop` 15+; beaches 3.7+; other nature and leisure classes 4.0+; lighthouses 4.4+; zoos 4.2+; heritage classes
unless rated below 3.0. Skipped: retired, occupied Ukrainian regions, umbrellas, art_not_featured ids, and a place with a featured same-country
neighbour within 1.5 km that shares a name word (probable duplicate or component).
Usage: python3 Scripts/audit_promote.py   (prints the plan)"""
import csv
import json
import math
import re
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import catalog_io

ROOT = Path(__file__).resolve().parent.parent
CAT = ROOT / "Roampass/Resources/catalog.json"
REC = ROOT / "support/analyze/recheck/recommendations.csv"
LOW_STATES = {"Iowa", "Kansas", "Mississippi", "Connecticut", "Nebraska", "North Dakota", "Oklahoma", "Rhode Island"}
PROTECTED = {"nature_reserve", "wildlife_refuge", "wilderness", "national_monument", "national_park", "marine_protected_area", "national_forest",
             "national_preserve", "national_seashore", "national_recreation_area", "nature_park", "regional_park", "provincial_park"}
LEISURE = {"ski_resort", "dive_site", "mountain", "waterfall", "lake", "cave", "garden", "theme_park", "tower"}
OCC = {"Autonomous Republic of Crimea", "Sevastopol", "Donetsk Oblast", "Luhansk Oblast", "Zaporizhzhia Oblast", "Kherson Oblast"}


def words(s):
    return {w for w in re.sub(r"[^a-z0-9 ]+", " ", s.lower()).split() if len(w) >= 5}


def decide(p):
    st, r, pop, reg = p["subtype"], p.get("ai_rating") or 0, p.get("pop") or 0, p.get("region")
    if st in PROTECTED:
        return reg in LOW_STATES or r >= 3.5, "protected area rated 3.5+"
    if st == "state_park":
        return reg in LOW_STATES or r >= 4.5, "state park"
    if st in ("city", "capital"):
        return reg in LOW_STATES or (pop >= 90 and r >= 4.2), "city"
    if st == "museum":
        return r >= 4.4 and pop >= 15, "museum"
    if st == "beach":
        return r >= 3.7, "beach"
    if st == "lighthouse":
        return r >= 4.4, "lighthouse"
    if st == "zoo":
        return r >= 4.2, "zoo"
    if st in LEISURE:
        return r >= 4.0, "nature and leisure"
    return r >= 3.0, "heritage and landmark classes"


def main():
    cat = catalog_io.load_catalog()
    places = {p["id"]: p for p in cat["places"]}
    aliases = cat.get("aliases", {})
    feat = [p for p in places.values() if p.get("ai_featured") and not p.get("retired")]
    skip_art = set(json.load(open(ROOT / "Scripts/art_not_featured.json"))["ids"]) if (ROOT / "Scripts/art_not_featured.json").exists() else set()
    genuine = set()   # places added by the audit passes carry genuine per-place opinions: the featured rule decides, never a class override
    for name in ("audit_selected.json", "audit_protected_selected.json", "audit3_selected.json"):
        f = ROOT / "Scripts" / name
        if f.exists():
            genuine |= {"wd:" + e["qid"] for e in json.load(open(f, encoding="utf-8"))["places"]}
    plan, skipped = [], Counter()
    for x in csv.DictReader(open(REC, encoding="utf-8-sig")):
        if x["action"] != "promote" or not x["place_id"]:
            continue
        i = aliases.get(x["place_id"], x["place_id"])
        p = places.get(i)
        if p is None:
            skipped["not in catalog"] += 1
        elif p.get("ai_featured"):
            skipped["already featured"] += 1
        elif i in genuine:
            skipped["added by an audit pass (genuine opinion decides)"] += 1
        elif p.get("retired"):
            skipped["retired"] += 1
        elif p.get("umbrella"):
            skipped["umbrella"] += 1
        elif i in skip_art:
            skipped["owner exception"] += 1
        elif p.get("region") in OCC or p["id"] in ("wd:Q1396",):
            skipped["occupied region"] += 1
        else:
            ok, cls = decide(p)
            if not ok:
                skipped[f"below the {cls} rule"] += 1
                continue
            near = [f for f in feat if f["id"] != i and set(f["countryCodes"]) & set(p["countryCodes"]) and abs(f["latitude"] - p["latitude"]) < 0.03
                    and math.hypot((f["latitude"] - p["latitude"]) * 111, (f["longitude"] - p["longitude"]) * 111 * math.cos(math.radians(p["latitude"]))) < 1.5
                    and words(f["name"]) & words(p["name"])]
            if near:
                skipped[f"probable duplicate of featured {near[0]['name']}"] += 1
                continue
            plan.append(p)
    print("promote:", len(plan), "skipped:", dict(skipped), file=sys.stderr)
    print(Counter(p["subtype"] for p in plan).most_common(), file=sys.stderr)
    return plan


if __name__ == "__main__":
    main()
