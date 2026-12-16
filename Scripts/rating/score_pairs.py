#!/usr/bin/env python3
"""Scores pairs_v2.json against Scripts/ratings/v2/ratings.json (globalRating). Pass = a strictly above b.
Reports within/cross x tune/holdout separately. Holdout pairs are read only here; fitting code must call tune_pairs()."""
import argparse
import json
import os
import sys

import lib

PAIRS = os.path.join(lib.HERE, "pairs_v2.json")


def load_pairs(path=PAIRS):
    return lib.load_json(path)


def tune_pairs(path=PAIRS):
    """The only pairs a fitting step may use. Holdout is never returned."""
    return [p for p in load_pairs(path) if p.get("split") == "tune"]


def holdout_pairs_for_final_scoring_only(path=PAIRS):
    return [p for p in load_pairs(path) if p.get("split") == "holdout"]


def score(pairs, ratings, key="globalRating"):
    out = {}
    fails = []
    for p in pairs:
        if p["a"] not in ratings or p["b"] not in ratings:
            out.setdefault((p["kind"], p["split"]), [0, 0, 1])[2] += 1
            continue
        ok = ratings[p["a"]][key] > ratings[p["b"]][key]
        t = out.setdefault((p["kind"], p["split"]), [0, 0, 0])
        t[0] += ok
        t[1] += 1
        if not ok:
            fails.append(p)
    return out, fails


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ratings", default=os.path.join(lib.RATINGS, "v2", "ratings.json"))
    ap.add_argument("--pairs", default=PAIRS)
    ap.add_argument("--key", default="globalRating")
    args = ap.parse_args()
    r = lib.load_json(args.ratings)["places"]
    pairs = load_pairs(args.pairs)
    res, fails = score(pairs, r, args.key)
    for (kind, split), (ok, n, miss) in sorted(res.items()):
        print("%-6s %-8s %d/%d pass (%.0f%%)%s" % (kind, split, ok, n, 100.0 * ok / n if n else 0, ("; %d pairs unresolved" % miss) if miss else ""))
    for p in fails:
        print("FAIL", p["a"], ">", p["b"], p.get("note", ""), "(%s %s)" % (r[p["a"]][args.key], r[p["b"]][args.key]))


if __name__ == "__main__":
    main()
