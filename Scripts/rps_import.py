#!/usr/bin/env python3
"""Import contextual ratings (RPS) into the `rps` table of a roampass.sqlite database. Stdlib only.

    python3 Scripts/rps_import.py import --db F [--input J] [--out F | --in-place] [--drop-invalid]
    python3 Scripts/rps_import.py verify --db F [--input J] [--drop-invalid]

Input JSON: place id -> {"rps": n|null, "rps_country": {CC: n|null}, "rps_interest": {group: n|null},
"rps_country_interest": {CC: {group: n|null}}}. null or absent = unknown = NO row (never 0).
Scopes: 0 global (country '', grp ''), 1 country, 2 group, 3 country + group.
`import` copies the database to --out (default Scripts/build/roampass-rps.sqlite) and imports there; the source is
never written unless --in-place is given. Exit code 1 on any ERROR class (nothing is imported then).

--drop-invalid (import and verify): after a catalog correction an older ratings file can hold paths the place no longer has. With the
flag exactly those rows are dropped and listed by place and path: a country key the place no longer lists, a group the place can no
longer have (base group or interest), and every row of a retired place. Every other row is imported unchanged; no score is moved to
another path and nothing is written as 0. Every other ERROR class (unknown id, bad score, malformed container, unknown group name)
still stops the import. Without the flag any such row is an ERROR, as before.
"""
import argparse
import hashlib
import json
import math
import os
import shutil
import sqlite3
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import catalog_db  # noqa: E402  (refresh_rps_featured: the featured flag is recomputed with every ratings import)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_DB = os.path.join(ROOT, "Scripts", "build", "roampass.sqlite")
DEFAULT_OUT = os.path.join(ROOT, "Scripts", "build", "roampass-rps.sqlite")
DEFAULT_INPUT = os.path.join(ROOT, "support", "rps-v2", "full-20261222", "deliver", "normalized-preview.json")

# Raw values of PlaceGroup in Roampass/Core/Place.swift.
BASE_GROUPS = {"nationalParks", "stateAndRegionalParks", "natureReserves", "historicSites", "landmarks"}
INTEREST_GROUPS = {"lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities", "beaches",
                   "skiResorts", "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums",
                   "lakes", "waterfalls", "unesco", "filmLocations", "regionalCities"}
ALL_GROUPS = BASE_GROUPS | INTEREST_GROUPS
HISTORIC_SUBTYPES = {"historic_town", "archaeological_site", "historical_park", "historical_monument", "castle", "temple", "mosque", "cathedral", "basilica", "gate"}
SCOPE_NAMES = {0: "global", 1: "country", 2: "group", 3: "country+group"}


def base_group(kind, subtype, no_landmarks=False):
    """Mirror of Place.kindCategory in Place.swift; None when the place has no base group. `no_landmarks` is the catalog key
    `noLandmarks` (Scripts/landmarks_exclusions.json): it removes the computed category only when that is landmarks."""
    if kind == "landmark" and subtype in ("city", "capital", "airport"):
        return None
    if kind == "national":
        return "nationalParks"
    if kind == "regional":
        return "stateAndRegionalParks"
    if kind == "protected":
        return "natureReserves"
    if subtype in HISTORIC_SUBTYPES:
        return "historicSites"
    return None if no_landmarks else "landmarks"


def file_version(path):
    with open(path, "rb") as f:
        digest = hashlib.sha256(f.read()).hexdigest()[:12]
    return f"{os.path.basename(path)}:{digest}"


def _bad_score(v):
    """Reason string when v is not a valid score (null is handled by the caller), else None."""
    if isinstance(v, bool) or not isinstance(v, (int, float)):
        return "not a number"
    if isinstance(v, float) and not math.isfinite(v):
        return "NaN or infinite"
    if v < 0 or v > 10:
        return "outside 0..10"
    if abs(v * 100 - round(v * 100)) > 1e-6:
        return "more than 2 decimals"
    return None


def iter_keys(entry):
    """Yield (scope, country, grp, value, raw_path) for every key of one input entry; malformed containers yield
    a (None, ..., value, path) item so the validator can report them."""
    yield 0, "", "", entry.get("rps"), "rps"
    for name, scope in (("rps_country", 1), ("rps_interest", 2)):
        m = entry.get(name)
        if m is None:
            continue
        if not isinstance(m, dict):
            yield None, "", "", m, name
            continue
        for k, v in m.items():
            yield scope, (k if scope == 1 else ""), (k if scope == 2 else ""), v, f"{name}.{k}"
    m = entry.get("rps_country_interest")
    if m is not None:
        if not isinstance(m, dict):
            yield None, "", "", m, "rps_country_interest"
            return
        for cc, inner in m.items():
            if not isinstance(inner, dict):
                yield None, "", "", inner, f"rps_country_interest.{cc}"
                continue
            for g, v in inner.items():
                yield 3, cc, g, v, f"rps_country_interest.{cc}.{g}"


