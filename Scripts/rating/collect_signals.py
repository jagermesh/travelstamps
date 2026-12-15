#!/usr/bin/env python3
"""Stage 1 rating prototype: collect Wikidata signals (CC0) for every catalog place.

Sources: Wikidata SPARQL endpoint only. Sequential requests, ~200 ids per VALUES query, every raw response is cached
in Scripts/ratings/cache/<job>/ with its fetch date, so a rerun never refetches. Resume = run the same command again.
Writes Scripts/ratings/signals.json (parsed signals + input hashes + coverage). No pageviews, no other site.

    python3 Scripts/rating/collect_signals.py --catalog <catalog.json> --details <details.json>
"""
import argparse
import datetime
import hashlib
import http.client
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import lib

ENDPOINT = "https://query.wikidata.org/sparql"
USER_AGENT = "RoampassRatingProbe/1.0"
BATCH = 200
SPREAD_LANGS = {"en", "de", "fr", "es", "it", "ja", "zh", "pt", "ru", "uk"}
WIKI_RE = '^https://[a-z-]+[.](wikipedia|wikivoyage)[.]org/$'

# property -> (statement value accessor, key). psn: = normalised SI value (m, m2); ps: = as stated.
PROPS = [
    ("P1174", "ps"), ("P3872", "ps"), ("P2044", "psn"), ("P2660", "psn"), ("P2046", "psn"), ("P2048", "psn"),
    ("P2043", "psn"), ("P4511", "psn"), ("P571", "ps"), ("P1435", "ps"),
]
SET_QUERY = """SELECT DISTINCT ?item WHERE {
  { ?item wdt:P361 wd:Q185552 } UNION { ?item wdt:P4552 wd:Q185552 } UNION { ?item wdt:P31 wd:Q185552 }
  UNION { ?item wdt:P361 wd:Q208126 } UNION { ?item wdt:P4552 wd:Q208126 } UNION { ?item wdt:P31 wd:Q208126 } }"""


def sitelinks_query(ids):
    vals = " ".join("wd:" + i for i in ids)
    return ("SELECT ?item ?total ?proj WHERE { VALUES ?item { %s } ?item wikibase:sitelinks ?total . "
            "OPTIONAL { ?s schema:about ?item ; schema:isPartOf ?proj . FILTER(REGEX(STR(?proj), \"%s\")) } }" % (vals, WIKI_RE))


def props_query(ids):
    vals = " ".join("wd:" + i for i in ids)
    parts = []
    for p, acc in PROPS:
        parts.append('{ ?item p:%s ?st . ?st %s:%s ?v . BIND("%s" AS ?prop) OPTIONAL { ?st pq:P585 ?t } '
                     '?st wikibase:rank ?rank }' % (p, acc, p, p))
    parts.append('{ ?c wdt:P610 ?item . ?c wdt:P297 ?x . BIND("P610" AS ?prop) }')
    return "SELECT ?item ?prop ?v ?t ?rank ?x WHERE { VALUES ?item { %s } %s }" % (vals, " UNION ".join(parts))


def pop_query(ids):
    vals = " ".join("wd:" + i for i in ids)
    return ('SELECT ?item ?prop ?v ?t ?rank WHERE { VALUES ?item { %s } ?item p:P1082 ?st . ?st ps:P1082 ?v . '
            'BIND("P1082" AS ?prop) OPTIONAL { ?st pq:P585 ?t } ?st wikibase:rank ?rank }' % vals)


def quant_query(ids, props):
    """Normalised (SI) quantities: the value sits on the psn: node, read through wikibase:quantityAmount."""
    vals = " ".join("wd:" + i for i in ids)
    parts = ['{ ?item p:%s ?st . ?st psn:%s ?n . ?n wikibase:quantityAmount ?v . BIND("%s" AS ?prop) '
             'OPTIONAL { ?st pq:P585 ?t } ?st wikibase:rank ?rank }' % (p, p, p) for p in props]
    return "SELECT ?item ?prop ?v ?t ?rank WHERE { VALUES ?item { %s } %s }" % (vals, " UNION ".join(parts))


# (properties, subtypes that use them). Area is only asked where details has no areaSquareKm (checked in main()).
QUANT_GROUPS = [
    (["P2044", "P2660"], {"mountain"}),
    (["P2046"], {"national_park", "state_park", "nature_park", "provincial_park", "regional_park", "nature_reserve", "wilderness",
                 "wildlife_refuge", "national_forest", "marine_protected_area", "national_monument", "national_recreation_area",
                 "national_preserve", "national_seashore", "world_heritage", "lake", "zoo", "garden", "theme_park"}),
    (["P2048"], {"monument", "tower", "bridge", "skyscraper", "waterfall", "landmark", "tourist_attraction", "lighthouse"}),
    (["P2043"], {"cave", "beach"}),
    (["P4511"], {"lake"}),
]


