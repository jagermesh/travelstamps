#!/usr/bin/env python3
"""Preview of a combined "ai_featured" score from the model opinion files. Analysis only: reads, never changes the catalog.

  python3 Scripts/opinions/ai_featured.py [--config FILE] [--root DIR]

Reads Scripts/opinions/<model>.json for the models in the config, Roampass/Resources/catalog.json and
Scripts/overrides.json is no longer read here (there is no featured override). UNESCO, named art and the app's `rps_featured` flag are NOT inputs
(only reported; the flag is read from the built roampass.sqlite). Writes ai_featured-report.md and ai_featured-preview.json (recommended preset) next to this script.
Everything is tunable in ai_featured.config.json. Deterministic, standard library only.
"""
import argparse, copy, json, os, re, sqlite3, sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import snapshot  # category mapping
import catalog_io

KEYS = ("rg", "rgc", "rc", "rcc")


def deep_merge(a, b):
    out = copy.deepcopy(a)
    for k, v in b.items():
        out[k] = deep_merge(out[k], v) if isinstance(v, dict) and isinstance(out.get(k), dict) else copy.deepcopy(v)
    return out


def percentile_map(values):
    """id -> percentile 0..10 with average ranks for ties."""
    items = sorted(values.items(), key=lambda kv: (kv[1], kv[0]))
    n = len(items)
    out = {}
    i = 0
    while i < n:
        j = i
        while j + 1 < n and items[j + 1][1] == items[i][1]:
            j += 1
        pr = (i + j) / 2 / max(1, n - 1) * 10
        for k in range(i, j + 1):
            out[items[k][0]] = pr
        i = j + 1
    return out


def category_offsets(score, unk, world, min_n):
    """Per model and category additive offset that moves the model's mean score on the places BOTH models know to the
    average of the models' means (so neither model is the reference). Small categories fall back to the overall offset."""
    ms = list(score)
    common = [i for i in score[ms[0]] if all(i in score[m] and not unk[m].get(i, True) for m in ms)]
    def offs_for(items):
        means = {m: sum(score[m][i] for i in items) / len(items) for m in ms}
        t = sum(means.values()) / len(ms)
        return {m: t - means[m] for m in ms}
    overall = offs_for(common) if common else {m: 0.0 for m in ms}
    out = {m: {"*": overall[m]} for m in ms}
    by = defaultdict(list)
    for i in common:
        by[world[i]["category"]].append(i)
    for c, items in by.items():
        if len(items) >= min_n:
            o = offs_for(items)
            for m in ms:
                out[m][c] = o[m]
    return out


def pctl(sorted_vals, q):
    if not sorted_vals:
        return None
    k = (len(sorted_vals) - 1) * q
    lo = int(k)
    hi = min(lo + 1, len(sorted_vals) - 1)
    return sorted_vals[lo] + (sorted_vals[hi] - sorted_vals[lo]) * (k - lo)


def known(models, defaults, i):
    """Known by every model: conf above the unknown limit and not the sentinel pair."""
    sen = defaults["sentinel"]
    for m, P in models.items():
        v = P.get(i)
        if v is None or v["conf"] <= defaults["unknown"]["maxConf"]:
            return False
        if m in sen["models"] and v["rg"] == sen["rg"] and v["rgc"] == sen["rgc"]:
            return False
    return True


def unknown_all(models, defaults, i):
    """No model knows the place: each has conf 1 or the sentinel pair."""
    sen = defaults["sentinel"]
    for m, P in models.items():
        v = P.get(i)
        if v is None:
            continue
        if not (v["conf"] <= defaults["unknown"]["maxConf"] or (m in sen["models"] and v["rg"] == sen["rg"] and v["rgc"] == sen["rgc"])):
            return False
    return True


def review_reason(models, cfg, i):
    sen = cfg["sentinel"]
    parts = []
    for m, P in models.items():
        v = P.get(i)
        if v is None:
            continue
        if m in sen["models"] and v["rg"] == sen["rg"] and v["rgc"] == sen["rgc"]:
            parts.append("sentinel")
        elif v["conf"] <= cfg["unknown"]["maxConf"]:
            parts.append("conf1")
    parts.sort()
    return {"conf1+conf1": "both_conf1", "conf1+sentinel": "conf1_and_sentinel", "sentinel+sentinel": "both_sentinel"}.get("+".join(parts), "both_unknown")


