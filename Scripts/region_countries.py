#!/usr/bin/env python3
"""Per-place `regionCountries`: region name -> ISO 3166-1 alpha-2 code, for MULTI-COUNTRY places only.

For each such place the P131 (P276 for the item itself) ancestors are walked level by level; ancestors whose English
label equals a name in the place's `regions`/`region` are the region items. The country is the region item's
country (P17) mapped to ISO through P297. A region is left out of the mapping (never guessed) when no ancestor
carries that label, or several matching ancestors disagree, or the country is not one of the place's countryCodes.

Standalone:  python3 Scripts/region_countries.py [--refresh]   (rewrites catalog.json, keeps everything else)
Also called at the end of build_catalog.build(). Network is used only here, Wikidata CC0 only.
"""
import argparse
import json
import re
import sys

import build_catalog as bc


def names_of(p):
    out = list(p.get("regions") or [])
    if p.get("region") and p["region"] not in out:
        out.insert(0, p["region"])
    return out


def apply(places, refresh=False):
    multi = [p for p in places if len(p["countryCodes"]) > 1 and names_of(p)]
    for p in places:
        p.pop("regionCountries", None)
    parents, todo, depth = {}, sorted({p["id"][3:] for p in multi}, key=lambda q: int(q[1:])), 0
    while todo and depth < 8:
        nxt = set()
        for k in range(0, len(todo), 300):
            values = " ".join("wd:" + q for q in todo[k:k + 300])
            props = "wdt:P131|wdt:P276" if depth == 0 else "wdt:P131"
            q = f"""SELECT DISTINCT ?a ?p WHERE {{ VALUES ?a {{ {values} }} ?a ({props}) ?p . }}"""
            for b in bc.sparql(q, refresh)["results"]["bindings"]:
                a, par = bc.qid(b["a"]["value"]), bc.qid(b["p"]["value"])
                if re.fullmatch(r"Q\d+", par):
                    parents.setdefault(a, set()).add(par)
                    nxt.add(par)
        todo = sorted((n for n in nxt if n not in parents), key=lambda q: int(q[1:]))
        depth += 1
    ancestors = {}
    for p in multi:
        seen, stack = set(), [p["id"][3:]]
        while stack:
            n = stack.pop()
            for par in parents.get(n, ()):
                if par not in seen:
                    seen.add(par)
                    stack.append(par)
        ancestors[p["id"]] = seen
    allq = sorted({q for s in ancestors.values() for q in s}, key=lambda q: int(q[1:]))
    label, country = {}, {}
    for k in range(0, len(allq), 300):
        values = " ".join("wd:" + q for q in allq[k:k + 300])
        q = f"""SELECT ?r ?rl ?cc WHERE {{ VALUES ?r {{ {values} }}
  OPTIONAL {{ ?r rdfs:label ?rl . FILTER(LANG(?rl) = "en") }}
  OPTIONAL {{ ?r wdt:P17 ?c . ?c wdt:P297 ?cc . FILTER NOT EXISTS {{ ?c wdt:P576 [] }} }} }}"""
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            r = bc.qid(b["r"]["value"])
            if "rl" in b:
                label[r] = b["rl"]["value"].strip()
            if "cc" in b:
                country.setdefault(r, set()).add(b["cc"]["value"])
    full = part = 0
    gaps = []
    for p in multi:
        res = {}
        for name in names_of(p):
            codes = set()
            for r in ancestors[p["id"]]:
                if label.get(r) == name and len(country.get(r, ())) == 1:
                    codes |= country[r]
                elif label.get(r) == name:
                    codes.add(None)
            if len(codes) == 1 and None not in codes and next(iter(codes)) in p["countryCodes"]:
                res[name] = next(iter(codes))
        if res:
            p["regionCountries"] = dict(sorted(res.items()))
        if len(res) == len(names_of(p)):
            full += 1
        else:
            gaps.append((p["id"], p["name"], [n for n in names_of(p) if n not in res]))
            part += bool(res)
    print(f"regionCountries: {len(multi)} multi-country places with regions, {full} complete, {part} partial", file=sys.stderr)
    return full, part, gaps


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--refresh", action="store_true")
    a = ap.parse_args()
    doc = json.loads(bc.OUT.read_text(encoding="utf-8"))
    full, part, gaps = apply(doc["places"], a.refresh)
    for g in gaps:
        print("gap", g)
    bc.OUT.write_text(json.dumps(doc, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
