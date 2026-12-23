#!/usr/bin/env python3
"""Stage 1 rating prototype: deterministic computation of rating / crating / confidence from cached Wikidata signals.

Follows docs/catalog-algorithms-final.md (3.3 components, 3.4 order of rules, 3.5 confidence, 3.6 crating, 4.5 skey),
Wikidata-only inputs (no pageviews: R = 10*Q(L(sitelinks))). Reads signals.json (collect_signals.py), the catalog and
details snapshot, the frozen reference (reference_v1.json) and Scripts/overrides.json when it exists.
Writes ratings.json and breakdown.json (no timestamps: two runs give byte-identical files).

    python3 Scripts/rating/compute_ratings.py --catalog <catalog.json> --details <details.sqlite> [--freeze] [--out-dir DIR]
"""
import argparse
import os
import sys

import lib
from lib import L, family, pct, profile, r1

OVERRIDES = os.path.join(lib.SCRIPTS, "overrides.json")
ANNUAL = ("visitors", "passengers", "population")
CAP_LOW_CONF, CAP_REGIONAL_NO_VISITORS = 5.0, 7.0
FLOORS = {"world_heritage": 6.0, "national_park": 4.5, "capital": 6.0}
SUMMIT_FLOOR, GOLDEN_FLOOR = 7.0, 8.5
U_SUMMIT, U_HIGHPOINT = 9.0, 7.0
STATUS = {"national_park": 0.8, "regional_park": 0.5, "world_heritage": 1.0, "capital": 0.8}
DESIGNATION_SCORE, DESIGNATION_UNESCO = 0.6, 1.0
NO_VISITORS = {"city", "capital", "airport", "mountain", "lake"}
OFFICIAL_APPLICABLE = {"airport", "national_park", "regional_park", "protected_other", "museum", "world_heritage",
                       "historic", "attraction", "city", "capital"}
MIN_COHORT = 30
CLASS_SCALE = {"cities": 0.82}  # tuning 1: cross-type calibration; cities saturate R and S, so they are scaled down
CONF_W = (0.55, 0.10, 0.20, 0.15)  # tuning 3 (spec: 0.40, 0.25, 0.20, 0.15)

# S signals per family: (name, optional). Optional signals count only when present (set membership, curation).
S_SPEC = {
    "national_park": [("area", 0), ("status", 0)],
    "regional_park": [("area", 0), ("age", 0), ("status", 0)],
    "protected_other": [("area", 0)],
    "world_heritage": [("status", 0), ("age", 0)],
    "historic": [("age", 0), ("designation", 0)],
    "attraction": [("height", 0), ("age", 0)],
    "city": [("population", 0)],
    "capital": [("population", 0), ("status", 0)],
    "airport": [("passengers", 0)],
    "mountain": [("elevation", 0), ("prominence", 0), ("summit", 1), ("highpoint", 1)],
    "lake": [("area", 0), ("depth", 0)],
    "museum": [("age", 0)],
    "other:cave": [("length", 0)],
    "other:lighthouse": [("height", 0), ("age", 0)],
    "other:sacred_site": [("age", 0), ("designation", 0)],
    "other:beach": [("length", 0)],
    "other:ski_resort": [("curated", 1)],
    "other:theme_park": [("area", 0), ("age", 0)],
    "other:zoo": [("area", 0), ("age", 0)],
    "other:garden": [("area", 0), ("age", 0)],
    "other:dive_site": [],
}
LOGGED = {"area", "elevation", "prominence", "height", "length", "depth", "population", "passengers", "visitors"}
PERMANENT = {"area", "elevation", "prominence", "height", "length", "depth", "age", "designation", "status", "summit",
             "highpoint", "curated"}


def ski_curated():
    """SKI_CURATED QIDs from Scripts/interest_sets.py, read as text (no import, so no side effects)."""
    import ast
    src = open(os.path.join(lib.SCRIPTS, "interest_sets.py"), encoding="utf-8").read()
    for node in ast.parse(src).body:
        if isinstance(node, ast.Assign) and getattr(node.targets[0], "id", "") == "SKI_CURATED":
            return set(ast.literal_eval(node.value))
    return set()


