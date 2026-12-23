#!/usr/bin/env python3
"""details.sqlite: `filmTitles` [{title, qid, imdb, year}] (max 6, imdb null when Wikidata has no P345 id) for every place tagged filmLocations, plus a
Wikidata (CC0 1.0) source line if the record lacks one; removed from places without the tag. `year` = release year (Scripts/film/film_years.py; key omitted when unknown). IMDb is only linked out (no IMDb data stored).
A tagged place without any record gets a minimal one (filmTitles + the Wikidata source). Idempotent; written through details_store.
Usage: python3 Scripts/apply_film_details.py   (after build_catalog.py and details_for_new.py)"""
import json
import os

import details_store
import catalog_io
import film_set

CATALOG = os.path.join(details_store.ROOT, "Roampass", "Resources", "catalog.json")


def main():
    tagged = {p["id"] for p in catalog_io.load_places()
              if "filmLocations" in p.get("interests", []) and not p.get("retired")}
    films = {"wd:" + e["qid"]: e["films"][:film_set.MAX_TITLES] for e in film_set.load()}
    D = details_store.load()
    added = removed = 0
    for i, r in D.items():
        if i not in tagged and "filmTitles" in r:
            del r["filmTitles"]; removed += 1
    for i in sorted(tagged):
        if i not in films:
            continue
        r = D.setdefault(i, {})
        r["filmTitles"] = [dict(title=f["title"], qid=f["qid"], imdb=f["imdb"], **({"year": f["year"]} if f.get("year") else {})) for f in films[i]]
        src = r.setdefault("sources", [])
        if not any(s.get("name") == "Wikidata" for s in src):
            src.append({"name": "Wikidata", "license": "CC0 1.0", "url": "https://www.wikidata.org/wiki/" + i[3:]})
        added += 1
    _, changed = details_store.save(D)
    print("filmTitles on", added, "records, removed from", removed, "others; details.sqlite", "written" if changed else "unchanged",
          "(%d records)" % len(D))
    catalog_io.refresh_after("details.sqlite", changed)


if __name__ == "__main__":
    main()
