#!/usr/bin/env python3
"""Adds details records ONLY for catalog places that have no record yet (places without an English Wikipedia sitelink).
Safe sources only: (a) Wikidata P973 'described at URL' / P460 same-as pointing at an en.wikipedia article, (b) an en.wikipedia article whose
title equals the place name exactly (after redirects), is not a disambiguation page and has coordinates within 25 km of the place.
Text is the article intro (CC BY-SA 4.0, attributed with the article URL) cut by build_details.make_summary; nothing is invented.
Existing records are never modified. Usage: python3 Scripts/fill_details.py [--dry]"""
import json, math, sys, urllib.parse
import build_details as bd
import details_blocklist
import details_store
import catalog_io

CAT = json.load(open(bd.CATALOG, encoding="utf-8"))["places"]
DET = {"details": details_store.load()}
REPORT = {}


def km(a, b):
    return math.hypot((a[0] - b[0]) * 111, (a[1] - b[1]) * 111 * math.cos(math.radians(a[0])))


def wp(titles):
    url = bd.WIKIPEDIA_API + "?" + urllib.parse.urlencode({
        "action": "query", "prop": "extracts|coordinates|pageprops", "ppprop": "disambiguation", "exintro": 1, "explaintext": 1,
        "exsentences": 4, "exlimit": "max", "colimit": "max", "redirects": 1, "format": "json", "formatversion": 2, "titles": "|".join(titles)})
    d = bd.fetch_json(url) or {}
    q = d.get("query", {})
    alias = {}
    for k in ("normalized", "redirects"):
        for m in q.get(k, []) or []:
            alias[m["from"]] = m["to"]
    pages = {p["title"]: p for p in q.get("pages", [])}
    out = {}
    for t in titles:
        cur = t
        for _ in range(5):
            if cur in alias: cur = alias[cur]
        p = pages.get(cur)
        if p and not p.get("missing"):
            out[t] = p
    return out


def main():
    dry = "--dry" in sys.argv
    missing = [p for p in CAT if not p.get("retired") and p["id"] not in DET["details"]]
    ents = bd.run_wikidata([p["id"][3:] for p in missing])
    cand = {}  # id -> (title, how)
    for p in missing:
        e = ents.get(p["id"][3:], {})
        for st in (e.get("claims", {}) or {}).get("P973", []):
            v = ((st.get("mainsnak") or {}).get("datavalue") or {}).get("value")
            if isinstance(v, str) and "://en.wikipedia.org/wiki/" in v:
                cand[p["id"]] = (urllib.parse.unquote(v.split("/wiki/", 1)[1]).replace("_", " "), "P973")
        if p["id"] not in cand:
            cand[p["id"]] = (p["name"], "title")
    titles = sorted({t for t, _ in cand.values() if "|" not in t})
    pages = {}
    for i in range(0, len(titles), 20):
        pages.update(wp(titles[i:i + 20]))
    filled, left = [], []
    new = {}
    for p in missing:
        t, how = cand[p["id"]]
        pg = pages.get(t)
        why = None
        if not pg:
            why = "no en article with that exact title"
        elif "pageprops" in pg:
            why = "disambiguation page"
        elif how == "title" and t.lower() not in pg["title"].lower():
            why = "redirects to a different article (%s)" % pg["title"]
        elif how == "title":
            co = (pg.get("coordinates") or [None])[0]
            if not co:
                why = "article has no coordinates to verify"
            elif km((co["lat"], co["lon"]), (p["latitude"], p["longitude"])) > 25:
                why = "article coordinates far (%.0f km)" % km((co["lat"], co["lon"]), (p["latitude"], p["longitude"]))
        if not why:
            s = bd.make_summary(pg.get("extract"))
            if not s:
                why = "no usable intro text"
        if why:
            left.append((p["id"], p["name"], why))
            continue
        url = bd.wiki_url(pg["title"])
        new[p["id"]] = {"summary": s, "wikipediaURL": url, "sources": [
            {"name": "Wikipedia", "license": "CC BY-SA 4.0", "url": url},
            {"name": "Wikidata", "license": "CC0 1.0", "url": "https://www.wikidata.org/wiki/" + p["id"][3:]}]}
        filled.append((p["id"], p["name"], pg["title"], how))
    print("filled", len(filled)); [print("  +", *f) for f in filled]
    print("remaining", len(left)); [print("  -", *l) for l in left]
    if dry:
        return
    DET["details"].update(new)
    details_blocklist.apply(DET["details"])
    _, changed = details_store.save(DET["details"])
    catalog_io.refresh_after("details.sqlite", changed)

if __name__ == "__main__":
    main()
