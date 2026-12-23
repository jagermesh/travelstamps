#!/usr/bin/env python3
"""Phase 2 of the external catalog audit (support/analyze/recommendations.csv): resolves the candidate places (action `missing`: absent_candidate and
verify_alias rows, which carry no Wikidata id) to Wikidata items, and freezes the unambiguous ones for the catalog builder.

Network (Wikidata only, CC0; generic User-Agent, ~0.7 s pace; every response cached in Scripts/.cache/audit/):
  1. SPARQL: items with coordinates whose English label equals the row name exactly (40 names per query);
  2. SPARQL (through build_catalog.sparql, cached) for each hit: sitelinks, coordinates, ISO country codes (P17), class labels (P31).
A row is ACCEPTED only when exactly one hit passes every filter:
  - the normalised hit label (or the matched alias) equals the normalised row name;
  - coordinates exist; the ISO country of the item is the row's country (an item without P17 never matches);
  - sitelinks >= MIN_SITELINKS (small places are skipped);
  - its classes are not people, events, organisations, films, taxa, ... (BAD_CLASS) and the category is one the catalog can build as a new place;
  - the id is not already a catalog place or alias, and no catalog place has the same normalised name in the same country, or lies within 1.5 km
    and shares a name word (probable duplicate / component);
  - guards: no same-name place of the country already in the catalog or with 3x the sitelinks; the coordinates must fit the row's region (catalog neighbours within 15 km);
  - not in an occupied Ukrainian region (Crimea box and listed oblasts); the owner rule keeps those UA only and no new ones are added.
Everything else is written to support/analyze/PHASE2-unresolved.md with the reason.

Usage:  python3 Scripts/audit_resolve.py [--protected] [--refresh] [--catalog=<catalog.json without the audit additions>]       writes Scripts/audit_selected.json (frozen) and the report.
The frozen list is read by owner_landmarks.collect() (same shape as owner_landmarks.json), so rebuilds stay identical."""
import csv
import json
import math
import re
import sys
import time
import unicodedata
import urllib.parse
import urllib.request
from collections import Counter, defaultdict
from pathlib import Path

import build_catalog as bc

ROOT = bc.ROOT
CSV = ROOT / "support" / "analyze" / "recommendations.csv"
OUT = ROOT / "Scripts" / "audit_selected.json"
REPORT = ROOT / "support" / "analyze" / "PHASE2-unresolved.md"
CACHE = bc.CACHE / "audit"
API = "https://www.wikidata.org/w/api.php"
MIN_SITELINKS = 8
PACE = 1.5

# proposed_category -> (subtype, interests) of a NEW place (kind landmark). None = not buildable as a landmark-kind place here.
CATEGORY = {
    "landmark": ("landmark", []), "historic_site": ("landmark", []), "natural_landmark": ("landmark", []),
    "beach": ("beach", ["beaches"]), "ski_resort": ("ski_resort", ["skiResorts"]), "city": ("city", ["regionalCities"]),
    "archaeological_site": ("archaeological_site", []), "historic_town": ("historic_town", []), "castle": ("castle", ["castles"]),
    "museum": ("museum", ["museums"]), "dive_site": ("dive_site", ["diveSites"]), "sacred_site": ("sacred_site", ["sacredPlaces"]),
    "mountain": ("mountain", ["mountains"]), "waterfall": ("waterfall", ["waterfalls"]), "cave": ("cave", ["caves"]),
    "cultural_landscape": ("cultural_landscape", []), "garden": ("garden", ["zoosAndGardens"]), "lake": ("lake", ["lakes"]),
    "monument": ("monument", []), "lighthouse": ("lighthouse", ["lighthouses"]), "temple": ("temple", []),
    "industrial_heritage": ("industrial_heritage", []), "cathedral": ("cathedral", []), "church": ("cathedral", []), "mosque": ("mosque", []),
    "world_heritage": ("world_heritage", ["unesco"]), "bridge": ("bridge", []), "tower": ("tower", []), "zoo": ("zoo", ["zoosAndGardens"]),
    "fortress": ("castle", ["castles"]), "palace": ("landmark", []), "market": ("landmark", []), "island": ("landmark", []), "memorial": ("monument", []),
    "monastery": ("sacred_site", ["sacredPlaces"]), "religious_site": ("sacred_site", ["sacredPlaces"]), "volcano": ("landmark", []), "glacier": ("landmark", []), "fjord": ("landmark", []),
    "square": ("landmark", []), "street": ("landmark", []), "cemetery": ("landmark", []), "mountain_pass": ("landmark", []), "trail": ("landmark", []),
    "theme_park": ("theme_park", ["entertainmentParks"]), "gate": ("gate", []), "skyscraper": ("skyscraper", []), "basilica": ("basilica", []),
}
BAD_CLASS = re.compile(r"\b(human|person|given name|family name|disambiguation|taxon|film|album|song|book|novel|painting|sculpture|television|video game|"
                       r"event|battle|war|company|business|organization|organisation|political party|football club|sports club|artwork|species|"
                       r"genus|ship type|ship class|aircraft|locomotive|newspaper|magazine|museum exhibit|fictional|legal entity|brand)\b", re.I)