JUNK_WORDS = ("duplicate", "district", "not a destination", "not a real", "variant", "wrong country", "neighbourhood", "neighborhood",
              "suburb", "administrative", "municipality", "borough", "village", "locality", "name variant", "doubtful")
ADMIN_NAME = ("municipality", "district", "parish", "commune", "county", "province", "prefecture", "department", "borough", "voivodeship")
GEM_CATS = {"Waterfall", "Cave", "Lake", "Mountain", "Historic site", "Sacred place", "Castle", "Museum", "Beach", "Landmark",
            "National park", "Nature reserve", "Lighthouse", "Zoo or garden", "Marine protected area", "Dive site", "Ski resort"}


def guess(i, w, models):
    notes = " ".join((P[i].get("n") or "") for P in models.values() if i in P).lower()
    if any(k in notes for k in JUNK_WORDS):
        return "junk?", "model note flags it: " + notes.strip()[:60]
    nm = w["name"].lower()
    if any(k in nm for k in ADMIN_NAME):
        return "junk?", "administrative-unit name"
    if w["category"] == "Airport":
        return "junk?", "airport, not a destination"
    if w["category"] in ("City", "Capital"):
        return "unclear", "small settlement, no notes"
    if w["category"] == "State or regional park":
        return "unclear", "local park, no notes"
    if w["category"] in GEM_CATS:
        return "gem?", "natural/heritage entry the models do not know, no flag in notes"
    return "unclear", "no signal"


def rps_featured_flags(root):
    """{place id: 0/1} of places.rps_featured in the built database of `root` (empty when the database is missing or older)."""
    db = os.path.join(root, "Roampass", "Resources", "roampass.sqlite")
    if not os.path.exists(db):
        return {}
    conn = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
    try:
        return {i: int(f) for i, f in conn.execute("SELECT id, rps_featured FROM places")}
    except sqlite3.Error:
        return {}
    finally:
        conn.close()


def load_world(root, cfg):
    cat = catalog_io.load_catalog_in(root)
    rpsf = rps_featured_flags(root)
    names = {c["countryCode"]: c["name"] for c in cat["countries"]}
    world = {}
    for p in cat["places"]:
        code = (p.get("countryCodes") or [""])[0]
        world[p["id"]] = {"id": p["id"], "name": p["name"], "country": names.get(code, code or "Unknown"), "kind": p["kind"],
                          "subtype": p["subtype"], "category": snapshot.category(p), "rpsFeat": rpsf.get(p["id"], 0),
                          "unesco": "unesco" in (p.get("interests") or [])}
    over = {}   # no manual featured override any more (removed 2026-12-23)
    art_dir = os.path.join(root, "Art", "places")   # named art: Art/places/wd_Q<digits>.png (seasonal variants ignored); information only
    art = {"wd:" + mm.group(1) for f in (os.listdir(art_dir) if os.path.isdir(art_dir) else []) if (mm := re.fullmatch(r"wd_(Q\d+)\.png", f))}
    models = {}
    for m in cfg["models"]:
        models[m] = json.load(open(os.path.join(HERE, m + ".json")))["places"]
    return world, over, art, models


