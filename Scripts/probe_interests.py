#!/usr/bin/env python3
"""PROBE ONLY (does not touch catalog.json / details.sqlite): measure what Wikidata (CC0) offers for the optional
interests Mountains, Dive sites and Caves. Reuses the query cache and pacing of build_catalog.py.
Usage: python3 Scripts/probe_interests.py [mountains|dive|caves|famous|all]  -> report on stdout, data in
$PROBE_OUT (default Scripts/.cache/probe_interests.json)."""
import collections, json, os, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_catalog as b

OUT = Path(os.environ.get("PROBE_OUT", b.CACHE / "probe_interests.json"))
CAT = {p["id"]: p for p in json.loads(b.OUT.read_text(encoding="utf-8"))["places"]}
CCMAP = None
THRESH = [3, 5, 8, 10, 15, 20, 30, 50]


def ccmap():
    global CCMAP
    if CCMAP is None:
        CCMAP = b.country_map(False)
    return CCMAP


def collect(seeds, minsl, exact=False):
    """item -> dict(sl, wkt, cs) for instances of the seeds' class closure with coordinates and >= minsl sitelinks."""
    classes = list(seeds) if exact else b.subclasses(seeds, False)
    job = dict(kind="x", subtype="x", seeds=seeds, minsl=minsl, limit=10**6)
    rows = []
    for k in range(0, len(classes), 40):
        rows += b.fetch_classes(job, classes[k:k + 40], False)
    items = {}
    for r in rows:
        q = b.qid(r["item"]["value"])
        it = items.setdefault(q, dict(sl=int(r["sl"]["value"]), wkt=r["coord"]["value"], cs=set()))
        if "c" in r:
            it["cs"].add(b.qid(r["c"]["value"]))
    print(f"  {len(classes)} classes, {len(items)} items with coordinates and >= {minsl} sitelinks", file=sys.stderr)
    return items


def numeric(items, prop, unit_norm=True):
    """item -> sorted list of normalised amounts (metres for lengths/elevations) for a quantity property."""
    out = {}
    ids = sorted(items, key=lambda q: int(q[1:]))
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + q for q in ids[k:k + 300])
        q = f"SELECT ?item ?v WHERE {{ VALUES ?item {{ {values} }} ?item p:{prop}/psn:{prop}/wikibase:quantityAmount ?v }}"
        for r in b.sparql(q, False)["results"]["bindings"]:
            out.setdefault(b.qid(r["item"]["value"]), set()).add(round(float(r["v"]["value"]), 1))
    return {k: sorted(v) for k, v in out.items()}


def labels(ids):
    out = {}
    ids = sorted(ids, key=lambda q: int(q[1:]))
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + q for q in ids[k:k + 300])
        q = f'SELECT ?item ?l WHERE {{ VALUES ?item {{ {values} }} ?item rdfs:label ?l FILTER(LANG(?l) = "en") }}'
        for r in b.sparql(q, False)["results"]["bindings"]:
            out[b.qid(r["item"]["value"])] = r["l"]["value"]
    return out


def cc_of(it):
    return sorted({ccmap()[c][0] for c in it["cs"] if c in ccmap()})


def histogram(items, extra=None, name=""):
    print(f"\n{name}: sitelink thresholds (items | with coords | in catalog" + (f" | with {extra[0]}" if extra else "") + ")")
    for t in THRESH:
        sel = [q for q, it in items.items() if it["sl"] >= t]
        row = [len(sel), len(sel), sum("wd:" + q in CAT for q in sel)]
        if extra:
            row.append(sum(q in extra[1] for q in sel))
        print(f"  >= {t:>2}: " + " | ".join(str(x) for x in row))


def top(items, n, lab, extra=None, skip_catalog=False):
    rows = sorted(items.items(), key=lambda kv: -kv[1]["sl"])
    shown = 0
    for q, it in rows:
        if skip_catalog and "wd:" + q in CAT:
            continue
        e = (extra or {}).get(q)
        print(f"  {q:>10} {lab.get(q, '?')[:48]:48} sl={it['sl']:>3} {('%s' % e) if e else '':>22} {','.join(cc_of(it)) or '-':8}"
              + (" [in catalog]" if "wd:" + q in CAT else ""))
        shown += 1
        if shown >= n:
            break


def country_split(items, minsl):
    c = collections.Counter()
    for q, it in items.items():
        if it["sl"] >= minsl:
            for cc in (cc_of(it) or ["??"])[:1]:
                c[cc] += 1
    return c.most_common(15)