class Fetcher:
    def __init__(self, pace):
        self.pace = pace
        self.last = 0.0
        self.http_calls = 0
        self.throttled = 0

    def get(self, job, query):
        key = hashlib.sha1(query.encode()).hexdigest()
        path = os.path.join(lib.CACHE, job, key + ".json")
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                try:
                    return json.load(f)
                except json.JSONDecodeError:
                    pass
        payload = urllib.parse.urlencode({"query": query, "format": "json"}).encode()
        delay = 10.0
        for attempt in range(7):
            wait = self.pace - (time.time() - self.last)
            if wait > 0:
                time.sleep(wait)
            self.last = time.time()
            req = urllib.request.Request(ENDPOINT, data=payload, headers={
                "User-Agent": USER_AGENT, "Accept": "application/sparql-results+json"})
            try:
                self.http_calls += 1
                with urllib.request.urlopen(req, timeout=120) as resp:
                    body = resp.read().decode("utf-8")
                data = json.loads(body, strict=False)
                rec = {"fetchedAt": datetime.date.today().isoformat(), "job": job, "response": data}
                os.makedirs(os.path.dirname(path), exist_ok=True)
                tmp = path + ".tmp"
                with open(tmp, "w", encoding="utf-8") as f:
                    json.dump(rec, f, ensure_ascii=False)
                os.replace(tmp, path)
                return rec
            except urllib.error.HTTPError as e:
                ra = e.headers.get("Retry-After")
                if e.code in (429, 503) or e.code >= 500:
                    self.throttled += 1
                    sleep = float(ra) if ra and ra.replace(".", "", 1).isdigit() else delay
                    sleep = min(max(sleep, 5.0), 300.0)
                    self.pace = min(self.pace * 1.5, 15.0)
                    log("  HTTP %d (attempt %d/7), sleeping %.0fs, pace now %.1fs" % (e.code, attempt + 1, sleep, self.pace))
                    time.sleep(sleep)
                    delay = min(delay * 2, 240.0)
                    continue
                raise
            except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, http.client.HTTPException, OSError) as e:
                log("  %s (attempt %d/7), retry in %.0fs" % (type(e).__name__, attempt + 1, delay))
                time.sleep(delay)
                delay = min(delay * 2, 240.0)
        return None


def log(msg):
    print(time.strftime("%H:%M:%S ") + msg, flush=True)


def qid(uri):
    return uri.rsplit("/", 1)[-1]


def pick(stmts, numeric=True):
    """Choose one statement: skip deprecated, prefer preferred rank, then the latest point in time, then the larger value."""
    ok = [s for s in stmts if not s["rank"].endswith("DeprecatedRank")]
    if not ok:
        return None
    pref = [s for s in ok if s["rank"].endswith("PreferredRank")]
    ok = pref or ok
    ok.sort(key=lambda s: (s["t"] or "", s["v"] if numeric else 0), reverse=True)
    return ok[0]


