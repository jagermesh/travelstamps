#!/usr/bin/env python3
"""Pageviews collector for the rating prototype (spec 3.3, Recognition term). PREPARED, NOT RUN.

Do not run against Wikimedia until the owner has chosen the access mode and the User-Agent policy. The script refuses to
start without --approved-by-owner and an explicit --user-agent. Data: Wikimedia Analytics pageviews, CC0 1.0.

For each place and each language l in LANGS that has an article: v_l = median of 12 full months (agent=user, all access).
q_l (percentile within the language) and PVs = mean of the three best q_l are computed later by compute_ratings.py once
this file's output (Scripts/ratings/pageviews.json) exists and the frozen reference gets the per-language grids.

Modes
  aqs   per-article endpoint, sequential (max 1 in flight), cached per (project, title, window) under
        Scripts/ratings/cache/pageviews/. Pace default 0.35 s (< 200 req/min); use --pace 6.5 for an unidentified agent (10/min).
  dump  read monthly bulk files pageviews-YYYYMM-user.bz2 (https://dumps.wikimedia.org/other/pageview_complete/monthly/)
        already downloaded into --dump-dir (this script never downloads them); no per-article requests.

Titles come from Wikidata (sitelink names), cached under cache/titles/.
"""
import argparse
import bz2
import hashlib
import json
import os
import statistics
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import lib

LANGS = ["en", "de", "fr", "es", "it", "ja", "zh", "pt", "ru", "uk"]
AQS = "https://wikimedia.org/api/rest_v1/metrics/pageviews/per-article/%s.wikipedia/all-access/user/%s/monthly/%s/%s"
SPARQL = "https://query.wikidata.org/sparql"


def months(end_year, end_month, n=12):
    out = []
    y, m = end_year, end_month
    for _ in range(n):
        out.append("%04d%02d" % (y, m))
        m -= 1
        if m == 0:
            y, m = y - 1, 12
    return sorted(out)


