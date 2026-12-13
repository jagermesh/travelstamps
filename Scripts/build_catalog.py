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
JOBS = [
    # national
    dict(kind="national", subtype="national_park", seeds=["Q46169"], minsl=0, limit=4000),
    # regional
    dict(kind="regional", subtype="state_park", seeds=["Q1761072"], minsl=0, limit=3000, country=Q_US),
    dict(kind="regional", subtype="state_park", seeds=["Q1761072"], minsl=3, limit=1500, not_country=Q_US),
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
    dict(kind="protected", subtype="marine_protected_area", seeds=["Q3575871"], minsl=0, limit=100),
    dict(kind="protected", subtype="nature_reserve", seeds=["Q179049", "Q544008"], minsl=8, limit=800),
    # landmark
    dict(kind="landmark", subtype="world_heritage", property="P1435", value="Q9259", minsl=0, limit=3000),
    dict(kind="landmark", subtype="tower", seeds=["Q12518"], minsl=40, limit=200),
    dict(kind="landmark", subtype="bridge", seeds=["Q12280"], minsl=40, limit=150),
    dict(kind="landmark", subtype="monument", seeds=["Q4989906", "Q179700"], minsl=40, limit=250),
    dict(kind="landmark", subtype="archaeological_site", seeds=["Q839954", "Q1081138"], minsl=40, limit=250),
    dict(kind="landmark", subtype="castle", seeds=["Q23413", "Q16560"], minsl=60, limit=150),
    dict(kind="landmark", subtype="temple", seeds=["Q44539", "Q16970"], minsl=70, limit=150),
    dict(kind="landmark", subtype="skyscraper", seeds=["Q11303"], minsl=50, limit=60),
    dict(kind="landmark", subtype="lighthouse", seeds=["Q39715"], minsl=25, limit=40),
]
KIND_PRIORITY = {"national": 0, "regional": 1, "protected": 2, "landmark": 3}

