#!/usr/bin/env python3
"""Deterministic first-level region for places that span several divisions (e.g. Yellowstone: Wyoming, Montana, Idaho).

Rule (all Wikidata CC0; geoshapes only when the Commons map is licensed exactly CC0-1.0 and does not mention OpenStreetMap):
 1. the candidate division whose geoshape (P3896) contains the place's coordinate;
 2. else, when every candidate has a geoshape, the one whose outline is nearest to the coordinate;
 3. else the place keeps its current region (most sitelinks), and the report lists it as undecided.
`regions` (all genuine P131 divisions) is never changed; only the display `region`.
Run directly for a dry-run report."""
import json
import math
import re
import sys
import urllib.parse

import build_catalog as bc
import build_geo as bg


def resolve(names_by_country, refresh=False):
    """(label, country code) -> (qid, sitelinks) for first-level divisions that have a P3896 geoshape."""
    ccmap = bc.country_map(refresh)
    code = {q: v[0] for q, v in ccmap.items()}
    labels = sorted({n for n, _ in names_by_country})
    out = {}
    for k in range(0, len(labels), 80):
        values = " ".join('"' + l.replace('"', '\\"') + '"@en' for l in labels[k:k + 80])
        q = f"""SELECT ?l ?r ?sl ?c ?g WHERE {{ VALUES ?l {{ {values} }} ?r rdfs:label ?l ; wdt:P3896 ?g ; wikibase:sitelinks ?sl .
  ?r wdt:P17 ?c }}"""
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            cc = code.get(bc.qid(b["c"]["value"]))
            if not cc or (b["l"]["value"], cc) not in names_by_country:
                continue
            key = (b["l"]["value"], cc)
            sl = int(b["sl"]["value"])
            if key not in out or sl > out[key][1]:
                out[key] = (bc.qid(b["r"]["value"]), sl, b["g"]["value"])
    return out


def load_shape(url):
    title = urllib.parse.unquote_plus(url.split("/data/main/", 1)[1])
    body = bg.http_get("https://commons.wikimedia.org/w/index.php?title=" + urllib.parse.quote(title, safe="/:") + "&action=raw")
    d = json.loads(body) if body else None
    if not d or str(d.get("license", "")).upper() != "CC0-1.0":
        return None
    if "openstreetmap" in (str(d.get("description", "")) + str(d.get("sources", ""))).lower():
        return None
    polys = []
    for f in (d.get("data") or {}).get("features", []):
        g = f.get("geometry") or {}
        if g.get("type") == "Polygon":
            polys.append(g["coordinates"])
        elif g.get("type") == "MultiPolygon":
            polys.extend(g["coordinates"])
    return polys or None


def edge_distance_km(x, y, multi):
    best = 1e9
    k = math.cos(math.radians(y))
    for poly in multi:
        for ring in poly:
            for (x1, y1), (x2, y2) in zip(ring, ring[1:]):
                ax, ay, bx, by = (x1 - x) * k, y1 - y, (x2 - x) * k, y2 - y
                dx, dy = bx - ax, by - ay
                t = 0 if dx == dy == 0 else max(0, min(1, -(ax * dx + ay * dy) / (dx * dx + dy * dy)))
                best = min(best, math.hypot(ax + t * dx, ay + t * dy) * 111.0)
    return best


def compute(places, refresh=False):
    """Return ({place id: new region}, undecided ids, stats)."""
    multi = [p for p in places if len(p.get("regions", [])) > 1]
    pairs = set()
    for p in multi:
        for n in p["regions"]:
            for c in set(p["countryCodes"]) | set(p.get("regionCountries", {}).values()):
                pairs.add((n, c))
    res = resolve(pairs, refresh)
    shapes = {}
    for key, (q, sl, url) in res.items():
        if q not in shapes:
            shapes[q] = load_shape(url)
    changes, undecided = {}, []
    for p in multi:
        x, y = p["longitude"], p["latitude"]
        cands = {}
        for n in p["regions"]:
            cs = [c for c in (p.get("regionCountries", {}).get(n),) if c] or p["countryCodes"]
            hit = next((res[(n, c)] for c in cs if (n, c) in res), None)
            cands[n] = shapes.get(hit[0]) if hit else None
        inside = [n for n, s in cands.items() if s and bg.point_in_multi(x, y, s)]
        choice = None
        if len(inside) == 1:
            choice = inside[0]
        elif not inside and all(cands.values()):
            choice = min(cands, key=lambda n: (edge_distance_km(x, y, cands[n]), n))
        if choice is None:
            undecided.append(p["id"])
        elif choice != p.get("region"):
            changes[p["id"]] = choice
    return changes, undecided, len(multi)


def apply(places, refresh=False):
    ch, und, n = compute(places, refresh)
    for p in places:
        if p["id"] in ch:
            p["region"] = ch[p["id"]]
        r = p.get("regions")
        if r and p.get("region") in r and r[0] != p["region"]:  # Core: the primary region is regions[0], the rest sorted
            p["regions"] = [p["region"]] + sorted((x for x in r if x != p["region"]), key=lambda x: (x.lower(), x))
    print(f"  region choice: {n} multi-region places, {len(ch)} changed, {len(und)} undecided", file=sys.stderr)
    return ch, und


if __name__ == "__main__":
    places = json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]
    by = {p["id"]: p for p in places}
    ch, und, n = compute(places, False)
    print(n, "multi-region;", len(ch), "changes;", len(und), "undecided")
    for i, r in list(ch.items())[:40]:
        print(by[i]["name"], "|", by[i]["region"], "->", r, "|", by[i]["regions"])
    for k in ["Yellowstone National Park", "Death Valley National Park", "Great Smoky Mountains National Park", "Niagara Falls"]:
        for i, p in by.items():
            if p["name"] == k:
                print(k, ch.get(i, "unchanged/undecided" if i in und else "same"))
    print("undecided sample:", [by[i]["name"] for i in und[:30]])
