#!/usr/bin/env python3
"""Owner-chosen landmarks that no Wikidata class rule selects (famous squares, plazas, streets). Frozen list: Scripts/owner_landmarks.json.
Builder job `ownerLandmarks`: rows for the listed QIDs (coordinates required); NEW places get kind landmark / subtype landmark and NO interest tag,
existing places are untouched (pinning). ai_featured comes from the opinion models; the featured include list is overrides.json (feat true)."""
import json
import os

import build_catalog as bc

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "owner_landmarks.json")
SELECTED = set()


def collect(refresh, prev_places):
    ids = sorted({e["qid"] for e in json.load(open(DATA, encoding="utf-8"))["places"]}, key=lambda q: int(q[1:]))
    vals = " ".join("wd:" + q for q in ids)
    q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord .
  OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
    rows = bc.sparql(q, refresh)["results"]["bindings"]
    for b in rows:
        i = bc.qid(b["item"]["value"])
        SELECTED.add(i)
        if "wd:" + i not in prev_places:
            bc.NEW_SUBTYPE.setdefault(i, "landmark")
    print(f"  ownerLandmarks: {len(SELECTED)} of {len(ids)} resolved", file=__import__("sys").stderr)
    return rows