def mountains():
    print("\n=== A) MOUNTAINS (Q8502 + Q207326 closure) ===")
    items = collect(["Q8502", "Q207326"], 5)
    elev = numeric(items, "P2044")
    histogram(items, ("elevation", elev), "mountains")
    for t in (8, 10, 15, 20):
        sel = {q: it for q, it in items.items() if it["sl"] >= t}
        multi = sum(1 for q in sel if len(elev.get(q, [])) > 1)
        print(f"  >= {t}: multi-valued elevation {multi}; no country {sum(1 for it in sel.values() if not cc_of(it))}; "
              f"top countries {country_split(items, t)[:10]}")
    lab = labels([q for q, it in items.items() if it["sl"] >= 8])
    print("top 25 by sitelinks (elevation in m, country):")
    top(items, 25, lab, {q: v for q, v in elev.items()})
    return items, elev, lab


def caves():
    print("\n=== C) CAVES (Q35509 closure) ===")
    items = collect(["Q35509"], 3)
    length = numeric(items, "P2043"); depth = numeric(items, "P4511")
    histogram(items, ("length", length), "caves")
    for t in (5, 8, 10, 15):
        sel = [q for q, it in items.items() if it["sl"] >= t]
        print(f"  >= {t}: length {sum(q in length for q in sel)}, depth {sum(q in depth for q in sel)}, "
              f"countries {country_split(items, t)[:8]}")
    lab = labels([q for q, it in items.items() if it["sl"] >= 8])
    print("top 30 by sitelinks:")
    top(items, 30, lab, {q: f"L={length.get(q, ['-'])[0]} D={depth.get(q, ['-'])[0]}" for q in items})
    return items


def dive():
    print("\n=== B) DIVE SITES ===")
    sets = {"shipwreck Q852190": (["Q852190"], 3), "blue hole Q7180402": (["Q7180402"], 1),
            "cenote Q334743": (["Q334743"], 1), "coral reef Q11292": (["Q11292"], 3),
            "artificial reef Q985843": (["Q985843"], 1)}
    allitems = {}
    for name, (seeds, minsl) in sets.items():
        items = collect(seeds, minsl)
        print(f"\n{name} (closure): sitelink thresholds")
        for t in (1, 3, 5, 10):
            print(f"  >= {t}: {sum(1 for it in items.values() if it['sl'] >= t)}")
        for q, it in items.items():
            allitems.setdefault(q, it)
    lab = labels([q for q, it in allitems.items() if it["sl"] >= 3])
    print("\ntop 40 across the five classes:")
    top(allitems, 40, lab)
    return allitems


