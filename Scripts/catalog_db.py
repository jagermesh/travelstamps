#!/usr/bin/env python3
"""Roampass catalog database (schema 2): build, verify, export.

Stage 1 of support/sqlite-migration-plan.md. Builds ONE SQLite file from
Scripts/data/catalog.json + Scripts/data/details.sqlite (+ geo.json, outlines.json, stories.json, stage 8) and proves that
reading it back gives exactly the same data. Stdlib only. Nothing here touches the
bundled files; the default output is Scripts/build/roampass.sqlite.

    python3 Scripts/catalog_db.py build  [--catalog F] [--details F] [--out F]
    python3 Scripts/catalog_db.py verify [--catalog F] [--details F] [--db F]
    python3 Scripts/catalog_db.py export [--db F] [--out F]

Module helpers for the later script migration: load_places(db) / save_places(db, places).
"""
import argparse
import hashlib
import json
import math
import os
import sqlite3
import sys
import unicodedata
import urllib.parse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "Scripts", "data")   # build inputs (catalog.json, details.sqlite, geo/outlines/stories.json); the app bundles only Roampass/Resources/roampass.sqlite
DEFAULT_CATALOG = os.path.join(RES, "catalog.json")
DEFAULT_DETAILS = os.path.join(RES, "details.sqlite")
DEFAULT_GEO = os.path.join(RES, "geo.json")
DEFAULT_STORIES = os.path.join(RES, "stories.json")
DEFAULT_OUTLINES = os.path.join(RES, "outlines.json")
DEFAULT_DB = os.path.join(ROOT, "Scripts", "build", "roampass.sqlite")
DEFAULT_EXPORT = os.path.join(ROOT, "Scripts", "build", "catalog-export.jsonl")

SCHEMA_VERSION = 2
PAGE_SIZE = 8192

# JSON key -> (column, kind). kind: "s" text, "r" real, "i" integer, "b" bool (0/1).
# A NULL column means "key absent in the JSON object" (so false stays 0, absent stays NULL).
COLUMNS = [
    ("name", "name", "s"), ("kind", "kind", "s"), ("subtype", "subtype", "s"), ("biome", "biome", "s"),
    ("latitude", "lat", "r"), ("longitude", "lon", "r"), ("pop", "pop", "i"), ("region", "city_region", "s"),
    ("city", "city", "s"),
    ("ai_featured", "ai_featured", "b"), ("ai_rating", "ai_rating", "r"),
    ("ai_confidence", "ai_confidence", "r"), ("ai_review", "ai_review", "b"), ("retired", "retired", "b"),
    ("umbrella", "umbrella", "b"), ("countryOnly", "country_only", "b"),
]
# The one threshold of the `rps_featured` flag (owner decision 2026-12-23: `rps_progress_threshold` = 7, inclusive): a place is featured
# when its BEST score over all its rows in table `rps` (any of the four contexts) is >= this value. Mirrored in the Core doc comment of
# `Place.isFeatured` (Roampass/Core/Place.swift) and in docs/architecture.md. Never change it in one place only.
RPS_PROGRESS_THRESHOLD = 7.0

# Keys with their own tables / columns, everything else goes to the `extra` JSON text.
LIST_KEYS = {"id", "countryCodes", "interests"}
KNOWN_KEYS = LIST_KEYS | {k for k, _, _ in COLUMNS}

