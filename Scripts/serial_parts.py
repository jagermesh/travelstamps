#!/usr/bin/env python3
"""Serial multi-country nominations split into parts (owner decision 2026-12-20): a visit cannot be in Argentina and Germany at once.

Umbrella places (the one item of the whole series, several countryCodes) stay in the catalog and carry `"umbrella": true`;
each part becomes its own place (stable `wd:Q...` id of the part item, exactly one country, real coordinates).

Network (Wikidata CC0, cached through build_catalog.sparql) is used only by `python3 Scripts/serial_parts.py --freeze`: for every umbrella
the parts are found through P527 of the umbrella and P361 of the part (coordinates and an English label required, one P17 country
that has an ISO code), at most MAX_PARTS per series by sitelinks (parts already in the catalog keep their id and count toward the cap).
The selection is frozen in Scripts/serial_parts_selected.json; rebuilds read that file only (offline):
  - owner_landmarks.collect merges the frozen parts into its entries (NEW places get the series subtype and the `unesco` tag; existing places only get the tag);
  - build_catalog sets `umbrella: true` on the listed umbrellas (`umbrella_ids()`).
Alias: Q846901 (Senegambian stone circles) is an alias of Q98769058 through overrides.json."""
import json
import os
import re
import sys

import build_catalog as bc

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "serial_parts_selected.json")
MAX_PARTS = 15
MIN_SITELINKS = 1   # parts without any Wikipedia/other article are skipped unless the series would end up with fewer than 3
# series: umbrella qid -> (short name, default subtype of its parts)
SERIES = {
    "Q55619850": ("Le Corbusier", "landmark"),
    "Q16064866": ("Great Spa Towns", "historic_town"),
    "Q4580": ("Pile dwellings", "archaeological_site"),
    "Q128009257": ("Moravian Church", "historic_town"),
    "Q32797097": ("Venetian defence", "historic_town"),
    "Q8032604": ("Wooden Tserkvas", "sacred_site"),
    "Q465960": ("Jesuit missions", "archaeological_site"),
    "Q750675": ("Belfries", "tower"),
    "Q3370031": ("Almaden and Idrija", "industrial_heritage"),
    "Q64590591": ("Colonies of Benevolence", "historic_town"),
    "Q98769058": ("Senegambia", "archaeological_site"),
    "Q39258498": ("Coa and Siega Verde", "archaeological_site"),
    "Q63724": ("Stecak", "monument"),
    "Q1945612": ("Ore Mountain", "industrial_heritage"),
}


def umbrella_ids():
    return {"wd:" + q for q in SERIES}


def load():
    return json.load(open(DATA, encoding="utf-8")) if os.path.exists(DATA) else {"parts": []}


def entries():
    """owner_landmarks-style entries for the frozen parts."""
    return [{"qid": p["qid"], "name": p["name"], "subtype": p["subtype"], "interests": ["unesco"]} for p in load()["parts"]]


def freeze(refresh=False):
    ccmap = bc.country_map(refresh)
    prev = {p["id"]: p for p in json.loads(bc.OUT.read_text(encoding="utf-8"))["places"]}
    out, report = [], []
    for u, (short, subtype) in SERIES.items():
        q = f"""SELECT DISTINCT ?part ?sl ?coord ?c ?lab WHERE {{
  {{ wd:{u} wdt:P527 ?part }} UNION {{ ?part wdt:P361 wd:{u} }}
  ?part wikibase:sitelinks ?sl . ?part wdt:P625 ?coord .
  OPTIONAL {{ ?part wdt:P17 ?c }} OPTIONAL {{ ?part rdfs:label ?lab . FILTER(LANG(?lab) = "en") }} }}"""
        cand, seen = {}, set()
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            p = bc.qid(b["part"]["value"])
            if p == u or p in SERIES:
                continue
            seen.add(p)
            c = cand.setdefault(p, {"sl": int(b["sl"]["value"]), "cs": set(), "name": None, "pt": bc.parse_point(b["coord"]["value"])})
            if "c" in b and bc.qid(b["c"]["value"]) in ccmap:
                c["cs"].add(ccmap[bc.qid(b["c"]["value"])][0])
            if "lab" in b:
                c["name"] = b["lab"]["value"].strip()
        ok = {p: c for p, c in cand.items() if c["name"] and len(c["cs"]) == 1 and not re.fullmatch(r"Q\d+", c["name"])}
        skipped = len(seen) - len(ok)
        ranked = sorted(ok.items(), key=lambda kv: (-kv[1]["sl"], int(kv[0][1:])))
        pool = [kv for kv in ranked if kv[1]["sl"] >= MIN_SITELINKS]
        if len(pool) < 3:
            pool = ranked   # tiny series keep every usable part
        top = []
        for p, c in pool:   # the same site listed twice (two items within 1 km, same country): keep the one with more sitelinks
            if c["pt"] is None or any(o["pt"] and o["cs"] == c["cs"] and abs(o["pt"][0] - c["pt"][0]) < 0.01 and abs(o["pt"][1] - c["pt"][1]) < 0.01 for _, o in top):
                continue
            top.append((p, c))
            if len(top) == MAX_PARTS:
                break
        names = {}
        for p, c in top:
            names.setdefault((c["name"], tuple(sorted(c["cs"]))), []).append(p)
        dup = sorted(p for ps in names.values() if len(ps) > 1 for p in ps)
        if dup:   # same English label twice in a series and country: add the located-in place
            vals = " ".join("wd:" + p for p in dup)
            q2 = f"""SELECT ?p ?l WHERE {{ VALUES ?p {{ {vals} }} ?p wdt:P131 ?x . ?x rdfs:label ?l . FILTER(LANG(?l) = "en") }}"""
            where = {}
            for bb in bc.sparql(q2, refresh)["results"]["bindings"]:
                where.setdefault(bc.qid(bb["p"]["value"]), bb["l"]["value"])
            for p in dup:
                if p in where:
                    cand[p]["name"] = f'{cand[p]["name"]} ({where[p]})'
        for p, c in top:
            out.append({"qid": p, "name": c["name"], "umbrella": "wd:" + u, "series": short, "subtype": subtype,
                        "country": sorted(c["cs"])[0], "sitelinks": c["sl"], "inCatalog": "wd:" + p in prev})
        report.append((short, len(seen), len(ok), len(top), skipped))
    json.dump({"comment": "Frozen by serial_parts.py --freeze (2026-12-20): parts of the serial multi-country nominations, at most 15 per series by sitelinks. "
               "Read by owner_landmarks.collect (offline). Edit by hand to drop or rename a part; ids never change.",
               "parts": out}, open(DATA, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    open(DATA, "a").write("\n")
    for r in report:
        print("%-24s found %3d  usable %3d  taken %2d  skipped %3d" % r, file=sys.stderr)
    print(f"{len(out)} parts frozen", file=sys.stderr)


if __name__ == "__main__":
    freeze("--refresh" in sys.argv)