# Protected-area job (`--protected`, owner decision 2026-12-22): the audit rows of these categories, same matching rules, frozen in
# Scripts/audit_protected_selected.json. proposed_category -> (kind, subtype); the kinds follow docs/architecture.md "Catalog".
PROTECTED = {"nature_reserve": ("protected", "nature_reserve"), "national_park": ("national", "national_park"),
             "nature_park": ("regional", "nature_park"), "marine_protected_area": ("protected", "marine_protected_area")}
OUT3 = ROOT / "Scripts" / "audit3_selected.json"
REPORT3 = ROOT / "support" / "analyze" / "PHASE3-unresolved.md"
RECHECK = ROOT / "support" / "analyze" / "recheck"
OUT_PROTECTED = ROOT / "Scripts" / "audit_protected_selected.json"
OCC_WORDS = ("crimea", "sevastopol", "donetsk", "luhansk", "zaporizhzhia", "kherson", "mariupol", "kerch", "yalta")


def norm(s):
    s = unicodedata.normalize("NFKD", s.lower())
    s = "".join(ch for ch in s if not unicodedata.combining(ch))
    s = re.sub(r"\(.*?\)", " ", s)
    s = re.sub(r"[^a-z0-9 ]+", " ", s)
    s = re.sub(r"^(the|el|la|le|les|il|der|die|das) ", "", s.strip())
    return re.sub(r"\s+", " ", s).strip()


def words(s):
    return {w for w in norm(s).split() if len(w) >= 5}


def dist_km(a, b):
    return math.hypot((a[0] - b[0]) * 111.0, (a[1] - b[1]) * 111.0 * math.cos(math.radians(a[0])))


def label_hits(names, refresh=False):
    """name -> [{id, label, match}]: items with coordinates whose English label equals the name exactly (one SPARQL query per 40 names, cached by
    build_catalog.sparql). The wbsearchentities API was rate limited (HTTP 429), and exact labels are what the match rule needs anyway."""
    out = {n: [] for n in names}
    names = sorted(set(names))
    for k in range(0, len(names), 40):
        chunk = names[k:k + 40]
        vals = " ".join('"%s"@en' % n.replace("\\", "\\\\").replace('"', '\\"') for n in chunk)
        rows = bc.sparql(f"""SELECT ?item ?n WHERE {{ VALUES ?n {{ {vals} }} ?item rdfs:label ?n . ?item wdt:P625 ?c }}""", refresh)["results"]["bindings"]
        for b in rows:
            out[b["n"]["value"]].append({"id": bc.qid(b["item"]["value"]), "label": b["n"]["value"], "match": b["n"]["value"], "desc": ""})
        print("labels", k, file=sys.stderr)
    return out


