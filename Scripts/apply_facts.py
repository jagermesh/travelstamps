#!/usr/bin/env python3
"""Phase 2 of the facts job (2026-12-18): merges the fun facts cached by collect_facts.py (Wikidata CC0, Scripts/.cache/facts) into the details records
(Roampass/Resources/details.sqlite). Offline, deterministic, idempotent. Only optional keys are added; existing fields are never rewritten except two owner rules:
areaSquareKm below 0.05 km2 is dropped; inceptionYear is filled when missing and replaced only by an EARLIER year (the older store accepted 1000..2100 only; BCE is negative); inceptionPrecision is added when the year agrees with Wikidata.
Keys written (all optional, only when clean and fitting the subtype): population + populationYear (cities; dated 1900..2027, preferred rank else latest, statements scoped
to a part or a metropolitan/urban area are skipped), inceptionPrecision ("century" | "millennium"; the year follows Wikidata's convention: a century is ceil(year / 100)),
openedYear, namedAfter (capitalised labels only, max 60 characters), architect (max 2), architecturalStyle (max 2), heightMeters, floors, lengthMeters, highestPoint,
prominenceMeters, nickname (English, max 80), motto (max 80), elevationMeters (only when missing). Skipped as dry: dissolved, dedicatedTo, products, significantEvent, participantIn.
Usage: python3 Scripts/apply_facts.py [--dry]"""
import collections
import json
import re
import sys

import build_catalog as bc
import catalog_io
import details_store

CACHE = bc.CACHE / "facts"
OWNED = ["population", "populationYear", "inceptionPrecision", "openedYear", "namedAfter", "architect", "architecturalStyle", "heightMeters", "floors",
         "lengthMeters", "highestPoint", "prominenceMeters", "nickname", "motto"]
CITY = {"city", "capital"}
BUILDING = {"castle", "cathedral", "basilica", "mosque", "temple", "sacred_site", "tower", "skyscraper", "bridge", "museum", "monument", "landmark", "gate",
            "lighthouse", "national_monument", "tourist_attraction", "theme_park", "airport", "garden", "zoo", "world_heritage", "historic_town", "archaeological_site"}
HEIGHT = {"castle", "cathedral", "basilica", "mosque", "temple", "sacred_site", "tower", "skyscraper", "bridge", "monument", "landmark", "gate", "lighthouse",
          "national_monument", "waterfall"}
FLOORS = {"skyscraper", "tower", "landmark", "monument", "castle", "cathedral"}
STYLE = {"castle", "cathedral", "basilica", "mosque", "temple", "sacred_site", "tower", "skyscraper", "bridge", "museum", "monument", "landmark", "gate", "lighthouse", "national_monument"}
PARKS = {"national_park", "state_park", "provincial_park", "regional_park", "nature_park", "nature_reserve", "national_preserve", "wilderness", "national_forest", "national_recreation_area", "national_seashore", "wildlife_refuge"}
OPENED = BUILDING
INCEPTION_OK = None
M = {"Q11573": 1.0, "Q3710": 0.3048, "Q828224": 1000.0, "Q253276": 1609.344, "Q174728": 0.01, "Q177974": 0.9144, "Q174789": 0.001}
MONTH_PRECISION = 10


def year_of(t):
    m = re.match(r"([+-])(\d+)-", t)
    return (-1 if m.group(1) == "-" else 1) * int(m.group(2)) if m else None


def pick(stmts, key=None):
    """Preferred rank first, else the latest point in time, else the first statement."""
    pref = [s for s in stmts if s["r"] == "p"] or stmts
    dated = [(year_of(s["q"]["P585"][0]["t"]), s) for s in pref if "P585" in s.get("q", {})]
    return max(dated, key=lambda x: x[0] if x[0] is not None else -10 ** 9)[1] if dated else pref[0]


def meters(stmts, how="pick"):
    vals = []
    for s in stmts:
        v = s["v"]
        if "a" in v and v.get("u") in M:
            vals.append((s, v["a"] * M[v["u"]]))
    if not vals:
        return None
    if how == "max":
        pref = [x for x in vals if x[0]["r"] == "p"]
        return max(pref or vals, key=lambda x: x[1])[1]
    s = pick([x[0] for x in vals])
    return next(m for st, m in vals if st is s)


def clean_names(stmts, labels, limit, maxlen=60, capital_only=True):
    out = []
    for s in stmts:
        q = s["v"].get("q")
        l = labels.get(q) if q else None
        if not l or (capital_only and not l[:1].isupper()) or len(l) > maxlen or l in out:
            continue
        out.append(l)
    return out[:limit]


def text(stmts, maxlen, en_only):
    for s in sorted(stmts, key=lambda s: s["r"] != "p"):
        v = s["v"]
        if "s" in v and (not en_only or v.get("l") == "en") and 0 < len(v["s"].strip()) <= maxlen:
            return v["s"].strip()
    return None


def round_m(x):
    return int(round(x)) if x >= 100 else round(x, 1)


