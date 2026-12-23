#!/usr/bin/env python3
"""Remove the details records of retired places from Roampass/Resources/details.sqlite (offline, stdlib only).
Before the first deletion of a run a copy details.sqlite.bak-YYYYMMDD is written next to it (an existing copy is never overwritten).

    python3 Scripts/prune_retired_details.py [--dry-run]

The details store carries no record for a retired place (build_details.py builds only non-retired places). Retiring a place
(catalog fixes of 2026-12-23: Stone Bridge wd:Q12367079) leaves its old record behind; this removes exactly those records, keeps the
other rows and the `built` date, and leaves the file untouched when nothing is to be removed. The visits to a retired id still resolve
through Catalog.place(id:) (the catalog row stays); only the details text is gone.
"""
import argparse
import datetime
import os
import shutil
import sqlite3
import sys

import details_store as ds
import catalog_io

CATALOG = ds.ROOT + "/Roampass/Resources/catalog.json"


def backup_details():
    """Copy details.sqlite to details.sqlite.bak-YYYYMMDD before the first deletion; an existing backup is never overwritten."""
    path = f"{ds.PATH}.bak-{datetime.date.today():%Y%m%d}"
    if os.path.exists(path):
        print(f"backup {path} already exists, kept")
    else:
        shutil.copy2(ds.PATH, path)
        print(f"backup written: {path}")
    return path


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args(argv)
    retired = {p["id"] for p in catalog_io.load_places() if p.get("retired")}
    records = ds.load()
    drop = sorted(i for i in records if i in retired)
    print(f"details records: {len(records)}; of retired places: {len(drop)} {drop}")
    if not drop or a.dry_run:
        return 0
    db = sqlite3.connect("file:%s?mode=ro" % ds.PATH, uri=True)
    built = dict(db.execute("SELECT key, value FROM meta")).get("built")
    db.close()
    backup = backup_details()
    for i in drop:
        del records[i]
    _, changed = ds.save(records, built=built)
    print(f"details records now: {len(ds.load())}")
    catalog_io.refresh_after("details.sqlite", changed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