SCHEMA_SQL = """
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;
CREATE TABLE places(
  id TEXT PRIMARY KEY,
  ord INTEGER NOT NULL,            -- position in catalog.json (the catalog order is meaningful)
  name TEXT NOT NULL,
  name_fold TEXT NOT NULL,         -- fold(name), same folding as Catalog.fold in Swift
  kind TEXT NOT NULL, subtype TEXT NOT NULL, biome TEXT NOT NULL,
  lat REAL NOT NULL, lon REAL NOT NULL,
  pop INTEGER,
  city_region TEXT,                -- JSON key "region" (NULL = absent)
  city TEXT,
  country TEXT,                    -- primary country = countryCodes[0]
  rps_featured INTEGER NOT NULL DEFAULT 0,  -- 1 = best `rps` score >= RPS_PROGRESS_THRESHOLD (refresh_rps_featured); NOT a catalog.json key
  ai_featured INTEGER, ai_rating REAL, ai_confidence REAL, ai_review INTEGER,
  retired INTEGER, umbrella INTEGER, country_only INTEGER,
  extra TEXT                       -- JSON object with the rare keys (regions, regionCountries, films, filmYears, noLandmarks, ai)
) WITHOUT ROWID;
CREATE INDEX places_flags ON places(retired, umbrella);
CREATE INDEX places_country ON places(country);
CREATE TABLE place_country(
  place_id TEXT NOT NULL, country TEXT NOT NULL, ord INTEGER NOT NULL,
  PRIMARY KEY (country, place_id)
) WITHOUT ROWID;
CREATE TABLE place_interest(
  place_id TEXT NOT NULL, interest TEXT NOT NULL, ord INTEGER NOT NULL,
  PRIMARY KEY (interest, place_id)
) WITHOUT ROWID;
CREATE TABLE countries(
  code TEXT PRIMARY KEY, name TEXT NOT NULL, regional_label TEXT NOT NULL, has_national_parks INTEGER NOT NULL
) WITHOUT ROWID;
CREATE TABLE aliases(dropped_id TEXT PRIMARY KEY, kept_id TEXT NOT NULL) WITHOUT ROWID;
CREATE TABLE rps(
  scope INTEGER NOT NULL, country TEXT NOT NULL, grp TEXT NOT NULL, place_id TEXT NOT NULL, score REAL NOT NULL,
  PRIMARY KEY (scope, country, grp, score DESC, place_id)
) WITHOUT ROWID;
CREATE TABLE details(place_id TEXT PRIMARY KEY, json TEXT NOT NULL) WITHOUT ROWID;
CREATE TABLE geo(place_id TEXT PRIMARY KEY, geometry TEXT NOT NULL) WITHOUT ROWID;
CREATE TABLE stories(
  place_id TEXT NOT NULL, ord INTEGER NOT NULL, title TEXT NOT NULL, author TEXT, url TEXT NOT NULL, lang TEXT,
  PRIMARY KEY (place_id, ord)
) WITHOUT ROWID;
CREATE TABLE outlines(
  kind TEXT NOT NULL, country TEXT NOT NULL, name TEXT NOT NULL, ar REAL NOT NULL, p TEXT NOT NULL, tiny INTEGER, c TEXT,
  PRIMARY KEY (kind, country, name)
) WITHOUT ROWID;
"""
PLACE_TABLES = ("places", "place_country", "place_interest")


def fold(s):
    """Mirror of Swift `Catalog.fold` (Roampass/Core/Catalog.swift): Foundation
    folding(options: [.caseInsensitive, .diacriticInsensitive]). CatalogLookup.foldFast is
    the same function with an ASCII shortcut, so one Python function covers both."""
    if s.isascii():
        return s.lower()
    decomposed = unicodedata.normalize("NFD", s.casefold())
    return unicodedata.normalize("NFC", "".join(c for c in decomposed if unicodedata.category(c) != "Mn"))


def _json(obj):
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def refresh_rps_featured(conn):
    """Recompute `places.rps_featured` from the `rps` table: 1 iff the place's best score over all its rows is >= RPS_PROGRESS_THRESHOLD
    (inclusive), else 0 (a place with no rows is 0). Called whenever the places or the ratings change: build, save_places, rps_import."""
    conn.execute(
        "UPDATE places SET rps_featured = CASE WHEN id IN "
        "(SELECT place_id FROM rps GROUP BY place_id HAVING MAX(score) >= ?) THEN 1 ELSE 0 END", (RPS_PROGRESS_THRESHOLD,))


def _to_sql(value, kind):
    if value is None:
        return None
    return int(value) if kind == "b" else value


def _from_sql(value, kind):
    if value is None:
        return None
    return bool(value) if kind == "b" else value


