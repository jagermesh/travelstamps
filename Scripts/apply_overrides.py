#!/usr/bin/env python3
"""Applies Scripts/overrides.json (written by Scripts/admin, shape version 1) on every rebuild so hand edits survive.

  places[id]: name, subtype, interests (null = keep, [] = clear), region (regions[0] follows), retired (tombstone: "retired": true
  stays in `places`, so a visit keeps resolving), feat (applied last, by apply_featured.py), note (never applied).
  aliases: {"wd:Qdropped": "wd:Qkept"} merged into catalog `aliases` (dropped places leave `places`; no chains; the kept id must exist).
  ignoredDuplicateGroups: keeper ids of duplicate groups marked "not a duplicate" (dedupe_places skips them).
Missing file = no overrides. Unknown ids are ignored with a warning."""
import json
import sys

import build_catalog as bc

PATH = bc.ROOT / "Scripts" / "overrides.json"
INTERESTS = {"lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities", "beaches", "skiResorts",
             "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "regionalCities", "filmLocations"}
REPORT = {}


def load():
    if not PATH.exists():
        return {"version": 1, "places": {}, "aliases": {}, "ignoredDuplicateGroups": []}
    d = json.loads(PATH.read_text(encoding="utf-8"))
    if d.get("version") != 1:
        sys.exit(f"overrides.json: unsupported version {d.get('version')!r}")
    return d


def ignored_groups():
    return set(load().get("ignoredDuplicateGroups", []))


def apply(places, aliases):
    """Mutates places and the aliases dict; returns counts. Run after dedupe, before the castle/lighthouse tag cleanup."""
    d = load()
    by = {p["id"]: p for p in places}
    n = {"fields": 0, "retired": 0, "aliases": 0, "unknown": 0}
    for pid, o in sorted(d.get("places", {}).items()):
        p = by.get(pid)
        if p is None:
            n["unknown"] += 1
            print(f"  overrides: unknown id {pid}", file=sys.stderr)
            continue
        if o.get("name"):
            p["name"] = o["name"]; n["fields"] += 1
        if o.get("subtype"):
            p["subtype"] = o["subtype"]; n["fields"] += 1
        if o.get("interests") is not None:
            tags = [i for i in bc.INTEREST_ORDER if i in set(o["interests"]) & INTERESTS]
            if tags:
                p["interests"] = tags
            else:
                p.pop("interests", None)
            n["fields"] += 1
        if o.get("region"):
            p["region"] = o["region"]; n["fields"] += 1
            r = p.get("regions")
            if r and o["region"] not in r:
                p.pop("regions", None)  # the old list described a different place (a wrong Wikidata chain): drop it
            elif r:
                p["regions"] = [o["region"]] + sorted((x for x in r if x != o["region"]), key=lambda x: (x.lower(), x))
        if o.get("retired"):
            p["retired"] = True; n["retired"] += 1
    for old, keep in sorted(d.get("aliases", {}).items(), key=lambda kv: kv[0]):
        if old in by and keep in by and old != keep and keep not in d["aliases"]:
            aliases[old] = keep
            n["aliases"] += 1
    for old in list(aliases):  # resolve chains
        k = aliases[old]
        while k in aliases and aliases[k] != k:
            k = aliases[k]
        aliases[old] = k
    places[:] = [p for p in places if p["id"] not in aliases]
    REPORT.update(n)
    print(f"  overrides: {n}", file=sys.stderr)
    return n


def feat_overrides():
    """{id: True/False} for places with a non-null `feat` override."""
    return {pid: o["feat"] for pid, o in load().get("places", {}).items() if o.get("feat") is not None}