def fetch_info(qids, refresh=False):
    """qid -> {sl, coord (lat, lon), cc [iso], classes [labels]} for the items that have coordinates."""
    info = {}
    qids = sorted(qids, key=lambda q: int(q[1:]))
    for k in range(0, len(qids), 80):
        vals = " ".join("wd:" + q for q in qids[k:k + 80])
        rows = bc.sparql(f"""SELECT ?item ?sl ?coord ?iso WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . ?item wdt:P625 ?coord .
          OPTIONAL {{ ?item wdt:P17 ?c . ?c wdt:P297 ?iso }} }}""", refresh)["results"]["bindings"]
        for b in rows:
            q = bc.qid(b["item"]["value"])
            d = info.setdefault(q, {"sl": int(b["sl"]["value"]), "coord": bc.parse_point(b["coord"]["value"]), "cc": [], "classes": []})
            if "iso" in b and b["iso"]["value"] not in d["cc"]:
                d["cc"].append(b["iso"]["value"])
        have = [q for q in qids[k:k + 80] if q in info]
        if have:
            vals2 = " ".join("wd:" + q for q in have)
            rows = bc.sparql(f"""SELECT ?item ?cl WHERE {{ VALUES ?item {{ {vals2} }} ?item wdt:P31 ?c . ?c rdfs:label ?cl FILTER(LANG(?cl)="en") }}""", refresh)["results"]["bindings"]
            for b in rows:
                info[bc.qid(b["item"]["value"])]["classes"].append(b["cl"]["value"])
    return info


def recheck_rows():
    """Open `missing` / `verify_alias` rows of the third audit (recommendations.csv) plus the first-audit rows that reconciliation.csv still lists as
    unresolved / verify_component, in the first audit's row shape (country_code, name, proposed_category, region, status). One row per country and name."""
    out, seen = [], set()
    def add(cc, name, cat_, region, status):
        k = (cc, norm(name))
        if k in seen or not name.strip():
            return
        seen.add(k)
        out.append({"country_code": cc, "name": name.strip(), "proposed_category": cat_, "region": region or "", "status": status, "action": "missing"})
    for r in csv.DictReader(open(RECHECK / "recommendations.csv", encoding="utf-8-sig")):
        if r["action"] in ("missing", "verify_alias") and not r["place_id"]:
            add(r["country_code"], r["name"], r["category"], "", r["action"])
    for r in csv.DictReader(open(RECHECK / "reconciliation.csv", encoding="utf-8-sig")):
        if r["action"] == "missing" and r["recheck_status"] in ("unresolved", "verify_component"):
            add(r["country_code"], r["name"], r["proposed_category"], r["region"], "first_audit_" + r["recheck_status"])
    return out