# ---------------------------------------------------------------- places <-> rows

def _insert_places(conn, places):
    for ord_, p in enumerate(places):
        pid = p["id"]
        row = [pid, ord_, p["name"], fold(p["name"])]
        cols = ["id", "ord", "name", "name_fold"]
        for key, col, kind in COLUMNS:
            if key == "name":
                continue
            cols.append(col)
            row.append(_to_sql(p.get(key), kind))
        codes = p.get("countryCodes", [])
        cols.append("country")
        row.append(codes[0] if codes else None)
        extra = {k: v for k, v in p.items() if k not in KNOWN_KEYS}
        # An empty list under a list key cannot be told from an absent key by the child tables.
        for k in ("countryCodes", "interests"):
            if k in p and not p[k]:
                extra["_empty_" + k] = True
        cols.append("extra")
        row.append(_json(extra) if extra else None)
        conn.execute(f"INSERT INTO places({','.join(cols)}) VALUES({','.join('?' * len(cols))})", row)
        for i, c in enumerate(codes):
            conn.execute("INSERT INTO place_country VALUES(?,?,?)", (pid, c, i))
        for i, t in enumerate(p.get("interests", [])):
            conn.execute("INSERT INTO place_interest VALUES(?,?,?)", (pid, t, i))


def _read_places(conn):
    codes, interests = {}, {}
    for pid, c in conn.execute("SELECT place_id, country FROM place_country ORDER BY place_id, ord"):
        codes.setdefault(pid, []).append(c)
    for pid, t in conn.execute("SELECT place_id, interest FROM place_interest ORDER BY place_id, ord"):
        interests.setdefault(pid, []).append(t)
    col_list = ",".join(col for _, col, _ in COLUMNS)
    out = []
    for r in conn.execute(f"SELECT id, {col_list}, extra FROM places ORDER BY ord"):
        p = {"id": r[0]}
        for (key, _, kind), v in zip(COLUMNS, r[1:-1]):
            if v is not None:
                p[key] = _from_sql(v, kind)
        extra = json.loads(r[-1]) if r[-1] else {}
        for k in ("countryCodes", "interests"):
            if extra.pop("_empty_" + k, False):
                p[k] = []
        if r[0] in codes:
            p["countryCodes"] = codes[r[0]]
        if r[0] in interests:
            p["interests"] = interests[r[0]]
        p.update(extra)
        out.append(p)
    return out


def load_places(db_path):
    """The `places` array of catalog.json, rebuilt from the database (same list-of-dicts shape)."""
    conn = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    try:
        return _read_places(conn)
    finally:
        conn.close()


def save_places(db_path, places):
    """Replace the places tables in one transaction (meta counts are refreshed too)."""
    conn = sqlite3.connect(db_path, isolation_level=None)
    try:
        conn.execute("BEGIN")
        for t in PLACE_TABLES:
            conn.execute(f"DELETE FROM {t}")
        _insert_places(conn, places)
        refresh_rps_featured(conn)
        conn.execute("INSERT OR REPLACE INTO meta VALUES('places', ?)", (str(len(places)),))
        conn.execute("COMMIT")
    except BaseException:
        conn.execute("ROLLBACK")
        raise
    finally:
        conn.close()


# ---------------------------------------------------------------- geo / stories / outlines (stage 8)

class DataError(Exception):
    """A row the Swift readers (GeoBoundaries / StoryIndex / OutlineGeometry) would skip or reject: the build fails instead."""


MAX_STORIES_PER_PLACE = 5  # StoryIndex.maxPerPlace


def _num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(v)


def _load_json(path, what):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError) as e:
        raise DataError(f"{what}: cannot read {path}: {e}")


def _polygon_ok(poly):
    if not isinstance(poly, list) or not poly:
        return False
    for ring in poly:
        if not isinstance(ring, list) or len(ring) < 3:
            return False
        for pt in ring:
            if not (isinstance(pt, list) and len(pt) >= 2 and _num(pt[0]) and _num(pt[1])):
                return False
    return True