def build_inputs(places, details, signals, snap_year, curated):
    """Per place: dict signal -> (value, year, source) plus flags. Never invents values."""
    out = {}
    for p in places:
        i = p["id"][3:]
        s = signals.get(i, {})
        d = details.get(p["id"], {})
        x = {}
        sub = p["subtype"]
        sl = s.get("sitelinks")
        if sl is not None:
            x["sl"] = sl["wp"]
            x["spread"] = len(sl["wpLangs"])
            wv = sl["wv"]
            x["wvLangs"] = len(wv)
            if sub != "airport":
                x["wv"] = 1.0 if "en" in wv else (0.5 if wv else 0.0)
            x["sitelinksTotal"] = sl["total"]
        vis = s.get("P1174")
        if vis and vis["v"] > 0:
            x["visitors"] = (vis["v"], vis["year"], "wikidata P1174")
        elif d.get("annualVisitors"):
            x["visitors"] = (float(d["annualVisitors"]), None, "details annualVisitors")
        pas = s.get("P3872")
        if pas and pas["v"] > 0:
            x["passengers"] = (pas["v"], pas["year"], "wikidata P3872")
        pop = s.get("P1082")
        if pop and pop["v"] > 0:
            x["population"] = (pop["v"], pop["year"], "wikidata P1082")
        if d.get("areaSquareKm"):
            x["area"] = (float(d["areaSquareKm"]), None, "details")
        elif s.get("P2046") and s["P2046"]["v"] > 0:
            x["area"] = (s["P2046"]["v"] / 1e6, None, "wikidata P2046")
        if d.get("elevationMeters") is not None:
            x["elevation"] = (float(d["elevationMeters"]), None, "details")
        elif s.get("P2044"):
            x["elevation"] = (s["P2044"]["v"], None, "wikidata P2044")
        for key, prop in (("prominence", "P2660"), ("height", "P2048"), ("length", "P2043"), ("depth", "P4511")):
            if s.get(prop) and s[prop]["v"] > 0:
                x[key] = (s[prop]["v"], None, "wikidata " + prop)
        iy = d.get("inceptionYear")
        src = "details"
        if iy is None and s.get("inceptionYear") is not None:
            iy, src = s["inceptionYear"], "wikidata P571"
        if iy is not None and iy <= snap_year:
            x["age"] = (float(snap_year - iy), None, src)
        des = s.get("designations")
        if des:
            x["designation"] = (DESIGNATION_UNESCO if "Q9259" in des else DESIGNATION_SCORE, None, "wikidata P1435")
        x["highPointOf"] = s.get("highPointOf", [])
        x["summit"] = bool(s.get("summitSet")) or (sub == "mountain" and x.get("elevation", (0,))[0] >= 8000)
        x["curated"] = i in curated
        x["pop"] = p.get("pop") or 0
        out[p["id"]] = x
    return out


class Ref:
    def __init__(self, data):
        self.d = data

    def q(self, name, fam, value):
        """Percentile of the (log-transformed) value against the family reference, pooled when the cohort is small."""
        g = self.d["sig"].get("%s|%s" % (name, fam))
        if g is None or g["n"] < MIN_COHORT:
            g = self.d["sig"].get("%s|*" % name)
        if g is None or not g["g"]:
            return None
        return pct(g, value)

    def qpop(self, subtype, lpop):
        g = self.d["pop"].get(subtype)
        if g is None or g["n"] < MIN_COHORT:
            g = self.d["pop"]["*"]
        return pct(g, lpop)


def transform(name, v):
    """log10(1 + v); elevation is shifted by 500 m because some places lie below sea level (Dead Sea)."""
    return L(max(v + 500.0, 0.0)) if name == "elevation" else L(max(v, 0.0))


SPEC_LANGS = ["en", "de", "fr", "es", "it", "ja", "zh", "pt", "ru", "uk"]