def famous():
    print("\n=== special sets / named checks ===")
    names = ["Great Blue Hole", "SS Thistlegorm", "Cenote Dos Ojos", "Silfra", "Barracuda Point", "USS Oriskany",
             "Mount Everest", "K2", "Kangchenjunga", "Lhotse", "Makalu", "Cho Oyu", "Dhaulagiri", "Manaslu", "Nanga Parbat",
             "Annapurna", "Gasherbrum I", "Broad Peak", "Gasherbrum II", "Shishapangma", "Aconcagua", "Denali", "Mount Kilimanjaro",
             "Mount Elbrus", "Vinson Massif", "Puncak Jaya", "Mount Kosciuszko", "Mont Blanc", "Mount Whitney"]
    for n in names:
        q = f"""SELECT ?item ?sl (SAMPLE(?e) AS ?elev) (SAMPLE(?cc) AS ?cc1) (GROUP_CONCAT(DISTINCT ?tl; SEPARATOR=", ") AS ?types) WHERE {{
  ?item rdfs:label "{n}"@en . ?item wikibase:sitelinks ?sl FILTER(?sl >= 5)
  OPTIONAL {{ ?item p:P2044/psn:P2044/wikibase:quantityAmount ?e }}
  OPTIONAL {{ ?item wdt:P17/wdt:P297 ?cc }}
  OPTIONAL {{ ?item wdt:P31 ?t . ?t rdfs:label ?tl FILTER(LANG(?tl) = "en") }} }} GROUP BY ?item ?sl"""
        rows = b.sparql(q, False)["results"]["bindings"]
        for r in rows:
            qq = b.qid(r["item"]["value"])
            print(f"  {n:18} {qq:10} sl={r['sl']['value']:>3} elev={r.get('elev', {}).get('value', '-'):>8} "
                  f"{r.get('cc1', {}).get('value', '-'):3} {'IN CATALOG' if 'wd:' + qq in CAT else '':10} {r['types']['value'][:60]}")
    # US state high points via P610 on U.S. states (Q35657)
    q = """SELECT ?s ?sl ?hp ?hpl (SAMPLE(?e) AS ?elev) WHERE { ?s wdt:P31 wd:Q35657 . ?s wdt:P610 ?hp .
  ?hp rdfs:label ?hpl FILTER(LANG(?hpl) = "en") OPTIONAL { ?hp p:P2044/psn:P2044/wikibase:quantityAmount ?e }
  ?hp wikibase:sitelinks ?sl } GROUP BY ?s ?sl ?hp ?hpl"""
    rows = b.sparql(q, False)["results"]["bindings"]
    print(f"\nUS state high points via P610: {len(rows)} rows, with elevation {sum('elev' in r for r in rows)}, "
          f"in catalog {sum('wd:' + b.qid(r['hp']['value']) in CAT for r in rows)}")
    for r in rows[:6]:
        print("   ", r["hpl"]["value"], r.get("elev", {}).get("value", "-"), r["sl"]["value"])
    # eight-thousander / Seven Summits membership via "part of" or instance-of the set items
    for setq, label in (("Q185552", "eight-thousanders"), ("Q208126", "Seven Summits")):
        q = f"SELECT ?i ?l (SAMPLE(?e) AS ?elev) WHERE {{ {{ ?i wdt:P361 wd:{setq} }} UNION {{ ?i wdt:P31 wd:{setq} }} UNION {{ ?i wdt:P4552 wd:{setq} }} " \
            f"?i rdfs:label ?l FILTER(LANG(?l) = 'en') OPTIONAL {{ ?i p:P2044/psn:P2044/wikibase:quantityAmount ?e }} }} GROUP BY ?i ?l"
        rows = b.sparql(q, False)["results"]["bindings"]
        print(f"{label} via P361/P31/P4552 of {setq}: {len(rows)} items, with elevation {sum('elev' in r for r in rows)}")


# ---- second probe: selective "big ones only" candidates ------------------------------------------------------------
MORE = {
    # name: (seeds, minsl for the survey, extra numeric props to report coverage for)
    "volcanoes (Q8072)": (["Q8072"], 5, []),
    "beaches (Q40080)": (["Q40080"], 3, []),
    "ski resorts (Q130003)": (["Q130003"], 2, []),
    "cathedrals+basilicas (Q2977, Q163687)": (["Q2977", "Q163687"], 8, []),
    "mosques (Q32815)": (["Q32815"], 8, []),
    "temples (Q44539)": (["Q44539"], 8, []),
    "shrines (Q697295)": (["Q697295"], 6, []),
    "monasteries+abbeys (Q44613, Q160742)": (["Q44613", "Q160742"], 8, []),
    "synagogues (Q34627)": (["Q34627"], 6, []),
    "pilgrimage sites (Q15135589)": (["Q15135589"], 5, []),
    "airports (Q1248784)": (["Q1248784"], 5, ["P3872"]),
    "theme parks (Q2416723)": (["Q2416723"], 3, ["P1174"]),
    "amusement parks (Q194195)": (["Q194195"], 3, ["P1174"]),
    "zoos (Q43501)": (["Q43501"], 3, ["P1174", "P2046"]),
    "botanical gardens (Q167346)": (["Q167346"], 3, ["P1174", "P2046"]),
    "public aquariums (Q2281788)": (["Q2281788"], 3, ["P1174"]),
}
MORE_IDS = ["Q8072", "Q40080", "Q130003", "Q2977", "Q163687", "Q32815", "Q44539", "Q697295", "Q44613", "Q160742", "Q34627",
            "Q15135589", "Q1248784", "Q2416723", "Q194195", "Q43501", "Q167346", "Q2281788"]


def plain_numeric(items, prop):
    """Raw numbers of a quantity property (annual visitors, passengers, area): item -> max value."""
    out = {}
    ids = sorted(items, key=lambda q: int(q[1:]))
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + q for q in ids[k:k + 300])
        q = f"SELECT ?item ?v WHERE {{ VALUES ?item {{ {values} }} ?item p:{prop}/ps:{prop} ?v }}"
        for r in b.sparql(q, False)["results"]["bindings"]:
            try:
                v = float(r["v"]["value"])
            except ValueError:
                continue
            q_ = b.qid(r["item"]["value"])
            out[q_] = max(out.get(q_, 0), v)
    return out


