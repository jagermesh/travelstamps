#!/usr/bin/env python3
"""Stamp subtypes by Wikidata instance-of (P31), for places that already exist (no places are added).

- cathedral: cathedral / basilica / minor basilica / co-cathedral / abbey church / church building and their subclasses.
  Applies to places whose current subtype is temple, landmark, tourist_attraction, monument.
  Buddhist, Hindu and Shinto temples keep `temple`, mosques keep `mosque` (they have no such P31).
- tower: tower / observation tower / clock tower / lattice tower / bell tower and their subclasses.
  Applies to landmark, tourist_attraction, monument (never to temples, so pagodas stay temples).
Skyscrapers and explicit OVERRIDES are left alone. Run directly for a dry-run report."""
import json
import sys

import build_catalog as bc

STRONG_SEEDS = ["Q2977", "Q163687", "Q120560"]  # cathedral, basilica, minor basilica (their subclasses include co-cathedral)
CATHEDRAL_SEEDS = ["Q16970", "Q108325"]  # church building, abbey church (weak match: not for monasteries, not when a tower)
TOWER_SEEDS = ["Q12518", "Q1440476", "Q1002697", "Q2859684"]  # tower, observation tower, lattice? clock tower
FROM_CATHEDRAL = {"temple", "landmark", "tourist_attraction", "monument"}
FROM_TOWER = {"landmark", "tourist_attraction", "monument"}


def classes(refresh):
    strong = set(bc.subclasses(STRONG_SEEDS, refresh))
    weak = set(bc.subclasses(CATHEDRAL_SEEDS, refresh))
    tower = set(bc.subclasses(TOWER_SEEDS, refresh))
    sky = set(bc.subclasses(["Q11303"], refresh))
    monastery = set(bc.subclasses(["Q44613"], refresh))
    return strong, weak, tower, sky, monastery


def types_of(ids, refresh):
    out = {}
    ids = sorted(ids, key=lambda x: int(x[1:]))
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + x for x in ids[k:k + 300])
        q = f"SELECT ?item ?t WHERE {{ VALUES ?item {{ {values} }} ?item wdt:P31 ?t }}"
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            out.setdefault(bc.qid(b["item"]["value"]), set()).add(bc.qid(b["t"]["value"]))
    return out


def compute(places, refresh=False):
    """Return {place id: (old, new)} for places whose subtype should change."""
    strong, weak, tower, sky, monastery = classes(refresh)
    cand = [p for p in places if p["kind"] == "landmark" and p["subtype"] in FROM_CATHEDRAL | FROM_TOWER
            and p["id"][3:] not in bc.OVERRIDES]
    tmap = types_of([p["id"][3:] for p in cand], refresh)
    changes = {}
    for p in cand:
        t = tmap.get(p["id"][3:], set())
        if t & sky:
            continue
        new = None
        if p["subtype"] in FROM_CATHEDRAL and t & strong:
            new = "cathedral"
        elif p["subtype"] in FROM_TOWER and t & tower:
            new = "tower"
        elif p["subtype"] in FROM_CATHEDRAL and t & weak and not t & monastery and not t & tower:
            new = "cathedral"
        if new and new != p["subtype"]:
            changes[p["id"]] = (p["subtype"], new)
    return changes


def apply(places, refresh=False):
    ch = compute(places, refresh)
    for p in places:
        if p["id"] in ch:
            p["subtype"] = ch[p["id"]][1]
    print(f"  reclassified subtypes: {len(ch)}", file=sys.stderr)
    return ch


if __name__ == "__main__":
    import collections
    places = json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]
    ch = compute(places, False)
    names = {p["id"]: p["name"] for p in places}
    print(collections.Counter(ch.values()))
    for pair in sorted(set(ch.values())):
        print(pair, [names[i] for i, v in ch.items() if v == pair][:25])
    for i in ("wd:Q2981", "wd:Q243", "wd:Q41225", "wd:Q50730"):
        print(i, names.get(i), ch.get(i))
