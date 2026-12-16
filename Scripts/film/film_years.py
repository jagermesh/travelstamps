#!/usr/bin/env python3
"""Release year of every film / series title in the frozen Scripts/film/film_locations.json (Wikidata CC0 only).
Year = the earliest of P577 (publication date) and P580 (start time, series) of the title's own item; never guessed.
A year before 1888 or after the current year + 2 is reported and left unknown (null). One small batched SPARQL query, polite pace,
cached in Scripts/.cache-film/years.json (a rerun uses the cache; --refresh asks again). The result is written as `year` (int or null)
into each film entry of film_locations.json (re-run this after build_film_locations.py, which rewrites that file).
Usage: python3 Scripts/film/film_years.py [--refresh]"""
import datetime
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_catalog as bc   # noqa: E402

FROZEN = os.path.join(HERE, "film_locations.json")
CACHE = os.path.join(HERE, "..", ".cache-film", "years.json")
MIN_YEAR = 1888


def fetch(qids, refresh):
    cache = json.load(open(CACHE)) if os.path.exists(CACHE) and not refresh else {}
    todo = [q for q in qids if q not in cache]
    for k in range(0, len(todo), 130):
        part = todo[k:k + 130]
        vals = " ".join("wd:" + q for q in part)
        q = f"""SELECT ?f ?d WHERE {{ VALUES ?f {{ {vals} }}
  {{ ?f wdt:P577 ?d }} UNION {{ ?f wdt:P580 ?d }} }}"""
        got = {}
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            m = re.match(r"^(-?\d{1,4})-", b["d"]["value"])
            if m:
                y = int(m.group(1))
                f = bc.qid(b["f"]["value"])
                got[f] = min(y, got.get(f, y))
        for p in part:
            cache[p] = got.get(p)   # None = Wikidata has no date
    os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    json.dump(cache, open(CACHE, "w"), sort_keys=True)
    return cache


def main():
    refresh = "--refresh" in sys.argv
    d = json.load(open(FROZEN, encoding="utf-8"))
    qids = sorted({f["qid"] for e in d["places"] for f in e["films"]}, key=lambda q: int(q[1:]))
    years = fetch(qids, refresh)
    top = datetime.date.today().year + 2
    odd, none, n = [], [], 0
    for e in d["places"]:
        for f in e["films"]:
            y = years.get(f["qid"])
            if y is not None and not (MIN_YEAR <= y <= top):
                odd.append((f["title"], f["qid"], y)); y = None
            if y is None and not any(o[1] == f["qid"] for o in odd):
                none.append((f["title"], f["qid"]))
            f["year"] = y
            n += y is not None
    json.dump(d, open(FROZEN, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    total = sum(len(e["films"]) for e in d["places"])
    print(f"film years: {n} of {total} titles have a year ({len(qids)} distinct items)")
    print("suspicious (left unknown):", odd)
    print("no date on Wikidata:", none)


if __name__ == "__main__":
    main()