def load_pageviews(pv_path, titles_path, langs_path):
    """Returns (pv, titles, country_langs) or None when pageviews are absent (the prototype then stays Wikidata only)."""
    if not (os.path.exists(pv_path) and os.path.exists(titles_path)):
        return None
    pv = lib.load_json(pv_path)
    return {"pv": pv["medianMonthly"], "meta": pv["meta"], "titles": lib.load_json(titles_path)["titles"],
            "countryLangs": lib.load_json(langs_path)["countries"] if os.path.exists(langs_path) else {}}


def pv_values(pvd, qid):
    """{lang: median monthly views} for languages where the place has an article (0 when the dump had no row)."""
    got = pvd["pv"].get(qid, {})
    return {l: float(got.get(l, 0.0)) for l in pvd["titles"].get(qid, {})}


def pv_grids(places, pvd):
    byl = {}
    for p in places:
        for l, v in pv_values(pvd, p["id"][3:]).items():
            byl.setdefault(l, []).append(L(v))
            byl.setdefault("*", []).append(L(v))
    return {k: lib.quantile_grid(v) for k, v in sorted(byl.items())}


def attach_pv(inputs, places, pvd, ref):
    """x['pvq'] = {lang: percentile of log views within that language} (frozen per-language reference)."""
    for p in places:
        x = inputs[p["id"]]
        q = {}
        for l, v in pv_values(pvd, p["id"][3:]).items():
            g = ref.d["pv"].get(l)
            if g is None or g["n"] < 10:
                g = ref.d["pv"]["*"]
            q[l] = pct(g, L(v))
        x["pvq"] = q
        x["pvLocalLangs"] = {c: [l for l in pvd["countryLangs"].get(c, []) if l in q] for c in p.get("countryCodes") or []}


def pvs_of(x):
    """PVs: mean of the three best percentiles among the spec languages that have an article (fewer: mean of those)."""
    qs = sorted((v for l, v in x.get("pvq", {}).items() if l in SPEC_LANGS), reverse=True)[:3]
    return sum(qs) / len(qs) if qs else None


def r_country(comps_r, x, c):
    """R_c = 0.5 R + 0.5 * 10 * q_local when a local-language article with pageviews exists, else R (spec 3.6)."""
    langs = x.get("pvLocalLangs", {}).get(c, [])
    if comps_r is None or not langs:
        return comps_r
    return 0.5 * comps_r + 0.5 * 10 * max(x["pvq"][l] for l in langs)


def components(p, x, ref):
    """Returns (comps, details) where comps = {R,T,S,U: 0..10 or None} and details documents the signals used."""
    fam = family(p["subtype"])
    sub = p["subtype"]
    det = {"signals": {}, "applicable": [], "present": []}
    comps = {"R": None, "T": None, "S": None, "U": None}

    def note(name, val, optional=False):
        if optional and val is None:
            return
        det["applicable"].append(name)
        if val is not None:
            det["present"].append(name)

    # R: sitelinks. Zero Wikipedia articles and no Wikivoyage means "nothing measured", not a measured zero.
    r_val = None
    if "sl" in x and (x["sl"] > 0 or x.get("wvLangs", 0) > 0):
        r_val = ref.q("sl", "*", L(x["sl"]))
        comps["R"] = None if r_val is None else 10 * r_val
        det["signals"]["sl"] = x["sl"]
    note("sl", r_val)
    if "pvq" in x:
        pvs = pvs_of(x)
        note("pv", pvs)
        if pvs is not None:
            det["signals"]["pvs"] = round(pvs, 4)
            comps["R"] = 10 * pvs if comps["R"] is None else 10 * (0.6 * pvs + 0.4 * r_val)

    # T: visitors (class percentile), Wikivoyage (1 en, 0.5 other language, 0 none; unknown for airports)
    t_parts = []
    if fam not in NO_VISITORS:
        v = None
        if "visitors" in x:
            v = ref.q("visitors", fam, L(x["visitors"][0]))
            det["signals"]["visitors"] = {"v": x["visitors"][0], "year": x["visitors"][1], "src": x["visitors"][2]}
        note("visitors", v)
        if v is not None:
            t_parts.append(v)
    if sub != "airport":
        # Tuning 2: absence of a Wikivoyage article is "unknown", not 0 (it no longer drags T to 0); 0.5 for a non-English article.
        wv = x.get("wv") if x.get("wv", 0) > 0 else None
        note("wv", wv)
        if wv is not None:
            t_parts.append(wv)
            det["signals"]["wv"] = wv
    if t_parts:
        comps["T"] = 10 * sum(t_parts) / len(t_parts)

    # S: class percentiles and status scores
    s_parts = []
    for name, optional in S_SPEC.get(fam, []):
        val = None
        if name == "status":
            val = STATUS.get(fam)
        elif name == "summit":
            val = 1.0 if x["summit"] else None
        elif name == "highpoint":
            val = 1.0 if x["highPointOf"] else None
        elif name == "curated":
            val = 1.0 if x["curated"] else None
        elif name == "designation":
            val = x["designation"][0] if "designation" in x else None
        elif name in x:
            raw = x[name][0]
            val = ref.q(name, fam, transform(name, raw))
            det["signals"][name] = {"v": raw, "year": x[name][1], "src": x[name][2]}
        note(name, val, bool(optional))
        if val is not None:
            s_parts.append(val)
    if s_parts:
        comps["S"] = 10 * sum(s_parts) / len(s_parts)

    # U: flags only, otherwise unknown
    if x["summit"] and sub == "mountain":
        comps["U"] = U_SUMMIT
    elif x["highPointOf"]:
        comps["U"] = U_HIGHPOINT
    return comps, det