# Direct P31 classes that imply a biome (verified with --verify).
TYPE_BIOME = {
    "Q35666": "glacier", "Q8072": "volcano", "Q8514": "desert", "Q23397": "lake",
    "Q35509": "cave", "Q170321": "wetland", "Q40080": "coast", "Q23442": "coast",
    "Q8502": "mountain", "Q4421": "forest", "Q34038": "mountain", "Q150784": "canyon",
    "Q23413": "historic", "Q16560": "historic", "Q839954": "historic", "Q1081138": "historic",
    "Q44539": "historic", "Q16970": "historic", "Q12518": "monument", "Q12280": "monument",
    "Q4989906": "monument", "Q179700": "monument", "Q39715": "monument", "Q11303": "city",
}
SUBTYPE_BIOME = {
    "national_seashore": "coast", "marine_protected_area": "coast", "national_forest": "forest",
    "wilderness": "mountain", "wildlife_refuge": "wetland", "archaeological_site": "historic",
    "castle": "historic", "temple": "historic", "tower": "monument", "bridge": "monument",
    "skyscraper": "city", "lighthouse": "coast", "monument": "monument",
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
    ids = set(TYPE_BIOME) | {Q_US}
    for j in JOBS:
        ids.update(j.get("seeds", []))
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


def job_query(job, classes=None):
    if classes:
        values = " ".join("wd:" + c for c in classes)
        match = f"?item wdt:P31 ?seed . VALUES ?seed {{ {values} }}"
    else:
        match = f"?item wdt:{job['property']} wd:{job['value']} ."
    extra = ""
    if job.get("country"):
        extra += f"?item wdt:P17 wd:{job['country']} ."
    if job.get("not_country"):
        extra += f"FILTER NOT EXISTS {{ ?item wdt:P17 wd:{job['not_country']} }}"
    return f"""SELECT ?item ?name ?coord ?sl ?cc ?t WHERE {{
  {{ SELECT DISTINCT ?item ?sl WHERE {{
      {match}
      ?item wikibase:sitelinks ?sl . FILTER(?sl >= {job['minsl']})
      ?item wdt:P625 [] .
      FILTER NOT EXISTS {{ ?item wdt:P576 [] }}
      {extra}
    }} ORDER BY DESC(?sl) LIMIT {job['limit']} }}
  ?item rdfs:label ?name . FILTER(LANG(?name) = "en")
  ?item wdt:P625 ?coord .
  ?item wdt:P17 ?c . ?c wdt:P297 ?cc .
  OPTIONAL {{ ?item wdt:P31 ?t }}
}}"""


CHUNK = 120


def run_job(job, refresh):
    """Run one job; class lists are chunked so every query stays well under the 60 s limit."""
    if "seeds" not in job:
        return sparql(job_query(job), refresh)["results"]["bindings"]
    classes = subclasses(job["seeds"], refresh)
    print(f"  {len(classes)} classes", file=sys.stderr)
    rows = []
    for k in range(0, len(classes), CHUNK):
        rows += sparql(job_query(job, classes[k:k + CHUNK]), refresh)["results"]["bindings"]
    # global cap: keep the items with most sitelinks
    best = {}
    for b in rows:
        best[b["item"]["value"]] = int(b["sl"]["value"])
    keep = set(sorted(best, key=lambda u: -best[u])[:job["limit"]])
    return [b for b in rows if b["item"]["value"] in keep]


# --- Build -------------------------------------------------------------------------------------
def qid(uri):
    return uri.rsplit("/", 1)[1]


def parse_point(wkt):
    m = re.match(r"Point\(\s*(-?[\d.eE+-]+)\s+(-?[\d.eE+-]+)\s*\)", wkt)
    if not m:
        return None
    lon, lat = float(m.group(1)), float(m.group(2))
    if not (-90 <= lat <= 90 and -180 <= lon <= 180):
        return None
    return round(lat, 4), round(lon, 4)


def biome_for(kind, subtype, name, types):
    for t in types:
        if t in TYPE_BIOME:
            return TYPE_BIOME[t]
    if subtype in SUBTYPE_BIOME:
        return SUBTYPE_BIOME[subtype]
    low = name.lower()
    for pattern, biome in NAME_BIOME:
        if re.search(pattern, low):
            return biome
    return "monument" if kind == "landmark" else "forest"


def build(refresh):
    items = {}  # qid -> dict
    for job in JOBS:
        label = f"{job['kind']}/{job['subtype']}"
        print(f"query {label} ...", file=sys.stderr)
        rows = run_job(job, refresh)
        got = 0
        for b in rows:
            q = qid(b["item"]["value"])
            name = b["name"]["value"].strip()
            if not name or len(name) > 120 or re.fullmatch(r"Q\d+", name):
                continue
            pt = parse_point(b["coord"]["value"])
            if pt is None:
                continue
            it = items.get(q)
            if it is None:
                it = items[q] = dict(name=name, coord=pt, sl=int(b["sl"]["value"]), cc=set(),
                                     types=set(), cands=set())
            it["cc"].add(b["cc"]["value"])
            if "t" in b:
                it["types"].add(qid(b["t"]["value"]))
            if (job["kind"], job["subtype"]) not in it["cands"]:
                it["cands"].add((job["kind"], job["subtype"]))
                got += 1
        print(f"  {label}: {len(rows)} rows, {got} item matches", file=sys.stderr)

    names = {}
    for b in sparql('SELECT ?cc ?name WHERE { ?c wdt:P297 ?cc . ?c rdfs:label ?name . FILTER(LANG(?name) = "en") }',
                    refresh)["results"]["bindings"]:
        names.setdefault(b["cc"]["value"], b["name"]["value"])

    places = []
    for q, it in items.items():
        kind, subtype = min(it["cands"], key=lambda c: (KIND_PRIORITY[c[0]], c[1]))
        if kind == "landmark" and subtype != "world_heritage" and any(c[1] == "world_heritage" for c in it["cands"]):
            subtype = "world_heritage"
        codes = sorted(c for c in it["cc"] if c in names)
        if not codes:
            continue
        lat, lon = it["coord"]
        places.append({
            "id": "wd:" + q, "name": it["name"], "countryCodes": codes, "kind": kind,
            "subtype": subtype, "biome": biome_for(kind, subtype, it["name"], it["types"]),
            "latitude": lat, "longitude": lon,
        })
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
    text = json.dumps({"places": places, "countries": countries}, ensure_ascii=False,
                      separators=(",", ":"))
    OUT.write_text(text + "\n", encoding="utf-8")
    report(places, countries, OUT.stat().st_size)


if __name__ == "__main__":
    main()