def run_preset(name, cfg, world, over, art, models):
    rw = cfg["ratingWeights"]
    wsum = sum(rw.values()) + cfg["fWeight"]
    sen = cfg["sentinel"]
    ids = sorted(world)
    cal = cfg["calibration"]
    unk_conf = cfg["unknown"]["maxConf"]
    score, wt, unk = {}, {}, {}
    for m, P in models.items():
        sc, w, u = {}, {}, {}
        for i in ids:
            v = P.get(i)
            if v is None:
                continue
            sc[i] = (sum(rw[k] * v[k] for k in KEYS) + cfg["fWeight"] * 10 * v["f"]) / wsum
            w[i] = cfg["confWeights"][str(v["conf"])]
            u[i] = v["conf"] <= unk_conf
            if m in sen["models"] and v["rg"] == sen["rg"] and v["rgc"] == sen["rgc"] and sen["mode"] == "exclude":
                w[i] = 0.0
                u[i] = True
        score[m], wt[m], unk[m] = sc, w, u
    # An unknown model gets weight 0 when the other model knows the place: the known model decides alone, no penalty.
    one_only = 0
    if cfg["unknown"]["zeroWeightIfOtherKnows"]:
        for i in ids:
            if any(i in unk[m] and not unk[m][i] for m in models):
                for m in models:
                    if i in unk[m] and unk[m][i]:
                        wt[m][i] = 0.0
    for i in ids:
        if sum(1 for m in models if wt[m].get(i, 0.0) > 0) == 1 and len(models) > 1:
            one_only += 1
    if cal["mode"] == "percentile":
        for m in models:
            pm = percentile_map({i: s for i, s in score[m].items() if wt[m][i] > 0 or not unk[m][i]})
            score[m] = {i: pm.get(i, 0.0) for i in score[m]}
    elif cal["mode"] == "offset":
        offs = category_offsets(score, unk, world, cal["minCategoryN"])
        for m in models:
            score[m] = {i: min(10.0, max(0.0, s + offs[m].get(world[i]["category"], offs[m]["*"]))) for i, s in score[m].items()}
    maxw = max(cfg["confWeights"].values()) * len(models)
    rating, conf = {}, {}
    for i in ids:
        tw = sum(wt[m].get(i, 0.0) for m in models)
        rating[i] = sum(wt[m][i] * score[m][i] for m in models if i in wt[m]) / tw if tw > 0 else 0.0
        conf[i] = tw / maxw
    sel = cfg["selection"]
    nr = cfg["needsReview"]
    # Review = no model knows the place. Such places are never featured by score; nothing is excluded or deleted.
    review_all = {i: review_reason(models, cfg, i) for i in ids if nr["enabled"] and unknown_all(models, cfg, i)}
    rr = {i: round(rating[i], 2) for i in ids}  # ties are compared after rounding to 2 decimals
    groups = Counter(rr[i] for i in ids if i not in review_all)
    gl = sorted(groups.items(), reverse=True)
    cum, run = [], 0
    for v, n in gl:
        run += n
        cum.append(run)
    thr = sel.get("threshold")
    if thr is not None:
        thr = round(thr, 2)
        k = max([j for j, (v, n) in enumerate(gl) if v >= thr], default=0)
    else:
        # nearest tie-group boundary to targetCount; a tie group is taken whole or left out whole
        k = min(range(len(gl)), key=lambda j: (abs(cum[j] - sel["targetCount"]), cum[j]))
        thr = gl[k][0]
    tie_groups = [{"score": gl[j][0], "size": gl[j][1], "cumulative": cum[j], "included": j <= k} for j in range(max(0, k - 3), min(len(gl), k + 4))]
    featured = {i for i in ids if i not in review_all and rr[i] >= thr}
    review = set(review_all)
    base = set(featured)
    ranked = sorted(ids, key=lambda i: (-rr[i], i))
    guaranteed = set()
    for key, minimum in (("country", sel["minPerCountry"]), ("category", sel["minPerCategory"])):
        if not minimum:
            continue
        by = defaultdict(list)
        for i in ranked:
            by[world[i][key]].append(i)
        for g, lst in by.items():
            have = sum(1 for i in lst if i in featured)
            for i in lst:
                if have >= minimum:
                    break
                if i not in featured and i not in review and conf[i] > 0:
                    featured.add(i); guaranteed.add(i); have += 1
    forced_in = forced_out = 0
    if cfg["applyOverrides"]:
        for i, v in over.items():
            if i in world:
                if v and i not in featured:
                    forced_in += 1
                if not v and i in featured:
                    forced_out += 1
                (featured.add if v else featured.discard)(i)
                if v:
                    review.discard(i)
    return {"name": name, "cfg": cfg, "rating": rating, "conf": conf, "featured": featured, "review": review - featured, "reviewAll": review_all, "tieGroups": tie_groups, "target": sel.get("targetCount"),
            "threshold": thr, "base": base, "guaranteed": guaranteed, "forcedIn": forced_in, "forcedOut": forced_out,
            "oneOnly": one_only, "forcedSet": {i for i, v in over.items() if v and i in world} if cfg["applyOverrides"] else set(), "score": score, "wt": wt}