def facts_for(sub, f, labels, name):
    out = {}
    if sub in CITY:
        pops = []
        for s in f.get("population", []):
            q = s.get("q", {})
            if "P642" in q or "P585" not in q or "a" not in s["v"] or s["v"]["a"] <= 0:
                continue
            meth = " ".join((labels.get(m.get("q")) or "") for m in q.get("P459", [])).lower()
            if re.search(r"metropolitan|urban area|agglomeration|conurbation", meth):
                continue
            y = year_of(q["P585"][0]["t"])
            if y is not None and 1900 <= y <= 2027:
                pops.append((y, s))
        if pops:
            pref = [x for x in pops if x[1]["r"] == "p"] or pops
            y, s = max(pref, key=lambda x: x[0])
            out["population"], out["populationYear"] = int(round(s["v"]["a"])), y
        nick = text(f.get("nickname", []), 80, True)
        if nick:
            out["nickname"] = nick
        motto = text(f.get("motto", []), 80, False)
        if motto:
            out["motto"] = motto
    if sub in CITY or sub in PARKS or sub in BUILDING or sub == "mountain":
        nm = [x for x in clean_names(f.get("namedAfter", []), labels, 3) if x != name][:2]
        if nm:
            out["namedAfter"] = ", ".join(nm)[:60]
    if sub in BUILDING:
        ar = clean_names(f.get("architect", []), labels, 2, 60, False)
        if ar:
            out["architect"] = ", ".join(ar)
    if sub in STYLE:
        st = clean_names(f.get("style", []), labels, 2, 60, False)
        if st:
            out["architecturalStyle"] = ", ".join(st)
    if sub in HEIGHT and "height" in f:
        h = meters(f["height"], "max")
        if h and 1 <= h <= 1000:
            out["heightMeters"] = round_m(h)
    if sub in FLOORS and "floors" in f:
        fl = [s["v"]["a"] for s in f["floors"] if "a" in s["v"] and not s["v"].get("u")]
        if fl and 2 <= max(fl) <= 200:
            out["floors"] = int(max(fl))
    if sub == "bridge" and "length" in f:
        l = meters(f["length"], "max")
        if l and l >= 20:
            out["lengthMeters"] = round_m(l)
    if sub == "mountain" and "prominence" in f:
        p = meters(f["prominence"])
        if p and p >= 10:
            out["prominenceMeters"] = round_m(p)
    if sub in PARKS and "highestPoint" in f:
        hp = clean_names(f["highestPoint"], labels, 1, 60, False)
        if hp and hp[0] != name:
            out["highestPoint"] = hp[0]
    if sub in OPENED and "opened" in f:
        for s in f["opened"]:
            v = s["v"]
            if "t" in v and v["p"] >= 9:
                y = year_of(v["t"])
                if y is not None and y > 0:
                    out["openedYear"] = y
                    break
    return out


def main(dry=False):
    cat = {p["id"]: p for p in catalog_io.load_places()}
    labels = json.load(open(CACHE / "labels.json"))
    facts = {}
    for fp in sorted(CACHE.glob("entities-*.json")):
        facts.update(json.load(open(fp))["places"])
    recs = details_store.load()
    stats, changed = collections.Counter(), 0
    nodate_pop = []
    for pid, rec in recs.items():
        p = cat.get(pid)
        if p is None or not pid.startswith("wd:"):
            continue
        before = json.dumps(rec, sort_keys=True)
        for k in OWNED:
            rec.pop(k, None)
        f = facts.get(pid[3:], {})
        sub = p["subtype"]
        for k, v in facts_for(sub, f, labels, p["name"]).items():
            rec[k] = v
        if sub in CITY and "population" not in rec and f.get("population"):
            nodate_pop.append(pid)
        # inception: keep an existing year; add the precision when it agrees; fill when missing
        ins = []
        for s in f.get("inception", []):
            v = s["v"]
            if "t" in v:
                y = year_of(v["t"])
                if y is not None and v["p"] <= 11 and -3000 <= y <= 2027:
                    ins.append((y, v["p"]))
        if ins:
            y, prec = min(ins)
            if "inceptionYear" not in rec:
                rec["inceptionYear"] = y
                stats["inceptionYear filled"] += 1
            elif y < rec["inceptionYear"]:   # the older store only accepted 1000..2100; BCE and early years come from here
                rec["inceptionYear"] = y
                stats["inceptionYear made earlier (BCE / before 1000)"] += 1
            if rec.get("inceptionYear") == y and prec in (6, 7):
                rec["inceptionPrecision"] = "millennium" if prec == 6 else "century"
        if "elevationMeters" not in rec and sub in CITY | {"mountain", "ski_resort"} and f.get("elevation"):
            e = meters(f["elevation"])
            if e is not None and -500 <= e <= 9000:
                rec["elevationMeters"] = round(e, 1)
                stats["elevationMeters filled"] += 1
        if rec.get("areaSquareKm") is not None and rec["areaSquareKm"] < 0.05:
            del rec["areaSquareKm"]
            stats["area dropped (<0.05 km2)"] += 1
        if any(k in rec for k in OWNED) and not any(s.get("name") == "Wikidata" and s.get("url", "").endswith("/" + pid[3:]) for s in rec.get("sources", [])):
            rec.setdefault("sources", []).append({"license": "CC0 1.0", "name": "Wikidata", "url": "https://www.wikidata.org/wiki/" + pid[3:]})
            stats["Wikidata source added"] += 1
        if json.dumps(rec, sort_keys=True) != before:
            changed += 1
        for k in OWNED:
            if k in rec:
                stats[k] += 1
    print(f"records {len(recs)}, changed {changed}", file=sys.stderr)
    for k, v in sorted(stats.items()):
        print(f"  {k}: {v}", file=sys.stderr)
    print(f"cities with population statements but none usable (no year, scoped or outside 1900..2027): {len(nodate_pop)}", file=sys.stderr)
    json.dump(nodate_pop, open(CACHE / "no_population.json", "w"))
    if not dry:
        path, changed = details_store.save(recs)
        print((path, changed), file=sys.stderr)
        catalog_io.refresh_after("details.sqlite", changed)


if __name__ == "__main__":
    main("--dry" in sys.argv)
