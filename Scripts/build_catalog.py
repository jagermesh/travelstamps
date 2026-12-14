#!/usr/bin/env python3
"""Build Trailstamp/Resources/catalog.json from Wikidata (CC0) via SPARQL.

Python 3 standard library only. Raw responses are cached under Scripts/.cache/
(gitignored); delete that folder or pass --refresh to re-download.

Usage:
    python3 Scripts/build_catalog.py            # build (uses cache)
    python3 Scripts/build_catalog.py --refresh  # ignore cache
    python3 Scripts/build_catalog.py --verify   # print the English label of every QID used
"""
import argparse
import datetime
import hashlib
import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CACHE = Path(__file__).resolve().parent / ".cache"
OUT = ROOT / "Trailstamp" / "Resources" / "catalog.json"
ENDPOINT = "https://query.wikidata.org/sparql"
USER_AGENT = "Trailstamp-catalog-builder/1.0 (offline iOS catalog build; Wikidata CC0 data only)"
PACE_SECONDS = 2.0

# --- Class tables (every QID verified against Wikidata labels with --verify) -------------------
# Job: kind, subtype, seeds (P31/P279* match), minimum sitelinks, row cap, optional country QID.
Q_US = "Q30"
# National parks: P31 must be one of these classes (closure of "national park" minus the junk classes below).
# US national parks are taken only from Q34918903 (the closure of Q46169 pulls in urban parks, forts, districts).
NATIONAL_EXCLUDED_CLASSES = [
    "Q8011197",    # national geopark of China
    "Q10594812",   # national urban park
    "Q26810467",   # national urban park
    "Q118256174",  # proposed national park
    "Q111594459",  # CCA Zone 1 National Park
    "Q111594558",  # CCA Zone 3 State Conservation Area
    "Q1125269",    # Indian National Parks and Wildlife Sanctuaries (aggregate)
    "Q34918903",   # handled by its own job below
]
Q_US_NATIONAL_PARK = "Q34918903"  # National Park of the United States

JOBS = [
    # national
    dict(kind="national", subtype="national_park", seeds=["Q46169"], exclude_classes=NATIONAL_EXCLUDED_CLASSES,
         not_country=Q_US, minsl=0, limit=4000),
    dict(kind="national", subtype="national_park", seeds=[Q_US_NATIONAL_PARK], exact=True, minsl=0, limit=200),
    # regional
    dict(kind="regional", subtype="state_park", seeds=["Q1761072"], minsl=0, limit=4000),
    dict(kind="regional", subtype="provincial_park", seeds=["Q52063214", "Q2006279"], minsl=0, limit=1500),
    dict(kind="regional", subtype="regional_park", seeds=["Q6063204"], minsl=2, limit=1500),
    dict(kind="regional", subtype="nature_park", seeds=["Q728904"], minsl=2, limit=1500),
    # protected
    dict(kind="protected", subtype="national_forest", seeds=["Q612741", "Q3079027"], minsl=0, limit=300),
    dict(kind="protected", subtype="national_monument", seeds=["Q893775"], minsl=0, limit=300),
    dict(kind="protected", subtype="national_seashore", seeds=["Q941043"], minsl=0, limit=50),
    dict(kind="protected", subtype="national_recreation_area", seeds=["Q1132998"], minsl=0, limit=150),
    dict(kind="protected", subtype="national_preserve", seeds=["Q841646"], minsl=0, limit=50),
    dict(kind="protected", subtype="wildlife_refuge", seeds=["Q1410668"], minsl=3, limit=250),
    dict(kind="protected", subtype="wilderness", seeds=["Q27995042", "Q2445527"], minsl=2, limit=250),
    dict(kind="protected", subtype="marine_protected_area", seeds=["Q1367500", "Q1185274", "Q2616170"], minsl=1, limit=200),
    dict(kind="protected", subtype="nature_reserve", seeds=["Q179049", "Q544008"], minsl=8, limit=800),
    # landmark: main World Heritage inscriptions only (items that are "part of" something are serial-site components)
    dict(kind="landmark", subtype="world_heritage", property="P1435", value="Q9259", no_part_of=True, minsl=0, limit=1300),
    dict(kind="landmark", subtype="landmark", seeds=["Q2319498", "Q1128637"], exact=True, minsl=25, limit=500),
    dict(kind="landmark", subtype="tourist_attraction", seeds=["Q570116"], exact=True, minsl=60, limit=300),
    dict(kind="landmark", subtype="tower", seeds=["Q12518"], minsl=25, limit=250),
    dict(kind="landmark", subtype="bridge", seeds=["Q12280"], minsl=25, limit=200),
    dict(kind="landmark", subtype="monument", seeds=["Q4989906", "Q179700", "Q5003624"], minsl=25, limit=350),
    dict(kind="landmark", subtype="gate", seeds=["Q82117"], minsl=25, limit=60),
    dict(kind="landmark", subtype="archaeological_site", seeds=["Q839954", "Q1081138"], minsl=30, limit=300),
    dict(kind="landmark", subtype="castle", seeds=["Q23413", "Q16560", "Q1785071"], minsl=40, limit=250),
    dict(kind="landmark", subtype="temple", seeds=["Q44539", "Q16970", "Q5393308"], minsl=50, limit=250),
    dict(kind="landmark", subtype="cathedral", seeds=["Q2977"], exact=True, minsl=45, limit=120),
    dict(kind="landmark", subtype="mosque", seeds=["Q32815"], exact=True, minsl=45, limit=80),
    dict(kind="landmark", subtype="skyscraper", seeds=["Q11303"], minsl=40, limit=100),
    dict(kind="landmark", subtype="lighthouse", seeds=["Q39715"], minsl=25, limit=60),
    dict(kind="landmark", subtype="waterfall", seeds=["Q34038"], minsl=40, limit=100),
]

