#!/usr/bin/env python3
"""Experiment 2: three values per place (globalRating, categoryRating, countryRating) plus confidence.
Outputs Scripts/ratings/v2/ratings.json and breakdown.json. Deterministic, no timestamps. Reads the same cached inputs as stage 1
(signals.json, pageviews.json, titles_pageviews_run.json, country_langs.json) and the frozen reference_pv_v1.json.

globalRating = 0.45 F (world fame) + 0.25 T (tourist interest) + 0.20 S (status/age, limited) + 0.10 C (category specific).
Magnitudes (height, area, population, passengers) feed categoryRating; they enter globalRating only through C (weight 0.10, half of
C at most). A missing component is replaced by a cautious prior (25th percentile of that component in the place's family), never by 0
and never by moving its weight to the known components; confidence = sum of the weights of the known components (weak evidence counts half).
No floors, no ceilings.

    python3 Scripts/rating/compute_v2.py --catalog <catalog.json> --details <details.sqlite>
"""
import argparse
import os
import sys

import compute_ratings as cr
import lib
from lib import L, family, midrank, pct, r1

FAME_POWER, WV_POWER = 6, 2   # v2b: percentiles are flat over a pre-selected catalog, a convex stretch spreads the top (see report)
W = {"F": 0.45, "T": 0.25, "S": 0.20, "C": 0.10}
OUT = os.path.join(lib.RATINGS, "v2")
MAG = {"city": ["population"], "capital": ["population"], "airport": ["passengers"], "mountain": ["elevation", "prominence"],
       "lake": ["area", "depth"], "national_park": ["area"], "regional_park": ["area"], "protected_other": ["area"],
       "world_heritage": ["area"], "attraction": ["height"], "historic": [], "museum": [], "other:cave": ["length"],
       "other:lighthouse": ["height"], "other:beach": ["length"], "other:zoo": ["area"], "other:garden": ["area"],
       "other:theme_park": ["area"]}
STATUS_SCORE = {"national_park": 0.6, "regional_park": 0.35, "protected_other": 0.35, "capital": 0.6}
UNESCO_SCORE, OTHER_DESIGNATION, AGE_LIMIT = 0.8, 0.4, 0.7


def mean(v):
    return sum(v) / len(v) if v else None


def components(p, x, ref, wvgrid, sig_p):
    fam = family(p["subtype"])
    comp, k, det = {}, {}, {"signals": {}}
    # F: world fame
    pvs = cr.pvs_of(x) if "pvq" in x else None
    qsl = ref.q("sl", "*", L(x["sl"])) if "sl" in x and (x["sl"] > 0 or x.get("wvLangs", 0) > 0) else None
    if pvs is not None and qsl is not None:
        comp["F"], k["F"] = 10 * (0.6 * pvs + 0.4 * qsl) ** FAME_POWER, 1.0
    elif pvs is not None:
        comp["F"], k["F"] = 10 * pvs ** FAME_POWER, 1.0
    elif qsl is not None:
        comp["F"], k["F"] = 10 * qsl ** FAME_POWER, 0.5          # sitelinks only: weak evidence
    det["signals"].update({"pvs": None if pvs is None else round(pvs, 3), "qsl": None if qsl is None else round(qsl, 3)})
    # T: tourist interest (visitors, Wikivoyage presence and language count)
    t = []
    if "visitors" in x and fam not in ("city", "capital", "airport"):
        t.append(ref.q("visitors", "*", L(x["visitors"][0])))
        det["signals"]["visitors"] = x["visitors"][0]
    if p["subtype"] != "airport" and x.get("wvLangs", 0) > 0:
        t.append(0.5 * (1.0 if x.get("wv") == 1.0 else 0.0) + 0.5 * pct(wvgrid, L(x["wvLangs"])) ** WV_POWER)
        det["signals"]["wvLangs"] = x["wvLangs"]
    if t:
        comp["T"], k["T"] = 10 * mean(t), 1.0
    # S: status and age, limited (max 0.8 of the scale for status, age scaled by 0.7)
    s = []
    if p["subtype"] == "world_heritage" or (x.get("designation") and x["designation"][0] == cr.DESIGNATION_UNESCO):
        s.append(UNESCO_SCORE)
    elif x.get("designation"):
        s.append(OTHER_DESIGNATION)
    if fam in STATUS_SCORE:
        s.append(STATUS_SCORE[fam])
    if "age" in x:
        s.append(AGE_LIMIT * ref.q("age", "*", L(x["age"][0])))
    if s:
        comp["S"], k["S"] = 10 * mean(s), 1.0
    # C: category specific (flags and, at most half of C, the magnitude percentile within the family)
    c = []
    if x["summit"] and p["subtype"] == "mountain":
        c.append(1.0)
    elif x["highPointOf"]:
        c.append(0.8)
    elif x["curated"]:
        c.append(0.6)
    mag = magnitude(fam, x, ref)
    if mag is not None:
        c.append(mag)
    if c:
        comp["C"], k["C"] = 10 * mean(c), 1.0
    det["mag"] = None if mag is None else round(mag, 3)
    return comp, k, det, mag


