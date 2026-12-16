#!/usr/bin/env python3
"""Validate and merge one model's batch answers.  Usage: python3 Scripts/opinions/merge.py MODEL

Reads Scripts/opinions/<MODEL>/batch-NNNN.json, checks each against input/MANIFEST.json, writes
Scripts/opinions/<MODEL>.json (deterministic, no timestamps). Exit code 1 if any batch is missing/invalid
(the merged file is still written from valid batches unless --strict is given).
"""
import argparse, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))


def validate(path, ids):
    errs = []
    try:
        data = json.load(open(path, encoding="utf-8"))
    except Exception as e:
        return None, [f"not valid JSON: {e}"]
    if not isinstance(data, list):
        return None, ["top level is not a JSON array"]
    got, seen = [], set()
    out = {}
    for i, o in enumerate(data):
        w = f"row {i}"
        if not isinstance(o, dict):
            errs.append(f"{w}: not an object"); continue
        extra = set(o) - {"id", "f", "rg", "rgc", "rc", "rcc", "conf", "n"}
        if extra:
            errs.append(f"{w}: unknown keys {sorted(extra)}")
        pid = o.get("id")
        if not isinstance(pid, str):
            errs.append(f"{w}: id missing or not a string"); continue
        w = f"{pid}"
        if pid in seen:
            errs.append(f"{w}: duplicate id")
        seen.add(pid); got.append(pid)
        rec = {}
        f, conf, n = o.get("f"), o.get("conf"), o.get("n", "")
        if type(f) is not int or f not in (0, 1):
            errs.append(f"{w}: f must be 0 or 1, got {f!r}")
        if type(conf) is not int or conf not in (1, 2, 3):
            errs.append(f"{w}: conf must be 1, 2 or 3, got {conf!r}")
        rec["f"], rec["conf"] = f, conf
        for k in ("rg", "rgc", "rc", "rcc"):
            v = o.get(k)
            if type(v) not in (int, float) or isinstance(v, bool) or v != v or not 0 <= v <= 10:
                errs.append(f"{w}: {k} must be a number 0-10, got {v!r}")
                rec[k] = v
            else:
                rec[k] = round(float(v), 1)
        if n is None:
            n = ""
        if not isinstance(n, str) or len(n) > 80:
            errs.append(f"{w}: n must be a string of at most 80 chars")
            n = str(n)[:80]
        rec["n"] = n
        out[pid] = rec
    exp = set(ids)
    miss, extra = sorted(exp - seen), sorted(seen - exp)
    if miss:
        errs.append(f"{len(miss)} ids missing, e.g. {miss[:3]}")
    if extra:
        errs.append(f"{len(extra)} ids not in the input batch, e.g. {extra[:3]}")
    if not miss and not extra and not errs and got != list(ids):
        errs.append("ids are all present but in a different order than the input")
    return out, errs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("model")
    ap.add_argument("--dir", default=HERE, help="opinions root (default: this folder)")
    ap.add_argument("--strict", action="store_true", help="write nothing unless all batches are valid")
    a = ap.parse_args()
    root = a.dir
    manifest = json.load(open(os.path.join(root, "input", "MANIFEST.json")))
    mdir = os.path.join(root, a.model)
    places, bad, missing, ok = {}, [], [], []
    for b in manifest["batches"]:
        fn = b["file"].replace(".tsv", ".json")
        p = os.path.join(mdir, fn)
        if not os.path.exists(p):
            missing.append(fn); continue
        out, errs = validate(p, b["ids"])
        if errs:
            bad.append((fn, errs)); continue
        places.update(out); ok.append(fn)
    print(f"model {a.model}: {len(ok)} valid, {len(bad)} invalid, {len(missing)} missing of {len(manifest['batches'])} batches")
    for fn, errs in bad:
        print(f"INVALID {fn}: {len(errs)} problem(s)")
        for e in errs[:8]:
            print("   -", e)
        if len(errs) > 8:
            print(f"   ... and {len(errs) - 8} more")
    if missing:
        print(f"MISSING {len(missing)} batch(es): " + (", ".join(missing) if len(missing) <= 10 else ", ".join(missing[:5]) + f", ... , {missing[-1]}"))
    complete = not bad and not missing
    if a.strict and not complete:
        sys.exit(1)
    if not ok:
        sys.exit(1)
    res = {"model": a.model, "catalogSha256": manifest["catalogSha256"],
           "generatedFrom": {"batches": ok, "complete": complete, "missingOrInvalid": sorted(missing + [f for f, _ in bad])},
           "places": {k: places[k] for k in sorted(places)}}
    outp = os.path.join(root, a.model + ".json")
    with open(outp, "w", encoding="utf-8") as f:
        json.dump(res, f, ensure_ascii=False, indent=0, sort_keys=True)
        f.write("\n")
    print(f"wrote {outp}: {len(places)} places" + ("" if complete else " (INCOMPLETE)"))
    sys.exit(0 if complete else 1)


if __name__ == "__main__":
    main()