def ended(ids):
    """Items with a dissolved (P576) or end time (P582) statement, or with a P1366 'replaced by'."""
    out = set()
    ids = sorted(ids, key=lambda q: int(q[1:]))
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + q for q in ids[k:k + 300])
        q = f"SELECT DISTINCT ?item WHERE {{ VALUES ?item {{ {values} }} {{ ?item wdt:P576 [] }} UNION {{ ?item wdt:P582 [] }} UNION {{ ?item wdt:P1366 [] }} }}"
        for r in b.sparql(q, False)["results"]["bindings"]:
            out.add(b.qid(r["item"]["value"]))
    return out


def survey(name, seeds, minsl, props):
    print(f"\n=== {name} ===")
    items = collect(seeds, minsl)
    print("sitelink thresholds: count | in catalog | in catalog as (subtype)")
    ths = [t for t in (2, 3, 5, 8, 10, 15, 20, 30, 50, 80) if t >= minsl]
    for t in ths:
        sel = [q for q, it in items.items() if it["sl"] >= t]
        inc = collections.Counter(CAT["wd:" + q]["subtype"] for q in sel if "wd:" + q in CAT)
        print(f"  >= {t:>2}: {len(sel):>6} | {sum(inc.values()):>4} | {dict(inc.most_common(4))}")
    # recommended threshold: smallest t with at most ~300 places
    rec = next((t for t in range(minsl, 400) if sum(1 for it in items.values() if it["sl"] >= t) <= 300), 400)
    sel = {q: it for q, it in items.items() if it["sl"] >= rec}
    gone = ended(list(sel)) if len(sel) < 2500 else set()
    cnt = collections.Counter((cc_of(it) or ["??"])[0] for it in sel.values())
    print(f"  recommended sitelinks >= {rec}: {len(sel)} places; ended/defunct among them: {len(gone)}; "
          f"no country: {cnt.get('??', 0)}; in catalog: {sum('wd:' + q in CAT for q in sel)}")
    print("  countries:", cnt.most_common(8), f"(top share {cnt.most_common(1)[0][1] / max(len(sel), 1):.0%})" if cnt else "")
    for K in (10, 15, 25):
        capped = sum(min(n, K) for n in cnt.values())
        print(f"    with per-country cap {K}: {capped}")
    extra = {}
    for prop in props:
        vals = plain_numeric(sel, prop)
        print(f"  {prop} coverage at >= {rec}: {len(vals)} of {len(sel)}")
        for q, v in vals.items():
            extra.setdefault(q, []).append(f"{prop}={v:,.0f}")
    lab = labels(list(sel))
    ranked = sorted(sel.items(), key=lambda kv: -kv[1]["sl"])[:25]
    print("  top 25:")
    for q, it in ranked:
        print(f"    {q:>10} {lab.get(q, '?')[:46]:46} sl={it['sl']:>3} {','.join(cc_of(it)) or '-':6} "
              f"{' '.join(extra.get(q, [])):26}" + (" [defunct?]" if q in gone else "") + (" [in catalog]" if "wd:" + q in CAT else ""))
    return items


def more():
    print("\n=== label check of the classes used ===")
    ids = MORE_IDS
    import urllib.parse, urllib.request
    url = "https://www.wikidata.org/w/api.php?" + urllib.parse.urlencode({"action": "wbgetentities", "ids": "|".join(ids),
          "props": "labels", "languages": "en", "format": "json"})
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": b.USER_AGENT}), timeout=60) as resp:
        ents = json.load(resp)["entities"]
    print("  " + "; ".join(f"{i}={ents.get(i, {}).get('labels', {}).get('en', {}).get('value', '??')}" for i in ids))
    for name, (seeds, minsl, props) in MORE.items():
        survey(name, seeds, minsl, props)


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    res = {}
    if what == "more":
        more()
        return
    if what in ("famous", "all"):
        famous()
    if what in ("mountains", "all"):
        res["mountains"] = mountains()[0]
    if what in ("caves", "all"):
        res["caves"] = caves()
    if what in ("dive", "all"):
        res["dive"] = dive()
    OUT.write_text(json.dumps({k: {q: [v["sl"], v["wkt"], sorted(v["cs"])] for q, v in d.items()} for k, d in res.items()}))


if __name__ == "__main__":
    main()
