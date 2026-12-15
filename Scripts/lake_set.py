#!/usr/bin/env python3
"""Lakes (tag `lakes`, subtype `lake`, biome lake): instances of lake (Q23397) and its subclasses; Wikidata CC0 only.
Reservoirs (Q131681 and subclasses) only when famous (sitelinks >= RESERVOIR_MIN_SL). Best first by sitelinks, at most
PER_COUNTRY per primary country, LIMIT overall. Existing places that are themselves lake items are tagged (never a second entry).
Run directly for a probe."""
import collections
import sys

import build_catalog as bc
import museum_set as ms

SEEDS = ["Q23397"]
MIN_SL = 22
RESERVOIR_MIN_SL = 45
PER_COUNTRY = 35
LIMIT = 700
FAMOUS_SL = 60   # new lake-only places are featured candidates only from here on (see apply_featured.py)
# owner 2026-12-14: items of class lake that are not lakes (harbour, bays, lagoons, salt flats, spa, pond)
LAKE_EXCLUDE = {"Q127091", "Q76925", "Q207468", "Q926981", "Q1130771", "Q76122", "Q1142015", "Q886946", "Q161385", "Q1729043", "Q384811"}
SELECTED = set()
STATS = {}


def rows(refresh):
    classes = bc.subclasses(SEEDS, refresh)
    reservoirs = set(bc.subclasses(["Q131681"], refresh))
    print(f"  {len(classes)} lake classes ({len(reservoirs)} reservoir classes)", file=sys.stderr)
    out = {}
    for k in range(0, len(classes), 60):
        values = " ".join("wd:" + c for c in classes[k:k + 60])
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c ?c2 ?seed WHERE {{ ?item wdt:P31 ?seed . VALUES ?seed {{ {values} }}
  ?item wikibase:sitelinks ?sl . FILTER(?sl >= {MIN_SL}) ?item wdt:P625 ?coord . FILTER NOT EXISTS {{ ?item wdt:P576 [] }}
  OPTIONAL {{ ?item wdt:P17 ?c }} OPTIONAL {{ ?item wdt:P131 ?p . ?p wdt:P17 ?c2 }} }}"""
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            i = bc.qid(b["item"]["value"])
            it = out.setdefault(i, dict(sl=int(b["sl"]["value"]), wkt=b["coord"]["value"], cs=set(), res=True))
            if bc.qid(b["seed"]["value"]) not in reservoirs:
                it["res"] = False
            for key in ("c", "c2"):
                if key in b:
                    it["cs"].add(bc.qid(b["c"]["value"] if key == "c" else b["c2"]["value"]))
    return {q: v for q, v in out.items() if not v["res"] or v["sl"] >= RESERVOIR_MIN_SL}


def collect(refresh, prev_places):
    ccmap = bc.country_map(refresh)
    r = rows(refresh)
    names = ms.labels(r, refresh)
    r = {q: v for q, v in r.items() if q in names and q not in LAKE_EXCLUDE and not bc.re.search(r"\\b(pond|swamp|marsh|bog)\\b", names[q], bc.re.I)}
    scope = {i[3:] for i in bc.json.loads((bc.ROOT / "Scripts/dedupe_scope.json").read_text())}
    existing = {q for q in r if q in scope and "wd:" + q in prev_places}
    sel, per = select(r, ccmap, existing)
    SELECTED.update(sel)
    STATS["per_country"], STATS["existing"] = per, existing & set(sel)
    out = []
    for q in sel:
        it = r[q]
        base = {"item": {"value": "http://www.wikidata.org/entity/" + q}, "sl": {"value": str(it["sl"])}, "coord": {"value": it["wkt"]}}
        for c in sorted(it["cs"]) or [None]:
            out.append(dict(base, c={"value": "http://www.wikidata.org/entity/" + c}) if c else base)
    print(f"  lakes: {len(sel)} selected ({len(existing & set(sel))} already in the catalog)", file=sys.stderr)
    return out


def select(rows_, ccmap, existing_ids):
    best = sorted(rows_, key=lambda q: (-rows_[q]["sl"], int(q[1:])))
    per, sel, new = collections.Counter(), [], 0
    for q in best:
        cs = sorted(ccmap[c][0] for c in rows_[q]["cs"] if c in ccmap)
        cc = cs[0] if cs else "??"
        if q in existing_ids:
            sel.append(q)
            continue
        if per[cc] >= PER_COUNTRY or new >= LIMIT:
            continue
        per[cc] += 1
        new += 1
        sel.append(q)
    return sel, per


if __name__ == "__main__":
    import json
    prev = {p["id"]: p for p in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]}
    out = collect(False, prev)
    print(len(SELECTED), "selected;", len(STATS["existing"]), "existing")
    print(STATS["per_country"].most_common(15))
    names = ms.labels(SELECTED, False)
    print("existing:", [prev["wd:" + q]["name"] + "/" + prev["wd:" + q]["subtype"] for q in STATS["existing"]][:40])
    print("sample:", [names[q] for q in list(SELECTED)[:60]])