def http_json(url, ua, data=None, pace=0.35, state={"last": 0.0}):
    for attempt in range(6):
        wait = pace - (time.time() - state["last"])
        if wait > 0:
            time.sleep(wait)
        state["last"] = time.time()
        req = urllib.request.Request(url, data=data, headers={"User-Agent": ua, "Accept": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return json.loads(r.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            if e.code in (429, 503) or e.code >= 500:
                ra = e.headers.get("Retry-After")
                time.sleep(min(float(ra) if ra and ra.isdigit() else 10 * 2 ** attempt, 300))
                continue
            raise
        except (urllib.error.URLError, TimeoutError, OSError):
            time.sleep(10 * 2 ** attempt)
    return None


def titles_for(ids, ua, pace):
    """{qid: {lang: title}} from Wikidata sitelinks, cached."""
    res = {}
    for k in range(0, len(ids), 200):
        b = ids[k:k + 200]
        q = ("SELECT ?item ?name ?proj WHERE { VALUES ?item { %s } ?s schema:about ?item ; schema:isPartOf ?proj ; schema:name ?name . "
             "FILTER(REGEX(STR(?proj), \"^https://(%s)[.]wikipedia[.]org/$\")) }" % (" ".join("wd:" + i for i in b), "|".join(LANGS)))
        path = os.path.join(lib.CACHE, "titles", hashlib.sha1(q.encode()).hexdigest() + ".json")
        if os.path.exists(path):
            rows = json.load(open(path, encoding="utf-8"))
        else:
            data = http_json(SPARQL, ua, urllib.parse.urlencode({"query": q, "format": "json"}).encode(), pace)
            if data is None:
                continue
            rows = data["results"]["bindings"]
            os.makedirs(os.path.dirname(path), exist_ok=True)
            json.dump(rows, open(path, "w", encoding="utf-8"), ensure_ascii=False)
        for r in rows:
            lang = r["proj"]["value"].split("//")[1].split(".")[0]
            res.setdefault(r["item"]["value"].rsplit("/", 1)[-1], {})[lang] = r["name"]["value"]
    return res


def aqs_months(lang, title, window, ua, pace):
    key = hashlib.sha1(("%s|%s|%s" % (lang, title, window[0] + window[-1])).encode()).hexdigest()
    path = os.path.join(lib.CACHE, "pageviews", key + ".json")
    if os.path.exists(path):
        return json.load(open(path, encoding="utf-8"))["views"]
    t = urllib.parse.quote(title.replace(" ", "_"), safe="")
    data = http_json(AQS % (lang, t, window[0] + "0100", window[-1] + "0100"), ua, pace=pace)
    views = {}
    if data:
        for it in data.get("items", []):
            views[it["timestamp"][:6]] = it["views"]
    os.makedirs(os.path.dirname(path), exist_ok=True)
    json.dump({"fetchedAt": time.strftime("%Y-%m-%d"), "lang": lang, "title": title, "views": views}, open(path, "w", encoding="utf-8"))
    return views


def dump_months(dump_dir, window, wanted):
    """wanted: {(lang, title_with_underscores): qid}. Streams each monthly bz2 once. Line: project title id access monthly hourly."""
    views = {}
    for m in window:
        path = os.path.join(dump_dir, "pageviews-%s-user.bz2" % m)
        with bz2.open(path, "rt", encoding="utf-8", errors="replace") as f:
            for line in f:
                parts = line.split(" ")
                if len(parts) < 5 or not parts[0].endswith(".wikipedia"):
                    continue
                key = (parts[0].split(".")[0], parts[1])
                if key in wanted:
                    views.setdefault(key, {}).setdefault(m, 0)
                    views[key][m] += int(parts[4])
    return views


DUMP_URL = "https://dumps.wikimedia.org/other/pageview_complete/monthly/%s/%s-%s/pageviews-%s-user.bz2"


def stream_month(month, wanted, ua, out_path):
    """Stream one monthly user dump (about 4 GB compressed), keep only rows for our (lang, title) set; nothing but the small
    filtered result is stored. Resumable at month granularity (a finished month file is skipped)."""
    if os.path.exists(out_path):
        return
    url = DUMP_URL % (month[:4], month[:4], month[4:], month)
    dec = bz2.BZ2Decompressor()
    kept, tail, total = {}, b"", 0
    req = urllib.request.Request(url, headers={"User-Agent": ua})
    with urllib.request.urlopen(req, timeout=120) as r:
        while True:
            chunk = r.read(1 << 20)
            if not chunk:
                break
            total += len(chunk)
            data = tail + dec.decompress(chunk)
            lines = data.split(b"\n")
            tail = lines.pop()
            for ln in lines:
                if b".wikipedia " not in ln[:40]:
                    continue
                parts = ln.decode("utf-8", "replace").split(" ")
                if len(parts) >= 5:
                    key = (parts[0].split(".")[0], parts[1])
                    if key in wanted:
                        kept[key] = kept.get(key, 0) + int(parts[4])
            if (total >> 20) % 200 == 0:
                print("%s: %d MB read" % (month, total >> 20), flush=True)
    tmp = out_path + ".tmp"
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    json.dump({"month": month, "rows": ["%s\t%s\t%d" % (k[0], k[1], v) for k, v in sorted(kept.items())]}, open(tmp, "w", encoding="utf-8"))
    os.replace(tmp, out_path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--mode", choices=["aqs", "dump", "stream"], required=True)
    ap.add_argument("--user-agent", required=True, help="no personal data; agree the form with the owner first")
    ap.add_argument("--approved-by-owner", action="store_true", help="refuse to run without this explicit flag")
    ap.add_argument("--pace", type=float, default=0.35)
    ap.add_argument("--dump-dir")
    ap.add_argument("--end", default="2026-11", help="last full month YYYY-MM")
    args = ap.parse_args()
    if not args.approved_by_owner:
        sys.exit("pageviews are not to be fetched until the owner chooses the access mode; see rating_sources.json")
    y, m = map(int, args.end.split("-"))
    window = months(y, m)
    cat = lib.load_json(args.catalog)
    ids = sorted(p["id"][3:] for p in cat["places"])
    tit = titles_for(ids, args.user_agent, args.pace)
    out = {}
    if args.mode == "stream":
        wanted = {(l, t.replace(" ", "_")): i for i, d in tit.items() for l, t in d.items()}
        views = {}
        for mth in window:
            p = os.path.join(lib.CACHE, "pageviews", "month-%s.json" % mth)
            stream_month(mth, wanted, args.user_agent, p)
            for row in json.load(open(p, encoding="utf-8"))["rows"]:
                l, t, v = row.split("\t")
                views.setdefault((l, t), {})[mth] = int(v)
        for (l, t), mv in views.items():
            out.setdefault(wanted[(l, t)], {})[l] = [mv.get(mm, 0) for mm in window]
    elif args.mode == "dump":
        wanted = {(l, t.replace(" ", "_")): i for i, d in tit.items() for l, t in d.items()}
        v = dump_months(args.dump_dir, window, wanted)
        for (l, t), mv in v.items():
            out.setdefault(wanted[(l, t)], {})[l] = [mv.get(mm, 0) for mm in window]
    else:
        for n, i in enumerate(ids, 1):
            for l, t in sorted(tit.get(i, {}).items()):
                mv = aqs_months(l, t, window, args.user_agent, args.pace)
                if mv:
                    out.setdefault(i, {})[l] = [mv.get(mm, 0) for mm in window]
            if n % 200 == 0:
                print("%d/%d places" % (n, len(ids)), flush=True)
    res = {i: {l: statistics.median(v) for l, v in d.items()} for i, d in out.items()}
    lib.write_json_atomic(os.path.join(lib.RATINGS, "pageviews.json"),
                          {"meta": {"window": window, "agent": "user", "access": "all-access", "mode": args.mode,
                                    "catalogSha256": lib.sha256_file(args.catalog)}, "medianMonthly": res})


if __name__ == "__main__":
    main()
