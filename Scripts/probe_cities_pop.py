#!/usr/bin/env python3
"""Read-only probe: which cities (population >= 150,000, any sitelinks) the catalog does not have. Wikidata CC0, cached through build_catalog.sparql.
Writes Scripts/.cache/probe_cities_pop.json only; the catalog and every script output stay untouched. Report built by probe_cities_report.py."""
import json
import sys

import build_catalog as bc

MIN_POP = 150000
OUT = bc.CACHE / "probe_cities_pop.json"


def main(refresh=False):
    ccmap = bc.country_map(refresh)
    classes = bc.subclasses(["Q515", "Q1093829", "Q13218391"], refresh)
    items = {}
    for k in range(0, len(classes), 60):
        chunk = classes[k:k + 60]
        values = " ".join("wd:" + c for c in chunk)
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c ?pop WHERE {{ ?item wdt:P31 ?seed . VALUES ?seed {{ {values} }}
  ?item wdt:P1082 ?pop . FILTER(?pop >= {MIN_POP}) FILTER NOT EXISTS {{ ?item wdt:P576 [] }}
  ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            i = bc.qid(b["item"]["value"])
            it = items.setdefault(i, dict(sl=int(b["sl"]["value"]), pop=0.0, cs=set()))
            it["pop"] = max(it["pop"], float(b["pop"]["value"]))
            if "c" in b:
                it["cs"].add(bc.qid(b["c"]["value"]))
    ids = sorted(items, key=lambda x: int(x[1:]))
    label = {}
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + x for x in ids[k:k + 300])
        q = f'SELECT ?item ?l WHERE {{ VALUES ?item {{ {values} }} ?item rdfs:label ?l FILTER(LANG(?l)="en") }}'
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            label[bc.qid(b["item"]["value"])] = b["l"]["value"]
    rows = [dict(id=i, name=label.get(i, i), sl=it["sl"], pop=it["pop"], cc=sorted(ccmap[c][0] for c in it["cs"] if c in ccmap)) for i, it in items.items()]
    OUT.write_text(json.dumps(rows, ensure_ascii=False))
    print(len(rows), "cities with population >=", MIN_POP, file=sys.stderr)


if __name__ == "__main__":
    main()
