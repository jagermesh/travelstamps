#!/usr/bin/env python3
"""Museums (tag `museums`, subtype `museum`): instances of museum (Q33506) and its subclasses, plus art galleries (Q1007870).
Wikidata CC0 only. Selection: sitelinks >= MIN_SL, best first, at most PER_COUNTRY per primary country and LIMIT overall.
Existing catalog places that are museums by P31 are tagged whatever the cap (never a second entry). Run directly for a probe."""
import collections
import sys

import build_catalog as bc

SEEDS = ["Q33506", "Q1007870"]
MIN_SL = 15
PER_COUNTRY = 45
LIMIT = 900
EXCLUDE_CLASSES = set()
NAME_EXCLUDE = bc.re.compile(r"\b(archive|library|zoo|botanic|garden|theme park|aquarium)\b", bc.re.I)
# a museum that is also one of these is "primarily" something else (palace, castle, ruin, church ...) unless its name says museum
OTHER_IDENTITY = ["Q23413", "Q16560", "Q57821", "Q839954", "Q16970", "Q44539", "Q5003624", "Q4989906", "Q12518", "Q82117", "Q1081138"]
NAME_MUSEUM = bc.re.compile(r"museum|museo|mus[eé]e|mus[eé]um|museu|pinacoteca|kunstkamera|hall of fame|muzeum|muzej|m[uü]zesi|gallery|galer[ií]a|galleria|galerie|hermitage|prado|louvre|uffizi|"
                            r"pinakothek|kunsthaus|kunsthalle|guggenheim|\bmoma\b|\btate\b|smithsonian|pergamon|rijks|tretyakov|reina sof", bc.re.I)
FORCE_NAME = bc.re.compile(r"museum island|museumsinsel|uffizi", bc.re.I)
EXTRA_TAG = {"Q151963"}  # Museum Island (world_heritage): keeps its subtype, only gets the tag
SELECTED = set()
STATS = {}


def rows(refresh):
    classes = [c for c in bc.subclasses(SEEDS, refresh) if c not in EXCLUDE_CLASSES]
    print(f"  {len(classes)} museum classes", file=sys.stderr)
    out = {}
    for k in range(0, len(classes), 60):
        values = " ".join("wd:" + c for c in classes[k:k + 60])
        q = f"""SELECT DISTINCT ?item ?sl ?coord ?c ?c2 WHERE {{ ?item wdt:P31 ?seed . VALUES ?seed {{ {values} }}
  ?item wikibase:sitelinks ?sl . FILTER(?sl >= {MIN_SL}) ?item wdt:P625 ?coord . FILTER NOT EXISTS {{ ?item wdt:P576 [] }}
  OPTIONAL {{ ?item wdt:P17 ?c }} OPTIONAL {{ ?item wdt:P131 ?p . ?p wdt:P17 ?c2 }} }}"""
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            i = bc.qid(b["item"]["value"])
            it = out.setdefault(i, dict(sl=int(b["sl"]["value"]), wkt=b["coord"]["value"], cs=set()))
            for key in ("c", "c2"):
                if key in b:
                    it["cs"].add(bc.qid(b[key]["value"]))
    return out


def other_classes(refresh):
    return set(bc.subclasses([c for c in OTHER_IDENTITY], refresh))


def p31(ids, refresh):
    out = {}
    ids = sorted(ids, key=lambda x: int(x[1:]))
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + q for q in ids[k:k + 300])
        q = f"SELECT ?item ?t WHERE {{ VALUES ?item {{ {values} }} ?item wdt:P31 ?t }}"
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            out.setdefault(bc.qid(b["item"]["value"]), set()).add(bc.qid(b["t"]["value"]))
    return out


def labels(ids, refresh):
    out = {}
    ids = sorted(ids, key=lambda x: int(x[1:]))
    for k in range(0, len(ids), 300):
        values = " ".join("wd:" + q for q in ids[k:k + 300])
        q = f"SELECT ?item ?l WHERE {{ VALUES ?item {{ {values} }} ?item rdfs:label ?l FILTER(LANG(?l)=\"en\") }}"
        for b in bc.sparql(q, refresh)["results"]["bindings"]:
            out[bc.qid(b["item"]["value"])] = b["l"]["value"]
    return out


