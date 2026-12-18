#!/usr/bin/env python3
"""More museums (tag `museums`, subtype `museum`), 2026-12-17, from the owner's issues list: the base layer (museum_set.py) caps every country (45) and
needs 15 Wikipedia language editions, so Virginia had none and New York State only nine. Wikidata CC0 only. Same museum classes and the same name test
as museum_set (`primary`). Selection by notability = number of sitelinks (language editions):
  - Europe: museums in European countries with at least EU_SELECT_SL sitelinks, the best EU_LIMIT (a country cap of EU_PER_COUNTRY);
  - New York City (all five boroughs, located in P131* Q60): at least NYC_MIN_SL sitelinks;
  - Virginia (statewide, so Richmond and its surroundings are covered): at least VA_MIN_SL sitelinks;
  - named extras (frozen list `NAMED`): museums of the owner's issues (Corning, Rochester, Buffalo), resolved by QID.
Existing catalog places are never touched (pinning). Run this file directly for a probe (counts by threshold, no catalog change)."""
import collections
import sys

import build_catalog as bc
import museum_set as ms

EU_MIN_SL = 8          # the query floor (cached); the selection below uses EU_SELECT_SL
EU_SELECT_SL = 12
EU_PER_COUNTRY = 25
EU_LIMIT = 300
NYC_MIN_SL = 6
VA_MIN_SL = 4
NAMED = {"Q1134188": "Corning Museum of Glass", "Q1507284": "George Eastman Museum", "Q7753203": "The Strong National Museum of Play",
         "Q1970945": "Buffalo AKG Art Museum"}   # owner's issues list (Corning, Rochester, Buffalo): below the base layer's 15 sitelinks
EUROPE = set("AL AD AT BY BE BA BG HR CY CZ DK EE FI FR DE GR HU IS IE IT XK LV LI LT LU MT MD MC ME NL MK NO PL PT RO SM RS SK SI ES SE CH UA GB VA".split())
NYC, VIRGINIA = "Q60", "Q1370"
SELECTED = set()
STATS = {}


def add(out, b):
    i = bc.qid(b["item"]["value"])
    it = out.setdefault(i, dict(sl=int(b["sl"]["value"]), wkt=b["coord"]["value"], cs=set()))
    if "c" in b:
        it["cs"].add(bc.qid(b["c"]["value"]))


def europe_rows(classes, ccmap, refresh):
    """The two big seed classes country by country (small queries), every other museum class in batches over all European countries."""
    eu = sorted((q for q, (iso, _) in ccmap.items() if iso in EUROPE), key=lambda x: int(x[1:]))
    out = {}
    for c in eu:
        for seed in ms.SEEDS:
            q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ ?item wdt:P31 wd:{seed} . ?item wdt:P17 wd:{c} . BIND(wd:{c} AS ?c)
  ?item wikibase:sitelinks ?sl . FILTER(?sl >= {EU_MIN_SL}) ?item wdt:P625 ?coord . FILTER NOT EXISTS {{ ?item wdt:P576 [] }} }}"""
            for b in bc.sparql(q, refresh)["results"]["bindings"]:
                add(out, b)
    rest = [c for c in classes if c not in ms.SEEDS]
    for k in range(0, len(rest), 40):
        values = " ".join("wd:" + c for c in rest[k:k + 40])
        for j in range(0, len(eu), 15):
            vc = " ".join("wd:" + c for c in eu[j:j + 15])
            q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ ?item wdt:P31 ?seed . VALUES ?seed {{ {values} }} ?item wdt:P17 ?c . VALUES ?c {{ {vc} }}
  ?item wikibase:sitelinks ?sl . FILTER(?sl >= {EU_MIN_SL}) ?item wdt:P625 ?coord . FILTER NOT EXISTS {{ ?item wdt:P576 [] }} }}"""
            for b in bc.sparql(q, refresh)["results"]["bindings"]:
                add(out, b)
    return out


