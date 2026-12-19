#!/usr/bin/env python3
"""Per-place `city` (string): the English name of the city or town a featured landmark/museum/etc. stands in.

Source: Wikidata (CC0) only. For each target place the located-in chain is walked (P131, with P276 as a fallback for the
item itself) up to MAX_DEPTH levels; the nearest ancestor whose class is a city / town / municipality / commune / locality
(subclass of one of CITY_CLASSES) gives the city. The label is the English one, else the `mul` one; no label = no city.

Targets: `ai_featured` places whose subtype is in TARGET_SUBTYPES (buildings, sites, landmarks). Never for places that are
themselves a city or capital, and never for parks, lakes, mountains, wilderness and other open-land subtypes.
Dropped (no city) when: the label equals the place name; the nearest catalog city/capital of the same country is more than
MAX_KM away (a sanity check against wrong chains).

"Only add" rules: a place that already has `city` keeps it (build_catalog.pin_from_previous copies it from the previous
catalog); this script only fills places without one. Idempotent: re-running with a warm cache makes no request and no change.

Standalone:  python3 Scripts/city_for_places.py [--refresh] [--report]
Rewrites catalog.json (everything else kept). Run after apply_featured.py (it needs `ai_featured`). Network is used only here,
through build_catalog.sparql (cached in Scripts/.cache, 2 s pace, generic User-Agent without personal details).
"""
import argparse
import collections
import json
import math
import re
import sys

import build_catalog as bc

MAX_DEPTH = 5
MAX_KM = 50.0
FALLBACK_KM = 5.0   # no usable chain: nearest catalog city/capital of the same country within this distance
STRICT_ROOTS = ["Q515", "Q3957", "Q1549591", "Q1637706", "Q22865", "Q5119", "Q7930989", "Q484170", "Q747074", "Q262166", "Q1093829", "Q200250"]
CITY_CLASSES = [
    "Q515",       # city
    "Q3957",      # town
    "Q15284",     # municipality
    "Q484170",    # commune of France
    "Q3257686",   # locality
    "Q1549591",   # big city
    "Q1637706",   # city with millions of inhabitants
    "Q22865",     # independent city
    "Q747074",    # comune of Italy
    "Q262166",    # municipality of Germany
    "Q7930989",   # city/town
    "Q200250",    # metropolis
    "Q5119",      # capital
    "Q1093829",   # city of the United States
]
TARGET_SUBTYPES = {
    "museum", "landmark", "archaeological_site", "monument", "castle", "cathedral", "basilica", "bridge", "tower", "temple",
    "skyscraper", "mosque", "gate", "lighthouse", "garden", "zoo", "theme_park", "sacred_site", "industrial_heritage",
    "historic_town", "airport", "national_monument", "world_heritage", "cultural_landscape", "ski_resort",
}
# Administrative units that are not a place name people say ("Tinum Municipality", "San Mateo County"): never used as a city.
ADMIN_LABEL = re.compile(r"\b(Municipality|County|District|Province|Prefecture|Borough|Region|Regional)\b")
LABEL_OVERRIDES = json.loads((bc.ROOT / "Scripts" / "city_overrides.json").read_text(encoding="utf-8"))["labels"]
CITY_SUBTYPES = {"city", "capital"}


def _km(a, b):
    dy = (a["latitude"] - b["latitude"]) * 111.0
    dx = (a["longitude"] - b["longitude"]) * 111.0 * math.cos(math.radians(a["latitude"]))
    return math.hypot(dx, dy)


def targets(places):
    return [p for p in places if p.get("ai_featured") and p["subtype"] in TARGET_SUBTYPES and p["subtype"] not in CITY_SUBTYPES]


def _chains(ids, refresh):
    """qid -> list of ancestor qids per depth (depth 0 = direct parents), breadth first, at most MAX_DEPTH levels."""
    parents = {}
    todo = sorted(ids, key=lambda q: int(q[1:]))
    for depth in range(MAX_DEPTH):
        nxt = set()
        for k in range(0, len(todo), 300):
            values = " ".join("wd:" + q for q in todo[k:k + 300])
            props = "wdt:P131|wdt:P276" if depth == 0 else "wdt:P131"
            q = f"SELECT DISTINCT ?a ?p WHERE {{ VALUES ?a {{ {values} }} ?a ({props}) ?p . }}"
            for b in bc.sparql(q, refresh)["results"]["bindings"]:
                a, par = bc.qid(b["a"]["value"]), bc.qid(b["p"]["value"])
                if re.fullmatch(r"Q\d+", par):
                    parents.setdefault(a, set()).add(par)
                    nxt.add(par)
        todo = sorted((n for n in nxt if n not in parents), key=lambda q: int(q[1:]))
        print(f"  city chain level {depth + 1}: {len(nxt)} ancestors", file=sys.stderr)
    out = {}
    for q0 in ids:
        levels, seen, frontier = [], {q0}, {q0}
        for _ in range(MAX_DEPTH):
            nxt = set()
            for n in frontier:
                nxt |= parents.get(n, set())
            nxt -= seen
            seen |= nxt
            levels.append(sorted(nxt, key=lambda q: int(q[1:])))
            frontier = nxt
        out[q0] = levels
    return out


def _class_closure(roots, refresh):
    """The roots and every subclass of them (one small query per root class, cached)."""
    out = set(roots)
    for root in roots:
        q = f"SELECT DISTINCT ?c WHERE {{ ?c wdt:P279* wd:{root} . }}"
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            out.add(bc.qid(b["c"]["value"]))
    return out


