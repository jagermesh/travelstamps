#!/usr/bin/env python3
"""Independent "must see" candidate list from Wikidata only (CC0): UNESCO World Heritage items with many sitelinks, plus the five
most-sitelinked tourist attractions (P31/P279* Q570116) of every country. No use of our art list or any Art/ file name.
It is a validation list, never an input to the rating. Output: Scripts/rating/mustsee_candidates.json."""
import json
import sys

import collect_signals as cs
import lib

UNESCO = """SELECT ?item ?itemLabel ?sl ?iso WHERE { ?item wdt:P1435 wd:Q9259 ; wikibase:sitelinks ?sl . FILTER(?sl >= 45)
  OPTIONAL { ?item wdt:P17 ?c . ?c wdt:P297 ?iso } SERVICE wikibase:label { bd:serviceParam wikibase:language "en" } }"""
TOURIST = """SELECT ?item ?itemLabel ?sl ?iso WHERE { ?item wdt:P31/wdt:P279* wd:Q570116 ; wikibase:sitelinks ?sl . FILTER(?sl >= 60)
  ?item wdt:P17 ?c . ?c wdt:P297 ?iso SERVICE wikibase:label { bd:serviceParam wikibase:language "en" } }"""


def rows(f, job, q):
    r = f.get(job, q)
    if r is None:
        sys.exit(job + " query failed; rerun to resume")
    return r["response"]["results"]["bindings"]


def main():
    f = cs.Fetcher(3.0)
    out = {}
    for b in rows(f, "mustsee", UNESCO):
        i = "wd:" + b["item"]["value"].rsplit("/", 1)[-1]
        out[i] = {"id": i, "name": b["itemLabel"]["value"], "iso": b.get("iso", {}).get("value"), "sitelinks": int(b["sl"]["value"]),
                  "source": "unesco-world-heritage"}
    per = {}
    for b in rows(f, "mustsee", TOURIST):
        i = "wd:" + b["item"]["value"].rsplit("/", 1)[-1]
        per.setdefault(b["iso"]["value"], {})[i] = {"id": i, "name": b["itemLabel"]["value"], "iso": b["iso"]["value"],
                                                    "sitelinks": int(b["sl"]["value"]), "source": "top-tourist-attraction-of-country"}
    for iso, d in per.items():
        for e in sorted(d.values(), key=lambda e: (-e["sitelinks"], e["id"]))[:5]:
            out.setdefault(e["id"], e)
    res = sorted(out.values(), key=lambda e: (-e["sitelinks"], e["id"]))
    with open(lib.HERE + "/mustsee_candidates.json", "w", encoding="utf-8") as fh:
        json.dump({"source": "Wikidata (CC0), queried %s; independent of the art list" % "2026-12-15", "items": res}, fh, ensure_ascii=False, indent=1)
    print(len(res), "candidates")


if __name__ == "__main__":
    main()