# Small override table (each QID verified by English label with --verify). These items exist on Wikidata
# but are not reachable through the class rules above (wrong class, or no coordinates on the "national park" item).
OVERRIDES = {
    "Q712296": dict(kind="national", subtype="national_park"),    # Lake Clark National Park and Preserve
    "Q7011245": dict(kind="national", subtype="national_park"),   # New River Gorge National Park and Preserve
    # Virgin Islands National Park: carries a wrong "dissolved 2017" (P576) statement; overrides skip the dissolved filter.
    "Q491005": dict(kind="national", subtype="national_park"),
    # Basilica and Expiatory Church of the Holy Family; the label "Sagrada Família" belongs to a neighbourhood item.
    "Q48435": dict(kind="landmark", subtype="basilica", name="Sagrada Família"),
}
KIND_PRIORITY = {"national": 0, "regional": 1, "protected": 2, "landmark": 3}

# Direct P31 classes that imply a biome (verified with --verify).
TYPE_BIOME = {
    "Q35666": "glacier", "Q8072": "volcano", "Q8514": "desert", "Q23397": "lake",
    "Q35509": "cave", "Q170321": "wetland", "Q40080": "coast", "Q23442": "coast",
    "Q8502": "mountain", "Q4421": "forest", "Q34038": "canyon",  # waterfall: closest existing biome
    "Q150784": "canyon",
    "Q23413": "historic", "Q16560": "historic", "Q839954": "historic", "Q1081138": "historic",
    "Q44539": "historic", "Q16970": "historic", "Q12518": "monument", "Q12280": "monument",
    "Q4989906": "monument", "Q179700": "monument", "Q39715": "monument", "Q11303": "city",
}
SUBTYPE_BIOME = {
    "national_seashore": "coast", "marine_protected_area": "coast", "national_forest": "forest",
    "wilderness": "mountain", "wildlife_refuge": "wetland", "archaeological_site": "historic",
    "castle": "historic", "temple": "historic", "tower": "monument", "bridge": "monument",
    "skyscraper": "city", "lighthouse": "coast", "monument": "monument", "basilica": "historic",
    "cathedral": "historic", "mosque": "historic", "gate": "historic", "waterfall": "canyon",
}
NAME_BIOME = [
    (r"\bglacier|icefield", "glacier"), (r"volcan|\bvolcano|\bcrater", "volcano"),
    (r"canyon|gorge|\bgulch", "canyon"), (r"\bdesert|\bdunes?\b", "desert"),
    (r"\bcaves?\b|\bcaverns?\b", "cave"), (r"swamp|marsh|wetland|everglades|\bbog\b|mangrove", "wetland"),
    (r"\blakes?\b|\blago\b|\blac\b", "lake"),
    (r"coast|beach|\bbay\b|seashore|\bisland|\breef|marine|\bcape\b|archipelago|\bsea\b", "coast"),
    (r"mountain|\bmount\b|\bmt\.? |peak|alps|massif|range|\bhills?\b|plateau", "mountain"),
    (r"historic|old town|ancient|archaeolog|\bruins?\b|fort\b|castle|palace|temple", "historic"),
    (r"forest|woods?\b|woodland|jungle", "forest"),
    (r"prairie|steppe|grassland|savann?a|plains", "plains"),
]
REGIONAL_LABEL = {"US": "State Parks", "CA": "Provincial Parks", "AU": "State Parks",
                  "DE": "Nature Parks", "GB": "Regional Parks"}
