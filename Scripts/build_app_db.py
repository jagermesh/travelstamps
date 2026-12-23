#!/usr/bin/env python3
"""Build the ONE database the app bundles: Roampass/Resources/roampass.sqlite. Stdlib only, no network.

    python3 Scripts/build_app_db.py [--out F] [--ratings J]

Steps (stage 4 of support/sqlite-migration-plan.md):
  1. catalog_db.py build   catalog.json + details.sqlite + geo.json + outlines.json + stories.json -> database (schema 2; stage 8 tables geo, stories, outlines; a row the Swift readers would skip fails the build)
  2. rps_import.py import --in-place --drop-invalid   the ratings JSON into its `rps` table (rows a corrected catalog no longer allows are dropped and listed)
  3. catalog_db.py verify  and  rps_import.py verify
The result is built in a temporary file next to the output and moved into place only when every step passed.
The output is deterministic: the same inputs give the same bytes (no timestamps other than the catalog's own).
"""
import argparse
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPTS = os.path.join(ROOT, "Scripts")
DEFAULT_OUT = os.path.join(ROOT, "Roampass", "Resources", "roampass.sqlite")
DEFAULT_RATINGS = os.path.join(ROOT, "support", "rps-v2", "full-20261222", "deliver", "normalized-preview.json")


def run(script, *args):
    cmd = [sys.executable, os.path.join(SCRIPTS, script), *args]
    print("+", " ".join(os.path.relpath(c, ROOT) if os.path.isabs(c) else c for c in cmd), flush=True)
    subprocess.run(cmd, check=True)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", default=DEFAULT_OUT)
    ap.add_argument("--ratings", default=DEFAULT_RATINGS)
    a = ap.parse_args(argv)
    tmp = a.out + ".building"
    for suffix in ("", "-journal", "-wal", "-shm"):
        if os.path.exists(tmp + suffix):
            os.remove(tmp + suffix)
    try:
        run("catalog_db.py", "build", "--out", tmp)
        run("rps_import.py", "import", "--db", tmp, "--input", a.ratings, "--in-place", "--drop-invalid")
        run("catalog_db.py", "verify", "--db", tmp)
        run("rps_import.py", "verify", "--db", tmp, "--input", a.ratings, "--drop-invalid")
    except subprocess.CalledProcessError as e:
        print(f"FAILED at {e.cmd[1]} {e.cmd[2]}; {a.out} left untouched")
        for suffix in ("", "-journal", "-wal", "-shm"):
            if os.path.exists(tmp + suffix):
                os.remove(tmp + suffix)
        return 1
    os.replace(tmp, a.out)
    print(f"built {a.out} ({os.path.getsize(a.out):,} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