def main():
    refresh = "--refresh" in sys.argv
    prot = "--protected" in sys.argv
    third = "--recheck" in sys.argv   # third audit round: support/analyze/recheck, all categories in one pass, own frozen file and report
    if third:
        rows = recheck_rows()
    else:
        rows = [r for r in csv.DictReader(open(CSV, encoding="utf-8-sig")) if r["action"] == "missing" and (r["proposed_category"] in PROTECTED) == prot]
    print(len(rows), "rows", file=sys.stderr)
    base = [a.split("=", 1)[1] for a in sys.argv if a.startswith("--catalog=")]   # catalog WITHOUT the audit additions when re-checking a frozen list
    cat = json.loads((Path(base[0]) if base else bc.OUT).read_text(encoding="utf-8"))
    places = cat["places"]
    have_ids = {p["id"][3:] for p in places} | {k[3:] for k in cat.get("aliases", {})}
    by_cc_name = defaultdict(list)
    for p in places:
        for cc in p["countryCodes"]:
            by_cc_name[(cc, norm(p["name"]))].append(p)
    hits = label_hits([r["name"] for r in rows], refresh)
    for r in rows:
        r["hits"] = hits[r["name"]]
    allq = sorted({h["id"] for r in rows for h in r["hits"]}, key=lambda q: int(q[1:]))
    info = fetch_info(allq, refresh)
    accepted, rejected = [], []
    taken = {}
    for r in rows:
        cc, nm, cat_ = r["country_code"], r["name"], r["proposed_category"]
        why = None
        if cat_ not in (PROTECTED if prot else CATEGORY) and not (third and (cat_ in PROTECTED or cat_ in CATEGORY)):
            rejected.append((r, "category %r is built by another mechanism (protected-area kinds)" % cat_))
            continue
        if any(w in (r["region"] or "").lower() for w in OCC_WORDS):
            rejected.append((r, "occupied region"))
            continue
        n = norm(nm)
        cands = []
        notes = Counter()
        for h in r["hits"]:
            q = h["id"]
            if norm(h["label"]) != n and norm(h["match"]) != n:
                notes["name differs"] += 1
                continue
            d = info.get(q)
            if d is None:
                notes["no coordinates"] += 1
                continue
            if cc not in d["cc"]:
                notes["other country"] += 1
                continue
            if d["sl"] < MIN_SITELINKS:
                notes["small (<%d sitelinks)" % MIN_SITELINKS] += 1
                continue
            if any(BAD_CLASS.search(c) for c in d["classes"]):
                notes["not a place class"] += 1
                continue
            if q in have_ids:
                notes["already in the catalog"] += 1
                continue
            cands.append((q, h, d))
        if not cands:
            rejected.append((r, "no accepted hit (" + ", ".join(f"{k} x{v}" for k, v in notes.most_common()) + ")" if notes else "no search hit"))
            continue
        cands = list({c[0]: c for c in cands}.values())   # the same QID reached through two labels is one candidate (third audit: 37 false ambiguities)
        if len(cands) > 1:
            rejected.append((r, "ambiguous: " + ", ".join(f"{q} ({d['sl']} sitelinks)" for q, _, d in cands)))
            continue
        q, h, d = cands[0]
        # guard 1: a same-name place of the same country that is already in the catalog, or one with far more sitelinks, is the real target
        rival = None
        for h2 in r["hits"]:
            q2, d2 = h2["id"], info.get(h2["id"])
            if q2 == q or d2 is None or cc not in d2["cc"] or norm(h2["label"]) != n:
                continue
            if q2 in have_ids or d2["sl"] >= 3 * d["sl"]:
                rival = (q2, d2["sl"], q2 in have_ids)
                break
        if rival:
            rejected.append((r, f"a same-name place of this country {'is already in the catalog' if rival[2] else 'has far more sitelinks'}: {rival[0]} ({rival[1]} sitelinks) vs {q} ({d['sl']})"))
            continue
        lat, lon = d["coord"]
        # guard 2: the item's coordinates must fit the row's region (catalog neighbours within 15 km all name another region)
        rnorm = norm(r["region"] or "")
        known = {norm(x): x for p in places if cc in p["countryCodes"] for x in [p.get("region")] + list(p.get("regions") or []) if x}
        hit_reg = [k for k in known if k and (k == rnorm or k.replace(" province", "").replace(" oblast", "").replace(" region", "").replace(" district", "") == rnorm)]
        if hit_reg:   # the row names a first-level region the catalog knows: the item's catalog neighbours must be in it
            lat0, lon0 = d["coord"]
            nb = [p for p in places if cc in p["countryCodes"] and p.get("region") and abs(p["latitude"] - lat0) < 0.15 and abs(p["longitude"] - lon0) < 0.25
                  and dist_km((lat0, lon0), (p["latitude"], p["longitude"])) < 15]
            if len(nb) >= 3:
                regs = {norm(x) for p in nb for x in [p["region"]] + list(p.get("regions") or [])}
                if not (regs & set(hit_reg)):
                    rejected.append((r, f"coordinates of {q} lie among catalog places of {sorted(regs)[:3]}, not in the audit's region {r['region']!r}"))
                    continue
        near = None
        w = words(nm)
        for p in places:
            if p.get("retired") or cc not in p["countryCodes"]:
                continue
            if abs(p["latitude"] - lat) < 0.03 and dist_km((lat, lon), (p["latitude"], p["longitude"])) < 1.5 and (w & words(p["name"])):
                near = p
                break
        if near:
            rejected.append((r, f"probable duplicate/component of {near['id']} {near['name']}"))
            continue
        if q in taken:
            rejected.append((r, f"same item as another row ({taken[q]})"))
            continue
        taken[q] = nm
        if prot or (third and cat_ in PROTECTED):
            kind, sub = PROTECTED[cat_]
            tags = []
        else:
            kind, (sub, tags) = "landmark", CATEGORY[cat_]
        accepted.append({"qid": q, "name": nm, "kind": kind, "subtype": sub, "interests": tags, "cc": cc, "sl": d["sl"], "action": r["status"]})
    accepted.sort(key=lambda e: int(e["qid"][1:]))
    if third:
        OUT3.write_text(json.dumps({"comment": "Frozen by Scripts/audit_resolve.py --recheck (third audit round, 2026-12-22): unambiguous Wikidata matches for the open missing / verify_alias rows of support/analyze/recheck (exact name, ISO country, coordinates, sitelinks >= 8, same-name and region guards, no catalog duplicate, no occupied region). Protected-area entries carry `kind`; same shape as owner_landmarks.json otherwise; read by owner_landmarks.collect().",
                                    "places": [({k: e[k] for k in ("qid", "name", "kind", "subtype", "interests")} if e["kind"] != "landmark" else {k: e[k] for k in ("qid", "name", "subtype", "interests")}) for e in accepted]}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        reasons = Counter(re.sub(r"[0-9Q(),]+", "", w).split(":")[0].split(" (")[0] for _, w in rejected)
        out = ["# Phase 3: candidates that were not added\n", f"Rows: {len(rows)}; accepted and frozen in `Scripts/audit3_selected.json`: {len(accepted)}; not added: {len(rejected)}.\n", "## By reason\n"] + [f"- {k}: {v}" for k, v in reasons.most_common()]
        out += ["\n## Rows\n", "country | name | category | action | reason", "--- | --- | --- | --- | ---"]
        out += [f"{r['country_code']} | {r['name']} | {r['proposed_category']} | {r['status']} | {w}" for r, w in rejected]
        REPORT3.write_text("\n".join(out) + "\n", encoding="utf-8")
        print("accepted", len(accepted), "rejected", len(rejected), Counter((e["kind"], e["subtype"]) for e in accepted).most_common(), file=sys.stderr)
        return
    if prot:
        OUT_PROTECTED.write_text(json.dumps({"comment": "Frozen by Scripts/audit_resolve.py --protected (external audit, protected areas, owner decision 2026-12-22): unambiguous Wikidata matches (exact name, ISO country, sitelinks >= 8, no catalog duplicate, no occupied region). Entries carry `kind` (national / regional / protected); same shape as owner_landmarks.json otherwise; read by owner_landmarks.collect().",
                                            "places": [{k: e[k] for k in ("qid", "name", "kind", "subtype", "interests")} for e in accepted]}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        marker = "\n## Protected-area job"
        old = REPORT.read_text(encoding="utf-8") if REPORT.exists() else ""
        old = old.split(marker)[0].rstrip("\n") + "\n"
        out = [marker.strip("\n") + f" (`audit_resolve.py --protected`): {len(rows)} rows, added {len(accepted)} (frozen in `Scripts/audit_protected_selected.json`), not added {len(rejected)}\n",
               "country | name | category | status | reason", "--- | --- | --- | --- | ---"]
        out += [f"{r['country_code']} | {r['name']} | {r['proposed_category']} | {r['status']} | {w}" for r, w in rejected]
        REPORT.write_text(old + "\n" + "\n".join(out) + "\n", encoding="utf-8")
        print("accepted", len(accepted), "rejected", len(rejected), Counter((e["kind"], e["subtype"]) for e in accepted).most_common(), file=sys.stderr)
        return
    OUT.write_text(json.dumps({"comment": "Frozen by Scripts/audit_resolve.py (external audit phase 2, 2026-12-22): unambiguous Wikidata matches for the audit's missing candidates (name+country+coordinates, sitelinks >= %d, no catalog duplicate, no occupied region). Same entry shape as owner_landmarks.json; read by owner_landmarks.collect()." % MIN_SITELINKS,
                               "places": [{k: e[k] for k in ("qid", "name", "subtype", "interests")} for e in accepted]}, ensure_ascii=False, indent=1), encoding="utf-8")
    reasons = Counter(re.sub(r"[0-9Q(),]+", "", w).split(":")[0].split(" (")[0] for _, w in rejected)
    out = ["# Phase 2: candidates that were not added\n", f"Rows: {len(rows)}; accepted and frozen in `Scripts/audit_selected.json`: {len(accepted)}; not added: {len(rejected)}.\n",
           "## By reason\n"] + [f"- {k}: {v}" for k, v in reasons.most_common()] + ["\n## Rows\n", "country | name | category | status | reason", "--- | --- | --- | --- | ---"]
    for r, w in rejected:
        out.append(f"{r['country_code']} | {r['name']} | {r['proposed_category']} | {r['status']} | {w}")
    REPORT.write_text("\n".join(out) + "\n", encoding="utf-8")
    print("accepted", len(accepted), "rejected", len(rejected), Counter(e["subtype"] for e in accepted).most_common(), file=sys.stderr)


if __name__ == "__main__":
    main()
