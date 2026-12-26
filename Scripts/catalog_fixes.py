#!/usr/bin/env python3
"""Final-state catalog corrections by stable id (owner packages of 2026-12-23 and 2026-12-25). Stdlib only, no network.

The reviewable table is Scripts/catalog_fixes_20261223.json: per id and field `{"before": old, "after": new}`; null means the
key is absent. `apply(places)` is called as the LAST step of build_catalog.build() (after pin_from_previous, dedupe, tags,
overrides, umbrella, the UA rule and region_countries), so nothing can restore an older value, and it is also run on catalog.json by
Scripts/apply_catalog_fixes.py. It sets final values only, so it is idempotent and gives the same result whether the previous
snapshot was pinned or not.

Rules: `after: null` removes the key; an empty `interests` list also removes the key (an empty list never restores an old tag, and
the legacy single `interest` key is removed with it); interests are written in INTEREST_ORDER; a new key is inserted at its
canonical position. Ids named in `keep` and `deferred` are never touched. A `before` that matches neither the old nor the new value
is reported as drift (the id and field): an error with `strict`, a warning in the builder (`strict=False`).
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TABLE = ROOT / "Scripts" / "catalog_fixes_20261223.json"
DESIGNATIONS = ROOT / "Scripts" / "designations_us.json"

FIELDS = {"name", "formerNames", "kind", "subtype", "biome", "countryCodes", "region", "regions", "interests", "latitude", "longitude", "retired"}
INTEREST_ORDER = ["lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities", "beaches", "skiResorts",
                  "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco",
                  "regionalCities", "filmLocations"]   # same order as build_catalog.INTEREST_ORDER (checked by the tests of the scripts)
KEY_ORDER = ["id", "name", "formerNames", "countryCodes", "kind", "subtype", "biome", "latitude", "longitude", "region", "regions", "interests",
             "pop", "city", "retired", "regionCountries", "ai", "ai_featured", "ai_rating", "ai_confidence", "ai_review"]


class DriftError(Exception):
    pass


def load_table(path=TABLE):
    t = json.loads(Path(path).read_text(encoding="utf-8"))
    if t.get("version") != 1:
        raise SystemExit(f"{path}: unsupported version {t.get('version')!r}")
    for pid, e in t["places"].items():
        unknown = set(e["fields"]) - FIELDS
        if unknown:
            raise SystemExit(f"{path}: {pid}: unsupported fields {sorted(unknown)}")
        if pid in t.get("keep", {}) or pid in t.get("deferred", {}):
            raise SystemExit(f"{path}: {pid} is both changed and kept / deferred")
    return t


def _insert(p, key, value):
    """Add a missing key at its canonical position (after the last present key that precedes it in KEY_ORDER)."""
    items = list(p.items())
    rank = KEY_ORDER.index(key)
    pos = 0
    for i, (k, _) in enumerate(items):
        if k in KEY_ORDER and KEY_ORDER.index(k) < rank:
            pos = i + 1
    items.insert(pos, (key, value))
    p.clear()
    p.update(items)


def _set(p, key, value):
    if value is None:
        p.pop(key, None)
    elif key in p:
        p[key] = value
    else:
        _insert(p, key, value)


def _norm_interests(tags):
    tags = list(tags or [])
    unknown = set(tags) - set(INTEREST_ORDER)
    if unknown:
        raise SystemExit(f"catalog fixes: unknown interests {sorted(unknown)}")
    return [i for i in INTEREST_ORDER if i in set(tags)] or None


def apply(places, table=None, strict=True):
    """Mutates `places` (list of dicts) in place; returns {id: [changed fields]} for the places that changed.
    Raises DriftError (strict) when an id is missing or a field is neither its `before` nor its `after` value."""
    t = table or load_table()
    by = {p["id"]: p for p in places}
    changed, problems = {}, []
    for pid, entry in t["places"].items():
        p = by.get(pid)
        if p is None:
            problems.append(f"{pid}: not in the catalog")
            continue
        for field, d in entry["fields"].items():
            after = d["after"]
            if field == "interests":
                after = _norm_interests(after)
            have = p.get(field)
            if have not in (d["before"], after):
                problems.append(f"{pid}.{field}: have {have!r}, package expects {d['before']!r} or {after!r}")
                if strict:
                    continue
            if field == "interests":
                p.pop("interest", None)   # the legacy single key must not survive
            if have != after or (field == "interests" and "interest" in p):
                changed.setdefault(pid, []).append(field)
            _set(p, field, after)
        if len(p["countryCodes"]) <= 1:
            p.pop("regionCountries", None)   # regionCountries exists for multi-country places only (region_countries.apply rule)
    for pid in sorted(set(t.get("keep", {})) | set(t.get("deferred", {}))):
        if pid not in by:
            problems.append(f"{pid}: kept / deferred id is not in the catalog")
    if problems:
        if strict:
            raise DriftError("; ".join(problems))
        for msg in problems:   # the builder: a value that drifted on Wikidata is still forced to the final state, loudly
            print(f"  catalog fixes: DRIFT {msg}", file=sys.stderr)
    return changed


def counts_and_countries(places, countries):
    """Recompute what depends on the places: kind counts and `hasNationalParks` (same rules as build_catalog)."""
    counts = {k: sum(1 for p in places if p["kind"] == k) for k in ("national", "regional", "protected", "landmark")}
    national = {c for p in places if p["kind"] == "national" for c in p["countryCodes"]}
    present = {c for p in places for c in p["countryCodes"]}
    have = {c["countryCode"] for c in countries}
    if present != have:
        raise DriftError(f"country list would change: +{sorted(present - have)} -{sorted(have - present)}")
    return counts, [dict(c, hasNationalParks=c["countryCode"] in national) for c in countries]
