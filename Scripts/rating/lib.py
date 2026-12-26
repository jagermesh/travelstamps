"""Shared helpers for the rating prototype (stage 1, Wikidata only). Standard library only."""
import hashlib
import json
import math
import os
import sys
from bisect import bisect_left, bisect_right

sys.dont_write_bytecode = True

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPTS = os.path.dirname(HERE)
ROOT = os.path.dirname(SCRIPTS)
RATINGS = os.path.join(SCRIPTS, "ratings")
CACHE = os.path.join(RATINGS, "cache")
RES = os.path.join(ROOT, "Scripts", "data")   # build inputs (catalog.json, details.sqlite, geo/outlines/stories.json); the app bundles only Roampass/Resources/roampass.sqlite
DEFAULT_CATALOG = os.path.join(RES, "catalog.json")
DEFAULT_DETAILS = os.path.join(RES, "details.sqlite")
SIGNALS_PATH = os.path.join(RATINGS, "signals.json")
REFERENCE_PATH = os.path.join(RATINGS, "reference_v1.json")
CONFIG_VERSION = "stage1-wikidata-v2-tuned"

# Families: finer than weight profiles; percentiles and the country cohorts use them.
FAMILY = {}
for _s in ("state_park", "nature_park", "provincial_park", "regional_park"):
    FAMILY[_s] = "regional_park"
for _s in ("nature_reserve", "wilderness", "wildlife_refuge", "national_forest", "marine_protected_area",
           "national_monument", "national_recreation_area", "national_preserve", "national_seashore"):
    FAMILY[_s] = "protected_other"
for _s in ("historic_town", "archaeological_site", "historical_park", "historical_monument", "castle", "temple", "mosque",
           "cathedral", "basilica", "gate"):   # same set as Place.baseGroup historicSites in Roampass/Core/Place.swift
    FAMILY[_s] = "historic"
for _s in ("monument", "tower", "bridge", "skyscraper", "waterfall", "landmark", "tourist_attraction"):
    FAMILY[_s] = "attraction"
for _s in ("national_park", "world_heritage", "city", "capital", "airport", "mountain", "lake", "museum"):
    FAMILY[_s] = _s


def family(subtype):
    return FAMILY.get(subtype, "other:" + subtype)


# Weight profiles (spec 3.3, revision 2): R, T, S, U.
PROFILE_OF_FAMILY = {
    "mountain": "mountains", "airport": "airports", "historic": "historic", "world_heritage": "historic",
    "national_park": "national_parks", "regional_park": "protected", "protected_other": "protected",
    "city": "cities", "capital": "cities", "museum": "museums", "lake": "lakes",
}
WEIGHTS = {
    "mountains": (22, 17, 28, 33), "airports": (24, 6, 58, 12), "historic": (22, 28, 33, 17),
    "national_parks": (17, 33, 22, 28), "protected": (22, 28, 28, 22), "cities": (30, 18, 40, 12),
    "museums": (22, 33, 34, 11), "lakes": (22, 22, 39, 17), "other": (28, 28, 28, 16),
}


def profile(fam):
    return PROFILE_OF_FAMILY.get(fam, "other")


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def load_catalog(path):
    """The catalog from catalog.json or from a roampass.sqlite path (same structure; see Scripts/catalog_io.py)."""
    if SCRIPTS not in sys.path:
        sys.path.insert(0, SCRIPTS)
    import catalog_io
    return catalog_io.load_catalog(path)


def load_details(path):
    """id -> details record, from details.sqlite (the single source of truth)."""
    if SCRIPTS not in sys.path:
        sys.path.insert(0, SCRIPTS)
    import details_store
    return details_store.load(path)


def write_json_atomic(path, obj, indent=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, sort_keys=True, indent=indent,
                  separators=None if indent else (",", ":"))
        f.write("\n")
    os.replace(tmp, path)


def L(x):
    return math.log10(1 + x)


def quantile_grid(values, k=257):
    v = sorted(values)
    n = len(v)
    if n == 0:
        return {"n": 0, "g": []}
    grid = []
    for i in range(k):
        pos = i * (n - 1) / (k - 1)
        lo = int(math.floor(pos))
        hi = min(lo + 1, n - 1)
        grid.append(round(v[lo] + (v[hi] - v[lo]) * (pos - lo), 6))
    return {"n": n, "g": grid}


def pct(ref, x):
    """Mid-rank percentile (0..1) of x against a frozen quantile grid."""
    g = ref["g"]
    if not g:
        return None
    x = round(x, 6)
    lo, hi = bisect_left(g, x), bisect_right(g, x)
    return (lo + hi) / (2.0 * len(g))


def midrank(sorted_vals, x):
    lo, hi = bisect_left(sorted_vals, x), bisect_right(sorted_vals, x)
    return (lo + hi) / (2.0 * len(sorted_vals))


def r1(x):
    return math.floor(x * 10 + 0.5) / 10