def parse(cache_recs, ids):
    """cache_recs: dict job -> list of records. Returns signals dict by id plus fetch dates."""
    sig = {i: {} for i in ids}
    dates = set()
    for rec in cache_recs.get("sitelinks", []):
        dates.add(rec["fetchedAt"])
        per = {}
        for b in rec["response"]["results"]["bindings"]:
            i = qid(b["item"]["value"])
            e = per.setdefault(i, {"total": int(b["total"]["value"]), "wp": set(), "wv": set()})
            if "proj" in b:
                host = b["proj"]["value"].split("//")[1].split(".")[0]
                if host == "abstract":
                    continue
                kind = "wp" if "wikipedia" in b["proj"]["value"] else "wv"
                e[kind].add(host)
        for i, e in per.items():
            if i in sig:
                sig[i]["sitelinks"] = {"total": e["total"], "wp": len(e["wp"]), "wpLangs": sorted(e["wp"] & SPREAD_LANGS),
                                       "wv": sorted(e["wv"])}
    raw = {}
    for job in ("props", "pop", "quant"):
        for rec in cache_recs.get(job, []):
            dates.add(rec["fetchedAt"])
            for b in rec["response"]["results"]["bindings"]:
                i = qid(b["item"]["value"])
                prop = b["prop"]["value"]
                if prop == "P610":
                    raw.setdefault((i, prop), []).append({"iso": b["x"]["value"]})
                    continue
                v = b["v"]["value"]
                t = b["t"]["value"][:10] if "t" in b else ""
                if prop == "P1435":
                    val = qid(v)
                elif prop == "P571":
                    try:
                        val = int(b["v"]["value"][:5]) if not v.startswith("-") else -int(v[1:5])
                    except ValueError:
                        continue
                else:
                    try:
                        val = float(v)
                    except ValueError:
                        continue
                raw.setdefault((i, prop), []).append({"v": val, "t": t, "rank": b["rank"]["value"]})
    for (i, prop), stmts in sorted(raw.items()):
        if i not in sig:
            continue
        s = sig[i]
        if prop == "P610":
            s["highPointOf"] = sorted({x["iso"] for x in stmts})
        elif prop == "P1435":
            vals = sorted({x["v"] for x in stmts if not x["rank"].endswith("DeprecatedRank")})
            if vals:
                s["designations"] = vals
        elif prop == "P571":
            c = pick([dict(x, v=float(x["v"])) for x in stmts])
            if c:
                s["inceptionYear"] = int(c["v"])
        else:
            c = pick(stmts)
            if c:
                s[prop] = {"v": c["v"], "year": int(c["t"][:4]) if c["t"] and c["t"][:4].lstrip("-").isdigit() else None}
    return sig, dates


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--details", default=lib.DEFAULT_DETAILS)
    ap.add_argument("--pace", type=float, default=2.5, help="minimum seconds between HTTP requests")
    ap.add_argument("--max-requests", type=int, default=0, help="stop after N uncached HTTP requests (0 = no limit)")
    args = ap.parse_args()

    cat = lib.load_json(args.catalog)
    places = cat["places"]
    ids = sorted({p["id"][3:] for p in places if p["id"].startswith("wd:")})
    subtype = {p["id"][3:]: p["subtype"] for p in places}
    city_ids = [i for i in ids if subtype[i] in ("city", "capital")]
    fetcher = Fetcher(args.pace)
    log("catalog %s: %d places, %d wd ids" % (args.catalog, len(places), len(ids)))

    jobs = []
    for k in range(0, len(ids), BATCH):
        b = ids[k:k + BATCH]
        jobs.append(("sitelinks", sitelinks_query(b)))
        jobs.append(("props", props_query(b)))
    for k in range(0, len(city_ids), BATCH):
        jobs.append(("pop", pop_query(city_ids[k:k + BATCH])))
    det = lib.load_json(args.details)["details"]
    for props, subs in QUANT_GROUPS:
        gid = [i for i in ids if subtype[i] in subs and not (props == ["P2046"] and det.get("wd:" + i, {}).get("areaSquareKm"))]
        for k in range(0, len(gid), BATCH):
            jobs.append(("quant", quant_query(gid[k:k + BATCH], props)))
    jobs.append(("sets", SET_QUERY))
    log("%d queries planned" % len(jobs))

    recs = {}
    missing = 0
    for n, (job, q) in enumerate(jobs, 1):
        key = hashlib.sha1(q.encode()).hexdigest()
        cached = os.path.exists(os.path.join(lib.CACHE, job, key + ".json"))
        if not cached and args.max_requests and fetcher.http_calls >= args.max_requests:
            missing += 1
            continue
        t0 = time.time()
        rec = fetcher.get(job, q)
        if rec is None:
            missing += 1
            log("[%d/%d] %s FAILED" % (n, len(jobs), job))
            continue
        recs.setdefault(job, []).append(rec)
        if not cached:
            log("[%d/%d] %s ok %.1fs rows=%d (http=%d throttled=%d)" % (
                n, len(jobs), job, time.time() - t0, len(rec["response"]["results"]["bindings"]),
                fetcher.http_calls, fetcher.throttled))
        elif n % 20 == 0:
            log("[%d/%d] cached" % (n, len(jobs)))

    sig, dates = parse(recs, ids)
    sets = set()
    for rec in recs.get("sets", []):
        dates.add(rec["fetchedAt"])
        for b in rec["response"]["results"]["bindings"]:
            sets.add(qid(b["item"]["value"]))
    for i in sets:
        if i in sig:
            sig[i]["summitSet"] = True
    have = sum(1 for i in ids if "sitelinks" in sig[i])
    meta = {
        "configVersion": lib.CONFIG_VERSION, "catalogSha256": lib.sha256_file(args.catalog),
        "detailsSha256": lib.sha256_file(args.details), "catalogPath": args.catalog,
        "places": len(places), "wdIds": len(ids), "snapshotDate": max(dates) if dates else None,
        "oldestFetch": min(dates) if dates else None, "queriesPlanned": len(jobs), "queriesMissing": missing,
        "complete": missing == 0 and have == len(ids), "sitelinksCoverage": have,
        "source": "Wikidata SPARQL (CC0)", "userAgent": USER_AGENT,
    }
    lib.write_json_atomic(lib.SIGNALS_PATH, {"meta": meta, "signals": sig})
    log("wrote %s complete=%s sitelinks %d/%d missing queries %d" % (lib.SIGNALS_PATH, meta["complete"], have, len(ids), missing))
    if missing:
        log("RESUME: rerun the same command (cached batches are not refetched)")
    return 0 if meta["complete"] else 2


if __name__ == "__main__":
    sys.exit(main())