def raw_score(comps, prof):
    w = dict(zip("RTSU", lib.WEIGHTS[prof]))
    known = {k: v for k, v in comps.items() if v is not None}
    if not known:
        return None, {}
    tot = sum(w[k] for k in known)
    used = {k: round(w[k] / tot, 4) for k in known}
    return sum(w[k] * known[k] for k in known) / tot, used


def confidence(p, x, det, snap_year, has_official):
    fam = family(p["subtype"])
    app, pres = det["applicable"], det["present"]
    cov = len(pres) / len(app) if app else 0.0
    n_app = 2 + (1 if fam in OFFICIAL_APPLICABLE else 0) + (1 if fam == "airport" else 0)
    n_pres = (1 if [n for n in pres if n != "pv"] else 0) + (1 if "pv" in pres else 0) + (1 if has_official else 0)
    indep = min(1.0, n_pres / n_app)
    fr = []
    for name in pres:
        if name in ANNUAL:
            year = x[name][1] if name in x else None
            if year is None:
                fr.append(0.5)
            else:
                age = snap_year - year
                fr.append(1.0 if age <= 2 else (0.5 if age <= 5 else 0.0))
        else:
            fr.append(1.0)
    fresh = sum(fr) / len(fr) if fr else 0.0
    match = 1.0
    conf = CONF_W[0] * cov + CONF_W[1] * indep + CONF_W[2] * fresh + CONF_W[3] * match
    return round(conf, 3), {"cov": round(cov, 3), "indep": round(indep, 3), "fresh": round(fresh, 3), "match": match}


def finalize(value, conf, fam, sub, summit, ov, has_visitors, trace):
    """Steps 3-7 of spec 3.4. value is the confidence-shrunk score."""
    v = value
    if conf < 0.3 and v > CAP_LOW_CONF:
        trace.append({"step": "cap", "why": "conf<0.3", "from": r1(v), "to": CAP_LOW_CONF})
        v = CAP_LOW_CONF
    if fam == "regional_park" and not has_visitors and v > CAP_REGIONAL_NO_VISITORS:
        trace.append({"step": "cap", "why": "regional park without visitors", "from": r1(v), "to": CAP_REGIONAL_NO_VISITORS})
        v = CAP_REGIONAL_NO_VISITORS
    delta = ov.get("ratingDelta")
    if delta is not None:
        d = max(-2.0, min(2.0, float(delta)))
        trace.append({"step": "delta", "value": d})
        v += d
    floor = FLOORS.get(sub, 0.0)
    if summit and sub == "mountain":
        floor = max(floor, SUMMIT_FLOOR)
    if ov.get("tier") == "golden":
        floor = max(floor, GOLDEN_FLOOR)
    if floor and v < floor:
        trace.append({"step": "floor", "from": r1(v), "to": floor})
        v = floor
    v = r1(max(0.0, min(10.0, v)))
    return v