def table(rows, head):
    return ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)] + ["| " + " | ".join(str(c).replace("|", "/") for c in r) + " |" for r in rows]


def report(res, world, art, models, ids):
    nm = list(models)
    md = []
    f = res["featured"]
    r = res["rating"]
    md += [f"## Preset `{res['name']}`", "", f"Config: `{json.dumps(res['cfg'], sort_keys=True)}`", "",
           f"- Threshold on ai_rating: {res['threshold']}",
           f"- Featured total: **{len(f)}** (by score {len(res['base'])}, added by minimum guarantees {len(res['guaranteed'])}, forced in by overrides {res['forcedIn']}, forced out {res['forcedOut']})",
           f"- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): {res['oneOnly']}",
           f"- Needs review (no model knows the place; never featured by score): {len(res['review'])}",
           f"- Target {res['target']}, real count by score {len(res['base'])} (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):", ""]
    md += table([(g["score"], g["size"], g["cumulative"], "yes" if g["included"] else "no") for g in res["tieGroups"]], ["score", "group size", "cumulative count", "included"])
    md += [""]
    md += [""]
    un = [i for i in ids if world[i]["unesco"]]
    md += [f"- Information only: UNESCO places {len(un)}, left out by this preset {sum(1 for i in un if i not in f)}; "
           f"named-art places {len(art)}, left out by score alone (before overrides) {sum(1 for i in art if i not in res['base'] and i not in res['guaranteed'])}, left out finally {sum(1 for i in art if i not in f)}"]
    of = [i for i in ids if world[i]["rpsFeat"]]
    both = sum(1 for i in f if world[i]["rpsFeat"])
    md += [f"- Overlap with the app's rps_featured (information only): rps_featured {len(of)}; both {both}; only new {len(f) - both}; only rps_featured {len(of) - both}", ""]

    for key, label in (("country", "country"), ("category", "category"), ("kind", "kind")):
        tot, fe = Counter(world[i][key] for i in ids), Counter(world[i][key] for i in f)
        rows = sorted(tot, key=lambda g: (-tot[g], g))
        if key == "country":
            md += [f"### Featured per {label}: 25 largest countries by total places", ""] + table([(g, f"{fe[g]} / {tot[g]}", f"{100*fe[g]/tot[g]:.0f}%") for g in rows[:25]], [label, "featured / total", "share"]) + [""]
            low = sorted([g for g in tot if tot[g] >= 20], key=lambda g: (fe[g] / tot[g], g))[:25]
            md += [f"### Featured per {label}: bottom 25 by share (countries with at least 20 places)", ""] + table([(g, f"{fe[g]} / {tot[g]}", f"{100*fe[g]/tot[g]:.0f}%") for g in low], [label, "featured / total", "share"]) + [""]
        else:
            md += [f"### Featured per {label}", ""] + table([(g, f"{fe[g]} / {tot[g]}", f"{100*fe[g]/tot[g]:.0f}%") for g in rows], [label, "featured / total", "share"]) + [""]
        zero = sorted(g for g in tot if fe[g] == 0)
        md += [f"{label.capitalize()} with zero featured (check manually, nothing is raised automatically): {len(zero)}" + (": " + ", ".join(zero[:60]) + (" ..." if len(zero) > 60 else "") if zero else ""), ""]

    def lst(title, items, extra=None):
        rows = []
        for i in items:
            w = world[i]
            sc = " / ".join(f"{res['score'][m][i]:.1f}" if i in res["score"][m] else "-" for m in nm)
            rows.append((i, w["name"], w["country"], w["category"], f"{r[i]:.2f}", sc, f"{res['conf'][i]:.2f}", w["rpsFeat"]))
        return [f"### {title}", ""] + table(rows, ["id", "name", "country", "category", "ai_rating", "model scores (" + "/".join(nm) + ")", "ai_conf", "rps_featured"]) + [""]
    byr = sorted(ids, key=lambda i: (-r[i], i))
    md += lst("50 highest-rated excluded places", [i for i in byr if i not in f][:50])
    md += lst("50 lowest-rated included places", [i for i in reversed(byr) if i in f][:50])
    if len(nm) > 1:
        dif = [i for i in ids if all(i in res["score"][m] for m in nm)]
        dif.sort(key=lambda i: (-abs(res["score"][nm[0]][i] - res["score"][nm[1]][i]), i))
        md += lst(f"50 places where the models differ most ({nm[0]} vs {nm[1]} score)", dif[:50])
    rv = sorted(res["review"], key=lambda i: (-r[i], i))
    md += [f"Needs review: {len(rv)} places (examples below, highest rated first)", ""] + lst("Needs review, 30 examples", rv[:30])
    on = sorted((i for i in f if not world[i]["rpsFeat"]), key=lambda i: (-r[i], i))
    oo = sorted((i for i in ids if world[i]["rpsFeat"] and i not in f), key=lambda i: (-r[i], i))
    md += lst("30 only-new (featured now, not rps_featured), highest rated", on[:30])
    md += lst("30 only-old (rps_featured, not featured now), highest rated", oo[:30])
    return md


