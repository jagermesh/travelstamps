#!/usr/bin/env python3
"""READ-ONLY probe for a "Film locations" interest. Wikidata (CC0) only: films/series (P31 film Q11424, television series Q5398426,
television program Q15416, miniseries Q1259759, television film Q506240) with sitelinks >= 30 and P915 "filming location", reversed to
the location items. Writes Scripts/.cache-film/pairs.json (cache, git-ignored) and prints the numbers used in probe-film-locations.md.
Nothing here touches catalog.json or any bundled file. Usage: python3 Scripts/probe_film_locations.py [--refresh]"""
import collections, json, os, re, sys

import build_catalog as bc

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, ".cache-film")
REFRESH = "--refresh" in sys.argv
Q = bc.qid
MIN_FILM_SL = 30


def pairs():
    q = """SELECT ?film ?sl ?loc WHERE { VALUES ?cls { wd:Q11424 wd:Q5398426 wd:Q15416 wd:Q1259759 wd:Q506240 }
  ?film wdt:P31 ?cls; wikibase:sitelinks ?sl; wdt:P915 ?loc. FILTER(?sl>=30) }"""
    return [(Q(b["film"]["value"]), int(b["sl"]["value"]), Q(b["loc"]["value"])) for b in bc.sparql(q, REFRESH)["results"]["bindings"]]


def film_labels(ids):
    out = {}
    ids = sorted(ids)
    for k in range(0, len(ids), 200):
        v = " ".join("wd:" + i for i in ids[k:k + 200])
        q = f"""SELECT ?i ?l ?cls WHERE {{ VALUES ?i {{ {v} }} OPTIONAL {{ ?i wdt:P31 ?cls }} SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en,mul". ?i rdfs:label ?l }} }}"""
        for b in bc.sparql(q, REFRESH)["results"]["bindings"]:
            out[Q(b["i"]["value"])] = dict(label=b["l"]["value"], tv=out.get(Q(b["i"]["value"]), {}).get("tv", False) or ("cls" in b and Q(b["cls"]["value"]) in ("Q5398426", "Q15416", "Q1259759")))
    return out


def loc_info(ids):
    out = {}
    ids = sorted(ids)
    for k in range(0, len(ids), 150):
        v = " ".join("wd:" + i for i in ids[k:k + 150])
        q = f"""SELECT ?i ?l ?sl ?coord ?cls ?c WHERE {{ VALUES ?i {{ {v} }} ?i wikibase:sitelinks ?sl .
  OPTIONAL {{ ?i wdt:P625 ?coord }} OPTIONAL {{ ?i wdt:P31 ?cls }} OPTIONAL {{ ?i wdt:P17 ?c }} SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en,mul". ?i rdfs:label ?l }} }}"""
        for b in bc.sparql(q, REFRESH)["results"]["bindings"]:
            i = Q(b["i"]["value"])
            it = out.setdefault(i, dict(label="", sl=int(b["sl"]["value"]), wkt=None, cls=set(), c=set()))
            if "l" in b: it["label"] = b["l"]["value"]
            if "coord" in b: it["wkt"] = b["coord"]["value"]
            if "cls" in b: it["cls"].add(Q(b["cls"]["value"]))
            if "c" in b: it["c"].add(Q(b["c"]["value"]))
    return out


def class_labels(ids):
    out = {}
    ids = sorted(ids)
    for k in range(0, len(ids), 200):
        v = " ".join("wd:" + i for i in ids[k:k + 200])
        q = f"""SELECT ?i ?l WHERE {{ VALUES ?i {{ {v} }} SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en,mul". ?i rdfs:label ?l }} }}"""
        for b in bc.sparql(q, REFRESH)["results"]["bindings"]:
            out[Q(b["i"]["value"])] = b["l"]["value"]
    return out


def load():
    os.makedirs(CACHE, exist_ok=True)
    p = os.path.join(CACHE, "data.json")
    if os.path.exists(p) and not REFRESH:
        d = json.load(open(p))
        for v in d["locs"].values():
            v["cls"] = set(v["cls"]); v["c"] = set(v["c"])
        return d
    pr = pairs()
    films = film_labels({f for f, _, _ in pr})
    locs = loc_info({l for _, _, l in pr})
    classes = class_labels({c for v in locs.values() for c in v["cls"]} | {c for v in locs.values() for c in v["c"]})
    d = dict(pairs=pr, films=films, locs=locs, classes=classes)
    json.dump(d, open(p, "w"), default=list)
    return d


