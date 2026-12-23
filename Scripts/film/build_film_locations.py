#!/usr/bin/env python3
"""Film-locations CANDIDATES (read-only: writes only Scripts/film/*.json, never catalog.json or the app bundle).
Wikidata (CC0) only, generic client via build_catalog.sparql (cached in Scripts/.cache).
  1. Wikidata rule set: P915 filming location of films/series with >= 30 sitelinks, reversed to places; owner rule: only a concrete point with
     coordinates and a country (specific site classes, never country/state/region/city level), location >= 10 sitelinks, per-film cap 8, at most
     3 titles per place by film popularity.
  2. Curated list (Scripts/film/curated_seed.py): every entry is looked up in Wikidata by exact English label, must have coordinates, a country
     matching the expected ISO code and a specific-place class; film titles are resolved the same way; entries that fail are dropped and listed.
  3. Merge by place QID; every title carries its IMDb id (P345, validated ^tt\\d{7,9}$) or null.
Outputs: Scripts/film/curated_film_locations.json, Scripts/film/film_candidates.json, Scripts/film/film_candidates_report.txt.
Usage: python3 Scripts/film/build_film_locations.py"""
import collections, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE)); sys.path.insert(0, HERE)
import build_catalog as bc
import catalog_io
import probe_film_locations as pf
from curated_seed import SEED as RAW_SEED
SEED = [tuple(e) if len(e) == 5 else tuple(e) + (None,) for e in RAW_SEED]

Q = bc.qid
IMDB = re.compile(r"^tt\d{7,9}$")
WORK_CLASSES = {"Q11424": 4, "Q5398426": 4, "Q24856": 5, "Q196600": 3, "Q1259759": 4, "Q15416": 3, "Q506240": 4, "Q21191270": 3, "Q63952888": 2, "Q13593818": 5}
CAT_PATH = os.path.join(HERE, "..", "..", "Roampass", "Resources", "catalog.json")


def batches(seq, n):
    seq = list(seq)
    for i in range(0, len(seq), n):
        yield seq[i:i + n]


def by_labels(labels, extra=""):
    out = collections.defaultdict(dict)
    for b in batches(sorted(set(labels)), 40):
        vals = " ".join('"%s"@%s' % (l.replace('"', '\\"'), lg) for l in b for lg in ("en", "mul"))
        q = f"""SELECT ?lab ?i ?sl ?coord ?cls ?iso ?imdb WHERE {{ VALUES ?lab {{ {vals} }} ?i rdfs:label ?lab; wikibase:sitelinks ?sl .
  OPTIONAL {{ ?i wdt:P625 ?coord }} OPTIONAL {{ ?i wdt:P31 ?cls }} OPTIONAL {{ ?i wdt:P17/wdt:P297 ?iso }} OPTIONAL {{ ?i wdt:P345 ?imdb }} {extra} }}"""
        for r in bc.sparql(q)["results"]["bindings"]:
            lab, i = r["lab"]["value"], Q(r["i"]["value"])  # en and mul labels both match
            it = out[lab].setdefault(i, dict(qid=i, sl=int(r["sl"]["value"]), wkt=None, cls=set(), iso=set(), imdb=set()))
            if "coord" in r: it["wkt"] = r["coord"]["value"]
            if "cls" in r: it["cls"].add(Q(r["cls"]["value"]))
            if "iso" in r: it["iso"].add(r["iso"]["value"])
            if "imdb" in r: it["imdb"].add(r["imdb"]["value"])
    return out


SEARCH_CACHE = os.path.join(pf.CACHE, "search.json")
_search = json.load(open(SEARCH_CACHE)) if os.path.exists(SEARCH_CACHE) else {}


def search(label):
    """wbsearchentities (English, top 7) -> QIDs; cached. Used only when the exact English label does not resolve."""
    import time, urllib.parse, urllib.request
    if label not in _search:
        url = "https://www.wikidata.org/w/api.php?" + urllib.parse.urlencode(
            {"action": "wbsearchentities", "search": label, "language": "en", "uselang": "en", "limit": 7, "format": "json"})
        for attempt in range(3):
            try:
                time.sleep(2.0)
                req = urllib.request.Request(url, headers={"User-Agent": bc.USER_AGENT})
                _search[label] = [x["id"] for x in json.load(urllib.request.urlopen(req, timeout=60)).get("search", [])]
                break
            except Exception as e:
                print("  search retry", label, repr(e)[:80], file=sys.stderr); time.sleep(20)
        else:
            return []   # failed (rate limit): do not cache, a rerun retries
        json.dump(_search, open(SEARCH_CACHE, "w"))
    return _search[label]


