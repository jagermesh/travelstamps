#!/usr/bin/env python3
"""Adds details records ONLY for catalog places that have no record yet and have Wikidata / English Wikipedia data (same record shape as
build_details.py: Wikidata fields, Wikipedia intro CC BY-SA 4.0 with the article link, Wikidata CC0 source). Never modifies an existing record;
drops records of ids no longer in the catalog. Usage: python3 Scripts/details_for_new.py"""
import json, sys
import build_details as bd
import details_store

cat = json.load(open(bd.CATALOG, encoding="utf-8"))["places"]
D = details_store.load()
ids_cat = {p["id"] for p in cat}
for k in [k for k in D if k not in ids_cat]:
    D.pop(k)
new = [p for p in cat if p["id"] not in D and not p.get("retired")]
ents = bd.run_wikidata([p["id"][3:] for p in new])
parsed, titles = {}, {}
for p in new:
    e = ents.get(p["id"][3:])
    if not e or "missing" in e:
        continue
    fields, _ = bd.extract_wikidata(e)
    parsed[p["id"]] = fields
    t = bd.wikipedia_title(e)
    if t:
        titles[p["id"]] = t
ex = bd.run_extracts(sorted(set(titles.values())))
add = 0
for p in new:
    i = p["id"]
    rec = dict(parsed.get(i, {}))
    wd = bool(rec)
    srcs = []
    t = titles.get(i)
    if t:
        rec["wikipediaURL"] = bd.wiki_url(t)
        wd = True
        s = bd.make_summary(ex.get(t))
        if s:
            rec["summary"] = s
            srcs.append({"name": "Wikipedia", "license": "CC BY-SA 4.0", "url": bd.wiki_url(t)})
    if wd:
        srcs.append({"name": "Wikidata", "license": "CC0 1.0", "url": "https://www.wikidata.org/wiki/" + i[3:]})
    rec["sources"] = srcs
    if not any(k != "sources" for k in rec) or not srcs:
        continue
    D[i] = rec
    add += 1
import details_blocklist
details_blocklist.apply(D)
_, changed = details_store.save(D)
print("added", add, "records; total", len(D), "details.sqlite", "written" if changed else "unchanged", "missing", len(ids_cat - set(D)))
import catalog_io
catalog_io.refresh_after("details.sqlite", changed)
