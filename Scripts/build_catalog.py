#!/usr/bin/env python3
"""Build Roampass/Resources/catalog.json from Wikidata (CC0) via SPARQL.

Python 3 standard library only. Raw responses are cached under Scripts/.cache/
(gitignored); delete that folder or pass --refresh to re-download.

Usage:
    python3 Scripts/build_catalog.py            # build (uses cache)
    python3 Scripts/build_catalog.py --refresh  # ignore cache
    python3 Scripts/build_catalog.py --verify   # print the English label of every QID used
"""
import argparse
import datetime
import http.client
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
OUT = ROOT / "Roampass" / "Resources" / "catalog.json"
ENDPOINT = "https://query.wikidata.org/sparql"
USER_AGENT = "Roampass-catalog-builder/1.0 (offline iOS catalog build; Wikidata CC0 data only)"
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
    dict(kind="landmark", subtype="castle", seeds=["Q23413", "Q16560", "Q1785071"], minsl=30, limit=350),
    dict(kind="landmark", subtype="temple", seeds=["Q44539", "Q16970", "Q5393308"], minsl=50, limit=250),
    dict(kind="landmark", subtype="cathedral", seeds=["Q2977"], exact=True, minsl=45, limit=120),
    dict(kind="landmark", subtype="mosque", seeds=["Q32815"], exact=True, minsl=45, limit=80),
    dict(kind="landmark", subtype="skyscraper", seeds=["Q11303"], minsl=40, limit=100),
    dict(kind="landmark", subtype="lighthouse", seeds=["Q39715"], minsl=11, limit=200),
    dict(kind="landmark", subtype="waterfall", seeds=["Q34038"], minsl=40, limit=100),
    # interests: mountains (peaks and volcanoes), caves
    dict(kind="landmark", subtype="mountain", seeds=["Q8502", "Q207326", "Q8072"], minsl=40, limit=400),
    dict(kind="landmark", subtype="mountain", special="mountain_sets", minsl=0, limit=200),
    dict(kind="landmark", subtype="mountain", special="country_highs", minsl=0, limit=400),
    dict(kind="landmark", subtype="capital", special="capitals", minsl=0, limit=400),
    dict(kind="landmark", subtype="city", special="cities", minsl=0, limit=400),
    dict(kind="landmark", subtype="city", special="owner_added", minsl=0, limit=400),
    dict(kind="landmark", subtype="museum", special="museums", minsl=0, limit=10000),
    dict(kind="landmark", subtype="museum", special="museumsExtra", minsl=0, limit=10000),
    dict(kind="landmark", subtype="city", special="citiesPop", minsl=0, limit=10000),
    dict(kind="landmark", subtype="lake", special="lakes", minsl=0, limit=10000),
    dict(kind="landmark", subtype="waterfall", special="waterfalls", minsl=0, limit=10000),
    dict(kind="landmark", subtype="landmark", special="filmLocations", minsl=0, limit=10000),
    dict(kind="landmark", subtype="landmark", special="ownerLandmarks", minsl=0, limit=10000),
    dict(kind="landmark", subtype="city", special="regional_cities", minsl=0, limit=10000),
    dict(kind="landmark", subtype="new_interests", special="new_interests", minsl=0, limit=10000),
    dict(kind="landmark", subtype="cave", seeds=["Q35509"], minsl=15, limit=300),
]

# Items that are in the Wikidata mountain class tree but are not mountains to visit.
# Places removed on purpose; never rebuilt (applied to every job result before details, tags and featured).
EXCLUDED_IDS = {
    "Q2652980",  # Crimean Bridge: owner decision 2026-12-14
    "Q2011735",  # Chushka Spit: a Russian mainland (Taman) spit that falls inside the Crimea test box
}
# Display-name overrides applied after pinning (owner decision 2026-12-14); codes and regions stay as Wikidata gives them.
PREV_ALIASES = {}
REGION_CHANGES = {}
RECLASSIFIED = {}  # place id -> (old, new subtype) from reclass_subtypes (for the report)
NAME_OVERRIDES = {"Q1367167": "Golden Gate, Jerusalem", "Q19675": "Louvre Museum"}
NAME_OVERRIDES.update(json.loads((ROOT / "Scripts" / "name_fixes.json").read_text(encoding="utf-8"))["names"])   # owner-approved odd-name fixes (2026-12-15)
COUNTRY_OVERRIDES = {"Q2370029": ["UA"], "Q4482233": ["UA"],
                     # external audit 2026-12-21, checked against the catalog coordinates / regions:
                     "Q799781": ["TR"],   # Lake Bafa (Aydin, Turkey), not Greece
                     "Q470400": ["GB"], "Q481485": ["GB"],   # SMS Kronprinz, SMS Markgraf: scuttled in Scapa Flow, Scotland
                     "Q1641035": ["UA"],   # Optymistychna Cave (Ternopil Oblast)
                     "Q1118811": ["HR"],   # Kopacki Rit Nature Park (Croatia)
                     "Q48273": ["PN"],   # Adamstown (Pitcairn)
                     "Q498153": ["SH"], "Q16891784": ["SH"], "Q59771785": ["SH"],
                     # third audit round 2026-12-22 (the parks lie in Tanzania and Zambia):
                     "Q2032704": ["TZ"],   # Saadani National Park (Pwani Region), not Kenya
                     "Q1323548": ["ZM"]}   # Mosi-oa-Tunya National Park (Southern Province, Livingstone), not Zimbabwe   # Edinburgh of the Seven Seas, Gough Island, Green Mountain NP (Saint Helena, Ascension and Tristan da Cunha)  # Tuzla Spit (Kerch Strait), Fedotova Spit (Zaporizhzhia Oblast)
