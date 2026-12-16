#!/usr/bin/env python3
"""Waterfalls (tag `waterfalls`, subtype `waterfall`): decided ONLY by Wikidata P31 (waterfall Q34038 and its subclasses), never by the
name. Notable = sitelinks >= MIN_SL, or height >= MIN_HEIGHT_M with sitelinks >= MIN_SL_TALL. Best first, at most PER_COUNTRY per primary
country, LIMIT overall. Guard: a place that is a city/capital/airport, or carries cities/capitals/regionalCities, is never retyped or tagged.
Wikidata CC0 only. Run directly for a probe."""
import collections
import sys

import build_catalog as bc
import museum_set as ms

SEEDS = ["Q34038"]
MIN_SL = 10
MIN_HEIGHT_M, MIN_SL_TALL = 50, 4
PER_COUNTRY = 40
LIMIT = 600
FAMOUS_SL = 60   # new waterfall-only places are featured candidates only from here on (see apply_featured.py)
GUARD_SUBTYPES = {"city", "capital", "airport"}
GUARD_TAGS = {"cities", "capitals", "regionalCities"}
SELECTED = set()
GENERIC = ("landmark", "monument", "tourist_attraction", "canyon", "cave")
GUARD_HITS = []
UNTOUCHED = []   # waterfall items that are parks / reserves in their own right: left alone
STATS = {}


def guarded(p):
    """True for places that must never become / be tagged as a waterfall."""
    return p["subtype"] in GUARD_SUBTYPES or bool(set(p.get("interests", [])) & GUARD_TAGS)


def rows(refresh, min_sl=MIN_SL_TALL, filtered=True):
    classes = bc.subclasses(SEEDS, refresh)
    out = {}
    for k in range(0, len(classes), 60):
        values = " ".join("wd:" + c for c in classes[k:k + 60])
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c ?c2 ?h WHERE {{ ?item wdt:P31 ?seed . VALUES ?seed {{ {values} }}
  ?item wikibase:sitelinks ?sl . FILTER(?sl >= {min_sl}) ?item wdt:P625 ?coord . FILTER NOT EXISTS {{ ?item wdt:P576 [] }}
  OPTIONAL {{ ?item wdt:P17 ?c }} OPTIONAL {{ ?item wdt:P131 ?p . ?p wdt:P17 ?c2 }}
  OPTIONAL {{ ?item p:P2048/psn:P2048/wikibase:quantityAmount ?h }} }}"""
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            i = bc.qid(b["item"]["value"])
            it = out.setdefault(i, dict(sl=int(b["sl"]["value"]), wkt=b["coord"]["value"], cs=set(), h=0.0))
            if "h" in b:
                try:
                    it["h"] = max(it["h"], float(b["h"]["value"]))
                except ValueError:
                    pass
            for key in ("c", "c2"):
                if key in b:
                    it["cs"].add(bc.qid(b["c"]["value"] if key == "c" else b["c2"]["value"]))
    if not filtered:
        return out
    return {q: v for q, v in out.items() if v["sl"] >= MIN_SL or (v["h"] >= MIN_HEIGHT_M and v["sl"] >= MIN_SL_TALL)}


def collect(refresh, prev_places):
    ccmap = bc.country_map(refresh)
    r = rows(refresh)
    allr = rows(refresh, 1, False)   # existing catalog places that are waterfall items are always kept, whatever their sitelinks
    for q, v in allr.items():
        if "wd:" + q in prev_places and q not in r:
            r[q] = v
    names = ms.labels(r, refresh)
    r = {q: v for q, v in r.items() if q in names}
    scope = {i[3:] for i in bc.json.loads((bc.ROOT / "Scripts/dedupe_scope.json").read_text())}
    # existing catalog places that are themselves waterfall items
    existing = {q for q in r if "wd:" + q in prev_places}
    blocked = {q for q in existing if guarded(prev_places["wd:" + q])}
    STATS["guarded"] = sorted(blocked)
    r = {q: v for q, v in r.items() if q not in blocked}
    existing -= blocked
    sel, per = select(r, ccmap, existing)
    SELECTED.update(sel)
    STATS["per_country"], STATS["existing"] = per, existing & set(sel)
    out = []
    for q in sel:
        it = r[q]
        base = {"item": {"value": "http://www.wikidata.org/entity/" + q}, "sl": {"value": str(it["sl"])}, "coord": {"value": it["wkt"]}}
        for c in sorted(it["cs"]) or [None]:
            out.append(dict(base, c={"value": "http://www.wikidata.org/entity/" + c}) if c else base)
    print(f"  waterfalls: {len(sel)} selected ({len(existing & set(sel))} already in the catalog)", file=sys.stderr)
    return out


def select(rows_, ccmap, existing_ids):
    best = sorted(rows_, key=lambda q: (-rows_[q]["sl"], int(q[1:])))
    per, sel, new = collections.Counter(), [], 0
    for q in best:
        cs = sorted(ccmap[c][0] for c in rows_[q]["cs"] if c in ccmap)
        cc = cs[0] if cs else "??"
        if q in existing_ids:
            sel.append(q)
            continue
        if per[cc] >= PER_COUNTRY or new >= LIMIT:
            continue
        per[cc] += 1
        new += 1
        sel.append(q)
    return sel, per


def retype(places):
    """Existing places that are waterfall items: generic landmarks become subtype waterfall; every waterfall-subtype place is tagged.
    Never touches a guarded place (city, capital, airport, cities/capitals/regionalCities)."""
    n = t = 0
    for p in places:
        if p["subtype"] != "waterfall" and "waterfalls" in p.get("interests", []) and not (p["id"][3:] in SELECTED and p["kind"] == "landmark" and p["subtype"] in GENERIC):
            # a park / reserve / protected area that is also a waterfall item keeps its own type and gets no waterfall tag
            tags = [i for i in p["interests"] if i != "waterfalls"]
            if tags: p["interests"] = tags
            else: del p["interests"]
            UNTOUCHED.append((p["id"], p["name"], p["subtype"]))
        if guarded(p):
            if "waterfalls" in p.get("interests", []):  # guard: never tag a city / capital / airport
                tags = [i for i in p["interests"] if i != "waterfalls"]
                if tags: p["interests"] = tags
                else: del p["interests"]
                GUARD_HITS.append((p["id"], p["name"], p["subtype"]))
            continue
        if p["id"][3:] in SELECTED and p["kind"] == "landmark" and p["subtype"] in GENERIC and "caves" not in p.get("interests", []):
            p["subtype"] = "waterfall"
            n += 1
        if p["subtype"] == "waterfall" and "waterfalls" not in p.get("interests", []):
            tags = set(p.get("interests", [])) | {"waterfalls"}
            p["interests"] = [i for i in bc.INTEREST_ORDER if i in tags]
            t += 1
    print(f"  waterfall subtype set on {n} existing places, tag added to {t}", file=sys.stderr)
    return n


if __name__ == "__main__":
    import json
    prev = {p["id"]: p for p in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]}
    ccmap = bc.country_map(False)
    r = rows(False)
    print("candidates", len(r))
    for sl in (8, 10, 15, 20, 25, 30, 40):
        print(" sl>=", sl, sum(1 for v in r.values() if v["sl"] >= sl), " (+tall)", sum(1 for v in r.values() if v["sl"] >= sl or v["h"] >= MIN_HEIGHT_M))
    print("existing in catalog:", [(q, prev["wd:" + q]["name"], prev["wd:" + q]["subtype"]) for q in r if "wd:" + q in prev][:60])
