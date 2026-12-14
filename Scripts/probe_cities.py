#!/usr/bin/env python3
"""Read-only probe for an eventual `cities` interest: big or famous non-capital (and capital) cities.
Output: Scripts/.cache/probe_cities.json (no catalog changes)."""
import json
import re
import sys

import build_catalog as bc

MIN_SL = 50
OUT = bc.CACHE / "probe_cities.json"


def collect(refresh=False):
    """Return (rows, items): rows = list of dicts (id, name, sl, pop, cc, dead, capital, wkt)."""
    ccmap = bc.country_map(refresh)
    classes = bc.subclasses(["Q515", "Q13218391", "Q1093829"], refresh)
    print(len(classes), "classes", file=sys.stderr)
    items = {}
    job = {}
    for k in range(0, len(classes), 60):
        chunk = classes[k:k + 60]
        values = " ".join("wd:" + c for c in chunk)
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ ?item wdt:P31 ?seed . VALUES ?seed {{ {values} }}
  ?item wikibase:sitelinks ?sl . FILTER(?sl >= {MIN_SL}) ?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
        def run(ch, query):
            try:
                return bc.sparql(query, refresh)["results"]["bindings"]
            except Exception:
                if len(ch) == 1:
                    raise
                m = len(ch) // 2
                vals = lambda x: " ".join("wd:" + c for c in x)
                mk = lambda x: query.replace(values, vals(x))
                return run(ch[:m], mk(ch[:m])) + run(ch[m:], mk(ch[m:]))
        for b in run(chunk, q):
            i = bc.qid(b["item"]["value"])
            it = items.setdefault(i, dict(sl=int(b["sl"]["value"]), wkt=b["coord"]["value"], cs=set()))
            if "c" in b:
                it["cs"].add(bc.qid(b["c"]["value"]))
    print(len(items), "city items", file=sys.stderr)
    ids = sorted(items, key=lambda x: int(x[1:]))
    pop, label, dead = {}, {}, set()
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + x for x in ids[k:k + 300])
        q = f"""SELECT ?item ?l ?pop ?d WHERE {{ VALUES ?item {{ {values} }} ?item rdfs:label ?l . FILTER(LANG(?l)="en")
  OPTIONAL {{ ?item wdt:P1082 ?pop }} OPTIONAL {{ ?item wdt:P576 ?d }} }}"""
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            i = bc.qid(b["item"]["value"])
            label[i] = b["l"]["value"]
            if "pop" in b and b["pop"]["type"] == "literal":
                pop[i] = max(pop.get(i, 0), float(b["pop"]["value"]))
            if "d" in b:
                dead.add(i)
    caps = set()
    q = """SELECT ?item WHERE { ?c wdt:P31 wd:Q3624078 . ?c p:P36 ?st . ?st ps:P36 ?item . FILTER NOT EXISTS { ?st pq:P582 [] } }"""
    caps = {bc.qid(b["item"]["value"]) for b in bc.sparql(q, refresh)["results"]["bindings"]}
    rows = []
    for i, it in items.items():
        cs = sorted(ccmap[c][0] for c in it["cs"] if c in ccmap)
        rows.append(dict(id=i, name=label.get(i), sl=it["sl"], pop=pop.get(i, 0), cc=cs, dead=i in dead,
                         capital=i in caps, wkt=it["wkt"]))
    return rows, items


def main():
    rows, _ = collect()
    OUT.write_text(json.dumps(rows, ensure_ascii=False))
    print("wrote", len(rows), file=sys.stderr)


if __name__ == "__main__":
    main()