def calibration_section(world, models, defaults, ids):
    nm = list(models)
    both = [i for i in ids if known(models, defaults, i)]
    md = ["## Calibration: is one model stricter?", "",
          f"Computed on the {len(both)} places both models know (conf 2 or 3, not the GPT sentinel). Fields: rg, rgc, rc, rcc. Diff = {nm[1]} minus {nm[0]}.", ""]
    rows = []
    stats = {}
    for k in KEYS:
        for m in nm:
            v = sorted(models[m][i][k] for i in both)
            stats[(k, m)] = v
            rows.append((k, m, f"{sum(v)/len(v):.2f}", *(f"{pctl(v, q):.1f}" for q in (0.1, 0.25, 0.5, 0.75, 0.9))))
    md += ["### Overall distribution", ""] + table(rows, ["field", "model", "mean", "p10", "p25", "median", "p75", "p90"]) + [""]
    for key in ("category", "kind"):
        groups = defaultdict(list)
        for i in both:
            groups[world[i][key]].append(i)
        rows, ranking = [], []
        for g in sorted(groups, key=lambda g: (-len(groups[g]), g)):
            items = groups[g]
            cells, ad = [], 0.0
            for k in KEYS:
                ma = sum(models[nm[0]][i][k] for i in items) / len(items)
                mb = sum(models[nm[1]][i][k] for i in items) / len(items)
                med_a = pctl(sorted(models[nm[0]][i][k] for i in items), 0.5)
                med_b = pctl(sorted(models[nm[1]][i][k] for i in items), 0.5)
                cells.append(f"{ma:.1f}/{mb:.1f} ({mb-ma:+.1f}); med {med_a:.1f}/{med_b:.1f}")
                ad += abs(mb - ma) / len(KEYS)
            rows.append((g, len(items), *cells, f"{ad:.2f}"))
            ranking.append((ad, g, len(items)))
        md += [f"### By {key}", "", f"Cells: mean {nm[0]}/{nm[1]} (diff); median {nm[0]}/{nm[1]}. Last column: mean absolute mean-difference over the four fields.", ""]
        md += table(rows, [key, "n", *KEYS, "avg abs diff"]) + [""]
        big = sorted([r for r in ranking if r[2] >= 20], reverse=True)[:5]
        small = sorted([r for r in ranking if r[2] >= 20])[:3]
        md += [f"Largest differences by {key} (n at least 20): " + "; ".join(f"{g} ({d:.2f}, n={n})" for d, g, n in big) + ".",
               f"Smallest: " + "; ".join(f"{g} ({d:.2f}, n={n})" for d, g, n in small) + ".", ""]
    over = {k: (sum(models[nm[1]][i][k] for i in both) - sum(models[nm[0]][i][k] for i in both)) / len(both) for k in KEYS}
    stricter = nm[0] if sum(over.values()) > 0 else nm[1]
    md += [f"Overall mean difference per field ({nm[1]} minus {nm[0]}): " + ", ".join(f"{k} {v:+.2f}" for k, v in over.items()) + f". On the shared known places **{stricter}** is the stricter model.", ""]
    return md


