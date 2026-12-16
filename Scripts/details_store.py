"""The details store: Roampass/Resources/details.sqlite is the single source of truth for place details (no details.json).

Schema (contract with the Swift side):
  CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;      rows: schema="1", count, built (ISO date)
  CREATE TABLE details(id TEXT PRIMARY KEY, json TEXT NOT NULL) WITHOUT ROWID;     json = one PlaceDetails object
page_size 8192 (4096 would waste about half the file on overflow pages for records over 1 KB), journal_mode=DELETE, VACUUM, rows in sorted id order.
Deterministic: save() leaves the file untouched when the records are unchanged, otherwise `built` is today's date (or the explicit `built`).
Python 3 standard library only."""
import datetime, json, os, sqlite3

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "Roampass", "Resources", "details.sqlite")
PAGE_SIZE = 8192


def _dump(rec):
    return json.dumps(rec, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def load(path=None):
    """id -> record dict (empty if the file does not exist)."""
    path = path or PATH
    if not os.path.exists(path):
        return {}
    db = sqlite3.connect("file:%s?mode=ro" % path, uri=True)
    try:
        return {i: json.loads(j) for i, j in db.execute("SELECT id, json FROM details")}
    finally:
        db.close()


def save(records, path=None, built=None):
    """Writes the store; returns (path, changed). Unchanged records keep the existing file byte for byte."""
    path = path or PATH
    old = load(path)
    if old and {i: _dump(r) for i, r in old.items()} == {i: _dump(r) for i, r in records.items()}:
        return path, False
    if built is None:
        built = datetime.date.today().isoformat()
    tmp = path + ".tmp"
    if os.path.exists(tmp):
        os.remove(tmp)
    db = sqlite3.connect(tmp)
    db.execute("PRAGMA page_size=%d" % PAGE_SIZE)
    db.execute("PRAGMA journal_mode=DELETE")
    db.execute("CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID")
    db.execute("CREATE TABLE details(id TEXT PRIMARY KEY, json TEXT NOT NULL) WITHOUT ROWID")
    db.executemany("INSERT INTO details(id, json) VALUES (?, ?)", ((i, _dump(records[i])) for i in sorted(records)))
    db.executemany("INSERT INTO meta(key, value) VALUES (?, ?)", [("schema", "1"), ("count", str(len(records))), ("built", built)])
    db.commit()
    db.execute("VACUUM")
    assert db.execute("PRAGMA integrity_check").fetchone()[0] == "ok"
    db.close()
    os.replace(tmp, path)
    return path, True