BROAD = ("country", "sovereign state", "state", "province", "region", "county", "city", "metropolis", "megacity", "capital", "municipality",
         "commune", "comune", "town", "borough", "district", "civil parish", "unparished", "ceremonial", "republic", "territory", "prefecture",
         "department", "arrondissement", "canton", "urban", "census-designated", "unincorporated", "neighborhood", "neighbourhood", "area of", "suburb")
STUDIO = ("film studio", "sound stage", "studio", "backlot", "production company")
NOISE = ("street", "road", "railway station", "station", "hotel", "airport", "aerodrome", "skyscraper", "university", "organization", "racing track",
         "company", "school", "hospital", "stadium", "office", "shopping", "prison", "building complex", "square", "")
WANT = ("film set", "castle", "chateau", "palace", "country house", "manor", "abbey", "cathedral", "church", "monastery", "temple", "mosque", "fort", "ruin",
        "archaeological", "island", "mountain", "volcano", "lake", "waterfall", "cave", "canyon", "gorge", "beach", "national park", "nature reserve",
        "park", "forest", "glacier", "fjord", "bay", "valley", "desert", "reef", "lighthouse", "world heritage", "historic house", "museum",
        "garden", "tourist", "landmark", "monument", "natural", "cliff", "peninsula", "strait", "river", "hill", "peak", "plateau", "village", "mausoleum", "tower", "dam", "ch\u00e2teau", "chapel", "villa", "mansion", "protected area", "reservoir", "ranch", "architectural ensemble", "quarry", "salt pan", "bridge", "house")


def bucket(v, C):
    labels = [C.get(c, c).lower() for c in v["cls"]]
    if not v["wkt"]:
        return "nocoord"
    # specific, wanted classes win over broad ones (a "city" that is also a "tourist destination" stays broad: no, broad wins)
    if any(any(k in l for k in STUDIO) for l in labels):
        return "studio"
    exact_broad = lambda l: any(k == l or l.endswith(" of " + k) or l.endswith(" in the united states") or l.endswith(" in " + k) for k in BROAD)
    strong_want = lambda l: any(k in l for k in ("house", "castle", "palace", "park", "abbey", "cathedral", "chateau", "ch\u00e2teau", "church", "garden", "museum"))
    if any((any(k in l for k in BROAD) and not strong_want(l) and "island country" not in l) or exact_broad(l) or l in ("country", "sovereign state") for l in labels):
        return "broad"
    if any(any(k in l for k in WANT) for l in labels):
        return "want"
    if any(any(k in l for k in NOISE) for l in labels):
        return "noise"
    return "other"