def unknown_section(world, models, defaults, ids):
    nm = list(models)
    unk = [i for i in ids if unknown_all(models, defaults, i)]
    md = ["## Places both models do not know", "",
          f"Definition: every model has conf 1 or (GPT) the sentinel pair rg 1.0 / rgc 1.5. Count: **{len(unk)}** of {len(ids)}.", ""]
    for key in ("kind", "category"):
        c = Counter(world[i][key] for i in unk)
        md += [f"By {key}: " + ", ".join(f"{g} {n}" for g, n in sorted(c.items(), key=lambda kv: (-kv[1], kv[0]))), ""]
    c = Counter(world[i]["country"] for i in unk)
    tot = Counter(world[i]["country"] for i in ids)
    md += ["Top 20 countries: " + ", ".join(f"{g} {n}/{tot[g]}" for g, n in sorted(c.items(), key=lambda kv: (-kv[1], kv[0]))[:20]), ""]
    gs = {i: guess(i, world[i], models) for i in unk}
    gc = Counter(g for g, _ in gs.values())
    md += ["Guess for all of them (rules over model notes `n` and catalog fields only, no web): " + ", ".join(f"{g} {n}" for g, n in sorted(gc.items())) + ".",
           "Rules: `junk?` if a note mentions duplicate, district, variant, wrong country, not a destination (or similar), if the name is an administrative unit, or it is an airport; `gem?` if it is a natural or heritage category with no such flag; `unclear` for small settlements and local parks.", ""]
    # 60 examples: 20 per guess group, spread over countries (first one per country, then the rest), best-known first
    ex = []
    for g in ("junk?", "gem?", "unclear"):
        pool = sorted((i for i in unk if gs[i][0] == g), key=lambda i: (world[i]["country"], i))
        seen, first, rest = set(), [], []
        for i in pool:
            (rest if world[i]["country"] in seen else first).append(i)
            seen.add(world[i]["country"])
        ex += (first + rest)[:20]
    rows = []
    for i in ex:
        w = world[i]
        notes = " | ".join((models[m][i].get("n") or "") for m in nm if i in models[m]).strip(" |")
        rows.append((i, w["name"], w["country"], w["category"], w["kind"], gs[i][0], gs[i][1], notes or "-"))
    md += ["### 60 examples (20 per guess group)", ""] + table(rows, ["id", "name", "country", "category", "kind", "guess", "why", "notes n"]) + [""]
    return md


def boundary_section(res, world, models, ids):
    nm = list(models)
    r = res["rating"]
    ordered = sorted(ids, key=lambda i: (-round(r[i], 2), i))
    base = [i for i in ordered if i in res["base"]]
    below = [i for i in ordered if i not in res["base"] and i not in res["reviewAll"]]
    def rows(items):
        out = []
        for i in items:
            w = world[i]
            sc = " / ".join(f"{res['score'][m][i]:.1f}" if i in res["score"][m] else "-" for m in nm)
            cf = " / ".join(str(models[m][i]["conf"]) if i in models[m] else "-" for m in nm)
            notes = " | ".join((models[m][i].get("n") or "") for m in nm if i in models[m]).strip(" |")
            out.append((i, w["name"], w["country"], w["category"], f"{r[i]:.3f}", sc, cf, "review" if i in res["review"] else "", "forced" if i in res["forcedSet"] else "", w["rpsFeat"], notes or "-"))
        return out
    head = ["id", "name", "country", "category", "ai_rating", "scores " + "/".join(nm), "conf", "review", "override", "rps_featured", "notes n"]
    md = [f"## Boundary of preset `{res['name']}` (threshold {res['threshold']})", "",
          "Ranked by ai_rating rounded to 2 decimals; ids order places inside a tie group for display only. The cut-off never splits a tie group, so the two lists are the groups on either side of it. Review places (no model knows them) are never featured by score.", "",
          "### 40 just above the threshold (lowest rated that are featured by score)", ""]
    md += table(rows(base[-40:][::-1]), head) + ["", "### 40 just below the threshold (highest rated that are not featured by score)", ""]
    md += table(rows(below[:40]), head) + [""]
    return md


