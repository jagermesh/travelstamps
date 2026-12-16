#!/usr/bin/env python3
"""Self-check for experiment 2: schema, ranges, NaN, three values present, determinism (two fresh runs byte-identical and equal to files),
and that the pair scorer does not hand holdout pairs to fitting."""
import argparse
import hashlib
import json
import math
import os
import subprocess
import sys
import tempfile

import lib
import score_pairs as sp


def strict(path):
    def bad(x):
        raise ValueError(x)
    return json.load(open(path, encoding="utf-8"), parse_constant=bad)


def sha(p):
    return hashlib.sha256(open(p, "rb").read()).hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--details", default=lib.DEFAULT_DETAILS)
    a = ap.parse_args()
    d = os.path.join(lib.RATINGS, "v2")
    res = []

    def check(n, ok, extra=""):
        res.append(ok)
        print(("PASS " if ok else "FAIL ") + n + (" " + extra if extra else ""))
    R = strict(os.path.join(d, "ratings.json"))
    cat = lib.load_json(a.catalog)
    ids = {p["id"] for p in cat["places"]}
    check("one record per place, hash matches", set(R["places"]) == ids and R["meta"]["catalogSha256"] == lib.sha256_file(a.catalog))
    bad = [i for i, r in R["places"].items() if not all(isinstance(r[k], (int, float)) and math.isfinite(r[k]) and 0 <= r[k] <= 10
                                                           for k in ("globalRating", "categoryRating", "countryRating"))
           or not 0 <= r["confidence"] <= 1]
    check("three ratings in 0..10 and confidence in 0..1, finite", not bad, str(bad[:3]))
    air = [r for r in R["places"].values() if r["family"] == "airport"]
    check("airport skey present for airports with passengers", all("skey" in r for r in air), "%d airports" % len(air))
    check("holdout pairs are never returned for fitting", all(p["split"] == "tune" for p in sp.tune_pairs()))
    hs = []
    with tempfile.TemporaryDirectory() as t1, tempfile.TemporaryDirectory() as t2:
        for t in (t1, t2):
            subprocess.run([sys.executable, os.path.join(lib.HERE, "compute_v2.py"), "--catalog", a.catalog, "--details", a.details,
                            "--out-dir", t], check=True, stdout=subprocess.DEVNULL, env=dict(os.environ, PYTHONDONTWRITEBYTECODE="1"))
            hs.append((sha(os.path.join(t, "ratings.json")), sha(os.path.join(t, "breakdown.json"))))
    check("determinism: two runs identical", hs[0] == hs[1])
    check("determinism: equals committed v2 files", hs[0] == (sha(os.path.join(d, "ratings.json")), sha(os.path.join(d, "breakdown.json"))))
    print("%d passed, %d failed" % (sum(res), len(res) - sum(res)))
    return 0 if all(res) else 1


if __name__ == "__main__":
    sys.exit(main())
