#!/usr/bin/env python3
"""The "Cities" layer data (tag `regionalCities`), separate from the Iconic cities tag `cities`.

Members (Wikidata CC0 only):
  (a) the administrative centre (P36) of every current first-level administrative division of every country;
  (b) every city with population (P1082) >= 1,000,000;
  (c) TOURISM_CITIES, a hand-curated list of well-known destinations (owner decision 2026-12-14);
  (d) WH_CITY_TAGGED: world_heritage entries that are populated cities (tagged, never duplicated).
New places are subtype `city`, biome `city`; existing places keep their subtype (pinning) and only receive the tag."""
import sys

import build_catalog as bc

TOURISM_CITIES = {
    # missing from the catalog (owner list of 34)
    "Q49233", "Q34404", "Q49225", "Q16552", "Q83813", "Q485186", "Q23436", "Q22889", "Q42462", "Q34217", "Q350", "Q12994",
    "Q34713", "Q1735", "Q131633", "Q33959", "Q39984", "Q6397", "Q6602", "Q1722", "Q1663", "Q2751", "Q13375", "Q4191", "Q807",
    "Q2966", "Q36433", "Q26793", "Q8969", "Q657461", "Q130514", "Q79980", "Q200340", "Q11711",
    # present but untagged: Honolulu, Santa Fe, Charleston
    "Q18094", "Q38555", "Q44564",
    # 16 resolved by label + country + sitelinks (picks reported to the owner)
    "Q101625", "Q613602", "Q1764", "Q8810", "Q8717", "Q1891", "Q129296", "Q58337", "Q203122", "Q277408", "Q26087", "Q83236",
    "Q3327", "Q36160", "Q190187", "Q8826",
}
WH_CITY_TAGGED = {"Q5582862", "Q2028", "Q66485", "Q190165", "Q5788"}  # Cusco, Verona, Jaipur, Luang Prabang, Petra
MIN_POP = 1_000_000
REGIONAL = set()          # qids that carry the tag (filled at build time)
STATS = {}


def rows_for(ids, refresh):
    ids = sorted(ids, key=lambda x: int(x[1:]))
    out, own = [], {}
    for k in range(0, len(ids), 200):
        v = " ".join("wd:" + x for x in ids[k:k + 200])
        for b in bc.sparql(f"SELECT DISTINCT ?item ?c WHERE {{ VALUES ?item {{ {v} }} ?item wdt:P17 ?c }}", refresh)["results"]["bindings"]:
            own.setdefault(bc.qid(b["item"]["value"]), []).append(b["c"]["value"])
        for b in bc.sparql(f"SELECT DISTINCT ?item ?sl ?coord WHERE {{ VALUES ?item {{ {v} }} ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord }}", refresh)["results"]["bindings"]:
            i = bc.qid(b["item"]["value"])
            for c in sorted(set(own.get(i, [])) or [None]):
                out.append(dict(b, c={"value": c}) if c else dict(b))
    return out


def admin_centre_rows(refresh):
    classes = bc.subclasses(["Q10864048"], refresh)
    print(f"  {len(classes)} first-level division classes", file=sys.stderr)
    rows = []
    for k in range(0, len(classes), 60):
        values = " ".join("wd:" + c for c in classes[k:k + 60])
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ ?div wdt:P31 ?seed . VALUES ?seed {{ {values} }}
  FILTER NOT EXISTS {{ ?div wdt:P576 [] }} ?div p:P36 ?st . ?st ps:P36 ?item . FILTER NOT EXISTS {{ ?st pq:P582 [] }}
  ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
        rows += bc.sparql(q, refresh)["results"]["bindings"]
    return rows


def million_rows(refresh):
    classes = bc.subclasses(["Q515", "Q13218391", "Q1093829", "Q1549591"], refresh)
    rows = []
    for k in range(0, len(classes), 60):
        values = " ".join("wd:" + c for c in classes[k:k + 60])
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c WHERE {{ ?item wdt:P31 ?seed . VALUES ?seed {{ {values} }}
  ?item wdt:P1082 ?pop . FILTER(?pop >= {MIN_POP}) FILTER NOT EXISTS {{ ?item wdt:P576 [] }}
  ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}"""
        rows += bc.sparql(q, refresh)["results"]["bindings"]
    return rows


def labels(ids, refresh):
    out, ids = {}, sorted(ids, key=lambda x: int(x[1:]))
    for k in range(0, len(ids), 300):
        v = " ".join("wd:" + x for x in ids[k:k + 300])
        for b in bc.sparql(f"SELECT ?item ?l WHERE {{ VALUES ?item {{ {v} }} ?item rdfs:label ?l FILTER(LANG(?l)=\"en\") }}", refresh)["results"]["bindings"]:
            out[bc.qid(b["item"]["value"])] = b["l"]["value"]
    return out


def collect(refresh):
    """Rows (item, sl, coord, c) for the layer; fills REGIONAL and STATS."""
    a, m = admin_centre_rows(refresh), million_rows(refresh)
    explicit = TOURISM_CITIES | WH_CITY_TAGGED
    t = rows_for(explicit - bc.OWNER_ADDED_IDS, refresh)
    ids = {bc.qid(b["item"]["value"]) for b in a + m}
    names = labels(ids, refresh)
    keep = []
    for src, rows in (("admin", a), ("million", m)):
        for b in rows:
            i = bc.qid(b["item"]["value"])
            if i in bc.EXCLUDED_IDS or not names.get(i) or bc.CITY_NAME_EXCLUDE.search(names[i]):
                continue
            keep.append((src, b))
    STATS["admin"] = len({bc.qid(b["item"]["value"]) for s, b in keep if s == "admin"})
    STATS["million"] = len({bc.qid(b["item"]["value"]) for s, b in keep if s == "million"})
    rows = [b for s, b in keep] + t
    REGIONAL.update(bc.qid(b["item"]["value"]) for b in rows)
    REGIONAL.update(explicit)
    print(f"  regional cities: admin centres {STATS['admin']}, million cities {STATS['million']}, explicit {len(explicit)}, "
          f"union {len(REGIONAL)}", file=sys.stderr)
    return rows


if __name__ == "__main__":
    import collections
    rows = collect(False)
    cat = {p["id"]: p for p in __import__("json").load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]}
    new = {bc.qid(b["item"]["value"]) for b in rows} - {i[3:] for i in cat}
    print("union", len(REGIONAL), "already in catalog", len(REGIONAL) - len(new & REGIONAL), "new (rows)", len(new))