def attrs(qids):
    out = {}
    for b in batches(sorted(set(qids)), 60):
        q = f"""SELECT ?i ?sl ?coord ?cls ?iso ?imdb WHERE {{ VALUES ?i {{ {" ".join("wd:" + x for x in b)} }} ?i wikibase:sitelinks ?sl .
  OPTIONAL {{ ?i wdt:P625 ?coord }} OPTIONAL {{ ?i wdt:P31 ?cls }} OPTIONAL {{ ?i wdt:P17/wdt:P297 ?iso }} OPTIONAL {{ ?i wdt:P345 ?imdb }} }}"""
        for r in bc.sparql(q)["results"]["bindings"]:
            i = Q(r["i"]["value"])
            it = out.setdefault(i, dict(qid=i, sl=int(r["sl"]["value"]), wkt=None, cls=set(), iso=set(), imdb=set()))
            if "coord" in r: it["wkt"] = r["coord"]["value"]
            if "cls" in r: it["cls"].add(Q(r["cls"]["value"]))
            if "iso" in r: it["iso"].add(r["iso"]["value"])
            if "imdb" in r: it["imdb"].add(r["imdb"]["value"])
    return out


def imdb_for(qids):
    out = {}
    for b in batches(sorted(qids), 150):
        q = "SELECT ?i ?imdb WHERE { VALUES ?i { %s } ?i wdt:P345 ?imdb }" % " ".join("wd:" + x for x in b)
        for r in bc.sparql(q)["results"]["bindings"]:
            v = r["imdb"]["value"]
            if IMDB.match(v):
                out.setdefault(Q(r["i"]["value"]), v)
    return out


def iso_of(qids):
    out = collections.defaultdict(set)
    for b in batches(sorted(qids), 150):
        q = "SELECT ?i ?iso WHERE { VALUES ?i { %s } ?i wdt:P17/wdt:P297 ?iso }" % " ".join("wd:" + x for x in b)
        for r in bc.sparql(q)["results"]["bindings"]:
            out[Q(r["i"]["value"])].add(r["iso"]["value"])
    return out


def coords(wkt):
    m = re.match(r"Point\(([-\d.eE]+) ([-\d.eE]+)\)", wkt or "")
    return (round(float(m.group(2)), 5), round(float(m.group(1)), 5)) if m else None