def build_reference(places, inputs, version, catalog_sha, snap, pvgrids=None):
    sig = {}
    byfam = {}
    for p in places:
        x = inputs[p["id"]]
        fam = family(p["subtype"])
        vals = {}
        if "sl" in x and (x["sl"] > 0 or x.get("wvLangs", 0) > 0):
            vals["sl"] = L(x["sl"])
        for name in LOGGED | {"age"}:
            if name in x:
                vals[name] = transform(name, x[name][0])
        for name, v in vals.items():
            byfam.setdefault((name, "*"), []).append(v)
            if name != "sl":
                byfam.setdefault((name, fam), []).append(v)
    for (name, fam), vs in sorted(byfam.items()):
        sig["%s|%s" % (name, fam)] = lib.quantile_grid(vs)
    pops = {}
    for p in places:
        pops.setdefault(p["subtype"], []).append(L(p.get("pop") or 0))
        pops.setdefault("*", []).append(L(p.get("pop") or 0))
    ref = {"version": version, "pv": pvgrids or {}, "catalogSha256": catalog_sha, "snapshotDate": snap, "sig": sig,
           "pop": {k: lib.quantile_grid(v) for k, v in sorted(pops.items())}, "prior": {}}
    return ref


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--details", default=lib.DEFAULT_DETAILS)
    ap.add_argument("--signals", default=lib.SIGNALS_PATH)
    ap.add_argument("--reference", default=None)
    ap.add_argument("--out-dir", default=None)
    ap.add_argument("--pageviews", choices=["off", "on"], default="off",
                    help="on: use Scripts/ratings/pageviews.json (default outputs stay Wikidata only and reproducible)")
    ap.add_argument("--pageviews-file", default=os.path.join(lib.RATINGS, "pageviews.json"))
    ap.add_argument("--titles", default=os.path.join(lib.RATINGS, "titles_pageviews_run.json"))
    ap.add_argument("--country-langs", default=os.path.join(lib.RATINGS, "country_langs.json"))
    ap.add_argument("--freeze", action="store_true", help="build and write the frozen reference (refuses to overwrite)")
    ap.add_argument("--refreeze", action="store_true", help="overwrite an existing frozen reference")
    args = ap.parse_args()

    pv_on = args.pageviews == "on"
    if args.reference is None:
        args.reference = os.path.join(lib.RATINGS, "reference_pv_v1.json") if pv_on else lib.REFERENCE_PATH
    if args.out_dir is None:
        args.out_dir = os.path.join(lib.RATINGS, "pv") if pv_on else lib.RATINGS
    pvd = load_pageviews(args.pageviews_file, args.titles, args.country_langs) if pv_on else None
    if pv_on and pvd is None:
        sys.exit("--pageviews on needs pageviews.json and titles.json")
    cat = lib.load_catalog(args.catalog)
    places = sorted(cat["places"], key=lambda p: p["id"])
    details = lib.load_details(args.details)
    sigfile = lib.load_json(args.signals)
    meta_s = sigfile["meta"]
    csha = lib.sha256_file(args.catalog)
    if meta_s["catalogSha256"] != csha:
        sys.exit("signals.json was collected for another catalog snapshot (%s vs %s)" % (meta_s["catalogSha256"][:12], csha[:12]))
    snap = meta_s["snapshotDate"]
    snap_year = int(snap[:4])
    inputs = build_inputs(places, details, sigfile["signals"], snap_year, ski_curated())

    def official(p):
        d = details.get(p["id"], {})
        return bool(d.get("annualVisitors")) and any(s.get("name") == "National Park Service" for s in d.get("sources", []))

    if os.path.exists(args.reference) and not args.refreeze:
        ref = Ref(lib.load_json(args.reference))
        if pvd:
            attach_pv(inputs, places, pvd, ref)
    else:
        if not (args.freeze or args.refreeze):
            sys.exit("no frozen reference at %s; run once with --freeze" % args.reference)
        ref = Ref(build_reference(places, inputs, "pv-v1" if pvd else "v1", csha, snap, pv_grids(places, pvd) if pvd else None))
        if pvd:
            attach_pv(inputs, places, pvd, ref)
        raws = {}
        for p in places:
            comps, det = components(p, inputs[p["id"]], ref)
            prof = profile(family(p["subtype"]))
            rv, _ = raw_score(comps, prof)
            if rv is not None:
                raws.setdefault(prof, []).append(rv)
        for prof, vs in sorted(raws.items()):
            vs.sort()
            ref.d["prior"][prof] = round(vs[int(0.25 * (len(vs) - 1))], 4)
        lib.write_json_atomic(args.reference, ref.d)
        print("froze reference ->", args.reference)

    overrides = {}
    if os.path.exists(OVERRIDES):
        try:
            ov = lib.load_json(OVERRIDES)
            overrides = ov.get("places", ov) if isinstance(ov, dict) else {}
        except ValueError:
            overrides = {}

    recs, rows = {}, {}
    for p in places:
        pid = p["id"]
        x = inputs[pid]
        fam = family(p["subtype"])
        prof = profile(fam)
        comps, det = components(p, x, ref)
        rw, used = raw_score(comps, prof)
        has_vis = "visitors" in x
        ov = overrides.get(pid, {}) if isinstance(overrides.get(pid, {}), dict) else {}
        trace = []
        if rw is None:
            q = ref.qpop(p["subtype"], L(x["pop"]))
            val = min(5.0, 10 * q)
            conf, cparts = 0.0, {"cov": 0.0, "indep": 0.0, "fresh": 0.0, "match": 1.0}
            shrunk = val
            fallback = True
            rating = r1(max(0.0, min(10.0, val)))
            trace.append({"step": "fallback", "pop": x["pop"], "q": round(q, 4)})
        else:
            conf, cparts = confidence(p, x, det, snap_year, official(p))
            prior = ref.d["prior"].get(prof, 0.0)
            shrunk = (conf * rw + (1 - conf) * prior) * CLASS_SCALE.get(prof, 1.0)
            fallback = False
            rating = finalize(shrunk, conf, fam, p["subtype"], x["summit"], ov, has_vis, trace)
        if ov.get("rating") is not None:
            rating = max(0.0, min(10.0, float(ov["rating"])))
            trace.append({"step": "manual", "value": rating})
        rows[pid] = {"p": p, "fam": fam, "prof": prof, "comps": comps, "det": det, "used": used, "raw": rw,
                     "shrunk": shrunk, "conf": conf, "cparts": cparts, "fallback": fallback, "rating": rating,
                     "trace": trace, "x": x, "ov": ov}

    # Country cohorts by family on the final global rating (spec 3.6: Rg is only in crating).
    cohorts = {}
    for pid, r in rows.items():
        for c in set(r["p"].get("countryCodes") or ["??"]):
            cohorts.setdefault((r["fam"], c), []).append(r["rating"])
    for k in cohorts:
        cohorts[k].sort()

    def crating_for(r, c):
        p, x = r["p"], r["x"]
        if r["fallback"]:
            return r["rating"], []
        vals = cohorts[(r["fam"], c)]
        n = len(vals)
        pp = lib.midrank(vals, r["rating"])
        ps = (n * pp + 5 * 0.5) / (n + 5)
        base = r["shrunk"]
        if "pvq" in x and r["comps"]["R"] is not None:
            rc = r_country(r["comps"]["R"], x, c)
            c2 = dict(r["comps"], R=rc)
            rw2, _ = raw_score(c2, r["prof"])
            base = (r["conf"] * rw2 + (1 - r["conf"]) * ref.d["prior"].get(r["prof"], 0.0)) * CLASS_SCALE.get(r["prof"], 1.0)
        flags = 0.0
        flist = []
        if c in x["highPointOf"]:
            flags += 1.5
            flist.append("highPoint+1.5")
        if p["subtype"] == "national_park":
            flags += 1.0
            flist.append("nationalPark+1.0")
        v = base + 0.5 * (10 * ps - base) + flags
        v = max(0.0, min(10.0, v))
        v = min(v, base + 3.0)
        tr = []
        out = finalize(v, r["conf"], r["fam"], p["subtype"], x["summit"], r["ov"], "visitors" in x, tr)
        mc = r["ov"].get("crating")
        if isinstance(mc, dict) and mc.get(c) is not None:
            out = max(0.0, min(10.0, float(mc[c])))
        return out, [{"country": c, "n": n, "p": round(pp, 4), "ps": round(ps, 4), "flags": flist}]

    ratings, breakdown = {}, {}
    air_total = air_with = 0
    for pid in sorted(rows):
        r = rows[pid]
        p, x = r["p"], r["x"]
        ccs = p.get("countryCodes") or ["??"]
        crs, rg = {}, []
        for c in ccs:
            cr, info = crating_for(r, c)
            crs[c] = cr
            rg += info
        rec = {"id": pid, "rating": r["rating"], "crating": crs[ccs[0]], "confidence": r["conf"],
               "fallback": r["fallback"], "ratingSource": "fallback" if r["fallback"] else "computed",
               "family": r["fam"], "inputsSnapshotDate": snap}
        if len(ccs) > 1:
            rec["cratings"] = {c: crs[c] for c in sorted(crs)}
        if p["subtype"] == "airport":
            air_total += 1
            if "passengers" in x:
                air_with += 1
                rec["skey"] = int(round(x["passengers"][0] / 1000.0))
        ratings[pid] = rec
        missing = [n for n in r["det"]["applicable"] if n not in r["det"]["present"]]
        breakdown[pid] = {
            "class": r["prof"], "family": r["fam"], "components": {k: (None if v is None else round(v, 3)) for k, v in r["comps"].items()},
            "weightsUsed": r["used"], "raw": None if r["raw"] is None else round(r["raw"], 3),
            "shrunk": round(r["shrunk"], 3), "priorClass": ref.d["prior"].get(r["prof"]),
            "confidence": r["conf"], "confidenceParts": r["cparts"], "missing": missing,
            "signals": r["det"]["signals"], "spread": x.get("spread"), "wvLangs": x.get("wvLangs"),
            "precedenceTrace": r["trace"], "rg": rg, "legacyPop": x["pop"],
            "lowConfidence": (r["conf"] < 0.3) or bool(r["raw"] is not None and r["raw"] >= 7 and r["conf"] < 0.4),
            "ratingSource": rec["ratingSource"],
        }

    meta = {
        "configVersion": lib.CONFIG_VERSION, "referenceVersion": ref.d["version"],
        "referenceCatalogSha256": ref.d["catalogSha256"], "catalogSha256": csha,
        "detailsSha256": lib.sha256_file(args.details), "places": len(places), "inputsSnapshotDate": snap,
        "signalsComplete": meta_s["complete"], "sources": ["Wikidata SPARQL (CC0)", "catalog.json", "details.sqlite"],
        "pageviews": bool(pvd), "pageviewsMonths": pvd["meta"]["months"] if pvd else None, "overridesApplied": bool(overrides),
        "airports": {"total": air_total, "withPassengers": air_with,
                     "coverage": round(air_with / air_total, 4) if air_total else None,
                     "skeyRuleMet": bool(air_total and air_with / air_total >= 0.7)},
    }
    os.makedirs(args.out_dir, exist_ok=True)
    lib.write_json_atomic(os.path.join(args.out_dir, "ratings.json"), {"meta": meta, "places": ratings})
    lib.write_json_atomic(os.path.join(args.out_dir, "breakdown.json"), {"meta": meta, "places": breakdown})
    print("wrote %d places; airports with passengers %d/%d; fallback %d" % (
        len(ratings), air_with, air_total, sum(1 for r in ratings.values() if r["fallback"])))


if __name__ == "__main__":
    main()