def located_rows(classes, region, min_sl, refresh):
    """Everything located (P131*) in a region with at least min_sl sitelinks, then filtered to the museum classes here (cheap, no class join)."""
    q = f"""SELECT DISTINCT ?item ?sl ?coord ?t ?c WHERE {{ ?item wdt:P131* wd:{region} . ?item wikibase:sitelinks ?sl . FILTER(?sl >= {min_sl})
  ?item wdt:P625 ?coord . ?item wdt:P31 ?t . FILTER NOT EXISTS {{ ?item wdt:P576 [] }} OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
    cl, out = set(classes), {}
    for b in bc.sparql(q, refresh)["results"]["bindings"]:
        if bc.qid(b["t"]["value"]) in cl:
            add(out, b)
    return out


def candidates(refresh):
    """All three regional candidate sets, filtered to places whose main identity is a museum (museum_set.primary)."""
    classes = [c for c in bc.subclasses(ms.SEEDS, refresh)]
    ccmap = bc.country_map(refresh)
    sets = {"nyc": located_rows(classes, NYC, NYC_MIN_SL, refresh), "virginia": located_rows(classes, VIRGINIA, VA_MIN_SL, refresh)}
    sets["europe"] = europe_rows(classes, ccmap, refresh)
    allq = {q: v for s in sets.values() for q, v in s.items()}
    keep, names = ms.primary(allq, refresh)
    return {k: {q: dict(v, name=names[q]) for q, v in s.items() if q in keep} for k, s in sets.items()}, ccmap


SELECTED_FILE = bc.ROOT / "Scripts" / "museum_extra_selected.json"


def collect(refresh, prev_places):
    """Rows for the builder job (same shape as museum_set.collect). The selection is frozen in museum_extra_selected.json (made by `select_new`);
    the rows come from the previous catalog (coordinates, sitelinks, country), so a rebuild is offline and identical."""
    ccmap = bc.country_map(refresh)
    iso_to_q = {}
    for q, (iso, _) in ccmap.items():
        iso_to_q.setdefault(iso, q)
    ids = bc.json.loads(SELECTED_FILE.read_text(encoding="utf-8"))["ids"]
    out = []
    for q in ids:
        p = prev_places.get("wd:" + q)
        if p is None:
            print(f"  museumsExtra: {q} not in the catalog yet (run select_new)", file=sys.stderr)
            continue
        SELECTED.add(q)
        for iso in p["countryCodes"] or [None]:
            row = {"item": {"value": "http://www.wikidata.org/entity/" + q}, "sl": {"value": str(p.get("pop", 0))},
                   "coord": {"value": f"Point({p['longitude']} {p['latitude']})"}}
            if iso and iso in iso_to_q:
                row["c"] = {"value": "http://www.wikidata.org/entity/" + iso_to_q[iso]}
            out.append(row)
    print(f"  museumsExtra: {len(SELECTED)} frozen museums re-emitted", file=sys.stderr)
    return out


def select_new(refresh, prev_places):
    """The selection (rules in the module docstring) over places not yet in the catalog; returns rows for the builder. Used for the FIRST run and to
    extend the list: it writes nothing itself, add the printed ids to museum_extra_selected.json."""
    sets, ccmap = candidates(refresh)
    new = lambda s: {q: v for q, v in s.items() if "wd:" + q not in prev_places}
    per, sel = collections.Counter(), {}
    eu = new(sets["europe"])
    for q in sorted(eu, key=lambda q: (-eu[q]["sl"], int(q[1:]))):
        it = eu[q]
        cs = sorted(ccmap[c][0] for c in it["cs"] if c in ccmap)
        cc = cs[0] if cs else "??"
        if it["sl"] < EU_SELECT_SL or per[cc] >= EU_PER_COUNTRY or len(sel) >= EU_LIMIT:
            continue
        per[cc] += 1
        sel[q] = it
    STATS["europe"], STATS["per_country"] = len(sel), per
    for key in ("nyc", "virginia"):
        add_ = new(sets[key])
        STATS[key] = len(add_)
        sel.update(add_)
    values = " ".join("wd:" + q for q in NAMED if "wd:" + q not in prev_places)
    if values:
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ {values} }} ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
        named = {}
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            add(named, b)
        STATS["named"] = len(named)
        sel.update(named)
    SELECTED.update(sel)
    out = []
    for q, it in sel.items():
        base = {"item": {"value": "http://www.wikidata.org/entity/" + q}, "sl": {"value": str(it["sl"])}, "coord": {"value": it["wkt"]}}
        for c in sorted(it["cs"]) or [None]:
            out.append(dict(base, c={"value": "http://www.wikidata.org/entity/" + c}) if c else base)
    print(f"  museumsExtra: {len(sel)} new museums {({k: v for k, v in STATS.items() if k != 'per_country'})}", file=sys.stderr)
    return out


def probe(refresh=False):
    sets, ccmap = candidates(refresh)
    import json
    existing = {p["id"][3:] for p in json.loads((bc.ROOT / "Roampass/Resources/catalog.json").read_text())["places"]}
    for k, s in sets.items():
        new = {q: v for q, v in s.items() if q not in existing}
        print(k, "candidates", len(s), "not in catalog", len(new))
        for t in (6, 8, 10, 12, 15):
            print("   sl >=", t, sum(1 for v in new.values() if v["sl"] >= t))
        for q, v in sorted(new.items(), key=lambda kv: -kv[1]["sl"])[:12]:
            print("     ", q, v["name"], v["sl"])
    return sets


if __name__ == "__main__":
    probe()