DEFAULT_REGIONAL_LABEL = "Regional Parks"


def all_qids():
    ids = CRIMEA_ENTITIES | {TRANSPARENT_REGION} | set(TYPE_BIOME) | set(OVERRIDES) | set(NATIONAL_EXCLUDED_CLASSES)
    for j in JOBS:
        ids.update(j.get("seeds", []))
        if j.get("not_country"):
            ids.add(j["not_country"])
        ids.update(j.get("exclude_classes", []))
        if "value" in j:
            ids.add(j["value"])
    return sorted(ids)


# --- HTTP / cache ------------------------------------------------------------------------------
_last_call = [0.0]


def sparql(query, refresh=False):
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / (hashlib.sha1(query.encode()).hexdigest() + ".json")
    if path.exists() and not refresh:
        return json.loads(path.read_text(), strict=False)
    payload = urllib.parse.urlencode({"query": query, "format": "json"}).encode()
    delay = 5.0
    for attempt in range(3):
        wait = PACE_SECONDS - (time.time() - _last_call[0])
        if wait > 0:
            time.sleep(wait)
        _last_call[0] = time.time()
        req = urllib.request.Request(ENDPOINT, data=payload, headers={"User-Agent": USER_AGENT, "Accept": "application/sparql-results+json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                body = resp.read().decode("utf-8")
            data = json.loads(body, strict=False)
            path.write_text(body)
            return data
        except urllib.error.HTTPError as e:
            retry_after = e.headers.get("Retry-After")
            if e.code in (429, 503) or e.code >= 500:
                sleep = float(retry_after) if retry_after and retry_after.isdigit() else delay
                sleep = min(sleep, 60.0)
                print(f"  attempt {attempt + 1}/3: HTTP {e.code}, retry in {sleep:.0f}s", file=sys.stderr)
                time.sleep(sleep)
                delay *= 2
                continue
            raise
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as e:
            print(f"  attempt {attempt + 1}/3: {type(e).__name__}: {e}, retry in {delay:.0f}s", file=sys.stderr)
            time.sleep(delay)
            delay *= 2
    raise RuntimeError("query failed after retries")


# --- Queries -----------------------------------------------------------------------------------
def subclasses(seeds, refresh):
    """All classes at or below the seeds (cheap query; the heavy part is avoided by matching P31 directly)."""
    values = " ".join("wd:" + x for x in seeds)
    q = f"SELECT DISTINCT ?c WHERE {{ VALUES ?s {{ {values} }} ?c wdt:P279* ?s }}"
    return sorted({qid(b["c"]["value"]) for b in sparql(q, refresh)["results"]["bindings"]})


def qid(uri):
    return uri.rsplit("/", 1)[1]


def job_query(job, classes=None):
    """Step 1: light query returning only item, sitelinks, coordinate and country QID (no label joins)."""
    if classes:
        values = " ".join("wd:" + c for c in classes)
        match = f"?item wdt:P31 ?seed . VALUES ?seed {{ {values} }}"
    else:
        match = f"?item wdt:{job['property']} wd:{job['value']} ."
    extra = ""
    if job.get("country"):
        extra += f"?item wdt:P17 wd:{job['country']} ."
    if job.get("not_country"):
        extra += f"FILTER NOT EXISTS {{ ?item wdt:P17 wd:{job['not_country']} }} "
    if job.get("no_part_of"):
        extra += "FILTER NOT EXISTS { ?item wdt:P361 [] } "
    return f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{
  {match}
  ?item wikibase:sitelinks ?sl . FILTER(?sl >= {job['minsl']})
  ?item wdt:P625 ?coord .
  {extra}
  OPTIONAL {{ ?item wdt:P17 ?c }}
}}"""


CHUNK = 60


def fetch_classes(job, classes, refresh):
    """Query a class chunk; on failure split it in half (a single failing class is an error)."""
    try:
        return sparql(job_query(job, classes), refresh)["results"]["bindings"]
    except Exception as e:
        if len(classes) == 1:
            raise
        print(f"  chunk of {len(classes)} classes failed ({type(e).__name__}); splitting", file=sys.stderr)
        mid = len(classes) // 2
        return fetch_classes(job, classes[:mid], refresh) + fetch_classes(job, classes[mid:], refresh)


def run_job(job, refresh):
    """Return {item_qid: (sitelinks, coord_wkt, set(country_qids))} for the top `limit` items by sitelinks."""
    if "seeds" in job:
        if job.get("exact"):
            classes = list(job["seeds"])
        else:
            classes = [c for c in subclasses(job["seeds"], refresh) if c not in job.get("exclude_classes", [])]
        print(f"  {len(classes)} classes", file=sys.stderr)
        rows = []
        for k in range(0, len(classes), CHUNK):
            rows += fetch_classes(job, classes[k:k + CHUNK], refresh)
    else:
        rows = sparql(job_query(job), refresh)["results"]["bindings"]
    found = {}
    for b in rows:
        q = qid(b["item"]["value"])
        it = found.setdefault(q, [int(b["sl"]["value"]), b["coord"]["value"], set()])
        if "c" in b:
            it[2].add(qid(b["c"]["value"]))
    keep = sorted(found, key=lambda q: (-found[q][0], int(q[1:])))[:job["limit"]]
    return {q: found[q] for q in keep}


def country_map(refresh):
    """QID -> (alpha-2 code, English name) for every entity with an ISO 3166-1 alpha-2 code."""
    q = ('SELECT ?c ?cc ?name WHERE { ?c wdt:P297 ?cc . ?c rdfs:label ?name . FILTER(LANG(?name) = "en") '
         'FILTER NOT EXISTS { ?c wdt:P576 [] } FILTER NOT EXISTS { ?c wdt:P582 [] } }')
    out = {}
    for b in sparql(q, refresh)["results"]["bindings"]:
        out.setdefault(qid(b["c"]["value"]), (b["cc"]["value"], b["name"]["value"]))
    return out


def details(qids, refresh):
    """Step 3: English label, dissolved flag and direct P31 classes, in small VALUES chunks."""
    info = {}
    qids = sorted(qids, key=lambda q: int(q[1:]))
    for k in range(0, len(qids), 300):
        values = " ".join("wd:" + q for q in qids[k:k + 300])
        q = f"""SELECT ?item ?name ?d ?t WHERE {{ VALUES ?item {{ {values} }}
  ?item rdfs:label ?name . FILTER(LANG(?name) = "en")
  OPTIONAL {{ ?item wdt:P576 ?d }} OPTIONAL {{ ?item wdt:P1366 ?d }} OPTIONAL {{ ?item wdt:P31 ?t }} }}"""
        for b in sparql(q, refresh)["results"]["bindings"]:
            d = info.setdefault(qid(b["item"]["value"]), dict(name=b["name"]["value"], dissolved=False, types=set()))
            if "d" in b:
                d["dissolved"] = True
            if "t" in b:
                d["types"].add(qid(b["t"]["value"]))
    return info


# --- Build -------------------------------------------------------------------------------------
def parse_point(wkt):
    m = re.match(r"Point\(\s*(-?[\d.eE+-]+)\s+(-?[\d.eE+-]+)\s*\)", wkt)
    if not m:
        return None
    lon, lat = float(m.group(1)), float(m.group(2))
    if not (-90 <= lat <= 90 and -180 <= lon <= 180):
        return None
    return round(lat, 4), round(lon, 4)


def biome_for(kind, subtype, name, types):
    for t in sorted(types):
        if t in TYPE_BIOME:
            return TYPE_BIOME[t]
    if subtype in SUBTYPE_BIOME:
        return SUBTYPE_BIOME[subtype]
    low = name.lower()
    for pattern, biome in NAME_BIOME:
        if re.search(pattern, low):
            return biome
    return "monument" if kind == "landmark" else "forest"


def override_rows(refresh):
    """Step 1 for the OVERRIDES table: sitelinks, coordinate and country of the listed items."""
    values = " ".join("wd:" + q for q in OVERRIDES)
    q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ {values} }}
  ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
    found = {}
    for b in sparql(q, refresh)["results"]["bindings"]:
        it = found.setdefault(qid(b["item"]["value"]), [int(b["sl"]["value"]), b["coord"]["value"], set()])
        if "c" in b:
            it[2].add(qid(b["c"]["value"]))
    return found


def countries_via_location(qids, ccmap, refresh):
    """For items without a current country: walk P131 (located in) up to something with a current P17."""
    out = {}
    qids = sorted(qids, key=lambda q: int(q[1:]))
    for k in range(0, len(qids), 200):
        values = " ".join("wd:" + q for q in qids[k:k + 200])
        q = f"SELECT DISTINCT ?item ?c WHERE {{ VALUES ?item {{ {values} }} ?item wdt:P131+ ?x . ?x wdt:P17 ?c }}"
        for b in sparql(q, refresh)["results"]["bindings"]:
            c = qid(b["c"]["value"])
            if c in ccmap:
                out.setdefault(qid(b["item"]["value"]), set()).add(c)
    return out


# Territories that are not subdivisions of another ISO country: the territory name is the region.
TERRITORY_CODES = {"AS", "VI", "PR", "GU", "MP", "UM", "GL", "FO", "AW", "BM", "KY", "GI", "IM", "JE", "GG",
                   "HK", "MO", "NC", "PF", "RE", "GP", "MQ", "GF", "YT", "CW", "SX", "FK", "PM", "WF", "AX"}


TRANSPARENT_REGION = "Q212429"  # metropolitan France

# Crimea (owner decision: internationally recognised borders). A place located in any of these Wikidata entities
# gets countryCodes ["UA"] only, and its region becomes the Ukrainian first-level name below.
CRIMEA_AUTONOMOUS_REPUBLIC = "Q756294"  # Autonomous Republic of Crimea
CRIMEA_RUSSIAN_CLAIM = "Q15966495"      # Republic of Crimea (unrecognised Russian division, same territory)
CRIMEA_SEVASTOPOL = "Q7525"             # Sevastopol
CRIMEA_PENINSULA = "Q7835"              # Crimea
CRIMEA_ENTITIES = {CRIMEA_AUTONOMOUS_REPUBLIC, CRIMEA_RUSSIAN_CLAIM, CRIMEA_SEVASTOPOL, CRIMEA_PENINSULA}


def regions_for(qids, ccmap, refresh):
    """First-level administrative division per item.

    Walk up P131 (located in; P276 as a fallback for the item itself) level by level with small VALUES queries
    (property paths are too slow on the public endpoint). Every ancestor whose own parent is a country is a
    first-level division. With several candidates the one with the most sitelinks wins, then the alphabetically
    first label, so the result is deterministic. Ancestor lookups are shared and cached.
    """
    parents = {}     # node -> set of parent qids
    country_ids = set()
    todo = sorted(set(qids), key=lambda q: int(q[1:]))
    depth = 0
    while todo and depth < 8:
        print(f"  region walk depth {depth}: {len(todo)} nodes", file=sys.stderr)
        nxt = set()
        for k in range(0, len(todo), 300):
            values = " ".join("wd:" + q for q in todo[k:k + 300])
            props = "wdt:P131|wdt:P276" if depth == 0 else "wdt:P131"
            q = f"""SELECT DISTINCT ?a ?p ?pc WHERE {{ VALUES ?a {{ {values} }}
  ?a ({props}) ?p . BIND(EXISTS {{ ?p wdt:P297 [] }} AS ?pc) }}"""
            for b in sparql(q, refresh)["results"]["bindings"]:
                a, p = qid(b["a"]["value"]), qid(b["p"]["value"])
                if not re.fullmatch(r"Q\d+", p):  # "unknown value" statements come back as blank nodes
                    continue
                parents.setdefault(a, set()).add(p)
                if b["pc"]["value"] == "true":
                    country_ids.add(p)
                else:
                    nxt.add(p)
        todo = sorted((n for n in nxt if n not in parents and n not in country_ids), key=lambda q: int(q[1:]))
        depth += 1
    # "metropolitan France" (verified label) sits between the country and its regions: look through it.
    country_ids.add(TRANSPARENT_REGION)

    def first_level(item, extra_top):
        """First-level ancestors of an item; `extra_top` ids are treated like countries (looked through)."""
        top = country_ids | extra_top
        seen, stack, found, terr = set(), [item], set(), set()
        while stack:
            n = stack.pop()
            if n in seen:
                continue
            seen.add(n)
            for p in parents.get(n, ()):
                if p in top:
                    if n != item and n != TRANSPARENT_REGION and n not in extra_top:
                        found.add(n)
                    elif n == item and p != TRANSPARENT_REGION and p not in extra_top:
                        terr.add(p)
                else:
                    stack.append(p)
        return seen, found, terr

    info = {}  # region qid -> (sitelinks, label, historical)

    def load_info(ids):
        ids = sorted({i for i in ids if i not in info}, key=lambda q: int(q[1:]))
        for k in range(0, len(ids), 300):
            values = " ".join("wd:" + q for q in ids[k:k + 300])
            q = f"""SELECT ?r ?rl ?rsl ?end WHERE {{ VALUES ?r {{ {values} }}
  ?r rdfs:label ?rl . FILTER(LANG(?rl) = "en") ?r wikibase:sitelinks ?rsl
  OPTIONAL {{ ?r wdt:P576 ?end }} OPTIONAL {{ ?r wdt:P582 ?end }} }}"""
            for b in sparql(q, refresh)["results"]["bindings"]:
                r = qid(b["r"]["value"])
                hist = "end" in b or (r in info and info[r][2])
                info[r] = (int(b["rsl"]["value"]), b["rl"]["value"].strip(), hist)

    regions_of, territory_of, ancestors = {}, {}, {}
    for item in qids:
        seen, found, terr = first_level(item, set())
        ancestors[item] = seen
        if found:
            regions_of[item] = found
        if terr:
            territory_of[item] = terr
    load_info({r for rs in regions_of.values() for r in rs})
    # dissolved / historical entities (Soviet republics, ...) are never a region
    historical = {r for r, v in info.items() if v[2]}
    for item in qids:
        rs = regions_of.get(item, set())
        if rs and all(r in historical for r in rs):
            # only historical first-level values: look one level below them (the current oblast, republic, ...)
            _, found, _ = first_level(item, historical)
            regions_of[item] = found
        elif rs:
            regions_of[item] = {r for r in rs if r not in historical}
    load_info({r for rs in regions_of.values() for r in rs})
    out, many = {}, {}
    for item, rs in regions_of.items():
        options = [info[r][:2] for r in rs if r in info and not info[r][2]]
        options = [(sl, lab) for sl, lab in options if lab and len(lab) <= 60 and not re.fullmatch(r"Q\d+", lab)]
        if not options:
            continue
        label = min(options, key=lambda v: (-v[0], v[1]))[1]
        out[item] = label
        others = sorted({v[1] for v in options if v[1] != label})
        if others:
            many[item] = [label] + others[:5]
    crimea = {i: seen & CRIMEA_ENTITIES for i, seen in ancestors.items() if seen & CRIMEA_ENTITIES}
    return out, territory_of, many, crimea


def dedupe_national(places):
    """Drop a national place when another within 0.3 degrees has a name that is a prefix of (or extends) it
    and more sitelinks (e.g. "Denali National Park" vs "Denali National Park and Preserve")."""
    nat = sorted((p for p in places if p["kind"] == "national"), key=lambda p: (-p["_sl"], p["id"]))
    kept, dropped = [], set()
    for p in nat:
        dup = False
        for k in kept:
            if (abs(k["latitude"] - p["latitude"]) <= 0.3 and abs(k["longitude"] - p["longitude"]) <= 0.3
                    and k["name"] != p["name"]
                    and (k["name"].startswith(p["name"]) or p["name"].startswith(k["name"]))):
                dup = True
                break
        if dup:
            dropped.add(p["id"])
        else:
            kept.append(p)
    return [p for p in places if p["id"] not in dropped], len(dropped)


def build(refresh):
    ccmap = country_map(refresh)
    found = {}  # qid -> dict(sl, wkt, cs, cands)
    for job in JOBS:
        label = f"{job['kind']}/{job['subtype']}"
        print(f"query {label} ...", file=sys.stderr)
        res = run_job(job, refresh)
        print(f"  {label}: {len(res)} items", file=sys.stderr)
        for q, (sl, wkt, cs) in res.items():
            it = found.setdefault(q, dict(sl=sl, wkt=wkt, cs=set(), cands=set()))
            it["cs"] |= cs
            it["cands"].add((job["kind"], job["subtype"]))
    for q, (sl, wkt, cs) in override_rows(refresh).items():
        it = found.setdefault(q, dict(sl=sl, wkt=wkt, cs=set(), cands=set()))
        it["cs"] |= cs
        it["cands"] = {(OVERRIDES[q]["kind"], OVERRIDES[q]["subtype"])}  # an override replaces rule matches
    # keep only current countries; items left without one are located through P131
    for it in found.values():
        it["cs"] = {c for c in it["cs"] if c in ccmap}
    lost = [q for q, it in found.items() if not it["cs"]]
    print(f"{len(lost)} items without a current country; trying P131 ...", file=sys.stderr)
    for q, cs in countries_via_location(lost, ccmap, refresh).items():
        found[q]["cs"] = cs
    found = {q: it for q, it in found.items() if it["cs"]}
    print(f"details for {len(found)} items ...", file=sys.stderr)
    info = details(found, refresh)

    places = []
    for q, it in found.items():
        d = info.get(q)
        if d is None or (d["dissolved"] and q not in OVERRIDES):
            continue
        name = OVERRIDES.get(q, {}).get("name") or d["name"].strip()
        if not name or len(name) > 120 or re.fullmatch(r"Q\d+", name):
            continue
        pt = parse_point(it["wkt"])
        if pt is None:
            continue
        kind, subtype = min(it["cands"], key=lambda c: (KIND_PRIORITY[c[0]], c[1]))
        if kind == "landmark" and any(c[1] == "world_heritage" for c in it["cands"]):
            subtype = "world_heritage"
        # deterministic order: alphabetical (Wikidata gives no ranked "primary" country)
        codes = sorted({ccmap[c][0] for c in it["cs"]})
        places.append({
            "id": "wd:" + q, "name": name, "countryCodes": codes, "kind": kind,
            "subtype": subtype, "biome": biome_for(kind, subtype, name, d["types"]),
            "latitude": pt[0], "longitude": pt[1], "_sl": it["sl"],
        })
    places, n_dup = dedupe_national(places)
    print(f"national near-duplicates dropped: {n_dup}", file=sys.stderr)
    names = {cc: n for cc, n in ccmap.values()}
    print(f"regions for {len(places)} places ...", file=sys.stderr)
    regions, territory_of, many, crimea = regions_for([p["id"][3:] for p in places], ccmap, refresh)
    for p in places:
        region = regions.get(p["id"][3:])
        if region is None:
            # directly inside a territory with its own ISO code (American Samoa, US Virgin Islands ...)
            for t in sorted(territory_of.get(p["id"][3:], ())):
                if t in ccmap and ccmap[t][0] in TERRITORY_CODES:
                    region = ccmap[t][1]
                    break
        if region:
            p["region"] = region
            if p["id"][3:] in many and many[p["id"][3:]][0] == region:
                p["regions"] = many[p["id"][3:]]
        hits = crimea.get(p["id"][3:])
        if hits:
            # Crimea override (see CRIMEA_ENTITIES): Ukraine only, Ukrainian first-level names.
            p["countryCodes"] = ["UA"]
            p.pop("regions", None)
            if hits & {CRIMEA_AUTONOMOUS_REPUBLIC, CRIMEA_RUSSIAN_CLAIM} or hits == {CRIMEA_PENINSULA}:
                p["region"] = "Autonomous Republic of Crimea"
                if CRIMEA_SEVASTOPOL in hits:
                    p["regions"] = ["Autonomous Republic of Crimea", "Sevastopol"]
            else:
                p["region"] = "Sevastopol"
        if p["_sl"] > 0:
            p["pop"] = p["_sl"]
        del p["_sl"]
    places.sort(key=lambda p: int(p["id"][4:]))

    present = sorted({c for p in places for c in p["countryCodes"]})
    national = {c for p in places if p["kind"] == "national" for c in p["countryCodes"]}
    countries = [{"countryCode": c, "name": names[c],
                  "regionalLabel": REGIONAL_LABEL.get(c, DEFAULT_REGIONAL_LABEL),
                  "hasNationalParks": c in national} for c in present]
    return places, countries


def report(places, countries, size):
    print("\n== Catalog report ==")
    print(f"places: {len(places)}  countries: {len(countries)}  size: {size / 1024 / 1024:.2f} MB")
    for k in ("national", "regional", "protected", "landmark"):
        print(f"  {k}: {sum(1 for p in places if p['kind'] == k)}")
    print("subtypes:", dict(Counter(p["subtype"] for p in places).most_common()))
    print("biomes:", dict(Counter(p["biome"] for p in places).most_common()))
    per = Counter(c for p in places for c in p["countryCodes"])
    print("top 15 countries:", ", ".join(f"{c} {n}" for c, n in per.most_common(15)))
    us = [p for p in places if "US" in p["countryCodes"]]
    print(f"US national {sum(p['kind'] == 'national' for p in us)}, regional {sum(p['kind'] == 'regional' for p in us)}")


def verify(refresh):
    ids = all_qids()
    for k in range(0, len(ids), 50):
        chunk = ids[k:k + 50]
        url = "https://www.wikidata.org/w/api.php?" + urllib.parse.urlencode({
            "action": "wbgetentities", "ids": "|".join(chunk), "props": "labels",
            "languages": "en", "format": "json"})
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(req, timeout=60) as resp:
            ents = json.load(resp)["entities"]
        for i in chunk:
            print(i, ents.get(i, {}).get("labels", {}).get("en", {}).get("value", "<<NO LABEL>>"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--refresh", action="store_true", help="ignore cached responses")
    ap.add_argument("--verify", action="store_true", help="print labels of all QIDs used")
    args = ap.parse_args()
    if args.verify:
        verify(args.refresh)
        return
    places, countries = build(args.refresh)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    counts = {k: sum(1 for p in places if p["kind"] == k) for k in ("national", "regional", "protected", "landmark")}
    counts["places"] = len(places)
    counts["countries"] = len(countries)
    text = json.dumps({"generatedAt": datetime.date.today().isoformat(), "counts": counts,
                       "places": places, "countries": countries}, ensure_ascii=False,
                      separators=(",", ":"))
    OUT.write_text(text + "\n", encoding="utf-8")
    report(places, countries, OUT.stat().st_size)


if __name__ == "__main__":
    main()
