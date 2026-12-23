#!/usr/bin/env python3
"""Roampass catalog database (schema 2): build, verify, export.

Stage 1 of support/sqlite-migration-plan.md. Builds ONE SQLite file from
Roampass/Resources/catalog.json + Roampass/Resources/details.sqlite and proves that
reading it back gives exactly the same data. Stdlib only. Nothing here touches the
bundled files; the default output is Scripts/build/roampass.sqlite.

    python3 Scripts/catalog_db.py build  [--catalog F] [--details F] [--out F]
    python3 Scripts/catalog_db.py verify [--catalog F] [--details F] [--db F]
    python3 Scripts/catalog_db.py export [--db F] [--out F]

Module helpers for the later script migration: load_places(db) / save_places(db, places).
"""
import argparse
import json
import os
import sqlite3
import sys
import unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "Roampass", "Resources")
DEFAULT_CATALOG = os.path.join(RES, "catalog.json")
DEFAULT_DETAILS = os.path.join(RES, "details.sqlite")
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
    ("feat", "feat", "b"), ("ai_featured", "ai_featured", "b"), ("ai_rating", "ai_rating", "r"),
    ("ai_confidence", "ai_confidence", "r"), ("ai_review", "ai_review", "b"), ("retired", "retired", "b"),
    ("umbrella", "umbrella", "b"), ("countryOnly", "country_only", "b"),
]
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
  feat INTEGER, ai_featured INTEGER, ai_rating REAL, ai_confidence REAL, ai_review INTEGER,
  retired INTEGER, umbrella INTEGER, country_only INTEGER,
  extra TEXT                       -- JSON object with the rare keys (regions, regionCountries, films, filmYears, ai)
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
        conn.execute("INSERT OR REPLACE INTO meta VALUES('places', ?)", (str(len(places)),))
        conn.execute("COMMIT")
    except BaseException:
        conn.execute("ROLLBACK")
        raise
    finally:
        conn.close()


# ---------------------------------------------------------------- build

def build(catalog_path, details_path, out_path):
    with open(catalog_path, encoding="utf-8") as f:
        cat = json.load(f)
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
    conn.execute("COMMIT")
    conn.execute("VACUUM")
    conn.close()


# ---------------------------------------------------------------- verify

def _canon(obj):
    """Type-strict canonical form (1 and 1.0 differ), key order ignored."""
    return json.dumps(obj, ensure_ascii=False, sort_keys=True)


def verify(catalog_path, details_path, db_path):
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

    # Expected counts from the task.
    n = {t: conn.execute(f"SELECT count(*) FROM {t}").fetchone()[0]
         for t in ("places", "countries", "aliases", "details", "rps")}
    for t, expect in (("places", 22634), ("countries", 216), ("aliases", 59), ("details", 22513)):
        if n[t] != expect:
            errs.append(f"{t} count {n[t]} (expected {expect})")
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
    e = sub.add_parser("export", help="deterministic text export for review diffs")
    e.add_argument("--db", default=DEFAULT_DB)
    e.add_argument("out", nargs="?", default=DEFAULT_EXPORT)
    a = ap.parse_args(argv)

    if a.cmd == "build":
        build(a.catalog, a.details, a.out)
        print(f"built {a.out} ({os.path.getsize(a.out):,} bytes)")
    elif a.cmd == "verify":
        errs = verify(a.catalog, a.details, a.db)
        if errs:
            print(f"verify FAILED, {len(errs)} difference(s):")
            for m in errs:
                print("  -", m)
            return 1
        print("verify OK: database equals catalog.json + details.sqlite")
    else:
        export(a.db, a.out)
        print(f"exported to {a.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
