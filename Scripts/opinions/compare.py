#!/usr/bin/env python3
"""Compare merged model opinions with each other and with the catalog's current featured flag.

  python3 Scripts/opinions/compare.py MODEL.json [MODEL2.json ...]   (names without .json also work)

Writes compare-report.md and compare.json next to this script (deterministic, no timestamps).
Works with a single model. Reads catalog.json and, if present, Scripts/ratings/v2/ratings.json and
Scripts/overrides.json (named-art overrides) read-only.
Fields: f (featured 0/1), rg (global), rgc (global within category), rc (country), rcc (country within category),
conf (1-3). v2 ratings: globalRating~rg, categoryRating~rgc, countryRating~rc; rcc has no v2 counterpart.
"""
import argparse, json, os, sqlite3, sys, math
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # Scripts/ for catalog_io
import catalog_io


def ranks(xs):
    order = sorted(range(len(xs)), key=lambda i: xs[i])
    r = [0.0] * len(xs)
    i = 0
    while i < len(order):
        j = i
        while j + 1 < len(order) and xs[order[j + 1]] == xs[order[i]]:
            j += 1
        for k in range(i, j + 1):
            r[order[k]] = (i + j) / 2 + 1
        i = j + 1
    return r


def pearson(a, b):
    n = len(a)
    if n < 2:
        return None
    ma, mb = sum(a) / n, sum(b) / n
    sa = sum((x - ma) ** 2 for x in a)
    sb = sum((y - mb) ** 2 for y in b)
    if sa == 0 or sb == 0:
        return None
    return sum((x - ma) * (y - mb) for x, y in zip(a, b)) / math.sqrt(sa * sb)


def spearman(a, b):
    return pearson(ranks(a), ranks(b)) if len(a) > 1 else None


def kappa(a, b):
    n = len(a)
    if not n:
        return None
    po = sum(x == y for x, y in zip(a, b)) / n
    pa, pb = sum(a) / n, sum(b) / n
    pe = pa * pb + (1 - pa) * (1 - pb)
    return 1.0 if pe == 1 else (po - pe) / (1 - pe)


def r(x, d=3):
    return None if x is None else round(x, d)


def pct(x, n):
    return round(100.0 * x / n, 1) if n else None


