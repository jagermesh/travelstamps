#!/usr/bin/env python3
"""Blind-opinion snapshot: writes batch TSV files from the catalog (read-only).

Columns: id, name, country (English), region, kind, subtype, category. Nothing else (no popularity, rating,
featured flag, art flag, interests or description) so that an opinion stays blind.

  python3 Scripts/opinions/snapshot.py                 # full snapshot (refuses to overwrite input/)
  python3 Scripts/opinions/snapshot.py --force         # rebuild input/ from scratch
  python3 Scripts/opinions/snapshot.py --only-ids FILE # addendum batches for new ids (one id per line)
"""
import argparse, glob, hashlib, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # Scripts/ for catalog_io
import catalog_io
CATALOG = os.path.join(ROOT, "Roampass", "Resources", "catalog.json")
INPUT = os.path.join(HERE, "input")
MANIFEST = os.path.join(INPUT, "MANIFEST.json")
HEADER = ["id", "name", "country", "region", "kind", "subtype", "category"]

# Primary category, derived deterministically from the subtype (and, for generic subtypes only, from the
# catalog's interest tags). "unesco" and "regionalCities" are layers, never a category. Documented in PROMPT.md.
CATEGORY = {
    "national_park": "National park", "national_preserve": "National park", "national_seashore": "National park",
    "state_park": "State or regional park", "provincial_park": "State or regional park",
    "regional_park": "State or regional park", "nature_park": "State or regional park",
    "nature_reserve": "Nature reserve", "wildlife_refuge": "Nature reserve", "wilderness": "Nature reserve",
    "national_forest": "Nature reserve", "national_recreation_area": "Nature reserve",
    "marine_protected_area": "Marine protected area",
    "archaeological_site": "Historic site", "industrial_heritage": "Historic site", "historic_town": "Historic site", "historical_park": "Historic site", "historical_monument": "Historic site",
    "cultural_landscape": "Historic site", "world_heritage": "Historic site",
    "landmark": "Landmark", "monument": "Landmark", "national_monument": "Landmark", "tower": "Landmark",
    "skyscraper": "Landmark", "bridge": "Landmark", "gate": "Landmark", "tourist_attraction": "Landmark",
    "castle": "Castle", "mountain": "Mountain", "lake": "Lake", "waterfall": "Waterfall", "beach": "Beach",
    "museum": "Museum", "airport": "Airport", "city": "City", "capital": "Capital", "cave": "Cave",
    "lighthouse": "Lighthouse", "dive_site": "Dive site", "ski_resort": "Ski resort",
    "basilica": "Sacred place", "cathedral": "Sacred place", "mosque": "Sacred place", "temple": "Sacred place",
    "sacred_site": "Sacred place", "theme_park": "Entertainment park", "zoo": "Zoo or garden", "garden": "Zoo or garden",
}
# Only these generic subtypes may be refined by an interest tag (first match in this order wins).
GENERIC = {"landmark", "world_heritage", "tourist_attraction", "cultural_landscape", "monument", "national_monument"}
TAG_CATEGORY = [("lakes", "Lake"), ("mountains", "Mountain"), ("waterfalls", "Waterfall"), ("caves", "Cave"),
                ("beaches", "Beach"), ("castles", "Castle"), ("sacredPlaces", "Sacred place"), ("museums", "Museum"),
                ("zoosAndGardens", "Zoo or garden"), ("skiResorts", "Ski resort"), ("diveSites", "Dive site"),
                ("entertainmentParks", "Entertainment park"), ("lighthouses", "Lighthouse"), ("airports", "Airport"),
                ("capitals", "Capital"), ("cities", "City")]


def category(p):
    sub = p["subtype"]
    if sub in GENERIC:
        tags = set(p.get("interests") or [])
        for tag, cat in TAG_CATEGORY:
            if tag in tags:
                return cat
    if sub == "city" and "capitals" in (p.get("interests") or []):
        return "Capital"
    return CATEGORY.get(sub, "Other")


def clean(s):
    return " ".join(str(s or "").replace("\t", " ").split())