def report():
    d = load()
    C, L = d["classes"], d["locs"]
    cat = {x["id"]: x for x in json.load(open(os.path.join(HERE, "..", "Roampass", "Resources", "catalog.json")))["places"]}
    pr = d["pairs"]
    b = {i: bucket(v, C) for i, v in L.items()}
    print("## total pairs", len(pr), "films", len({f for f, _, _ in pr}), "locs", len(L), "locs in catalog", sum("wd:" + i in cat for i in L))
    print("bucket (all 30+ films):", dict(collections.Counter(b.values())))
    for n in (30, 60, 100):
        locs = {l for f, sl, l in pr if sl >= n}
        c = collections.Counter(b[l] for l in locs)
        inc = {l for l in locs if "wd:" + l in cat}
        want = {l for l in locs if b[l] == "want"}
        print(f"N={n}: films {len({f for f, sl, l in pr if sl >= n})} locs {len(locs)} buckets {dict(c)} | in catalog {len(inc)} (of which want {len(inc & want)}, broad {len([l for l in inc if b[l]=='broad'])}) | want not in catalog {len(want - inc)} with coord+country {len([l for l in want - inc if L[l]['c']])}")
    # curated proposal
    bylocfilms = collections.defaultdict(list)
    for f, sl, l in pr:
        bylocfilms[l].append((sl, f))
    def curated(min_film, min_loc, cap_film, stud=False):
        keep = {}
        for l, fl in bylocfilms.items():
            if b[l] != "want" and not ("wd:" + l in cat and b[l] in ("other", "noise") and False):
                continue
            if L[l]["sl"] < min_loc or not L[l]["c"]:
                continue
            fl = sorted(((sl, f) for sl, f in fl if sl >= min_film), reverse=True)
            if fl:
                keep[l] = fl
        # per-film cap: a film keeps its cap best locations (by location sitelinks); a location survives if at least one film keeps it
        perfilm = collections.defaultdict(list)
        for l, fl in keep.items():
            for sl, f in fl:
                perfilm[f].append((L[l]["sl"], l))
        surv = set()
        for f, ll in perfilm.items():
            for _, l in sorted(ll, reverse=True)[:cap_film]:
                surv.add(l)
        return {l: keep[l] for l in surv}, perfilm
    print("rule sweep (want only, location has country):")
    for mf in (30, 60, 100):
        for ml in (5, 10, 20):
            for cap in (5, 8, 12):
                k, _ = curated(mf, ml, cap)
                print(f"  film>={mf} loc>={ml} cap/film={cap}: {len(k)} places, in catalog {sum('wd:'+l in cat for l in k)}")
    json.dump({"b": b}, open(os.path.join(CACHE, "buckets.json"), "w"))
    return d, b, curated


def report2():
    d, b, curated = report()
    C, L, F, pr = d["classes"], d["locs"], d["films"], d["pairs"]
    cat = {x["id"]: x for x in json.load(open(os.path.join(HERE, "..", "Roampass", "Resources", "catalog.json")))["places"]}
    fsl, pf = {}, collections.defaultdict(list)
    for f, sl, l in pr:
        fsl[f] = sl; pf[f].append(l)
    lab = lambda f: F.get(f, {}).get("label", f)
    print("\nTOP 40 films/series by sitelinks (locs = P915 values; qualifying = specific 'want' places)")
    for f in sorted(fsl, key=lambda x: -fsl[x])[:40]:
        w = sorted([l for l in pf[f] if b[l] == "want"], key=lambda l: -L[l]["sl"])
        print(f"  {fsl[f]:4d} {lab(f)} | all {len(pf[f])} qualifying {len(w)} | {[L[l]['label'] for l in w[:3]]} | broad: {[L[l]['label'] for l in pf[f] if b[l]=='broad'][:3]}")
    print("\nNAMED franchises (all films matching)")
    for key in ["Lord of the Rings", "Hobbit", "Game of Thrones", "Star Wars", "Harry Potter", "Pirates of the Caribbean", "Mission: Impossible", "James Bond", "Skyfall", "Jurassic", "Mamma Mia", "Dune", "Indiana Jones", "Narnia", "Braveheart", "Gladiator", "Sound of Music"]:
        fs = [f for f in fsl if key.lower() in lab(f).lower()]
        locs = {l for f in fs for l in pf[f]}
        w = sorted([l for l in locs if b[l] == "want"], key=lambda l: -L[l]["sl"])
        print(f"  {key}: films {len(fs)} locs {len(locs)} qualifying {len(w)} {[L[l]['label'] for l in w[:4]]} broad {[L[l]['label'] for l in locs if b[l]=='broad'][:4]}")
    k, perfilm = curated(60, 10, 8)
    print("\nCountry distribution of the film>=30 qualifying set (loc>=10, cap 8):", end=" ")
    k30, _ = curated(30, 10, 8)
    cc = collections.Counter(next(iter(sorted(C.get(c, c) for c in L[l]["c"]))) for l in k30)
    print(cc.most_common(40))
    # details cost: up to 3 films per place by film sitelinks
    cost = 0
    for l, fl in k30.items():
        cost += sum(len(lab(f).encode()) + 12 for _, f in fl[:3]) + 30
    print("details cost for", len(k30), "places (titles+QIDs as JSON, up to 3):", cost, "bytes")
    print("films with no English label:", sum(1 for f in fsl if lab(f).startswith("Q")))


if __name__ == "__main__":
    report2()
