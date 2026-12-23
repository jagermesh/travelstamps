#!/usr/bin/env python3
"""Self-check for the stage 1 rating prototype: schema, ranges, NaN, monotonic sanity, determinism (two runs).

    python3 Scripts/rating/selfcheck.py --catalog <catalog.json> --details <details.sqlite>
Exit code 0 = all checks passed.
"""
import argparse
import copy
import hashlib
import json
import math
import os
import subprocess
import sys
import tempfile

import lib
import compute_ratings as cr

FAILS = []
PASSES = []


def check(name, ok, detail=""):
    (PASSES if ok else FAILS).append(name)
    print(("PASS " if ok else "FAIL ") + name + (" -- " + detail if detail and not ok else (" (" + detail + ")" if detail else "")))


def no_const(x):
    raise ValueError("non-finite number " + x)


def load_strict(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f, parse_constant=no_const)


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--details", default=lib.DEFAULT_DETAILS)
    ap.add_argument("--ratings-dir", default=None)
    ap.add_argument("--pageviews", choices=["off", "on"], default="off")
    ap.add_argument("--pageviews-file", default=os.path.join(lib.RATINGS, "pageviews.json"))
    ap.add_argument("--titles", default=os.path.join(lib.RATINGS, "titles_pageviews_run.json"))
    ap.add_argument("--country-langs", default=os.path.join(lib.RATINGS, "country_langs.json"))
    ap.add_argument("--reference", default=None)
    args = ap.parse_args()
    pv_on = args.pageviews == "on"
    if args.ratings_dir is None:
        args.ratings_dir = os.path.join(lib.RATINGS, "pv") if pv_on else lib.RATINGS
    if args.reference is None:
        args.reference = os.path.join(lib.RATINGS, "reference_pv_v1.json") if pv_on else lib.REFERENCE_PATH
    pvflags = ["--pageviews", "on", "--pageviews-file", args.pageviews_file, "--titles", args.titles,
               "--country-langs", args.country_langs] if pv_on else []

    rpath = os.path.join(args.ratings_dir, "ratings.json")
    bpath = os.path.join(args.ratings_dir, "breakdown.json")
    try:
        R = load_strict(rpath)
        B = load_strict(bpath)
        check("ratings/breakdown parse, no NaN/Infinity literals", True)
    except Exception as e:
        check("ratings/breakdown parse, no NaN/Infinity literals", False, str(e))
        return 1
    cat = lib.load_catalog(args.catalog)
    places = {p["id"]: p for p in cat["places"]}
    meta, recs = R["meta"], R["places"]
    check("meta hash equals catalog sha256", meta["catalogSha256"] == lib.sha256_file(args.catalog), meta["catalogSha256"][:12])
    check("one record per catalog place", set(recs) == set(places) and set(B["places"]) == set(places),
          "%d vs %d" % (len(recs), len(places)))

    bad = []
    for pid, r in recs.items():
        p = places[pid]
        ok = all(k in r for k in ("id", "rating", "crating", "confidence", "fallback", "ratingSource", "inputsSnapshotDate"))
        ok = ok and r["id"] == pid and isinstance(r["fallback"], bool)
        for k in ("rating", "crating", "confidence"):
            v = r.get(k)
            ok = ok and isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(v)
        if ok:
            ok = 0 <= r["rating"] <= 10 and 0 <= r["crating"] <= 10 and 0 <= r["confidence"] <= 1
            ok = ok and abs(r["rating"] * 10 - round(r["rating"] * 10)) < 1e-6 and abs(r["crating"] * 10 - round(r["crating"] * 10)) < 1e-6
            ok = ok and (r["ratingSource"] == "fallback") == r["fallback"]
            ccs = p.get("countryCodes") or ["??"]
            if "cratings" in r:
                ok = ok and len(ccs) > 1 and set(r["cratings"]) == set(ccs) and r["cratings"][ccs[0]] == r["crating"]
                ok = ok and all(0 <= v <= 10 for v in r["cratings"].values())
            else:
                ok = ok and len(ccs) == 1
            if p["subtype"] == "airport":
                ok = ok and ("skey" not in r or (isinstance(r["skey"], int) and r["skey"] > 0))
            else:
                ok = ok and "skey" not in r
            if r["fallback"]:
                ok = ok and r["rating"] <= 5.0 and r["confidence"] == 0
        if not ok:
            bad.append(pid)
    check("schema, ranges 0..10, one decimal, finite, cratings/skey/fallback consistent", not bad, "first bad: %s" % bad[:5])

    # rules from spec 3.4 (floors beat caps; fallback is capped)
    viol = []
    for pid, r in recs.items():
        sub = places[pid]["subtype"]
        if sub == "world_heritage" and r["rating"] < 6.0 and not r["fallback"]:
            viol.append((pid, "WH floor"))
        if sub == "national_park" and r["rating"] < 4.5 and not r["fallback"]:
            viol.append((pid, "NP floor"))
        if sub == "capital" and r["rating"] < 6.0 and not r["fallback"]:
            viol.append((pid, "capital floor"))
        if r["confidence"] < 0.3 and not r["fallback"] and r["rating"] > 5.0 and sub not in ("world_heritage", "national_park", "capital", "mountain"):
            viol.append((pid, "cap 5.0"))
    check("floors honoured, low-confidence cap honoured", not viol, str(viol[:5]))

    # monotonic sanity on the computation functions (more signal never lowers a known component or the raw score)
    ref = cr.Ref(lib.load_json(args.reference))
    sigfile = lib.load_json(lib.SIGNALS_PATH)
    details = lib.load_details(args.details)
    plist = sorted(cat["places"], key=lambda p: p["id"])
    snap_year = int(sigfile["meta"]["snapshotDate"][:4])
    inputs = cr.build_inputs(plist, details, sigfile["signals"], snap_year, cr.ski_curated())
    if pv_on:
        cr.attach_pv(inputs, plist, cr.load_pageviews(args.pageviews_file, args.titles, args.country_langs), ref)
    mono_bad, tested = [], 0
    for p in plist[::7]:
        x = inputs[p["id"]]
        fam = lib.family(p["subtype"])
        prof = lib.profile(fam)
        c0, d0 = cr.components(p, x, ref)
        r0, _ = cr.raw_score(c0, prof)
        if r0 is None:
            continue
        x2 = copy.deepcopy(x)
        if "sl" in x2:
            x2["sl"] = x2["sl"] + 25
        for k in cr.LOGGED | {"age"}:
            if k in x2:
                x2[k] = (x2[k][0] * 2 + 1,) + tuple(x2[k][1:])
        c1, d1 = cr.components(p, x2, ref)
        r1_, _ = cr.raw_score(c1, prof)
        tested += 1
        for k in "RTSU":
            if c0[k] is not None and (c1[k] is None or c1[k] < c0[k] - 1e-9):
                mono_bad.append((p["id"], k, c0[k], c1[k]))
        same_known = all((c0[k] is None) == (c1[k] is None) for k in "RTSU")
        if same_known and (r1_ is None or r1_ < r0 - 1e-9):
            mono_bad.append((p["id"], "raw", r0, r1_))
    check("monotonic: more sitelinks/visitors/area/height/passengers never lowers a component, or raw when the set of known components is unchanged", not mono_bad,
          "%d tested, bad %s" % (tested, mono_bad[:3]))

    # statistical sanity: rating correlates with sitelinks overall and is not constant
    xs, ys = [], []
    for pid, r in recs.items():
        pop = places[pid].get("pop") or 0
        xs.append(pop)
        ys.append(r["rating"])

    def ranks(v):
        idx = sorted(range(len(v)), key=lambda i: v[i])
        out = [0.0] * len(v)
        i = 0
        while i < len(idx):
            j = i
            while j + 1 < len(idx) and v[idx[j + 1]] == v[idx[i]]:
                j += 1
            for k in range(i, j + 1):
                out[idx[k]] = (i + j) / 2.0
            i = j + 1
        return out
    rx, ry = ranks(xs), ranks(ys)
    n = len(rx)
    mx, my = sum(rx) / n, sum(ry) / n
    num = sum((a - mx) * (b - my) for a, b in zip(rx, ry))
    den = math.sqrt(sum((a - mx) ** 2 for a in rx) * sum((b - my) ** 2 for b in ry))
    rho = num / den if den else 0
    check("Spearman(pop, rating) > 0.5", rho > 0.5, "rho=%.3f" % rho)
    check("rating is not degenerate (>= 40 distinct values)", len(set(ys)) >= 40, "%d distinct" % len(set(ys)))

    # determinism: recompute twice into temp dirs, compare with each other and with the committed files
    hashes = []
    with tempfile.TemporaryDirectory() as d1, tempfile.TemporaryDirectory() as d2:
        for d in (d1, d2):
            subprocess.run([sys.executable, os.path.join(lib.HERE, "compute_ratings.py"), "--catalog", args.catalog,
                            "--details", args.details, "--out-dir", d, "--reference", args.reference] + pvflags, check=True, stdout=subprocess.DEVNULL,
                           env=dict(os.environ, PYTHONDONTWRITEBYTECODE="1"))
            hashes.append((sha(os.path.join(d, "ratings.json")), sha(os.path.join(d, "breakdown.json"))))
    check("determinism: two fresh runs are byte-identical", hashes[0] == hashes[1], str(hashes))
    check("determinism: fresh run equals committed ratings/breakdown", hashes[0] == (sha(rpath), sha(bpath)))
    print("\n%d passed, %d failed" % (len(PASSES), len(FAILS)))
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