# Places added on purpose (normal places, no interest tag unless a threshold gives one): applied after the filters.
OWNER_ADDED_IDS = {"Q43421", "Q42308", "Q72", "Q23768"}  # Richmond VA (check-in test location); Kharkiv, Zurich: owner decision 2026-12-14
OWNER_CITY_TAGGED = {"Q72", "Q23768"}  # Zurich, Las Vegas also carry the `cities` tag (Iconic cities) until the broad Cities layer exists
# ... and every US state capital (P36 of the items that are instances of "U.S. state", Q35657): the owner's wish-list.
US_STATE_CLASS = "Q35657"
OWNER_ADDED = set()  # qids found by the "owner_added" job (filled at build time)
MOUNTAIN_EXCLUDE = {"Q83497"}  # Mount Rushmore (a sculpture site)

# Always included mountains: the 14 eight-thousanders and the Seven Summits (through P361/P31/P4552 of the set item).
# (US state high points are not added: the interest groups are tops only, see README-catalog.md.)
MOUNTAIN_SET_QUERY = """SELECT DISTINCT ?item ?sl ?coord ?c WHERE {
  { ?item wdt:P361 wd:Q185552 } UNION { ?item wdt:P4552 wd:Q185552 } UNION { ?item wdt:P31 wd:Q185552 }
  UNION { ?item wdt:P361 wd:Q208126 } UNION { ?item wdt:P4552 wd:Q208126 } UNION { ?item wdt:P31 wd:Q208126 }
  ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord . OPTIONAL { ?item wdt:P17 ?c } }"""

# Highest point (P610) of every current country with at least HIGH_POINT_MIN_SL sitelinks, plus the four most famous US
# lower-48 state high points (state high points need >= US_STATE_HIGH_MIN_SL sitelinks and are only these four).
# Only mountain-like items qualify (mountain / volcano / peak classes, plus the hill and massif ALLOW entries);
# settlements, islands and hills with a town are dropped (EXCLUDE).
HIGH_POINT_MIN_SL = 45
US_STATE_HIGH_MIN_SL = 33
US_STATE_HIGHS = ["Q657225", "Q275662", "Q615337", "Q572801"]  # Elbert, Hood, Mitchell, Washington
HIGH_POINT_ALLOW = {"Q54050": "hill", "Q46831": "massif"}  # classes accepted besides the mountain closure (Suur Munamagi, Vinson)
HIGH_POINT_EXCLUDE = {"Q139595932", "Q23442"}  # island classes (Banaba Island)
HIGH_POINT_EXCLUDE_NAMES = {"Banaba Island", "Vatican Hill", "Møllehøj", "Monte Titano"}  # settlements / hills with a city
HIGH_POINT_CLAIM = {}  # peak qid -> country qid whose P610 it is (fallback country)