def primary(rows_, refresh):
    """Qids whose main identity is a museum or gallery, with their English labels."""
    other = other_classes(refresh)
    types = p31(rows_, refresh)
    names = labels(rows_, refresh)
    keep = {q for q in rows_ if q in names and (not NAME_EXCLUDE.search(names[q]) or NAME_MUSEUM.search(names[q]))
            and (NAME_MUSEUM.search(names[q]) or FORCE_NAME.search(names[q]))}  # the name must say museum / gallery (or be a famous one)
    return keep, names


def select(rows_, ccmap, existing_ids):
    """Return (selected qids, per-country counter)."""
    names = None
    best = sorted(rows_, key=lambda q: (-rows_[q]["sl"], int(q[1:])))
    per, sel = collections.Counter(), []
    for q in best:
        it = rows_[q]
        cs = sorted(ccmap[c][0] for c in it["cs"] if c in ccmap)
        cc = cs[0] if cs else "??"
        if q in existing_ids:
            sel.append(q)
            continue
        if per[cc] >= PER_COUNTRY or len([s for s in sel if s not in existing_ids]) >= LIMIT:
            continue
        per[cc] += 1
        sel.append(q)
    return sel, per


def collect(refresh, prev_places):
    """Return (rows for the builder job, selected qids). Existing places are tagged (landmark kind only); new ones follow the caps."""
    ccmap = bc.country_map(refresh)
    r = rows(refresh)
    keepset, _ = primary(r, refresh)
    r = {q: v for q, v in r.items() if q in keepset}
    scope = bc.json.loads((bc.ROOT / "Scripts/dedupe_scope.json").read_text())  # places that existed before this layer
    scope = {i[3:] for i in scope}
    existing = {q for q in r if q in scope and prev_places.get("wd:" + q, {}).get("kind") == "landmark"}
    sel, per = select(r, ccmap, existing)
    SELECTED.update(sel)
    STATS["per_country"] = per
    out = []
    for q in sel:
        it = r[q]
        base = {"item": {"value": "http://www.wikidata.org/entity/" + q}, "sl": {"value": str(it["sl"])}, "coord": {"value": it["wkt"]}}
        for c in sorted(it["cs"]) or [None]:
            out.append(dict(base, c={"value": "http://www.wikidata.org/entity/" + c}) if c else base)
    print(f"  museums: {len(sel)} selected ({len(existing & set(sel))} already in the catalog)", file=sys.stderr)
    return out


def retype(places):
    """Existing places whose main identity is a museum get subtype `museum` when they were generic (landmark, monument,
    tourist_attraction); every other subtype (castle, world_heritage, garden ...) is kept and only receives the tag."""
    n = 0
    for p in places:
        if p["id"][3:] in SELECTED and p["kind"] == "landmark" and p["subtype"] in ("landmark", "monument", "tourist_attraction"):
            p["subtype"] = "museum"
            n += 1
    t = 0
    for p in places:  # every museum-subtype place (also those typed by the UNESCO layout) carries the `museums` tag
        if p["subtype"] == "museum" and "museums" not in p.get("interests", []):
            tags = set(p.get("interests", [])) | {"museums"}
            p["interests"] = [i for i in bc.INTEREST_ORDER if i in tags]
            t += 1
    print(f"  museum subtype set on {n} existing places, tag added to {t}", file=sys.stderr)
    return n


if __name__ == "__main__":
    import json
    ccmap = bc.country_map(False)
    r = rows(False)
    keepset, nm = primary(r, False)
    print(len(r), "->", len(keepset), "primary museums")
    r = {q: v for q, v in r.items() if q in keepset}
    cat = {p["id"][3:]: p for p in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]}
    sel, per = select(r, ccmap, set(cat) & set(r))
    print(len(r), "candidates;", len(sel), "selected;", len(set(sel) & set(cat)), "already in catalog")
    print(per.most_common(15))
    print([ (cat[q]["name"],cat[q]["subtype"]) for q in sel if q in cat][:60])
    print("new sample:", [nm[q] for q in sel if q not in cat][:40]); print("dropped sample:", [nm[q] for q in keepset ^ set(rows(False)) if q in nm][:40])
    print([q for q in sel if q not in cat][:5], sorted([(r[q]["sl"], q) for q in sel if q not in cat])[:3])
    for q in ("Q19675","Q1075988","Q51252","Q160236","Q180788","Q1130689"):
        print(q, q in r, r.get(q, {}).get("sl"), cat.get(q, {}).get("name"), cat.get(q, {}).get("subtype"))