def review_section(results, world, ids, models, rec):
    res = results[rec]
    ra = res["reviewAll"]
    md = ["## Review queue (needs_review)", "",
          f"Places no model knows (every model has conf 1 or the GPT sentinel): **{len(ra)}**. They are not featured by score and nothing is deleted or excluded automatically; the preview file carries `needs_review` and a reason code.", ""]
    md += ["Reason codes: " + ", ".join(f"{k} {v}" for k, v in sorted(Counter(ra.values()).items())), ""]
    kc = Counter(world[i]["kind"] for i in ra)
    kt = Counter(world[i]["kind"] for i in ids)
    md += ["### Per kind", ""] + table([(k, f"{kc[k]} / {kt[k]}") for k in sorted(kt, key=lambda k: (-kt[k], k))], ["kind", "review / total"]) + [""]
    cc = Counter(world[i]["country"] for i in ra)
    ct = Counter(world[i]["country"] for i in ids)
    top = sorted(cc, key=lambda g: (-cc[g], g))[:30]
    md += ["### Per country (30 with the most review places)", ""] + table([(g, f"{cc[g]} / {ct[g]}") for g in top], ["country", "review / total"]) + [""]
    old = sum(1 for i in ra if world[i]["rpsFeat"])
    md += [f"Overlap with rps_featured: **{old}** of the {len(ra)} review places are rps_featured, {len(ra) - old} are not. "
           f"In terms of the rps_featured set ({sum(1 for i in ids if world[i]['rpsFeat'])} places) that is {100*old/max(1,sum(1 for i in ids if world[i]['rpsFeat'])):.1f}% of it now waiting for review.", ""]
    return md