def f_(x):
    return "n/a" if x is None else f"{x}"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("models", nargs="+")
    ap.add_argument("--out", default=HERE)
    a = ap.parse_args()

    cat = catalog_io.load_catalog()
    names = {c["countryCode"]: c["name"] for c in cat["countries"]}
    # The app's featured flag: places.rps_featured of the built database (0 for every place when the database is missing).
    rpsf = {}
    db = os.path.join(ROOT, "Roampass", "Resources", "roampass.sqlite")
    if os.path.exists(db):
        c = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
        try:
            rpsf = {i: int(f) for i, f in c.execute("SELECT id, rps_featured FROM places")}
        finally:
            c.close()
    info = {}
    for p in cat["places"]:
        code = (p.get("countryCodes") or [""])[0]
        info[p["id"]] = {"name": p["name"], "country": names.get(code, code or "Unknown"), "subtype": p["subtype"],
                         "rpsf": rpsf.get(p["id"], 0)}
    art = set()
    ov = os.path.join(ROOT, "Scripts", "overrides.json")
    if os.path.exists(ov):
        for k, v in json.load(open(ov)).get("places", {}).items():
            if "named art" in v.get("note", ""):
                art.add(k)
    rat = {}
    RF = [("rg", "globalRating"), ("rgc", "categoryRating"), ("rc", "countryRating")]
    FIELDS = ["rg", "rgc", "rc", "rcc"]
    rp = os.path.join(ROOT, "Scripts", "ratings", "v2", "ratings.json")
    if os.path.exists(rp):
        rat = json.load(open(rp))["places"]

    M = {}
    for m in a.models:
        path = m if os.path.isfile(m) else os.path.join(HERE, m if m.endswith(".json") else m + ".json")
        d = json.load(open(path))
        M[d["model"]] = d
    shas = {d["catalogSha256"] for d in M.values()}
    names_m = sorted(M)
    res = {"models": names_m, "catalogSha256s": sorted(shas), "perModel": {}, "pairs": {}, "vsCatalog": {}}
    md = ["# Opinion comparison", ""]
    if len(shas) > 1:
        md += ["WARNING: the models were run on different catalog snapshots.", ""]

    # per model distributions
    md += ["## Distribution per model", "", "| model | places | f=1 share | mean rg | mean rgc | mean rc | mean rcc | conf=1 | conf=2 | conf=3 |", "|---|---|---|---|---|---|---|---|---|---|"]
    def binof(v):
        return min(10, int(v))
    for m in names_m:
        P = M[m]["places"]
        n = len(P)
        f1 = sum(v["f"] for v in P.values())
        cd = Counter(v["conf"] for v in P.values())
        means = {k: r(sum(v[k] for v in P.values()) / n if n else None, 2) for k in FIELDS}
        res["perModel"][m] = {"places": n, "fShare": r(f1 / n if n else None), "mean": means,
                              "hist": {k: {str(i): sum(1 for v in P.values() if binof(v[k]) == i) for i in range(11)} for k in FIELDS},
                              "confDist": {str(i): cd.get(i, 0) for i in (1, 2, 3)}}
        md.append(f"| {m} | {n} | {pct(f1, n)}% | " + " | ".join(f_(means[k]) for k in FIELDS) + f" | {cd.get(1,0)} | {cd.get(2,0)} | {cd.get(3,0)} |")
    for k in FIELDS:
        md += ["", f"Histogram of {k} (count of places with the value in [i, i+1), 10.0 in the last bin):", "",
               "| model | " + " | ".join(str(i) for i in range(11)) + " |", "|---|" + "---|" * 11]
        for m in names_m:
            md.append(f"| {m} | " + " | ".join(str(res["perModel"][m]["hist"][k][str(i)]) for i in range(11)) + " |")

    # pairs
    if len(names_m) > 1:
        md += ["", "## Agreement between models", "", "Per field: Spearman / mean absolute difference. f: percent agreement and Cohen kappa.", "",
               "| pair | common | f agree | kappa | " + " | ".join(f"{k} spearman / mad" for k in FIELDS) + " |", "|---|---|---|---|---|---|---|---|"]
        for i, x in enumerate(names_m):
            for y in names_m[i + 1:]:
                ids = sorted(set(M[x]["places"]) & set(M[y]["places"]))
                n = len(ids)
                fa = [M[x]["places"][k]["f"] for k in ids]
                fb = [M[y]["places"][k]["f"] for k in ids]
                e = {"common": n, "fAgreementPct": pct(sum(p == q for p, q in zip(fa, fb)), n), "kappa": r(kappa(fa, fb)), "fields": {}}
                cells = []
                for k in FIELDS:
                    va = [M[x]["places"][i2][k] for i2 in ids]
                    vb = [M[y]["places"][i2][k] for i2 in ids]
                    sp = r(spearman(va, vb))
                    mad = r(sum(abs(p - q) for p, q in zip(va, vb)) / n if n else None, 2)
                    e["fields"][k] = {"spearman": sp, "meanAbsDiff": mad}
                    cells.append(f"{f_(sp)} / {f_(mad)}")
                res["pairs"][f"{x} vs {y}"] = e
                md.append(f"| {x} vs {y} | {n} | {f_(e['fAgreementPct'])}% | {f_(e['kappa'])} | " + " | ".join(cells) + " |")

    # vs catalog
    md += ["", "## Agreement with our current data", "",
           "rps_featured: the app's flag (`places.rps_featured` of roampass.sqlite). 'Art' = the named-art overrides in Scripts/overrides.json.",
           "Spearman of each rating against the v2 ratings (rg~globalRating, rgc~categoryRating, rc~countryRating; rcc has no v2 counterpart).", ""]
    for m in names_m:
        P = M[m]["places"]
        cm = Counter()
        for k, v in P.items():
            if k in info:
                cm[(v["f"], info[k]["rpsf"])] += 1
        n = sum(cm.values())
        agree = cm[(1, 1)] + cm[(0, 0)]
        ids = [k for k in P if k in info]
        ent = {"compared": n, "agreementPct": pct(agree, n),
               "kappa": r(kappa([P[k]["f"] for k in ids], [info[k]["rpsf"] for k in ids])),
               "confusion": {f"opinion{o}_feat{c}": cm[(o, c)] for o in (0, 1) for c in (0, 1)}}
        artids = [k for k in ids if k in art]
        ent["art"] = {"count": len(artids), "opinionYes": sum(P[k]["f"] for k in artids)}
        ent["spearmanVsV2"] = {}
        if rat:
            for fld, v2 in RF:
                both = [k for k in ids if k in rat and v2 in rat[k]]
                ent["spearmanVsV2"][fld] = {"v2": v2, "n": len(both), "spearman": r(spearman([P[k][fld] for k in both], [rat[k][v2] for k in both]))}
        res["vsCatalog"][m] = ent
        md += [f"### {m}", "", f"Compared: {n}; agreement on f {f_(ent['agreementPct'])}%; Cohen kappa {f_(ent['kappa'])}", "",
               "| | rps_featured=1 | rps_featured=0 |", "|---|---|---|",
               f"| opinion f=1 | {cm[(1,1)]} | {cm[(1,0)]} |", f"| opinion f=0 | {cm[(0,1)]} | {cm[(0,0)]} |", ""]
        md.append(f"Named-art overrides among this model's places: {len(artids)}; opinion says yes for {ent['art']['opinionYes']}.")
        if rat:
            md.append("")
            md += ["| field | v2 rating | n | Spearman |", "|---|---|---|---|"]
            for fld, v2 in RF:
                x = ent["spearmanVsV2"][fld]
                md.append(f"| {fld} | {v2} | {x['n']} | {f_(x['spearman'])} |")
        else:
            md.append("Scripts/ratings/v2/ratings.json not found: rating correlation skipped.")
        md.append("")

    # disputed
    allids = sorted(set().union(*[set(M[m]["places"]) for m in names_m]) & set(info))
    dis = []
    for k in allids:
        ops = {m: M[m]["places"][k] for m in names_m if k in M[m]["places"]}
        votes = [o["f"] for o in ops.values()] + [info[k]["rpsf"]]
        ones = sum(votes)
        minority = min(ones, len(votes) - ones)
        rgs = [o["rg"] for o in ops.values()]
        v2g = rat.get(k, {}).get("globalRating")
        spread = max(rgs) - min(rgs)
        vs2 = (sum(abs(x - v2g) for x in rgs) / len(rgs)) if v2g is not None else 0.0
        cf = info[k]["rpsf"]
        fdis = 0.0
        for o in ops.values():
            if o["f"] == 1 and cf == 0:
                fdis += o["rg"] * o["conf"] / 3
            elif o["f"] == 0 and cf == 1:
                fdis += (10 - o["rg"]) * o["conf"] / 3
        strength = spread + vs2 + fdis
        if minority == 0 and spread < 3 and vs2 < 3:
            continue
        dis.append((-minority / len(votes), -strength, k, ops, v2g))
    dis.sort(key=lambda t: (t[0], t[1], t[2]))
    top = dis[:60]
    res["disputed"] = [{"id": k, "name": info[k]["name"], "country": info[k]["country"], "subtype": info[k]["subtype"],
                        "rpsFeatured": info[k]["rpsf"], "art": k in art, "v2GlobalRating": v2g, "opinions": ops} for _, _, k, ops, v2g in top]
    md += ["## 60 most disputed places", "",
           "Order: share of dissenting f votes (models and catalog), then strength = rg spread between models + mean |rg - v2 globalRating| + confidence-weighted f dissent against the catalog.", "",
           "| id | name | country | subtype | rps_featured | v2 global | " + " | ".join(f"{m} f/rg/conf" for m in names_m) + " |", "|---|---|---|---|---|---|" + "---|" * len(names_m)]
    for _, _, k, ops, v2g in top:
        cells = [(f"{o['f']}/{o['rg']}/{o['conf']}" if (o := ops.get(m)) else "-") for m in names_m]
        md.append(f"| {k} | {info[k]['name'].replace('|','/')} | {info[k]['country']} | {info[k]['subtype']} | {info[k]['rpsf']}{' (art)' if k in art else ''} | {f_(v2g)} | " + " | ".join(cells) + " |")

    # groups
    def share(keyfn, label, limit):
        groups = defaultdict(list)
        for k in allids:
            groups[keyfn(k)].append(k)
        sel = sorted(groups.items(), key=lambda kv: (-len(kv[1]), kv[0]))[:limit]
        out = []
        md.extend(["", f"## Agreement by {label}", "",
                   "Share of places where all models and the catalog flag give the same f verdict" + ("" if len(names_m) > 1 else " (one model: opinion vs catalog)") + ".", "",
                   f"| {label} | places | all agree | opinion f=1 | rps_featured=1 |", "|---|---|---|---|---|"])
        for key, ks in sel:
            ag = 0
            f1 = 0
            for k in ks:
                v = {M[m]["places"][k]["f"] for m in names_m if k in M[m]["places"]} | {info[k]["rpsf"]}
                ag += len(v) == 1
                f1 += sum(M[m]["places"][k]["f"] for m in names_m if k in M[m]["places"]) / max(1, sum(k in M[m]["places"] for m in names_m))
            cf = sum(info[k]["rpsf"] for k in ks)
            e = {"key": key, "places": len(ks), "agreePct": pct(ag, len(ks)), "opinionF1Pct": pct(f1, len(ks)), "rpsFeaturedPct": pct(cf, len(ks))}
            out.append(e)
            md.append(f"| {key} | {len(ks)} | {e['agreePct']}% | {e['opinionF1Pct']}% | {e['rpsFeaturedPct']}% |")
        return out
    res["bySubtype"] = share(lambda k: info[k]["subtype"], "subtype", 25)
    res["byCountry"] = share(lambda k: info[k]["country"], "country", 15)

    # unknown
    unk = [k for k in allids if all(M[m]["places"][k]["conf"] == 1 for m in names_m if k in M[m]["places"]) and any(k in M[m]["places"] for m in names_m)]
    res["unknownToModels"] = {"count": len(unk), "sample": unk[:200]}
    md += ["", "## Unknown to models (conf=1 for every model)", "", f"{len(unk)} places. Showing up to 200 (rps_featured, then g per model).", "",
           "| id | name | country | subtype | catalog | " + " | ".join(f"{m} f/rg" for m in names_m) + " |", "|---|---|---|---|---|" + "---|" * len(names_m)]
    for k in unk[:200]:
        cells = [(f"{M[m]['places'][k]['f']}/{M[m]['places'][k]['rg']}" if k in M[m]["places"] else "-") for m in names_m]
        md.append(f"| {k} | {info[k]['name'].replace('|','/')} | {info[k]['country']} | {info[k]['subtype']} | {info[k]['rpsf']} | " + " | ".join(cells) + " |")

    with open(os.path.join(a.out, "compare.json"), "w", encoding="utf-8") as f:
        json.dump(res, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write("\n")
    with open(os.path.join(a.out, "compare-report.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(md) + "\n")
    print("wrote compare-report.md and compare.json in", a.out)


if __name__ == "__main__":
    main()