def geo_rows(path):
    """[(place_id, geometry JSON text)] of every feature of geo.json, in place id order."""
    root = _load_json(path, "geo")
    features = root.get("features") if isinstance(root, dict) else None
    if not isinstance(features, list):
        raise DataError(f"geo: {path} has no features list")
    out = {}
    for i, f in enumerate(features):
        fid = f.get("id") if isinstance(f, dict) else None
        if not isinstance(fid, str) or not fid:
            raise DataError(f"geo: feature {i} has no string id")
        if fid in out:
            raise DataError(f"geo: duplicate id {fid}")
        g = f.get("geometry")
        ok = isinstance(g, dict) and g.get("type") in ("Polygon", "MultiPolygon") and isinstance(g.get("coordinates"), list)
        if ok and g["type"] == "Polygon":
            ok = _polygon_ok(g["coordinates"])
        elif ok:
            ok = bool(g["coordinates"]) and all(_polygon_ok(p) for p in g["coordinates"])
        if not ok:
            raise DataError(f"geo: {fid} has no valid Polygon / MultiPolygon geometry")
        out[fid] = _json({"type": g["type"], "coordinates": g["coordinates"]})
    return sorted(out.items())


def _story_url_ok(url):
    if any(c.isspace() or ord(c) < 32 for c in url):
        return False
    try:
        parts = urllib.parse.urlsplit(url)
        host = parts.hostname
    except ValueError:
        return False
    return parts.scheme.lower() == "https" and bool(host) and bool(urllib.parse.unquote(host).strip())


def story_rows(path):
    """[(place_id, ord, title, author, url, lang)] of every entry of stories.json (values as written in the file)."""
    root = _load_json(path, "stories")
    places = root.get("stories") if isinstance(root, dict) else None
    if not isinstance(root, dict) or root.get("version") != 1 or isinstance(root.get("version"), bool) or not isinstance(places, dict):
        raise DataError(f"stories: {path} is not version 1 with a stories object")
    rows = []
    for pid in sorted(places):
        entries = places[pid]
        if not isinstance(entries, list) or not entries:
            raise DataError(f"stories: {pid} has no list of entries")
        if len(entries) > MAX_STORIES_PER_PLACE:
            raise DataError(f"stories: {pid} has {len(entries)} stories, at most {MAX_STORIES_PER_PLACE}")
        seen = set()
        for i, e in enumerate(entries):
            if not isinstance(e, dict):
                raise DataError(f"stories: {pid} entry {i} is not an object")
            title, url = e.get("title"), e.get("url")
            if not isinstance(title, str) or not title.strip():
                raise DataError(f"stories: {pid} entry {i} has no title")
            if not isinstance(url, str) or not _story_url_ok(url.strip()):
                raise DataError(f"stories: {pid} entry {i} has no valid https url")
            if url.strip() in seen:
                raise DataError(f"stories: {pid} lists {url.strip()} twice")
            seen.add(url.strip())
            for k in ("author", "lang"):
                if k in e and not isinstance(e[k], str):
                    raise DataError(f"stories: {pid} entry {i}: {k} is not a string")
            rows.append((pid, i, title, e.get("author"), url, e.get("lang")))
    return rows


def _shape_row(label, shape):
    if not isinstance(shape, dict):
        raise DataError(f"outlines: {label} is not an object")
    ar, p, tiny, c = shape.get("ar"), shape.get("p"), shape.get("tiny"), shape.get("c")
    if not _num(ar):
        raise DataError(f"outlines: {label} has no numeric ar")
    ok = isinstance(p, list) and all(
        isinstance(poly, list) and all(
            isinstance(ring, list) and all(isinstance(v, int) and not isinstance(v, bool) for v in ring) for ring in poly)
        for poly in p)
    if not ok:
        raise DataError(f"outlines: {label} has a malformed p")
    if "tiny" in shape and not isinstance(tiny, bool):
        raise DataError(f"outlines: {label} has a non-boolean tiny")
    if "c" in shape and not (isinstance(c, list) and len(c) == 2 and all(_num(v) for v in c)):
        raise DataError(f"outlines: {label} has a malformed c")
    return (float(ar), _json(p), None if "tiny" not in shape else int(tiny), _json(c) if "c" in shape else None)