def inflation_section(results, world, ids, base_name, diag_name):
    if base_name not in results or diag_name not in results:
        return []
    b, d = results[base_name], results[diag_name]
    tot = Counter(world[i]["category"] for i in ids)
    fb = Counter(world[i]["category"] for i in b["featured"])
    fd = Counter(world[i]["category"] for i in d["featured"])
    rows = [(c, f"{fb[c]} / {tot[c]}", f"{100*fb[c]/tot[c]:.0f}%", f"{fd[c]} / {tot[c]}", f"{100*fd[c]/tot[c]:.0f}%", f"{fd[c]-fb[c]:+d}") for c in sorted(tot, key=lambda c: (-tot[c], c))]
    md = ["## Check: are the high shares inflated by category-relative ratings?", "",
          f"`{base_name}` uses all four ratings; `{diag_name}` is the same preset with only rg and rc (rgc and rcc weight 0). Real counts: {len(b['featured'])} vs {len(d['featured'])}.", ""]
    md += table(rows, ["category", f"{base_name} featured / total", "share", f"{diag_name} featured / total", "share", "change"]) + [""]
    hi = [c for c in ("Castle", "Sacred place", "Mountain", "Capital") if c in tot]
    md += ["High-share categories (castle, sacred, mountain, capital): " + "; ".join(f"{c} {fb[c]}/{tot[c]} -> {fd[c]}/{tot[c]} ({fd[c]-fb[c]:+d})" for c in hi) + ".", ""]
    drop = sum(fb[c] - fd[c] for c in hi)
    totb = sum(fb[c] for c in hi)
    md += [f"Together these four lose {drop} of {totb} featured places ({100*drop/max(1,totb):.1f}%) when category-relative ratings are removed, against {len(b['featured'])-len(d['featured'])} overall."
           " A small loss means the share comes from a small, already well-selected set (these categories hold few places and mostly famous ones); a large loss would mean rgc/rcc inflate them.", ""]
    return md


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--config", default=os.path.join(HERE, "ai_featured.config.json"))
    ap.add_argument("--root", default=os.path.dirname(os.path.dirname(HERE)))
    ap.add_argument("--out", default=HERE)
    a = ap.parse_args()
    C = json.load(open(a.config))
    world, over, art, models = load_world(a.root, C)
    ids = sorted(world)
    md = ["# ai_featured preview", "", "Analysis only. Inputs: " + ", ".join(f"{m} ({len(p)} places)" for m, p in models.items()) +
          ". UNESCO, named art and rps_featured are not inputs; there is no manual override.", ""]
    summary = []
    results = {}
    zero_lists = {}
    for name, p in C["presets"].items():
        cfg = deep_merge(C["defaults"], p)
        res = run_preset(name, cfg, world, over, art, models)
        results[name] = res
        un = [i for i in ids if world[i]["unesco"]]
        of = [i for i in ids if world[i]["rpsFeat"]]
        both = sum(1 for i in res["featured"] if world[i]["rpsFeat"])
        cz = Counter(world[i]["country"] for i in ids); fz = Counter(world[i]["country"] for i in res["featured"])
        kz = Counter(world[i]["category"] for i in ids); fk = Counter(world[i]["category"] for i in res["featured"])
        zc = sorted(g for g in cz if fz[g] == 0); zk = sorted(g for g in kz if fk[g] == 0)
        flag = " (SUPERSEDED, quotas)" if cfg.get("superseded") else (" (diagnostic)" if cfg.get("diagnostic") else "")
        summary.append((name + flag, res["target"], len(res["featured"]), f"{res['threshold']:.2f}", len(res["review"]),
                        sum(1 for i in un if i not in res["featured"]), sum(1 for i in art if i not in res["base"] and i not in res["guaranteed"]),
                        both, len(res["featured"]) - both, len(of) - both, res["oneOnly"], len(zc), len(zk)))
        zero_lists[name] = (zc, zk)
    md += ["## Summary", ""] + table(summary, ["preset", "target", "real count", "threshold", "needs review", "UNESCO left out", "named art left out by score", "both (rps_featured+new)", "only new", "only rps_featured", "decided by one model", "countries with 0", "categories with 0"]) + [""]
    # agreement between presets
    names = list(results)
    md += ["Overlap between presets (places featured in both / smaller preset size):", ""]
    md += table([(x,) + tuple(f"{len(results[x]['featured'] & results[y]['featured'])}" for y in names) for x in names], ["", *names]) + [""]
    md += ["### Zero featured, to check manually (nothing is raised automatically)", ""]
    for n_, (zc, zk) in zero_lists.items():
        md.append(f"- `{n_}`: countries {len(zc)}" + (": " + ", ".join(zc) if zc else "") + f"; categories {len(zk)}" + (": " + ", ".join(zk) if zk else ""))
    md += [""]
    for n_, p_ in C["presets"].items():
        if p_.get("note"):
            md.append(f"- `{n_}`: {p_['note']}")
    md += [""]
    ic = C.get("inflationCheck")
    if ic:
        md += inflation_section(results, world, ids, ic["base"], ic["diagnostic"])
    md += review_section(results, world, ids, models, C["recommended"])
    md += calibration_section(world, models, C["defaults"], ids)
    md += unknown_section(world, models, C["defaults"], ids)
    md += boundary_section(results[C["recommended"]], world, models, ids)
    for name in names:
        md += report(results[name], world, art, models, ids)
    rec = C["recommended"]
    open(os.path.join(a.out, "ai_featured-report.md"), "w", encoding="utf-8").write("\n".join(md) + "\n")
    R = results[rec]
    prev = {i: {"ai_rating": round(R["rating"][i], 3), "ai_confidence": round(R["conf"][i], 3), "ai_featured": i in R["featured"],
                "score_featured": i in R["base"] or i in R["guaranteed"],   # the score result alone, before manual overrides
                "needs_review": i in R["reviewAll"], "review_reason": R["reviewAll"].get(i)} for i in ids}
    with open(os.path.join(a.out, "ai_featured-preview.json"), "w", encoding="utf-8") as f:
        json.dump({"preset": rec, "places": prev}, f, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
        f.write("\n")
    print("preset | featured | threshold | review | UNESCO out | art out by score | both | only new | only rps_featured | one-model-only | zero countries | zero categories")
    for s in summary:
        print(" | ".join(str(x) for x in s))
    print("recommended:", rec)


if __name__ == "__main__":
    main()
