#!/usr/bin/env python3
"""Owner-chosen landmarks that no Wikidata class rule selects (famous squares, plazas, streets). Frozen list: Scripts/owner_landmarks.json.
Builder job `ownerLandmarks`: rows for the listed QIDs (coordinates required); NEW places get kind landmark and the entry's optional `subtype` (default landmark) and optional `interests` (default none),
existing places are untouched (pinning), so `subtype` and `interests` apply ONLY to places new to the catalog (an id already in the catalog keeps its own). Unknown subtype or interest values fail the build loudly. ai_featured comes from the opinion models and is inert data; the app's featured flag is rps_featured, derived from the ratings at database build."""
import json
import os

import build_catalog as bc

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "owner_landmarks.json")
SELECTED = set()
ENTRIES = {}   # qid -> JSON entry (the caller in build_catalog applies subtype/interests: this module sees its own copy of build_catalog)


def validate(entries, prev_places):
    """Fails loudly on a subtype the catalog does not know or an interest that is not in INTEREST_ORDER."""
    known = {p.get("subtype") for p in prev_places.values()} | {"landmark", "city"}
    bad = []
    for q, e in entries.items():
        if "subtype" in e and e["subtype"] not in known:
            bad.append(f"{q}: unknown subtype {e['subtype']!r}")
        if "kind" in e and e["kind"] not in ("national", "regional", "protected", "landmark"):
            bad.append(f"{q}: unknown kind {e['kind']!r}")
        for t in e.get("interests", []):
            if t not in bc.INTEREST_ORDER:
                bad.append(f"{q}: unknown interest {t!r}")
    if bad:
        raise SystemExit("owner_landmarks.json invalid:\n  " + "\n  ".join(bad))


def collect(refresh, prev_places):
    entries = {e["qid"]: e for e in json.load(open(DATA, encoding="utf-8"))["places"]}
    import serial_parts   # frozen parts of the serial multi-country nominations (owner 2026-12-20): new places get the series subtype and the `unesco` tag
    for e in serial_parts.entries():
        entries.setdefault(e["qid"], e)
    for name in ("audit_selected.json", "audit_protected_selected.json", "audit3_selected.json"):   # external audit phase 2 and its protected-area job (Scripts/audit_resolve.py), frozen
        audit = os.path.join(os.path.dirname(os.path.abspath(__file__)), name)
        if os.path.exists(audit):
            for e in json.load(open(audit, encoding="utf-8"))["places"]:
                entries.setdefault(e["qid"], e)
    validate(entries, prev_places)
    ENTRIES.update(entries)
    ids = sorted(entries, key=lambda q: int(q[1:]))
    vals = " ".join("wd:" + q for q in ids)
    q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord .
  OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
    rows = bc.sparql(q, refresh)["results"]["bindings"]
    for b in rows:
        i = bc.qid(b["item"]["value"])
        SELECTED.add(i)
    print(f"  ownerLandmarks: {len(SELECTED)} of {len(ids)} resolved", file=__import__("sys").stderr)
    return rows