def outline_rows(path):
    """([(kind, country, name, ar, p, tiny, c)], {meta key: value}) of outlines.json."""
    root = _load_json(path, "outlines")
    if not isinstance(root, dict):
        raise DataError(f"outlines: {path} is not an object")
    for k in ("version", "quant"):
        if not isinstance(root.get(k), int) or isinstance(root.get(k), bool):
            raise DataError(f"outlines: {k} is not an integer")
    groups = {k: root.get(k) for k in ("countries", "continents", "subdivisions")}
    if not all(isinstance(v, dict) for v in groups.values()):
        raise DataError("outlines: countries, continents and subdivisions must be objects")
    rows = []
    for code, shape in groups["countries"].items():
        rows.append(("country", code, "") + _shape_row(f"country {code}", shape))
    for name, shape in groups["continents"].items():
        rows.append(("continent", "", name) + _shape_row(f"continent {name}", shape))
    for code, regions in groups["subdivisions"].items():
        if not isinstance(regions, dict):
            raise DataError(f"outlines: subdivisions of {code} is not an object")
        for name, shape in regions.items():
            rows.append(("subdivision", code, name) + _shape_row(f"{code} {name}", shape))
    rows.sort(key=lambda r: r[:3])
    return rows, {"outlines_version": str(root["version"]), "outlines_quant": str(root["quant"])}


# ---------------------------------------------------------------- build

# meta key -> which input file it fingerprints (content SHA-256 of the file as it was built in; catalog_io compares it instead of mtimes).
SOURCE_HASH_KEYS = ("catalog_sha256", "details_sha256", "geo_sha256", "stories_sha256", "outlines_sha256")


def file_sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def _source_hashes(catalog_path, details_path, geo_path, stories_path, outlines_path):
    return dict(zip(SOURCE_HASH_KEYS, (file_sha256(p) for p in (catalog_path, details_path, geo_path, stories_path, outlines_path))))


def build(catalog_path, details_path, out_path, geo_path=DEFAULT_GEO, stories_path=DEFAULT_STORIES, outlines_path=DEFAULT_OUTLINES):
    with open(catalog_path, encoding="utf-8") as f:
        cat = json.load(f)
    # Validate the three data files first: a bad one fails the build before anything is written (DataError).
    geo = geo_rows(geo_path)
    stories = story_rows(stories_path)
    outlines, outline_meta = outline_rows(outlines_path)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    for suffix in ("", "-journal", "-wal", "-shm"):
        if os.path.exists(out_path + suffix):
            os.remove(out_path + suffix)
    conn = sqlite3.connect(out_path, isolation_level=None)
    conn.execute(f"PRAGMA page_size={PAGE_SIZE}")
    conn.execute("PRAGMA journal_mode=OFF")
    conn.execute("BEGIN")
    # executescript() would commit, so run the statements one by one inside the transaction.
    for stmt in filter(None, (s.strip() for s in SCHEMA_SQL.split(";\n"))):
        conn.execute(stmt)
    meta = {
        "schema": str(SCHEMA_VERSION),
        "built": cat["generatedAt"],
        "counts": _json(cat["counts"]),
        "places": str(len(cat["places"])),
        **outline_meta,
        **_source_hashes(catalog_path, details_path, geo_path, stories_path, outlines_path),
    }
    conn.executemany("INSERT INTO meta VALUES(?,?)", sorted(meta.items()))
    _insert_places(conn, cat["places"])
    conn.executemany(
        "INSERT INTO countries VALUES(?,?,?,?)",
        [(c["countryCode"], c["name"], c["regionalLabel"], int(c["hasNationalParks"])) for c in cat["countries"]])
    conn.executemany("INSERT INTO aliases VALUES(?,?)", sorted(cat["aliases"].items()))
    src = sqlite3.connect(f"file:{details_path}?mode=ro", uri=True)
    conn.executemany("INSERT INTO details VALUES(?,?)", src.execute("SELECT id, json FROM details ORDER BY id"))
    src.close()
    conn.executemany("INSERT INTO geo VALUES(?,?)", geo)
    conn.executemany("INSERT INTO stories VALUES(?,?,?,?,?,?)", stories)
    conn.executemany("INSERT INTO outlines VALUES(?,?,?,?,?,?,?)", outlines)
    refresh_rps_featured(conn)
    conn.execute("COMMIT")
    conn.execute("VACUUM")
    conn.close()