def _city_info(qids, refresh):
    """qid -> (kind 0/1/2, english label or mul label or None)."""
    info = {}
    city_classes = _class_closure(CITY_CLASSES, refresh)
    strict_classes = _class_closure(STRICT_ROOTS, refresh)
    qids = sorted(qids, key=lambda q: int(q[1:]))
    for k in range(0, len(qids), 150):
        values = " ".join("wd:" + q for q in qids[k:k + 150])
        q = f"""SELECT ?r ?en ?mul ?cls WHERE {{ VALUES ?r {{ {values} }}
  OPTIONAL {{ ?r wdt:P31 ?cls }}
  OPTIONAL {{ ?r rdfs:label ?en . FILTER(LANG(?en) = "en") }}
  OPTIONAL {{ ?r rdfs:label ?mul . FILTER(LANG(?mul) = "mul") }} }}"""
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            r = bc.qid(b["r"]["value"])
            label = (b.get("en") or b.get("mul") or {}).get("value", "").strip() or None
            cls = bc.qid(b["cls"]["value"]) if "cls" in b else None
            old = info.get(r, (0, None))
            # kind: 2 = strict city/town class, 1 = broad (municipality, locality), 0 = other
            kind = 2 if cls in strict_classes else 1 if cls in city_classes else 0
            info[r] = (max(kind, old[0]), label or old[1])
    return info


def _coords(qids, refresh):
    out = {}
    qids = sorted(qids, key=lambda q: int(q[1:]))
    for k in range(0, len(qids), 200):
        values = " ".join("wd:" + q for q in qids[k:k + 200])
        q = f"SELECT ?r ?lat ?lon WHERE {{ VALUES ?r {{ {values} }} ?r p:P625/psv:P625 ?v . ?v wikibase:geoLatitude ?lat ; wikibase:geoLongitude ?lon . }}"
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            out.setdefault(bc.qid(b["r"]["value"]), (float(b["lat"]["value"]), float(b["lon"]["value"])))
    return out


def apply(places, refresh=False):
    todo = [p for p in targets(places) if not p.get("city")]
    stats = collections.Counter()
    if not todo:
        print("city: nothing to do", file=sys.stderr)
        return stats, []
    ids = sorted({p["id"][3:] for p in todo}, key=lambda q: int(q[1:]))
    chains = _chains(ids, refresh)
    info = _city_info({a for lv in chains.values() for l in lv for a in l}, refresh)
    cities = [c for c in places if c["subtype"] in CITY_SUBTYPES]
    suspicious = []
    catalog_ids = {c["id"][3:] for c in cities}
    pop_of = {c["id"][3:]: c.get("pop") or 0 for c in cities if c.get("pop")}
    chosen = {}
    for p in todo:
        cands = []  # (depth, kind, qid, label)
        for depth, level in enumerate(chains[p["id"][3:]]):
            for a in level:
                if a in info and info[a][0] and info[a][1] and not ADMIN_LABEL.search(info[a][1]):
                    cands.append((depth, info[a][0], a, LABEL_OVERRIDES.get(info[a][1], info[a][1])))
        pick = None
        for pool in ([c for c in cands if c[1] == 2 and c[2] in catalog_ids], [c for c in cands if c[1] == 2], cands):
            if pool:
                pool.sort()
                top = [c for c in pool if c[0] == pool[0][0]]
                names = {c[3] for c in top}
                if len(names) > 1 and pool is not cands:
                    # tie at one depth: the larger catalog city wins; no population to compare = no guess
                    known = [c for c in top if c[2] in pop_of]
                    if known:
                        top = [max(known, key=lambda c: pop_of[c[2]])]
                    else:
                        suspicious.append((p["id"], p["name"], sorted(names), "tie-skipped", None))
                        break
                elif len(names) > 1:
                    break
                pick = top[0]
                break
        if pick:
            chosen[p["id"]] = pick
    coords = _coords({c[2] for c in chosen.values()}, refresh)
    for p in todo:
        pick = chosen.get(p["id"])
        name = None
        if pick:
            xy = coords.get(pick[2])
            if xy is not None and _km(p, {"latitude": xy[0], "longitude": xy[1]}) > MAX_KM:
                stats["chain city farther than 50 km"] += 1
                suspicious.append((p["id"], p["name"], pick[3], "far", round(_km(p, {"latitude": xy[0], "longitude": xy[1]}))))
            else:
                name = pick[3]
        else:
            near = min(((_km(p, c), c) for c in cities if c["countryCodes"][:1] == p["countryCodes"][:1] and c["id"] != p["id"]),
                       key=lambda x: x[0], default=None)
            if near and near[0] <= FALLBACK_KM:
                name = near[1]["name"]
                stats["geo fallback"] += 1
        if name is None:
            stats["no city"] += 1
        elif name == p["name"]:
            stats["same as place name"] += 1
        else:
            p["city"] = name
            stats["added"] += 1
    print(f"city: {len(todo)} targets, {dict(stats)}", file=sys.stderr)
    return stats, suspicious


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--refresh", action="store_true")
    ap.add_argument("--report", action="store_true")
    a = ap.parse_args()
    doc = json.loads(bc.OUT.read_text(encoding="utf-8"))
    stats, suspicious = apply(doc["places"], a.refresh)
    if a.report:
        for s in suspicious:
            print("suspicious", s)
        tg = targets(doc["places"])
        per = collections.defaultdict(lambda: [0, 0])
        for p in tg:
            per[p["subtype"]][0] += 1
            per[p["subtype"]][1] += bool(p.get("city"))
        for k, (n, c) in sorted(per.items(), key=lambda kv: -kv[1][0]):
            print(f"{k}: {c}/{n}")
    bc.OUT.write_text(json.dumps(doc, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