def magnitude(fam, x, ref):
    q = [ref.q(n, fam, L(x[n][0])) for n in MAG.get(fam, []) if n in x]
    q = [v for v in q if v is not None]
    return mean(q)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--details", default=lib.DEFAULT_DETAILS)
    ap.add_argument("--out-dir", default=OUT)
    ap.add_argument("--reference", default=os.path.join(lib.RATINGS, "reference_pv_v1.json"))
    args = ap.parse_args()
    cat = lib.load_catalog(args.catalog)
    places = sorted(cat["places"], key=lambda p: p["id"])
    details = lib.load_details(args.details)
    sigfile = lib.load_json(lib.SIGNALS_PATH)
    csha = lib.sha256_file(args.catalog)
    if sigfile["meta"]["catalogSha256"] != csha:
        sys.exit("signals.json is for another catalog snapshot")
    snap = sigfile["meta"]["snapshotDate"]
    inputs = cr.build_inputs(places, details, sigfile["signals"], int(snap[:4]), cr.ski_curated())
    ref = cr.Ref(lib.load_json(args.reference))
    pvd = cr.load_pageviews(os.path.join(lib.RATINGS, "pageviews.json"), os.path.join(lib.RATINGS, "titles_pageviews_run.json"),
                            os.path.join(lib.RATINGS, "country_langs.json"))
    if pvd is None:
        sys.exit("pageviews.json / titles_pageviews_run.json missing")
    cr.attach_pv(inputs, places, pvd, ref)
    wvgrid = lib.quantile_grid([L(x["wvLangs"]) for x in inputs.values() if x.get("wvLangs", 0) > 0])

    rows = {}
    for p in places:
        comp, k, det, mag = components(p, inputs[p["id"]], ref, wvgrid, p)
        rows[p["id"]] = {"p": p, "fam": family(p["subtype"]), "comp": comp, "k": k, "det": det, "mag": mag, "x": inputs[p["id"]]}

    # cautious priors: 25th percentile of the known values of each component within the family (global when the cohort is small)
    def q25(vs):
        vs = sorted(vs)
        return vs[int(0.25 * (len(vs) - 1))]
    byfam = {}
    for r in rows.values():
        for c, v in r["comp"].items():
            byfam.setdefault((c, r["fam"]), []).append(v)
            byfam.setdefault((c, "*"), []).append(v)
    prior = {key: q25(v) for key, v in byfam.items() if v}

    def prior_for(c, fam):
        v = byfam.get((c, fam), [])
        return prior[(c, fam)] if len(v) >= 30 else prior[(c, "*")]

    def blend(r, comp):
        tot, pri = 0.0, {}
        for c, w in W.items():
            if c in comp:
                tot += w * comp[c]
            else:
                pv = prior_for(c, r["fam"])
                pri[c] = round(pv, 3)
                tot += w * pv
        return tot, pri

    for r in rows.values():
        raw, pri = blend(r, r["comp"])
        r["raw"], r["priors"] = raw, pri
        r["global"] = r1(max(0.0, min(10.0, raw)))
        r["conf"] = round(sum(W[c] * r["k"].get(c, 0.0) for c in W), 3)

    # categoryRating: percentile within the family of 0.6 F + 0.4 magnitude (airports: passengers first, fame breaks ties)
    cohorts = {}
    for r in rows.values():
        F = r["comp"].get("F", prior_for("F", r["fam"]))
        magv = r["mag"]
        if r["fam"] == "airport":
            pas = r["x"].get("passengers")
            score = (ref.q("passengers", "airport", L(pas[0])) if pas else 0.0) + 1e-3 * F / 10.0
        else:
            if magv is None:
                mags = [m["mag"] for m in rows.values() if m["fam"] == r["fam"] and m["mag"] is not None]
                magv = q25(mags) if len(mags) >= 30 else 0.25
            score = 0.6 * F / 10.0 + 0.4 * magv
        r["catscore"] = score
        cohorts.setdefault(r["fam"], []).append(score)
    for v in cohorts.values():
        v.sort()
    for r in rows.values():
        r["category"] = r1(10 * midrank(cohorts[r["fam"]], r["catscore"]))

    # countryRating: local-language fame, regional percentile of globalRating, flags (same shape as crating)
    cc = {}
    for r in rows.values():
        for c in set(r["p"].get("countryCodes") or ["??"]):
            cc.setdefault((r["fam"], c), []).append(r["global"])
    for v in cc.values():
        v.sort()

    def country_value(r, c):
        x = r["x"]
        comp = dict(r["comp"])
        if "F" in comp and "pvq" in x:
            comp["F"] = cr.r_country(comp["F"], x, c)
        base, _ = blend(r, comp)
        vals = cc[(r["fam"], c)]
        n = len(vals)
        ps = (n * midrank(vals, r["global"]) + 2.5) / (n + 5)
        flags = (1.5 if c in x["highPointOf"] else 0.0) + (1.0 if r["p"]["subtype"] == "national_park" else 0.0)
        v = base + 0.5 * (10 * ps - base) + flags
        return r1(max(0.0, min(10.0, min(v, base + 3.0))))

    ratings, breakdown = {}, {}
    air, air_pas = 0, 0
    for pid in sorted(rows):
        r = rows[pid]
        p = r["p"]
        ccs = p.get("countryCodes") or ["??"]
        crs = {c: country_value(r, c) for c in ccs}
        rec = {"id": pid, "globalRating": r["global"], "categoryRating": r["category"], "countryRating": crs[ccs[0]],
               "confidence": r["conf"], "family": r["fam"], "inputsSnapshotDate": snap}
        if len(ccs) > 1:
            rec["countryRatings"] = {c: crs[c] for c in sorted(crs)}
        if p["subtype"] == "airport":
            air += 1
            if "passengers" in r["x"]:
                air_pas += 1
                rec["skey"] = int(round(r["x"]["passengers"][0] / 1000.0))
        ratings[pid] = rec
        breakdown[pid] = {"components": {c: (None if c not in r["comp"] else round(r["comp"][c], 3)) for c in W},
                          "known": {c: r["k"].get(c, 0.0) for c in W}, "priorsUsed": r["priors"], "raw": round(r["raw"], 3),
                          "magnitudePercentile": r["det"]["mag"], "signals": r["det"]["signals"], "legacyPop": r["x"]["pop"]}
    meta = {"experiment": "v2-three-ratings", "weights": W, "catalogSha256": csha, "detailsSha256": lib.sha256_file(args.details),
            "places": len(places), "inputsSnapshotDate": snap, "pageviewMonths": pvd["meta"]["months"],
            "referenceCatalogSha256": ref.d["catalogSha256"], "airports": {"total": air, "withPassengers": air_pas},
            "priors": {"%s|%s" % k: round(v, 3) for k, v in sorted(prior.items()) if k[1] == "*"}}
    os.makedirs(args.out_dir, exist_ok=True)
    lib.write_json_atomic(os.path.join(args.out_dir, "ratings.json"), {"meta": meta, "places": ratings})
    lib.write_json_atomic(os.path.join(args.out_dir, "breakdown.json"), {"meta": meta, "places": breakdown})
    print("wrote %d places to %s" % (len(ratings), args.out_dir))


if __name__ == "__main__":
    main()