# ---------------------------------------------------------------- verify

def _canon(obj):
    """Type-strict canonical form (1 and 1.0 differ), key order ignored."""
    return json.dumps(obj, ensure_ascii=False, sort_keys=True)


def verify(catalog_path, details_path, db_path, geo_path=DEFAULT_GEO, stories_path=DEFAULT_STORIES, outlines_path=DEFAULT_OUTLINES):
    """Return a list of difference messages (empty = identical)."""
    errs = []
    with open(catalog_path, encoding="utf-8") as f:
        cat = json.load(f)
    conn = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)

    ic = conn.execute("PRAGMA integrity_check").fetchall()
    if ic != [("ok",)]:
        errs.append(f"integrity_check: {ic}")
    meta = dict(conn.execute("SELECT key, value FROM meta"))
    if meta.get("schema") != str(SCHEMA_VERSION):
        errs.append(f"meta.schema = {meta.get('schema')!r}")
    if meta.get("built") != cat["generatedAt"]:
        errs.append(f"meta.built = {meta.get('built')!r}, catalog generatedAt {cat['generatedAt']!r}")
    if json.loads(meta.get("counts", "null")) != cat["counts"]:
        errs.append("meta.counts differ from catalog counts")

    for k, v in _source_hashes(catalog_path, details_path, geo_path, stories_path, outlines_path).items():
        if meta.get(k) != v:
            errs.append(f"meta.{k} = {meta.get(k)!r}, the input file has {v!r}")

    # Places: same ids in the same order, every field equal.
    want, got = cat["places"], _read_places(conn)
    if [p["id"] for p in want] != [p["id"] for p in got]:
        errs.append("place ids / order differ")
    for w, g in zip(want, got):
        if w["id"] == g["id"] and _canon(w) != _canon(g):
            diff = sorted(k for k in set(w) | set(g) if _canon(w.get(k)) != _canon(g.get(k)) or (k in w) != (k in g))
            errs.append(f"place {w['id']}: fields differ {diff}")
            if len(errs) > 50:
                break
    bad_fold = [p["id"] for p, (n,) in zip(want, conn.execute("SELECT name_fold FROM places ORDER BY ord"))
                if n != fold(p["name"])]
    if bad_fold:
        errs.append(f"name_fold wrong for {len(bad_fold)} places, first {bad_fold[:5]}")
    bad_primary = conn.execute(
        "SELECT count(*) FROM places p LEFT JOIN place_country c ON c.place_id = p.id AND c.ord = 0 "
        "WHERE p.country IS NOT c.country").fetchone()[0]
    if bad_primary:
        errs.append(f"{bad_primary} places whose primary country differs from countryCodes[0]")

    # Countries and aliases.
    want_c = [(c["countryCode"], c["name"], c["regionalLabel"], int(c["hasNationalParks"])) for c in cat["countries"]]
    if want_c != list(conn.execute("SELECT * FROM countries ORDER BY code")):
        errs.append("countries differ")
    if cat["aliases"] != dict(conn.execute("SELECT dropped_id, kept_id FROM aliases")):
        errs.append("aliases differ")

    # Details: byte-identical json (compare as bytes, not as parsed text).
    src = sqlite3.connect(f"file:{details_path}?mode=ro", uri=True)
    want_d = {i: bytes(j, "utf-8") if isinstance(j, str) else j for i, j in src.execute("SELECT id, json FROM details")}
    got_d = {i: bytes(j, "utf-8") if isinstance(j, str) else j for i, j in conn.execute("SELECT place_id, json FROM details")}
    src.close()
    if want_d.keys() != got_d.keys():
        errs.append(f"details ids differ: missing {sorted(want_d.keys() - got_d.keys())[:5]}, "
                    f"extra {sorted(got_d.keys() - want_d.keys())[:5]}")
    bad = [i for i in want_d if i in got_d and want_d[i] != got_d[i]]
    if bad:
        errs.append(f"details json differs for {len(bad)} ids, first {bad[:5]}")
    # Retired places carry no details record; every non-retired place that has one is in the table (expected count derived from the files).
    retired_ids = {p["id"] for p in want if p.get("retired")}
    live_ids = {p["id"] for p in want} - retired_ids
    with_record = len(live_ids & want_d.keys())
    retired_with_record = sorted(retired_ids & got_d.keys())
    if retired_with_record:
        errs.append(f"{len(retired_with_record)} retired places have a details record, first {retired_with_record[:5]}")
    if len(got_d) != with_record:
        errs.append(f"details count {len(got_d)} (expected {with_record}: non-retired places with a record in details.sqlite)")

    # geo, stories, outlines: the rows are exactly the three JSON files (and nothing the readers would skip).
    # Expected counts come from the files themselves, so a legitimate data edit needs no code edit.
    try:
        outline_want, outline_want_meta = outline_rows(outlines_path)
        story_want = story_rows(stories_path)
        for name, want_rows, sql in (
                ("geo", geo_rows(geo_path), "SELECT place_id, geometry FROM geo ORDER BY place_id"),
                ("stories", story_want, "SELECT place_id, ord, title, author, url, lang FROM stories ORDER BY place_id, ord"),
                ("outlines", outline_want, "SELECT kind, country, name, ar, p, tiny, c FROM outlines ORDER BY kind, country, name")):
            got_rows = [tuple(r) for r in conn.execute(sql)]
            if len(got_rows) != len(want_rows):
                errs.append(f"{name} count {len(got_rows)} (the file has {len(want_rows)})")
            if got_rows != want_rows:
                errs.append(f"{name} rows differ from the JSON file")
        for k, v in outline_want_meta.items():
            if meta.get(k) != v:
                errs.append(f"meta.{k} = {meta.get(k)!r}, outlines.json has {v!r}")
        want_kinds = {}
        for r in outline_want:
            want_kinds[r[0]] = want_kinds.get(r[0], 0) + 1
        by_kind = dict(conn.execute("SELECT kind, count(*) FROM outlines GROUP BY kind"))
        if by_kind != want_kinds:
            errs.append(f"outlines per kind {by_kind} (the file has {want_kinds})")
        n_story_places = conn.execute("SELECT count(DISTINCT place_id) FROM stories").fetchone()[0]
        if n_story_places != len({r[0] for r in story_want}):
            errs.append(f"stories cover {n_story_places} places (the file covers {len({r[0] for r in story_want})})")
    except (DataError, sqlite3.Error) as e:
        errs.append(f"geo / stories / outlines: {e}")

    # Counts of the catalog tables against the catalog file.
    n = {t: conn.execute(f"SELECT count(*) FROM {t}").fetchone()[0] for t in ("places", "countries", "aliases")}
    for t, expect in (("places", len(cat["places"])), ("countries", len(cat["countries"])), ("aliases", len(cat["aliases"]))):
        if n[t] != expect:
            errs.append(f"{t} count {n[t]} (catalog.json has {expect})")
    # rps_featured is derived: exactly the places whose best rps score reaches the threshold (independent query, not the build's UPDATE).
    best = dict(conn.execute("SELECT place_id, MAX(score) FROM rps GROUP BY place_id"))
    bad_flag = [i for i, f in conn.execute("SELECT id, rps_featured FROM places")
                if f not in (0, 1) or (f == 1) != (best.get(i, -1.0) >= RPS_PROGRESS_THRESHOLD)]
    if bad_flag:
        errs.append(f"rps_featured disagrees with the best rps score >= {RPS_PROGRESS_THRESHOLD} for {len(bad_flag)} places, first {bad_flag[:5]}")
    # rps accepts any count (Scripts/rps_import.py fills it) but every row must be well-formed.
    bad_ref = conn.execute(
        "SELECT count(*) FROM rps r LEFT JOIN places p ON p.id = r.place_id WHERE p.id IS NULL").fetchone()[0]
    if bad_ref:
        errs.append(f"{bad_ref} rps rows reference a missing place")
    bad_scope = conn.execute(
        "SELECT count(*) FROM rps WHERE scope NOT IN (0,1,2,3) "
        "OR (scope IN (0,2) AND country != '') OR (scope IN (0,1) AND grp != '') "
        "OR (scope IN (1,3) AND country = '') OR (scope IN (2,3) AND grp = '')").fetchone()[0]
    if bad_scope:
        errs.append(f"{bad_scope} rps rows with an invalid scope or key combination")
    conn.close()
    return errs


