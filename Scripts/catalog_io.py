"""One access layer for the catalog in the pipeline scripts (stage 5 of support/sqlite-migration-plan.md). Stdlib only, no network.

The single database `Roampass/Resources/roampass.sqlite` is what the app reads, and what READ-only scripts read through here.
`Scripts/data/catalog.json` stays on disk as the build input of the database (`python3 Scripts/build_app_db.py` is the one
command that makes the database), so scripts that WRITE the catalog keep their read-modify-write on that file and finish through
`save_catalog`, which writes it in the exact byte format the builder always used and then refreshes the database. Nothing is
rewritten when the bytes do not change, so a script run twice gives byte-identical files and the same database.

    load_catalog(path=None)   {"generatedAt", "counts", "aliases", "places", "countries"} like catalog.json.
                              path None: the database; a *.json path: that file; a *.sqlite path: that database.
    load_places(path=None)    the `places` list, same dict shape as catalog.json (key ORDER inside a place may differ).
    load_build_input(path=None)  catalog.json as written by the writers (key order kept), the input of a writer script.
    serialize(cat)            catalog.json bytes (compact separators, raw UTF-8, trailing newline).
    save_catalog(cat, path=None, refresh=True)   write the bytes atomically; refresh the database when the default file changed.
    refresh_db()              run Scripts/build_app_db.py (the one command that makes roampass.sqlite); prints a one-line notice.
    refresh_after(what, changed=True)   the end of every script that writes geo.json, stories.json, outlines.json or details.sqlite.
"""
import json
import os
import sqlite3
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, "Scripts", "data")   # build inputs (catalog.json, details.sqlite, geo/outlines/stories.json)
RES = os.path.join(ROOT, "Roampass", "Resources")   # only roampass.sqlite lives here
DEFAULT_JSON = os.path.join(DATA, "catalog.json")
DEFAULT_DB = os.path.join(RES, "roampass.sqlite")

if HERE not in sys.path:
    sys.path.insert(0, HERE)
import catalog_db  # noqa: E402


def _is_db(path):
    return str(path).endswith((".sqlite", ".db"))


def _db_catalog(db_path):
    conn = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    try:
        meta = dict(conn.execute("SELECT key, value FROM meta"))
        places = catalog_db._read_places(conn)
        countries = [{"countryCode": r[0], "name": r[1], "regionalLabel": r[2], "hasNationalParks": bool(r[3])}
                     for r in conn.execute("SELECT code, name, regional_label, has_national_parks FROM countries ORDER BY code")]
        aliases = dict(conn.execute("SELECT dropped_id, kept_id FROM aliases ORDER BY dropped_id"))
    finally:
        conn.close()
    return {"generatedAt": meta["built"], "counts": json.loads(meta["counts"]), "aliases": aliases,
            "places": places, "countries": countries}


_INPUTS = (("catalog.json", DEFAULT_JSON, "catalog_sha256"),
           ("geo.json", os.path.join(DATA, "geo.json"), "geo_sha256"),
           ("stories.json", os.path.join(DATA, "stories.json"), "stories_sha256"),
           ("outlines.json", os.path.join(DATA, "outlines.json"), "outlines_sha256"),
           ("details.sqlite", os.path.join(DATA, "details.sqlite"), "details_sha256"))
_stale_warned = False


def _stale_inputs(db_path):
    """Names of the build inputs that differ from the database. A file whose mtime is not newer than the database is fine; a newer one
    is stale only when its content hash differs from the `*_sha256` meta row (a git checkout touches mtimes, not content); a database
    without that row falls back to the mtime."""
    db_time = os.path.getmtime(db_path)
    newer = [(n, p, k) for n, p, k in _INPUTS if os.path.exists(p) and os.path.getmtime(p) > db_time + 1]
    if not newer:
        return []
    try:
        conn = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
        try:
            meta = dict(conn.execute("SELECT key, value FROM meta"))
        finally:
            conn.close()
    except sqlite3.Error:
        meta = {}
    return [n for n, p, k in newer if k not in meta or meta[k] != catalog_db.file_sha256(p)]


def _warn_stale(db_path):
    global _stale_warned
    if _stale_warned:
        return
    _stale_warned = True
    stale = _stale_inputs(db_path)
    if stale:
        print(f"warning: {', '.join(stale)} newer than roampass.sqlite; run Scripts/build_app_db.py", file=sys.stderr)


def load_catalog(path=None):
    """The whole catalog, same top-level structure as catalog.json (a dict with places, countries, aliases, counts, generatedAt)."""
    path = str(path) if path else DEFAULT_DB
    if _is_db(path):
        if os.path.realpath(path) == os.path.realpath(DEFAULT_DB) and os.path.exists(path):
            _warn_stale(path)
        return _db_catalog(path)
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def load_catalog_in(root):
    """Catalog of a project tree `root` (a --root override): its roampass.sqlite when present, else its catalog.json."""
    db = os.path.join(root, "Roampass", "Resources", "roampass.sqlite")
    return load_catalog(db if os.path.exists(db) else os.path.join(root, "Scripts", "data", "catalog.json"))


def load_places(path=None):
    return load_catalog(path)["places"]


def load_build_input(path=None):
    """catalog.json itself (the input of the database build); writers read this so their output bytes stay exactly as before."""
    with open(path or DEFAULT_JSON, encoding="utf-8") as f:
        return json.load(f)


def serialize(cat):
    return (json.dumps(cat, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8")


def refresh_db():
    """Rebuild roampass.sqlite from catalog.json. A failed build leaves the old database untouched and only warns (the writer's own
    result, catalog.json, is already on disk and its exit status must not change)."""
    import build_app_db
    try:
        rc = build_app_db.main([])
    except Exception as e:  # a writer's own result is already on disk; a refresh problem only warns
        print(f"warning: build_app_db.py raised {e!r}", file=sys.stderr)
        rc = 1
    if rc:
        print("warning: build_app_db.py failed; roampass.sqlite is NOT in sync with its inputs, fix and re-run it", file=sys.stderr)
    else:
        print("roampass.sqlite rebuilt from the updated inputs (Scripts/build_app_db.py)")
    return rc == 0


def refresh_after(what, changed=True):
    """Finish a writer of `what` (geo.json, stories.json, outlines.json, details.sqlite): rebuild the database when the file changed."""
    if not changed:
        return False
    print(f"{what} changed; rebuilding roampass.sqlite")
    return refresh_db()


def save_catalog(cat, path=None, refresh=True):
    """Write catalog.json bytes (atomic, mode kept). Returns True when the file changed. A changed default file refreshes the database."""
    path = str(path) if path else DEFAULT_JSON
    data = serialize(cat)
    if os.path.exists(path):
        with open(path, "rb") as f:
            if f.read() == data:
                return False
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".catalog.", suffix=".tmp")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(data)
        if os.path.exists(path):
            os.chmod(tmp, os.stat(path).st_mode & 0o777)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.remove(tmp)
        raise
    if refresh and os.path.realpath(path) == os.path.realpath(DEFAULT_JSON):
        refresh_db()
    return True