# Capitals: the capital (P36, current, not deprecated) of every sovereign state (P31 sovereign state Q3624078, not
# dissolved), at most 3 per country (most sitelinks first). Every capital is tagged `capitals`; tags are a list (`interests`).
CAPITALS = set()
INTEREST_ORDER = ["lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities", "beaches", "skiResorts",
                  "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "regionalCities", "filmLocations"]  # Core Interest order (+ the new Cities layer tag last)
CAPITAL_REPORT = {}  # country qid -> [capital qids] (for the build report)
MAX_CAPITALS = 3

# Iconic cities: cities (class Q515 and subclasses, not dissolved, English label, not an agglomeration / region item)
# with (sitelinks >= CITY_MIN_SL and population >= CITY_MIN_POP) or (population >= CITY_BIG_POP and sitelinks >= CITY_BIG_SL).
# Capitals are allowed (they carry both tags); no per-country caps. See Scripts/probe_cities.py.
CITIES = set()
NEW_TAGS = {}     # qid -> {interest, ...} for beaches, skiResorts, sacredPlaces, airports, entertainmentParks, zoosAndGardens, diveSites
NEW_KIND = {}  # qid -> (kind, subtype) of a NEW place from an owner_landmarks entry with an explicit `kind` (protected-area job)
NEW_SUBTYPE = {}  # qid -> subtype of a NEW place of those interests (existing places keep theirs by pinning)
CITY_MIN_SL, CITY_MIN_POP = 200, 200_000
CITY_BIG_POP, CITY_BIG_SL = 5_000_000, 120
CITY_NAME_EXCLUDE = re.compile(r"^(Greater|Metropolitan)|metropolitan|agglomeration|Region|Province|County|District|"
                               r"Municipality|Prefecture|Metro |New Area", re.I)

# Interest tag by candidate membership (landmark-kind places only): peaks, volcanoes and caves found by class.
INTEREST_BY_CANDIDATE = {"mountain": "mountains", "cave": "caves"}

# The catalog holds all popular places; only the super-popular tops carry the `interest` tag: a place is tagged when it
# has at least this many sitelinks (global threshold, no per-country caps). The 14 eight-thousanders and the Seven
# Summits are always tagged as mountains.
TAG_MIN_SITELINKS = {"lighthouses": 13, "castles": 38, "mountains": 55, "caves": 30}
FORCED_TOP = set()  # qids found by the "mountain_sets" job

# Small override table (each QID verified by English label with --verify). These items exist on Wikidata
# but are not reachable through the class rules above (wrong class, or no coordinates on the "national park" item).
OVERRIDES = {
    "Q712296": dict(kind="national", subtype="national_park"),    # Lake Clark National Park and Preserve
    "Q7011245": dict(kind="national", subtype="national_park"),   # New River Gorge National Park and Preserve
    # Virgin Islands National Park: carries a wrong "dissolved 2017" (P576) statement; overrides skip the dissolved filter.
    "Q491005": dict(kind="national", subtype="national_park"),
    # Basilica and Expiatory Church of the Holy Family; the label "Sagrada Família" belongs to a neighbourhood item.
    "Q48435": dict(kind="landmark", subtype="basilica", name="Sagrada Família"),
    # Stonehenge as its own entry next to the World Heritage inscription Q587584 (owner decision 2026-12-14; no merge, no alias)
    "Q39671": dict(kind="landmark", subtype="monument", name="Stonehenge"),
}
# Optional interests (catalog key `interest`): tagged from the final subtype. mountains / diveSites / caves later.
INTEREST_BY_SUBTYPE = {"lighthouse": "lighthouses", "castle": "castles"}
KIND_PRIORITY = {"national": 0, "regional": 1, "protected": 2, "landmark": 3}

# Direct P31 classes that imply a biome (verified with --verify).
TYPE_BIOME = {
    "Q35666": "glacier", "Q8072": "volcano", "Q8514": "desert", "Q23397": "lake",
    "Q35509": "cave", "Q170321": "wetland", "Q40080": "coast", "Q23442": "coast",
    "Q8502": "mountain", "Q4421": "forest", "Q34038": "canyon",  # waterfall: closest existing biome
    "Q150784": "canyon",
    "Q23413": "historic", "Q16560": "historic", "Q839954": "historic", "Q1081138": "historic",
    "Q44539": "historic", "Q16970": "historic", "Q12518": "monument", "Q12280": "monument",
    "Q4989906": "monument", "Q179700": "monument", "Q39715": "coast", "Q11303": "city",
}
SUBTYPE_BIOME = {
    "national_seashore": "coast", "marine_protected_area": "coast", "national_forest": "forest",
    "wilderness": "mountain", "wildlife_refuge": "wetland", "archaeological_site": "historic",
    "castle": "historic", "temple": "historic", "tower": "monument", "bridge": "monument",
    "skyscraper": "city", "capital": "city", "city": "city", "museum": "city", "lake": "lake",
    "historic_town": "historic", "cultural_landscape": "forest", "industrial_heritage": "monument",
    "beach": "coast", "ski_resort": "mountain", "sacred_site": "historic", "airport": "city", "theme_park": "city",
    "zoo": "plains", "garden": "forest", "dive_site": "coast", "lighthouse": "coast", "monument": "monument", "basilica": "historic",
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
    ids = {"Q35657", "Q185552", "Q208126"} | CRIMEA_ENTITIES | {TRANSPARENT_REGION} | set(TYPE_BIOME) | set(OVERRIDES) | set(NATIONAL_EXCLUDED_CLASSES)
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
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, http.client.HTTPException, OSError) as e:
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
    if job.get("special") == "mountain_sets":
        rows = sparql(MOUNTAIN_SET_QUERY, refresh)["results"]["bindings"]
        FORCED_TOP.update(qid(b["item"]["value"]) for b in rows)
    elif job.get("special") == "new_interests":
        import interest_sets
        rows, tags, subs = interest_sets.build_sets(refresh, frozenset(CAPITALS))
        for q_, t_ in tags.items():
            NEW_TAGS.setdefault(q_, set()).update(t_)   # merge: other sets (e.g. filmLocations) may already tag the same place
        NEW_SUBTYPE.update(subs)
    elif job.get("special") == "owner_added":
        rows = owner_added_rows(refresh)
    elif job.get("special") == "cities":
        rows = city_rows(refresh)
    elif job.get("special") == "museums":
        import museum_set
        prev = {p["id"]: p for p in json.loads(OUT.read_text(encoding="utf-8"))["places"]} if OUT.exists() else {}
        rows = museum_set.collect(refresh, prev)
        for q in museum_set.SELECTED | museum_set.EXTRA_TAG:
            NEW_TAGS.setdefault(q, set()).add("museums")
            NEW_SUBTYPE.setdefault(q, "museum")
    elif job.get("special") == "museumsExtra":
        import museum_extra
        prev = {p["id"]: p for p in json.loads(OUT.read_text(encoding="utf-8"))["places"]} if OUT.exists() else {}
        rows = museum_extra.collect(refresh, prev)
        for q in museum_extra.SELECTED:
            NEW_TAGS.setdefault(q, set()).add("museums")
            NEW_SUBTYPE.setdefault(q, "museum")
    elif job.get("special") == "citiesPop":
        import cities_pop
        prev = {p["id"]: p for p in json.loads(OUT.read_text(encoding="utf-8"))["places"]} if OUT.exists() else {}
        rows = cities_pop.collect(refresh, prev)
        for q in cities_pop.SELECTED:
            NEW_TAGS.setdefault(q, set()).add("regionalCities")
            NEW_SUBTYPE.setdefault(q, "city")
    elif job.get("special") == "lakes":
        import lake_set
        prev = {p["id"]: p for p in json.loads(OUT.read_text(encoding="utf-8"))["places"]} if OUT.exists() else {}
        rows = lake_set.collect(refresh, prev)
        for q in lake_set.SELECTED:
            NEW_TAGS.setdefault(q, set()).add("lakes")
            NEW_SUBTYPE.setdefault(q, "lake")
    elif job.get("special") == "waterfalls":
        import waterfall_set
        prev = {p["id"]: p for p in json.loads(OUT.read_text(encoding="utf-8"))["places"]} if OUT.exists() else {}
        rows = waterfall_set.collect(refresh, prev)
        for q in waterfall_set.SELECTED:
            NEW_TAGS.setdefault(q, set()).add("waterfalls")
            NEW_SUBTYPE.setdefault(q, "waterfall")
    elif job.get("special") == "filmLocations":
        import film_set
        prev = {p["id"]: p for p in json.loads(OUT.read_text(encoding="utf-8"))["places"]} if OUT.exists() else {}
        rows = film_set.collect(refresh, prev)
        for q in film_set.SELECTED:
            NEW_TAGS.setdefault(q, set()).add("filmLocations")
    elif job.get("special") == "ownerLandmarks":
        import owner_landmarks
        prev = {p["id"]: p for p in json.loads(OUT.read_text(encoding="utf-8"))["places"]} if OUT.exists() else {}
        rows = owner_landmarks.collect(refresh, prev)
        for q in owner_landmarks.SELECTED:   # optional per-entry subtype (NEW places only) and interest tags
            e = owner_landmarks.ENTRIES[q]
            if "wd:" + q not in prev:
                NEW_SUBTYPE.setdefault(q, e.get("subtype", "landmark"))
                if e.get("kind"):
                    NEW_KIND.setdefault(q, (e["kind"], e["subtype"]))
            if e.get("interests"):
                NEW_TAGS.setdefault(q, set()).update(e["interests"])
    elif job.get("special") == "regional_cities":
        import regional_cities
        rows = []
        for r in regional_cities.collect(refresh):
            i = qid(r["item"]["value"])
            if i in CAPITALS or i in CITIES or i in OWNER_ADDED:  # keep the country of the earlier job
                r = {k: v for k, v in r.items() if k != "c"}
            rows.append(r)
    elif job.get("special") == "capitals":
        rows = capital_rows(refresh)
    elif job.get("special") == "country_highs":
        rows = country_high_rows(refresh)
    elif "seeds" in job:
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


def capital_rows(refresh):
    """Rows (item, sl, coord, c) of the capitals of sovereign states, at most MAX_CAPITALS per state."""
    q = """SELECT ?c ?item ?sl ?coord WHERE { ?c wdt:P31 wd:Q3624078 . FILTER NOT EXISTS { ?c wdt:P576 [] }
  ?c p:P36 ?st . ?st ps:P36 ?item . ?st wikibase:rank ?rk . FILTER(?rk != wikibase:DeprecatedRank)
  FILTER NOT EXISTS { ?st pq:P582 [] } ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord }"""
    rows = sparql(q, refresh)["results"]["bindings"]
    per = {}
    for b in rows:
        per.setdefault(qid(b["c"]["value"]), {})[qid(b["item"]["value"])] = b
    out = []
    for c, items in sorted(per.items()):
        top = sorted(items, key=lambda i: (-int(items[i]["sl"]["value"]), int(i[1:])))[:MAX_CAPITALS]
        CAPITAL_REPORT[c] = top
        for i in top:
            out.append(items[i])
            CAPITALS.add(i)
    print(f"  capitals: {len(CAPITALS)} for {len(per)} sovereign states", file=sys.stderr)
    return out


def owner_added_rows(refresh):
    """Rows (item, sl, coord, c) for OWNER_ADDED_IDS and the capitals of all US states (country: United States)."""
    q1 = f"""SELECT DISTINCT ?item WHERE {{ ?st wdt:P31 wd:{US_STATE_CLASS} . FILTER NOT EXISTS {{ ?st wdt:P576 [] }}
  ?st wdt:P36 ?item }}"""
    ids = sorted({qid(b["item"]["value"]) for b in sparql(q1, refresh)["results"]["bindings"]} | OWNER_ADDED_IDS,
                 key=lambda x: int(x[1:]))
    vals = " ".join("wd:" + x for x in ids)
    q = f"""SELECT DISTINCT ?item ?sl ?coord WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord }}"""
    out = []
    # explicit (non-US-state-capital) ids take their own country (P17); state capitals are US
    extra = " ".join("wd:" + x for x in sorted(OWNER_ADDED_IDS))
    own_c = {}
    for b in sparql(f"SELECT DISTINCT ?item ?c WHERE {{ VALUES ?item {{ {extra} }} ?item wdt:P17 ?c }}", refresh)["results"]["bindings"]:
        own_c.setdefault(qid(b["item"]["value"]), b["c"]["value"])
    for b in sparql(q, refresh)["results"]["bindings"]:
        i = qid(b["item"]["value"])
        if i in EXCLUDED_IDS:
            continue
        OWNER_ADDED.add(i)
        c = own_c.get(i, "http://www.wikidata.org/entity/Q30") if i != "Q43421" else "http://www.wikidata.org/entity/Q30"
        out.append(dict(b, c={"value": c}))
    print(f"  owner-added places: {len(OWNER_ADDED)}", file=sys.stderr)
    return out


def city_rows(refresh):
    """Rows (item, sl, coord, c) of the iconic cities (see CITY_* constants)."""
    import probe_cities
    cities, items = probe_cities.collect(refresh)
    out = []
    for x in cities:
        if not x["name"] or x["dead"] or not x["cc"] or CITY_NAME_EXCLUDE.search(x["name"]):
            continue
        if (x["sl"] >= CITY_MIN_SL and x["pop"] >= CITY_MIN_POP) or (x["pop"] >= CITY_BIG_POP and x["sl"] >= CITY_BIG_SL):
            it = items[x["id"]]
            CITIES.add(x["id"])
            row = {"item": {"value": "http://www.wikidata.org/entity/" + x["id"]}, "sl": {"value": str(x["sl"])},
                   "coord": {"value": it["wkt"]}}
            if x["id"] in CAPITALS:  # a capital keeps the country of the capitals job (Jerusalem: IL only)
                out.append(row)
                continue
            for c in sorted(it["cs"]):
                out.append(dict(row, c={"value": "http://www.wikidata.org/entity/" + c}))
    print(f"  iconic cities: {len(CITIES)}", file=sys.stderr)
    return out


def country_high_rows(refresh):
    """Rows (item, sl, coord) of country highest points (P610, sitelinks >= HIGH_POINT_MIN_SL) and the four US state highs."""
    vals = " ".join("wd:" + q for q in US_STATE_HIGHS)
    q1 = f"""SELECT ?s ?item ?sl WHERE {{ ?s wdt:P297 [] . FILTER NOT EXISTS {{ ?s wdt:P576 [] }}
  ?s wdt:P610 ?item . ?item wikibase:sitelinks ?sl . FILTER(?sl >= {HIGH_POINT_MIN_SL}) }}"""
    q2 = f"""SELECT ?item ?sl WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . FILTER(?sl >= {US_STATE_HIGH_MIN_SL}) }}"""
    rows = sparql(q1, refresh)["results"]["bindings"] + sparql(q2, refresh)["results"]["bindings"]
    ids0 = sorted({qid(b["item"]["value"]) for b in rows}, key=lambda x: int(x[1:]))
    coords = {}
    for k in range(0, len(ids0), 300):
        values = " ".join("wd:" + x for x in ids0[k:k + 300])
        for b in sparql(f"SELECT ?item ?coord WHERE {{ VALUES ?item {{ {values} }} ?item wdt:P625 ?coord }}", refresh)["results"]["bindings"]:
            coords.setdefault(qid(b["item"]["value"]), b["coord"])
    rows = [dict(b, coord=coords[qid(b["item"]["value"])]) for b in rows if qid(b["item"]["value"]) in coords]
    ids = sorted({qid(b["item"]["value"]) for b in rows}, key=lambda x: int(x[1:]))
    info = details(ids, refresh)
    ok_classes = set(subclasses(["Q8502", "Q207326", "Q8072"], refresh)) | set(HIGH_POINT_ALLOW)
    good = set()
    for i in ids:
        d = info.get(i)
        if d and d["types"] & ok_classes and not d["types"] & HIGH_POINT_EXCLUDE and d["name"] not in HIGH_POINT_EXCLUDE_NAMES:
            good.add(i)
    out = []
    for b in rows:
        i = qid(b["item"]["value"])
        if i in good:
            if "s" in b:
                HIGH_POINT_CLAIM.setdefault(i, qid(b["s"]["value"]))
            out.append(b | {"sl": b["sl"]})
    FORCED_TOP.update(good)
    print(f"  country/state high points: {len(good)} of {len(ids)} kept", file=sys.stderr)
    return out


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


def details_mul(qids, refresh):
    """Like details() for items whose label is only in `mul` (Wikidata's language-neutral label); the English label wins when both exist."""
    info = {}
    qids = sorted(qids, key=lambda q: int(q[1:]))
    for k in range(0, len(qids), 100):
        values = " ".join("wd:" + q for q in qids[k:k + 100])
        q = f"""SELECT ?item ?name ?d ?t WHERE {{ VALUES ?item {{ {values} }}
  OPTIONAL {{ ?item wdt:P576 ?d }} OPTIONAL {{ ?item wdt:P1366 ?d }} OPTIONAL {{ ?item wdt:P31 ?t }}
  SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en,mul". ?item rdfs:label ?name }} }}"""
        for b in sparql(q, refresh)["results"]["bindings"]:
            name = b["name"]["value"]
            if re.fullmatch(r"Q\d+", name):
                continue   # no label at all
            d = info.setdefault(qid(b["item"]["value"]), dict(name=name, dissolved=False, types=set()))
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
    if subtype == "lighthouse":
        return "coast"  # also when the item is typed tower/monument as well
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
OCCUPIED_UA_REGIONS = {"Donetsk Oblast", "Luhansk Oblast", "Zaporizhzhia Oblast", "Kherson Oblast", "Autonomous Republic of Crimea", "Sevastopol"}
OCCUPIED_UA_IDS = {"Q4084156"}  # Berdiansk Spit (Zaporizhzhia Oblast; no region in the catalog, so the region rule cannot see it)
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


def pin_from_previous(places):
    """Stability: a place already in the current catalog.json keeps its name, kind, subtype, biome, region and regions. Live Wikidata
    labels and P131 statements drift between runs (renames, vandalism); rebuilds must only add places."""
    if not OUT.exists():
        return
    old = {p["id"]: p for p in json.loads(OUT.read_text(encoding="utf-8"))["places"]}
    pinned = 0
    for p in places:
        o = old.get(p["id"])
        if o is None:
            continue
        before = (p["name"], p.get("region"), p.get("regions"), p["kind"], p["subtype"], p["biome"])
        p["name"], p["kind"], p["subtype"], p["biome"] = o["name"], o["kind"], o["subtype"], o["biome"]
        for key in ("region", "regions"):
            if key in o:
                p[key] = o[key]
            else:
                p.pop(key, None)
        if o.get("city"):
            p["city"] = o["city"]  # filled by city_for_places.py; kept so rebuilds only add
        pinned += before != (p["name"], p.get("region"), p.get("regions"), p["kind"], p["subtype"], p["biome"])
    print(f"pinned name/region of {pinned} existing places to the previous catalog", file=sys.stderr)


def build(refresh, pin_existing=True):
    ccmap = country_map(refresh)
    found = {}  # qid -> dict(sl, wkt, cs, cands)
    for job in JOBS:
        label = f"{job['kind']}/{job['subtype']}"
        print(f"query {label} ...", file=sys.stderr)
        res = run_job(job, refresh)
        print(f"  {label}: {len(res)} items", file=sys.stderr)
        for q, (sl, wkt, cs) in res.items():
            if q in EXCLUDED_IDS or (q in MOUNTAIN_EXCLUDE and job["subtype"] == "mountain"):
                continue
            it = found.setdefault(q, dict(sl=sl, wkt=wkt, cs=set(), cands=set()))
            it["cs"] |= cs
            it["cands"].add((job["kind"], job["subtype"]))
    for q, (sl, wkt, cs) in override_rows(refresh).items():
        if q in EXCLUDED_IDS:
            continue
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
    for q, it in found.items():
        if not it["cs"] and HIGH_POINT_CLAIM.get(q) in ccmap:
            it["cs"] = {HIGH_POINT_CLAIM[q]}  # a country's highest point without any country of its own (Vinson Massif)
    # an existing place whose country statement (P17) vanished on Wikidata keeps its previous country codes (stable ids: visits refer to them)
    _po = json.loads(OUT.read_text(encoding="utf-8")) if OUT.exists() else {"places": []}
    _prev_codes = {p["id"][3:]: p["countryCodes"] for p in _po.get("places", [])}
    _by_code = {}
    for _q, (_code, _n) in sorted(ccmap.items(), key=lambda kv: int(kv[0][1:])):
        _by_code.setdefault(_code, _q)
    for q, it in found.items():
        if not it["cs"] and q in _prev_codes:
            it["cs"] = {_by_code[c] for c in _prev_codes[q] if c in _by_code}
            print(f"  {q}: no country on Wikidata, kept previous {_prev_codes[q]}", file=sys.stderr)
    found = {q: it for q, it in found.items() if it["cs"]}
    print(f"details for {len(found)} items ...", file=sys.stderr)
    info = details(found, refresh)
    missing = [q for q in found if q not in info and q in CAPITALS]
    if missing:  # a chunk response can lack rows (e.g. Oslo): ask again in a different, small chunk
        print(f"  re-fetching details of {len(missing)} capitals", file=sys.stderr)
        info.update(details(missing, refresh))

    _prev = json.loads(OUT.read_text(encoding="utf-8")) if OUT.exists() else {}
    OLD_IDS = {p["id"] for p in _prev.get("places", [])}
    PREV_ALIASES.update(_prev.get("aliases", {}))
    # Wikidata is moving labels to the language-neutral `mul`: an item can lose its English label and `details()` (en only) would drop it.
    # A place that already exists in the catalog (stable ids: user visits refer to them) or is a selected film location keeps working: ask again
    # with the label service (en, then mul).
    import film_set as _film, owner_landmarks as _ol
    lost = [q for q in found if q not in info and ("wd:" + q in OLD_IDS or q in _film.SELECTED or q in _ol.SELECTED or q in __import__("cities_pop").SELECTED)]
    if lost:
        print(f"  {len(lost)} items without an English label: asking for en/mul labels: {lost[:12]}", file=sys.stderr)
        info.update(details_mul(lost, refresh))
    places = []
    for q, it in found.items():
        d = info.get(q)
        if d is None or (d["dissolved"] and q not in OVERRIDES and q not in CAPITALS and q not in __import__("regional_cities").TOURISM_CITIES
                                   and q not in __import__("film_set").SELECTED and q not in __import__("owner_landmarks").SELECTED and q not in __import__("cities_pop").SELECTED):  # cities_pop: P1366 "replaced by" on Japanese core cities is not a dissolution; the selection already excludes P576
  # film locations may be ruins (abbeys, walls); P1366 on a capital (Monaco) is not a dissolution
            continue
        name = OVERRIDES.get(q, {}).get("name") or d["name"].strip()
        if not name or len(name) > 120 or re.fullmatch(r"Q\d+", name):
            continue
        pt = parse_point(it["wkt"])
        if pt is None:
            continue
        kind, subtype = min(it["cands"], key=lambda c: (KIND_PRIORITY[c[0]], c[1]))
        if q in NEW_KIND and "wd:" + q not in OLD_IDS:
            kind, subtype = NEW_KIND[q]   # protected-area job: a new place with an explicit kind (existing ones keep theirs by pinning)
        elif kind == "landmark" and any(c[1] == "world_heritage" for c in it["cands"]):
            subtype = "world_heritage"
        elif kind == "landmark" and q in CAPITALS:
            subtype = "capital"
        elif kind == "landmark" and (q in CITIES or q in OWNER_ADDED):
            subtype = "city"
        elif kind == "landmark" and q in NEW_SUBTYPE and "wd:" + q not in OLD_IDS:
            subtype = NEW_SUBTYPE[q]  # only for new places; existing ones keep their subtype (pinning)
        # deterministic order: alphabetical (Wikidata gives no ranked "primary" country)
        codes = sorted({ccmap[c][0] for c in it["cs"]})
        places.append({
            "id": "wd:" + q, "name": name, "countryCodes": codes, "kind": kind,
            "subtype": subtype, "biome": biome_for(kind, subtype, name, d["types"]),
            "latitude": pt[0], "longitude": pt[1], "_sl": it["sl"], "_cands": sorted(c[1] for c in it["cands"]),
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
        if p["id"][3:] in COUNTRY_OVERRIDES:
            p["countryCodes"] = list(COUNTRY_OVERRIDES[p["id"][3:]])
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
        elif ("RU" in p["countryCodes"] and 44.3 <= p["latitude"] <= 46.3 and 32.4 <= p["longitude"] <= 36.7
              and p["id"][3:] not in COUNTRY_OVERRIDES and p["id"][3:] != "Q2011735"):
            p["countryCodes"] = ["UA"]  # Crimea box fallback when the P131 walk found no Crimean ancestor (e.g. Uchan-su waterfall)
        tags = set()
        # lighthouses / castles: by the final subtype only; mountains / caves: by job candidate (landmark kind only)
        cand_tags = {INTEREST_BY_CANDIDATE[c] for c in p["_cands"] if c in INTEREST_BY_CANDIDATE}
        if p["subtype"] in INTEREST_BY_SUBTYPE:
            cand_tags.add(INTEREST_BY_SUBTYPE[p["subtype"]])
        if p["kind"] != "landmark":
            cand_tags = set()
        if "mountains" in cand_tags and p["biome"] not in ("mountain", "volcano", "glacier") and p["subtype"] != "mountain":
            cand_tags.discard("mountains")  # Temple Mount, Mount Nemrut tomb ... are not peaks to climb
        for interest in cand_tags:
            if (p["_sl"] >= TAG_MIN_SITELINKS[interest]
                    or (interest == "mountains" and p["id"][3:] in FORCED_TOP)):
                tags.add(interest)
        if p["id"][3:] in CAPITALS:
            tags.add("capitals")
        if p["id"][3:] in CITIES or p["id"][3:] in OWNER_CITY_TAGGED:
            tags.add("cities")
        if p["id"][3:] in __import__("regional_cities").REGIONAL and not tags & {"capitals", "cities"}:
            tags.add("regionalCities")  # the switchable "Cities" layer (admin centres, million cities, tourism cities)
        tags |= NEW_TAGS.get(p["id"][3:], set())
        if tags:
            p["interests"] = [i for i in INTEREST_ORDER if i in tags]  # a place may carry several tags
        del p["_cands"]
        if p["_sl"] > 0:
            p["pop"] = p["_sl"]
        del p["_sl"]
    places.sort(key=lambda p: int(p["id"][4:]))
    if pin_existing:
        pin_from_previous(places)
    for p in places:
        if p["id"][3:] in NAME_OVERRIDES:
            p["name"] = NAME_OVERRIDES[p["id"][3:]]
        elif p["id"][3:] in __import__("museum_extra").SELECTED and p["name"][:1].islower():
            p["name"] = p["name"][:1].upper() + p["name"][1:]   # imported museum labels such as "musée Marc-Chagall" (new places only; SELECTED holds only places new to the catalog)
    import reclass_subtypes  # cathedral / tower stamp subtypes by instance-of (existing places only, no additions)
    RECLASSIFIED.update(reclass_subtypes.apply(places, refresh))
    import region_choice  # deterministic region for places spanning several divisions (geoshape point-in-polygon)
    REGION_CHANGES.update(region_choice.apply(places, refresh)[0])
    import classification_fixes
    classification_fixes.apply(places)
    import unesco_layout  # UNESCO = tag `unesco` + a normal type (owner variant C); reviewed layout in Scripts/unesco_layout.csv
    unesco_layout.apply(places)
    classification_fixes.apply_palaces(places)
    import museum_set
    museum_set.retype(places)
    import waterfall_set  # waterfall items: generic landmarks -> subtype waterfall, every waterfall tagged (never a city/capital/airport)
    waterfall_set.retype(places)
    import film_set  # film locations: guard (never a city / capital / airport) and the `films` titles key
    film_set.retype(places)
    film_set.apply(places)
    import apply_overrides  # hand edits from Scripts/admin (overrides.json); optional file
    import dedupe_places  # owner-approved duplicate removal; dropped ids go to the `aliases` map
    dedupe_places.apply(places, set(json.loads((ROOT / "Scripts/dedupe_scope.json").read_text())), PREV_ALIASES)
    for p in places:  # every airport-subtype place carries `airports` (airports show only through that interest)
        if p["subtype"] == "airport" and "airports" not in p.get("interests", []):
            tags = set(p.get("interests", [])) | {"airports"}
            p["interests"] = [i for i in INTEREST_ORDER if i in tags]
    apply_overrides.apply(places, dedupe_places.ALIASES)  # hand edits (no file = no change); after dedupe and airport tags
    import serial_parts  # umbrella places of the serial multi-country nominations carry `"umbrella": true` (parts are separate places)
    for p in places:
        p.pop("umbrella", None)
        if p["id"] in serial_parts.umbrella_ids():
            p["umbrella"] = True
    for p in places:  # pinning can restore an older subtype: castle / lighthouse tags follow the final subtype
        if "interests" in p:
            keep = [i for i in p["interests"]
                    if not (i == "castles" and p["subtype"] != "castle") and not (i == "lighthouses" and p["subtype"] != "lighthouse")]
            if keep:
                p["interests"] = keep
            else:
                del p["interests"]
    for p in places:  # owner: occupied Ukrainian territories belong to Ukraine (general form of the Crimea rule)
        if p.get("region") in OCCUPIED_UA_REGIONS or p["id"][3:] in OCCUPIED_UA_IDS:
            p["countryCodes"] = ["UA"]
    import region_countries  # per-place region -> country mapping for multi-country places
    region_countries.apply(places, refresh)
    import catalog_fixes  # owner corrections of 2026-12-23 by stable id: final values, LAST so nothing restores an older value
    catalog_fixes.apply(places, strict=False)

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
    ap.add_argument("--no-pin", action="store_true", help="do not keep name/region of existing places")
    ap.add_argument("--verify", action="store_true", help="print labels of all QIDs used")
    args = ap.parse_args()
    if args.verify:
        verify(args.refresh)
        return
    places, countries = build(args.refresh, pin_existing=not args.no_pin)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    counts = {k: sum(1 for p in places if p["kind"] == k) for k in ("national", "regional", "protected", "landmark")}
    counts["places"] = len(places)
    counts["countries"] = len(countries)
    import catalog_io  # the one writer of catalog.json (the database build input); refreshes roampass.sqlite when the bytes changed
    catalog_io.save_catalog({"generatedAt": datetime.date.today().isoformat(), "counts": counts,
                             "aliases": dict(sorted(__import__("dedupe_places").ALIASES.items(), key=lambda kv: int(kv[0][4:]))),
                             "places": places, "countries": countries}, OUT)
    report(places, countries, OUT.stat().st_size)


if __name__ == "__main__":
    main()