class Findings:
    def __init__(self):
        self.classes = {}  # (level, name) -> list of examples

    def add(self, level, name, example):
        self.classes.setdefault((level, name), []).append(example)

    def has_errors(self):
        return any(level == "ERROR" for level, _ in self.classes)

    def report(self):
        if not self.classes:
            print("validation: no findings")
        for (level, name), ex in sorted(self.classes.items()):
            print(f"{level} {name}: {len(ex)}; examples: {ex[:5]}")


def load_db_facts(conn):
    """Everything validation needs from the database."""
    places = {}
    for pid, kind, subtype, retired, extra in conn.execute("SELECT id, kind, subtype, retired, extra FROM places"):
        places[pid] = {"kind": kind, "subtype": subtype, "retired": bool(retired), "countries": set(), "groups": set()}
        bg = base_group(kind, subtype, bool(extra) and json.loads(extra).get("noLandmarks", False))
        if bg:
            places[pid]["groups"].add(bg)
    for pid, c in conn.execute("SELECT place_id, country FROM place_country"):
        places[pid]["countries"].add(c)
    for pid, i in conn.execute("SELECT place_id, interest FROM place_interest"):
        places[pid]["groups"].add(i)
    aliases = dict(conn.execute("SELECT dropped_id, kept_id FROM aliases"))
    return places, aliases


def resolve(data, places, aliases, findings, drop_invalid=False, dropped=None):
    """Resolve aliases and validate. Returns (rows, null_counts, scored_places): rows is a dict
    (scope, country, grp, place_id) -> score of the valid keys only. With `drop_invalid` the rows whose country / group is no longer valid
    for the place (and every row of a retired place) are left out and appended to the list `dropped` as (place_id, path, reason)."""
    rows, null_counts, scored = {}, {s: 0 for s in SCOPE_NAMES}, set()
    if dropped is None:
        dropped = []
    zero_rated = []
    kept_ids = {}  # kept id -> input id it came from
    for pid in data:
        if pid in places:
            kept_ids[pid] = pid
    for pid in data:
        if pid in places:
            continue
        target = aliases.get(pid)
        if target is None or target not in places:
            findings.add("ERROR", "id not in places and not a known alias", pid)
            continue
        if target in data:
            findings.add("WARN", "alias id and its target both present (target kept)", f"{pid} -> {target}")
            continue
        kept_ids[target] = pid
    for pid, src in kept_ids.items():
        entry, info, rated = data[src], places[pid], 0
        if not isinstance(entry, dict):
            findings.add("ERROR", "entry is not an object", src)
            continue
        if info["retired"] and not drop_invalid:
            findings.add("WARN", "retired place present", pid)
        for scope, cc, grp, v, path in iter_keys(entry):
            where = f"{src}:{path}"
            if scope is None:
                findings.add("ERROR", "malformed container", where)
                continue
            if v is None:
                null_counts[scope] += 1
                continue
            ok = True
            why = _bad_score(v)
            if why:
                findings.add("ERROR", f"score {why}", f"{where}={v!r}")
                ok = False
            stale = []   # reasons the key is no longer valid for the place (dropped with --drop-invalid, else ERROR)
            if drop_invalid and info["retired"]:
                stale.append("retired place")
            if scope in (1, 3) and cc not in info["countries"]:
                stale.append("country key not in the place's country_codes")
            if scope in (2, 3):
                if grp not in ALL_GROUPS:
                    findings.add("ERROR", "group key is not a PlaceGroup", where)
                    ok = False
                elif grp not in info["groups"]:
                    stale.append("group the place cannot have")
            if stale and ok and drop_invalid:
                dropped.append((pid, path, "; ".join(stale)))
                continue
            for reason in stale:
                findings.add("ERROR", reason, where)
                ok = False
            if ok:
                rows[(scope, cc, grp, pid)] = float(v)
                rated += 1
        if rated == 0:
            if not (drop_invalid and info["retired"]):
                zero_rated.append(pid)
        else:
            scored.add(pid)
    for pid in zero_rated:
        findings.add("WARN", "place with zero rated keys", pid)
    for pid, info in places.items():
        if not info["retired"] and pid not in kept_ids:
            findings.add("WARN", "active place missing from the input", pid)
    return rows, null_counts, scored