def main():
    d = pf.load()
    C, L, F, pr = d["classes"], d["locs"], d["films"], d["pairs"]
    cat = {x["id"]: x for x in catalog_io.load_places()}
    bucket = {i: pf.bucket(v, C) for i, v in L.items()}
    iso = iso_of({i for i, b in bucket.items() if b == "want"})

    # ---- 1. Wikidata rule set
    perloc = collections.defaultdict(list)
    for f, sl, l in pr:
        perloc[l].append((sl, f))
    cand = {l: sorted(fl, reverse=True) for l, fl in perloc.items()
            if bucket[l] == "want" and L[l]["sl"] >= 10 and iso.get(l) and L[l]["wkt"]}
    perfilm = collections.defaultdict(list)
    for l, fl in cand.items():
        for sl, f in fl:
            perfilm[f].append((L[l]["sl"], l))
    # owner rule: a concrete point, never a region. Whole islands over 150 km2, ranges, rivers, peninsulas, archipelagos, villages and
    # administrative entities are dropped from the automatic set (hand-picked curated entries are judged separately)
    REGIONAL = ("mountain range", "massif", "river", "peninsula", "archipelago", "administrative", "village", "territory", "dependency", "valley system")
    def regional(l):
        return any(k in (C.get(c) or c).lower() for c in L[l]["cls"] for k in REGIONAL)
    area = {}
    islands = [l for l in cand if any("island" in (C.get(c) or c).lower() for c in L[l]["cls"])]
    for bt in batches(islands, 100):
        q = "SELECT ?i ?a WHERE { VALUES ?i { %s } ?i p:P2046/psn:P2046/wikibase:quantityAmount ?a }" % " ".join("wd:" + x for x in bt)
        for r in bc.sparql(q)["results"]["bindings"]:
            area[Q(r["i"]["value"])] = max(area.get(Q(r["i"]["value"]), 0), float(r["a"]["value"]))
    def too_big_island(l):
        return l in islands and (area.get(l, 0) > 150e6 or l not in area)   # unknown size: drop (can be curated by hand)
    cand = {l: fl for l, fl in cand.items() if not regional(l) and not too_big_island(l)}
    perfilm = collections.defaultdict(list)
    for l, fl in cand.items():
        for sl, f in fl:
            perfilm[f].append((L[l]["sl"], l))
    keep = {l for f, ll in perfilm.items() for _, l in sorted(ll, reverse=True)[:8]}
    wd_rule = {l: cand[l] for l in keep}
    print("wikidata rule places:", len(wd_rule))

    # ---- 2. curated: resolve films, then places
    film_labels = sorted({t for _, _, ts, _, _ in SEED for t in ts})
    fm = by_labels(film_labels)
    films, film_drop = {}, {}
    for lab in film_labels:
        best = None
        pool = list(fm.get(lab, {}).values())
        if not any(max((WORK_CLASSES.get(c, 0) for c in it["cls"]), default=0) for it in pool):
            pool += list(attrs(search(lab)).values())
        for it in pool:
            pr_ = max((WORK_CLASSES.get(c, 0) for c in it["cls"]), default=0)
            key = (it["sl"] >= 5, pr_, it["sl"])
            if pr_ and it["sl"] >= 5 and (best is None or key > best[0]):
                best = (key, it)
        if best:
            films[lab] = best[1]
        else:
            film_drop[lab] = "no Wikidata item with this exact English label and a film/series class"
    places, dropped = {}, []
    pm = by_labels([n for n, _, _, _, _ in SEED])
    for name, cc, titles, why, near in SEED:
        pool = list(pm.get(name, {}).values())
        items = [it for it in pool if it["wkt"] and cc in it["iso"]]
        if not items:
            pool += list(attrs(search(name)).values())   # label missing/ambiguous in English: use search, same checks
        items = [it for it in pool if it["wkt"]]
        if near:
            items = [it for it in items if coords(it["wkt"]) and abs(coords(it["wkt"])[0] - near[0]) < 1.5 and abs(coords(it["wkt"])[1] - near[1]) < 1.5]
        if not pool:
            dropped.append((name, "no Wikidata item found")); continue
        if not items:
            dropped.append((name, "item found but no coordinates")); continue
        ok = [it for it in items if cc in it["iso"]]
        if not ok:
            dropped.append((name, "no match with country %s (found %s)" % (cc, sorted({x for it in items for x in it["iso"]})))); continue
        it = max(ok, key=lambda x: x["sl"])
        classes = it["cls"]
        places[it["qid"]] = dict(name=name, qid=it["qid"], cc=cc, titles=titles, why=why, sl=it["sl"], cls=classes, wkt=it["wkt"])
    # class labels for verification
    cl = pf.class_labels({c for p in places.values() for c in p["cls"]})
    curated = []
    for q, p in places.items():
        v = dict(cls={c for c in p["cls"]}, wkt=p["wkt"])
        labels = [cl.get(c, c) for c in p["cls"]]
        hard = {"country", "sovereign state", "state", "province", "region", "county", "city", "big city", "largest city", "metropolis", "megacity",
                "capital", "national capital", "film studio", "sound stage", "town", "human settlement", "municipality", "commune of france"}
        if all(l.lower() in hard for l in labels):
            dropped.append((p["name"], "class %s is country/region/city/studio level" % labels)); continue
        ts = []
        for t in p["titles"]:
            if t in films:
                ts.append(films[t])
            else:
                film_drop.setdefault(t, "unresolved")
        if not ts:
            dropped.append((p["name"], "no film title resolved")); continue
        curated.append(dict(place=p["name"], qid=q, lat_lon=coords(p["wkt"]), country=p["cc"], classes=sorted(labels), why=p["why"],
                            sitelinks=p["sl"], in_catalog=("wd:" + q) in cat, titles=ts))
    imdb_ids = imdb_for({t["qid"] for c in curated for t in c["titles"]})
    for c in curated:
        c["filmTitles"] = [dict(title=lab_for(t, films), qid=t["qid"], imdb=imdb_ids.get(t["qid"])) for t in sorted(c["titles"], key=lambda x: -x["sl"])[:3]]
        del c["titles"]
    # ---- merge
    imdb_wd = imdb_for({f for l in wd_rule.values() for _, f in l[:3]})
    merged = {}
    for l, fl in wd_rule.items():
        merged[l] = dict(place=L[l]["label"], qid=l, country=sorted(iso[l])[0], classes=sorted(C.get(c, c) for c in L[l]["cls"]), sitelinks=L[l]["sl"],
                         lat_lon=coords(L[l]["wkt"]), in_catalog=("wd:" + l) in cat, source="wikidata",
                         filmTitles=[dict(title=F.get(f, {}).get("label", f), qid=f, imdb=imdb_wd.get(f), sl=sl) for sl, f in fl[:3]])
    for c in curated:
        e = merged.get(c["qid"])
        if e:
            e["source"] = "both"
            have = {t["qid"] for t in e["filmTitles"]}
            for t in c["filmTitles"]:
                if t["qid"] not in have and len(e["filmTitles"]) < 3:
                    e["filmTitles"].append(t)
            e["why"] = c["why"]
        else:
            merged[c["qid"]] = dict(c, source="curated")
            merged[c["qid"]].pop("lat_lon", None); merged[c["qid"]]["lat_lon"] = c["lat_lon"]
    # ---- frozen selection consumed by the catalog builder (Scripts/film_set.py): one place, all its titles (up to 6, by popularity)
    OWNER_DROPPED_TITLES = {("Q3569306", "Q117662601")}   # (place, film item): Harry Potter TV series (HBO, 2026) on Windsor Great Park: bare label misleads (owner 2026-12-15)
    OWNER_DROPPED = {"Q55885851", "Q131315947", "Q1859009"}   # Sycamore Gap Tree, Hotel Sidi Driss, Popeye Village (owner 2026-12-15)
    titles_of = {}
    for l, fl in perloc.items():
        for sl, f in fl:
            lab = F.get(f, {}).get("label", f)
            if not re.fullmatch(r"Q\d+", lab):
                titles_of.setdefault(l, {})[f] = (sl, lab)
    for q, p in places.items():
        for t in p["titles"]:
            if t in films:
                titles_of.setdefault(q, {})[films[t]["qid"]] = (films[t]["sl"], lab_for(films[t], films))
    frozen, picked = [], []
    for e in sorted(merged.values(), key=lambda e: int(e["qid"][1:])):
        if e["qid"] in OWNER_DROPPED:
            continue
        items = {fq: [sl, lab] for fq, (sl, lab) in titles_of.get(e["qid"], {}).items() if (e["qid"], fq) not in OWNER_DROPPED_TITLES}
        sep = lambda lab, s: lab.startswith(s) and lab[len(s):len(s) + 1] in " :\u2013-("
        for fq, (sl, lab) in list(items.items()):          # a series-level title replaces its film-level titles
            subs = [k for k, (s2, l2) in items.items() if k != fq and sep(l2, lab) and l2 != lab]
            for k in subs:
                items[fq][0] = max(items[fq][0], items[k][0]); del items[k]
        seen, out_t = set(), []
        for fq, (sl, lab) in sorted(items.items(), key=lambda kv: (-kv[1][0], kv[1][1])):
            if lab in seen:
                continue                                   # exact duplicate title
            seen.add(lab); out_t.append((fq, lab))
            if len(out_t) == 6:
                break
        picked.append((e, out_t))
    im = imdb_for({fq for _, ot in picked for fq, _ in ot})   # one batched lookup (P345, validated)
    for e, out_t in picked:
        frozen.append(dict(qid=e["qid"], name=e["place"], source=e["source"], classes=e["classes"][:3], films=[dict(title=lab, qid=fq, imdb=im.get(fq)) for fq, lab in out_t]))
    json.dump(dict(comment="Frozen film-location selection (own derived data from Wikidata CC0 P915 + hand-curated list, built by build_film_locations.py). One place, many films: up to 6 titles by popularity.", places=frozen),
              open(os.path.join(HERE, "film_locations.json"), "w"), ensure_ascii=False, indent=1)
    json.dump(dict(generated="candidates only, not applied", curated=curated, dropped=dropped, film_unresolved=film_drop),
              open(os.path.join(HERE, "curated_film_locations.json"), "w"), ensure_ascii=False, indent=1, sort_keys=True)
    out = sorted(merged.values(), key=lambda e: (-e["sitelinks"], e["place"]))
    json.dump(dict(count=len(out), places=out), open(os.path.join(HERE, "film_candidates.json"), "w"), ensure_ascii=False, indent=1)
    return out, curated, dropped, film_drop, cat


def lab_for(t, films):
    for lab, it in films.items():
        if it["qid"] == t["qid"]:
            return re.sub(r" \((?:film trilogy|film series|film|TV series)\)$", "", lab)
    return t["qid"]


if __name__ == "__main__":
    out, curated, dropped, film_drop, cat = main()
    print("merged", len(out), dict(collections.Counter(e["source"] for e in out)), "in catalog", sum(e["in_catalog"] for e in out), "new", sum(not e["in_catalog"] for e in out))
    print("curated kept", len(curated), "dropped", len(dropped))
    for n, r in dropped: print("  DROP", n, "|", r)
    print("film titles unresolved:", film_drop)
