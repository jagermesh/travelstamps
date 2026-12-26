#!/usr/bin/env python3
"""Apply Scripts/catalog_fixes_20261223.json, the category rules (category_rules.py) and Scripts/landmarks_exclusions.json to Scripts/data/catalog.json offline (the same code path the builder uses).

    python3 Scripts/apply_catalog_fixes.py [--catalog F] [--out F] [--expect-sha256 H] [--check]

  --expect-sha256 H  refuse to run unless the input catalog has this SHA-256 and has not been fixed yet (first application only)
  --check            do not write; exit 1 when the catalog differs from the result (use after the fixes are applied)
Idempotent: a second run changes nothing (byte-identical). Ratings are never touched. Network is never used.
"""
import argparse
import hashlib
import json
import sys
from pathlib import Path

import catalog_fixes as cf
import catalog_io
import category_rules
import landmarks_exclusions

DEFAULT = cf.ROOT / "Scripts" / "data" / "catalog.json"


def dumps(doc):
    return json.dumps(doc, ensure_ascii=False, separators=(",", ":")) + "\n"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--catalog", default=str(DEFAULT))
    ap.add_argument("--out", help="write here instead of --catalog")
    ap.add_argument("--expect-sha256")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args(argv)
    raw = Path(a.catalog).read_text(encoding="utf-8")
    if a.expect_sha256 and hashlib.sha256(raw.encode("utf-8")).hexdigest() != a.expect_sha256:
        print(f"catalog sha256 differs from {a.expect_sha256}; reconcile with impact.json first", file=sys.stderr)
        return 2
    doc = json.loads(raw)
    n_ids = len(doc["places"])
    try:
        changed = cf.apply(doc["places"])
        for pid in category_rules.apply(doc["places"])[0]:
            changed.setdefault(pid, []).append("interests")
        before = {p["id"] for p in doc["places"] if p.get(landmarks_exclusions.KEY)}
        landmarks_exclusions.apply(doc["places"])
        after = {p["id"] for p in doc["places"] if p.get(landmarks_exclusions.KEY)}
        for pid in before ^ after:
            changed.setdefault(pid, []).append(landmarks_exclusions.KEY)
        counts, doc["countries"] = cf.counts_and_countries(doc["places"], doc["countries"])
        doc["counts"].update(counts)
    except cf.DriftError as e:
        print(f"refused: {e}", file=sys.stderr)
        return 2
    assert len(doc["places"]) == n_ids and len({p["id"] for p in doc["places"]}) == n_ids
    text = dumps(doc)
    for pid, fields in sorted(changed.items(), key=lambda kv: int(kv[0][4:])):
        print(f"  {pid}: {', '.join(sorted(fields))}")
    print(f"{len(changed)} places changed")
    if a.check:
        same = text == raw
        print("catalog is up to date" if same else "catalog DIFFERS from the fixes result")
        return 0 if same else 1
    target = Path(a.out or a.catalog)
    if target.resolve() == Path(catalog_io.DEFAULT_JSON).resolve():
        catalog_io.save_catalog(doc, target)   # the database build input; roampass.sqlite is refreshed when the bytes changed
    else:
        target.write_text(text, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