def load_input(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def analyse(db_path, input_path, drop_invalid=False):
    conn = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    try:
        places, aliases = load_db_facts(conn)
    finally:
        conn.close()
    findings = Findings()
    dropped = []
    rows, nulls, scored = resolve(load_input(input_path), places, aliases, findings, drop_invalid, dropped)
    return rows, nulls, scored, findings, dropped


def cmd_import(a):
    rows, nulls, scored, findings, dropped = analyse(a.db, a.input, a.drop_invalid)
    print_stats(rows, nulls, scored, findings)
    print_dropped(dropped)
    if findings.has_errors():
        print("ERROR classes found: nothing imported")
        return 1
    target = a.db
    if not a.in_place:
        target = a.out
        if os.path.abspath(target) == os.path.abspath(a.db):
            print("--out equals --db; pass --in-place to import in place")
            return 1
        os.makedirs(os.path.dirname(os.path.abspath(target)), exist_ok=True)
        for suffix in ("", "-journal", "-wal", "-shm"):
            if os.path.exists(target + suffix):
                os.remove(target + suffix)
        shutil.copyfile(a.db, target)
    conn = sqlite3.connect(target, isolation_level=None)
    try:
        conn.execute("BEGIN")
        conn.execute("DELETE FROM rps")
        conn.executemany("INSERT INTO rps(scope, country, grp, place_id, score) VALUES(?,?,?,?,?)",
                         ((s, c, g, p, v) for (s, c, g, p), v in rows.items()))
        catalog_db.refresh_rps_featured(conn)   # the featured flag follows the ratings, always
        conn.execute("INSERT OR REPLACE INTO meta VALUES('ratings_version', ?)", (file_version(a.input),))
        conn.execute("INSERT OR REPLACE INTO meta VALUES('ratings_count', ?)", (str(len(rows)),))
        conn.execute("COMMIT")
        conn.execute("VACUUM")
    except BaseException:
        if conn.in_transaction:
            conn.execute("ROLLBACK")
        raise
    finally:
        conn.close()
    print(f"imported {len(rows):,} rows into {target} ({os.path.getsize(target):,} bytes)")
    return 0


def print_stats(rows, nulls, scored, findings):
    per = {s: 0 for s in SCOPE_NAMES}
    for (s, _, _, _) in rows:
        per[s] += 1
    for s, n in SCOPE_NAMES.items():
        print(f"scope {s} ({n}): {per[s]:,} rows, {nulls[s]:,} null in input")
    print(f"places with at least one score: {len(scored):,}")
    findings.report()


def print_dropped(dropped):
    """The rows --drop-invalid left out, by place and path (sorted, so the report is deterministic)."""
    if not dropped:
        return
    by_place = {}
    for pid, path, why in dropped:
        by_place.setdefault(pid, []).append((path, why))
    print(f"dropped {len(dropped)} rows of {len(by_place)} places (--drop-invalid; nothing is copied to another path):")
    for pid in sorted(by_place):
        for path, why in sorted(by_place[pid]):
            print(f"  dropped {pid} {path}: {why}")


def cmd_verify(a):
    rows, _, _, findings, dropped = analyse(a.db, a.input, a.drop_invalid)
    findings.classes = {k: v for k, v in findings.classes.items() if k[0] == "ERROR"}
    errs = []
    if findings.has_errors():
        errs.append("input has ERROR classes (see below)")
    conn = sqlite3.connect(f"file:{a.db}?mode=ro", uri=True)
    got = {(s, c, g, p): v for s, c, g, p, v in conn.execute("SELECT scope, country, grp, place_id, score FROM rps")}
    n = conn.execute("SELECT count(*) FROM rps").fetchone()[0]
    meta = dict(conn.execute("SELECT key, value FROM meta"))
    conn.close()
    if n != len(got):
        errs.append("duplicate keys in the table")
    missing = sorted(rows.keys() - got.keys())
    extra = sorted(got.keys() - rows.keys())
    wrong = [k for k in rows if k in got and abs(rows[k] - got[k]) > 1e-9]
    for name, lst in (("missing rows", missing), ("unexpected rows", extra), ("different scores", wrong)):
        if lst:
            errs.append(f"{name}: {len(lst)}, first {lst[:5]}")
    if meta.get("ratings_count") != str(len(rows)):
        errs.append(f"meta.ratings_count {meta.get('ratings_count')!r}, expected {len(rows)}")
    if meta.get("ratings_version") != file_version(a.input):
        errs.append(f"meta.ratings_version {meta.get('ratings_version')!r}, expected {file_version(a.input)!r}")
    if errs:
        findings.report()
        print("verify FAILED:")
        for e in errs:
            print("  -", e)
        return 1
    extra = f" ({len(dropped)} invalid rows dropped by --drop-invalid)" if dropped else ""
    print(f"verify OK: {len(rows):,} rows match {os.path.basename(a.input)} row for row{extra}")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    i = sub.add_parser("import", help="import the ratings into a copy of the database")
    i.add_argument("--db", default=DEFAULT_DB)
    i.add_argument("--input", default=DEFAULT_INPUT)
    i.add_argument("--out", default=DEFAULT_OUT)
    i.add_argument("--in-place", action="store_true", help="write into --db itself (otherwise a copy is made)")
    i.add_argument("--drop-invalid", action="store_true", help="drop rows whose country / group the place no longer has (and rows of retired places)")
    v = sub.add_parser("verify", help="check the table against the input, row for row")
    v.add_argument("--db", default=DEFAULT_OUT)
    v.add_argument("--input", default=DEFAULT_INPUT)
    v.add_argument("--drop-invalid", action="store_true", help="expect the rows --drop-invalid leaves out")
    a = ap.parse_args(argv)
    return cmd_import(a) if a.cmd == "import" else cmd_verify(a)


if __name__ == "__main__":
    code = main()
    sys.exit(code)