def build_rows(cat):
    names = {c["countryCode"]: c["name"] for c in cat["countries"]}
    rows = []
    for p in cat["places"]:
        code = (p.get("countryCodes") or [""])[0]
        country = names.get(code, code or "Unknown")
        rows.append([p["id"], clean(p["name"]), clean(country), clean(p.get("region")), clean(p["kind"]), clean(p["subtype"]), category(p)])
    return rows


def make_units(rows, size):
    """Units are whole countries, or subtype slices of a country larger than a batch."""
    by = {}
    for r in rows:
        by.setdefault(r[2], []).append(r)
    units = []
    for country in sorted(by):
        rs = sorted(by[country], key=lambda r: (r[5], r[1].lower(), r[0]))
        if len(rs) <= size:
            units.append(rs)
            continue
        k = -(-len(rs) // size)
        step = -(-len(rs) // k)
        units.extend(rs[i:i + step] for i in range(0, len(rs), step))
    return units


def pack(units, size):
    batches, cur = [], []
    for u in units:
        if cur and len(cur) + len(u) > size:
            batches.append(cur)
            cur = []
        cur = cur + u
    if cur:
        batches.append(cur)
    return batches


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--size", type=int, default=350)
    ap.add_argument("--only-ids", metavar="FILE")
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--catalog", default=CATALOG)
    a = ap.parse_args()

    raw = open(a.catalog, "rb").read()
    sha = hashlib.sha256(raw).hexdigest()
    cat = catalog_io.load_catalog(a.catalog)   # same structure from catalog.json or roampass.sqlite; the sha above is of the file given
    rows = build_rows(cat)
    os.makedirs(INPUT, exist_ok=True)

    manifest = None
    if os.path.exists(MANIFEST):
        manifest = json.load(open(MANIFEST))
    start = 1
    if a.only_ids:
        if not manifest:
            sys.exit("No MANIFEST.json yet: run a full snapshot first.")
        want = [l.strip() for l in open(a.only_ids) if l.strip()]
        have = {i for b in manifest["batches"] for i in b["ids"]}
        known = {r[0] for r in rows}
        missing = [i for i in want if i not in known]
        if missing:
            print(f"warning: {len(missing)} ids not in catalog (skipped): {missing[:5]}", file=sys.stderr)
        new = set(want) - have
        rows = [r for r in rows if r[0] in new]
        if not rows:
            sys.exit("Nothing to do: every id is already in a batch.")
        start = max(int(b["file"][6:10]) for b in manifest["batches"]) + 1
    else:
        existing = glob.glob(os.path.join(INPUT, "batch-*.tsv"))
        if (existing or manifest) and not a.force:
            sys.exit("input/ already holds a snapshot; use --force to rebuild or --only-ids FILE for addenda.")
        manifest = None  # batch files are rewritten in place (no deletions)

    batches = pack(make_units(rows, a.size), a.size)
    if not a.only_ids and len(existing) > len(batches):
        print(f"warning: {len(existing) - len(batches)} stale batch files remain in input/ (not deleted)", file=sys.stderr)
    entries = []
    for i, b in enumerate(batches, start):
        fn = f"batch-{i:04d}.tsv"
        with open(os.path.join(INPUT, fn), "w", encoding="utf-8", newline="\n") as f:
            f.write("\t".join(HEADER) + "\n")
            for r in b:
                f.write("\t".join(r) + "\n")
        countries = sorted({r[2] for r in b})
        entries.append({"file": fn, "count": len(b), "catalogSha256": sha,
                        "countries": countries if len(countries) <= 6 else countries[:3] + ["... %d countries" % len(countries)],
                        "ids": [r[0] for r in b]})
    if manifest:
        manifest["batches"] += entries
        manifest["catalogSha256"] = sha
        manifest["addenda"] = manifest.get("addenda", 0) + 1
    else:
        manifest = {"catalogSha256": sha, "catalog": "Roampass/Resources/catalog.json",
                    "columns": HEADER, "addenda": 0, "batches": entries}
    manifest["placeCount"] = sum(b["count"] for b in manifest["batches"])
    manifest["catalogPlaceCount"] = len(cat["places"])
    with open(MANIFEST, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write("\n")
    print(f"catalog sha256 {sha}")
    print(f"{len(entries)} new batches, {sum(e['count'] for e in entries)} rows; total {manifest['placeCount']} rows in {len(manifest['batches'])} batches")


if __name__ == "__main__":
    main()