# ---------------------------------------------------------------- export

def export(db_path, out_path):
    """Deterministic text export for review diffs: meta, countries, aliases, then one line per place by id."""
    conn = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    places = sorted(_read_places(conn), key=lambda p: p["id"])
    order = dict(conn.execute("SELECT id, ord FROM places"))
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        def line(kind, obj):
            f.write(_json({"t": kind, **obj} if isinstance(obj, dict) else {"t": kind, "v": obj}) + "\n")
        line("meta", dict(conn.execute("SELECT key, value FROM meta")))
        for r in conn.execute("SELECT code, name, regional_label, has_national_parks FROM countries ORDER BY code"):
            line("country", {"code": r[0], "name": r[1], "regionalLabel": r[2], "hasNationalParks": bool(r[3])})
        for r in conn.execute("SELECT dropped_id, kept_id FROM aliases ORDER BY dropped_id"):
            line("alias", {"dropped": r[0], "kept": r[1]})
        for p in places:
            line("place", {"ord": order[p["id"]], **p})
    conn.close()


# ---------------------------------------------------------------- cli

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build", help="build the database from catalog.json + details.sqlite")
    b.add_argument("--catalog", default=DEFAULT_CATALOG)
    b.add_argument("--details", default=DEFAULT_DETAILS)
    b.add_argument("--out", default=DEFAULT_DB)
    v = sub.add_parser("verify", help="compare the database with catalog.json + details.sqlite")
    v.add_argument("--catalog", default=DEFAULT_CATALOG)
    v.add_argument("--details", default=DEFAULT_DETAILS)
    v.add_argument("--db", default=DEFAULT_DB)
    for sp in (b, v):
        sp.add_argument("--geo", default=DEFAULT_GEO)
        sp.add_argument("--stories", default=DEFAULT_STORIES)
        sp.add_argument("--outlines", default=DEFAULT_OUTLINES)
    e = sub.add_parser("export", help="deterministic text export for review diffs")
    e.add_argument("--db", default=DEFAULT_DB)
    e.add_argument("out", nargs="?", default=DEFAULT_EXPORT)
    a = ap.parse_args(argv)

    if a.cmd == "build":
        try:
            build(a.catalog, a.details, a.out, a.geo, a.stories, a.outlines)
        except DataError as err:
            print(f"build FAILED: {err}")
            return 1
        print(f"built {a.out} ({os.path.getsize(a.out):,} bytes)")
    elif a.cmd == "verify":
        errs = verify(a.catalog, a.details, a.db, a.geo, a.stories, a.outlines)
        if errs:
            print(f"verify FAILED, {len(errs)} difference(s):")
            for m in errs:
                print("  -", m)
            return 1
        print("verify OK: database equals catalog.json + details.sqlite + geo.json + stories.json + outlines.json")
    else:
        export(a.db, a.out)
        print(f"exported to {a.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
