#!/usr/bin/env python3
"""Film locations (interest tag `filmLocations`): ONE catalog place per location, never one entry per film. Owner decision 2026-12-15.

Selection (frozen, own derived data): Scripts/film/film_locations.json, produced by Scripts/film/build_film_locations.py from Wikidata (CC0)
P915 "filming location" of films/series with >= 30 sitelinks plus a hand-curated, Wikidata-verified list. Concrete points only (no country, state,
region or whole city; the three owner exclusions are already removed). Each entry carries up to 6 film titles by popularity (a series-level title
replaces its film-level titles) with Wikidata QID and IMDb id (P345, null if none).
Builder rules:
  * tag `filmLocations` on every selected place that exists (existing places keep kind/subtype/interests and gain the tag); new ones are added
    through the normal pipeline (kind landmark, subtype from the Wikidata class below, biome / countries / region / coordinates as usual);
  * never tag or retype a city / capital / airport / regional-city place (guard, like waterfalls);
  * catalog key `films`: plain titles (max 6, popularity order) for search and display;
  * details.sqlite gets `filmTitles` [{title, qid, imdb}] and a Wikidata CC0 source line through apply_film_details.py.
Deterministic: depends only on the frozen file and Wikidata rows for the selected QIDs."""
import json
import os
import sys

import build_catalog as bc

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "film", "film_locations.json")
GUARD_SUBTYPES = {"city", "capital", "airport"}
GUARD_TAGS = {"cities", "capitals"}   # regionalCities alone does not block a specific site (Petra carries it)
MAX_TITLES = 6
SELECTED = set()
GUARD_HITS = []
# Subtype of a NEW place from its Wikidata class labels (first matching rule wins); everything else is a plain landmark.
SUBTYPE_RULES = [
    ("château", None), ("palace", None), ("country house", None), ("schloss", None), ("mansion", None),
    ("castle", "castle"), ("fortress", "castle"), ("fort", "castle"),
    ("archaeological site", "archaeological_site"), ("ancient city", "archaeological_site"),
    ("bridge", "bridge"), ("skyscraper", "skyscraper"), ("tower", "tower"),
    ("cathedral", "cathedral"), ("mosque", "mosque"), ("temple", "temple"),
]


def load():
    return json.load(open(DATA, encoding="utf-8"))["places"]


def subtype_of(classes):
    labels = [c.lower() for c in classes]
    for key, sub in SUBTYPE_RULES:
        if any(key in l for l in labels):
            return sub or "landmark"
    return "landmark"


def guarded(p):
    return p["subtype"] in GUARD_SUBTYPES or bool(set(p.get("interests", [])) & GUARD_TAGS)


def collect(refresh, prev_places):
    """Rows (item, sl, coord, c) for every selected place; tag and subtype for new ones go through NEW_TAGS / NEW_SUBTYPE in build_catalog."""
    entries = load()
    ids = sorted((e["qid"] for e in entries), key=lambda q: int(q[1:]))
    rows, names = [], {}
    for k in range(0, len(ids), 120):
        vals = " ".join("wd:" + q for q in ids[k:k + 120])
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord .
  OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
        rows += bc.sparql(q, refresh)["results"]["bindings"]
    keep = {bc.qid(b["item"]["value"]) for b in rows}   # coordinates required; a missing English label is resolved by build_catalog.details_mul
    by = {e["qid"]: e for e in entries}
    for q in keep:
        if "wd:" + q in prev_places and guarded(prev_places["wd:" + q]):
            GUARD_HITS.append((q, prev_places["wd:" + q]["name"]))
            continue
        SELECTED.add(q)
        if "wd:" + q not in prev_places:
            bc.NEW_SUBTYPE.setdefault(q, subtype_of(by[q].get("classes", [])))
    out = [b for b in rows if bc.qid(b["item"]["value"]) in SELECTED]
    print(f"  filmLocations: {len(SELECTED)} selected ({len([q for q in SELECTED if 'wd:' + q in prev_places])} already in the catalog), "
          f"{len(by) - len(SELECTED)} skipped (no coordinates or guarded)", file=sys.stderr)
    return out


def retype(places):
    """Never keep the tag on a guarded place (a city / capital / airport must not be a film location entry)."""
    for p in places:
        if "filmLocations" in p.get("interests", []) and guarded(p):
            tags = [i for i in p["interests"] if i != "filmLocations"]
            if tags: p["interests"] = tags
            else: del p["interests"]
            GUARD_HITS.append((p["id"], p["name"]))


def apply(places):
    """Catalog keys on the tagged places, removed from every other place: `films` = plain titles (max 6, popularity order, deduplicated) and the
    optional parallel `filmYears` = release year per title (0 = unknown; the key is omitted when no title has a year)."""
    titles = {}
    for e in load():
        seen, row = set(), []
        for f in e["films"][:MAX_TITLES]:
            if f["title"] in seen:
                continue
            seen.add(f["title"]); row.append((f["title"], f.get("year") or 0))
        titles["wd:" + e["qid"]] = row
    n = ny = 0
    for p in places:
        p.pop("films", None); p.pop("filmYears", None)
        if "filmLocations" in p.get("interests", []) and titles.get(p["id"]):
            row = titles[p["id"]]
            p["films"] = [t for t, _ in row]
            n += 1
            if any(y for _, y in row):
                p["filmYears"] = [y for _, y in row]; ny += 1
    print(f"  films key on {n} places, filmYears on {ny}", file=sys.stderr)
    return n
