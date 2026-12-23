#!/usr/bin/env python3
"""Cities layer, rule B (owner 2026-12-17): worldwide cities with population >= 200,000 and >= 10 sitelinks (widened 2026-12-20 from 300,000 / 20) that the earlier rules missed (Wikidata CC0).
The selection is frozen in Scripts/cities_pop_selected.json (made from Scripts/probe_cities_pop.py + probe_cities_report.py's filters); builder job `citiesPop`
queries exactly those ids (coordinates required, cached) and NEW places get subtype `city` and the tag `regionalCities`. Existing places are untouched (pinned)."""
import json
import os

import build_catalog as bc

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cities_pop_selected.json")
SELECTED = set()


def collect(refresh, prev_places):
    ids = sorted((e["qid"] for e in json.load(open(DATA, encoding="utf-8"))["places"]), key=lambda q: int(q[1:]))
    out = []
    for k in range(0, len(ids), 150):
        vals = " ".join("wd:" + q for q in ids[k:k + 150])
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
        out += bc.sparql(q, refresh)["results"]["bindings"]
    SELECTED.update(bc.qid(b["item"]["value"]) for b in out)
    print(f"  citiesPop: {len(SELECTED)} of {len(ids)} resolved", file=__import__("sys").stderr)
    return out
