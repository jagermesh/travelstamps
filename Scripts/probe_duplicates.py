#!/usr/bin/env python3
"""READ-ONLY duplicate probe over Roampass/Resources/catalog.json (nothing is changed).
Rule A: same normalised name + same primary country + < 3 km.
Rule B: a world_heritage inscription item and another place within 2 km whose names overlap.
Rule C (not merged): parent / child pairs such as a national park and its mountain.
Keeper: has bundled art > carries interest tags > most sitelinks (pop) > lowest QID. Writes the report to argv[1], default Scripts/admin/data/duplicates-probe.md (read by Scripts/admin)."""
import json
import math
import re
import sys
import unicodedata
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import catalog_io

ROOT = Path(__file__).resolve().parent.parent
CAT = catalog_io.load_places()
ART = {re.sub(r"^wd_", "wd:", f.stem) for f in (ROOT / "Roampass/Resources/PlaceArt/places").glob("*.heic")}
GENERIC = {"the", "of", "and", "de", "la", "le", "du", "des", "del", "di", "von", "der", "und", "national", "park", "site",
           "historic", "historical", "state", "monument", "memorial", "world", "heritage", "old", "town", "city", "centre",
           "center", "with", "its", "in", "at", "area", "conservation", "nature", "reserve"}


def norm(s):
    s = unicodedata.normalize("NFKD", s.lower())
    s = "".join(c for c in s if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9 ]", " ", s)


def key(s):
    return " ".join(norm(s).split())


def tokens(s):
    return {w for w in norm(s).split() if w not in GENERIC and len(w) > 1}


def km(a, b):
    dx = (a["longitude"] - b["longitude"]) * math.cos(math.radians((a["latitude"] + b["latitude"]) / 2)) * 111.32
    dy = (a["latitude"] - b["latitude"]) * 110.574
    return math.hypot(dx, dy)


def keeper_order(p):
    return (p["id"] not in ART, not p.get("interests"), -(p.get("pop") or 0), int(p["id"][4:]))


def groups_of(pairs):
    parent = {}

    def find(x):
        while parent.setdefault(x, x) != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x
    for a, b in pairs:
        parent[find(a)] = find(b)
    out = defaultdict(set)
    for x in list(parent):
        out[find(x)].add(x)
    return [sorted(v) for v in out.values()]


def main():
    by = {p["id"]: p for p in CAT}
    cell = defaultdict(list)
    for p in CAT:
        cell[(round(p["latitude"] / 0.1), round(p["longitude"] / 0.1))].append(p)
    A, B, BS = [], [], []
    for p in CAT:
        cx, cy = round(p["latitude"] / 0.1), round(p["longitude"] / 0.1)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for q in cell[(cx + dx, cy + dy)]:
                    if q["id"] <= p["id"]:
                        continue
                    d = km(p, q)
                    if d > 3:
                        continue
                    same_cc = p["countryCodes"][0] == q["countryCodes"][0]
                    if same_cc and key(p["name"]) == key(q["name"]):
                        A.append((p["id"], q["id"]))
                    elif d <= 2 and same_cc and (p["subtype"] == "world_heritage") != (q["subtype"] == "world_heritage"):
                        wh, ph = (p, q) if p["subtype"] == "world_heritage" else (q, p)
                        tw, tp_ = tokens(wh["name"]), tokens(ph["name"])
                        # the physical item's name is contained in the inscription name and it is better known
                        if tp_ and tp_ <= tw and (ph.get("pop") or 0) > (wh.get("pop") or 0):
                            B.append((wh["id"], ph["id"]))
                            if tp_ == tw:
                                BS.append((wh["id"], ph["id"]))
    ga, gb = groups_of(A), groups_of(B)
    in_a = {i for g in ga for i in g}
    gb = [g for g in gb if not set(g) <= in_a]  # B groups not already explained by A
    lines = ["# Duplicate probe (read-only)", "", f"catalog places: {len(CAT)}", ""]
    dropped_all, moved_tags = [], 0
    for title, groups in (("A: same normalised name, same country, < 3 km", ga),
                          ("B: world heritage inscription vs physical item within 2 km with overlapping names", gb)):
        n_drop = sum(len(g) - 1 for g in groups)
        lines += [f"## Rule {title}", f"groups: {len(groups)}, places in them: {sum(len(g) for g in groups)}, would drop: {n_drop}", ""]
        for g in sorted(groups, key=lambda g: g[0]):
            ps = sorted((by[i] for i in g), key=keeper_order)
            keep, drop = ps[0], ps[1:]
            if title.startswith("A") and all((x.get("pop") or 0) >= 15 for x in ps) and not any(x["subtype"] == "world_heritage" for x in ps):
                lines.append("- REVIEW (two well-known places with the same name, probably different things):")
            lines.append(f"- KEEP {keep['id']} {keep['name']!r} [{keep['subtype']}, sl {keep.get('pop', 0)}"
                         f"{', art' if keep['id'] in ART else ''}{', tags ' + ','.join(keep['interests']) if keep.get('interests') else ''}]")
            for d in drop:
                tags = d.get("interests") or []
                if set(tags) - set(keep.get("interests") or []):
                    moved_tags += 1
                lines.append(f"    drop {d['id']} {d['name']!r} [{d['subtype']}, sl {d.get('pop', 0)}"
                             f"{', ART (conflict)' if d['id'] in ART else ''}{', tags ' + ','.join(tags) if tags else ''}]")
                dropped_all.append(d["id"])
        lines.append("")
    strict = [g for g in groups_of(BS) if not set(g) <= in_a]
    lines += ["", f"Rule B-strict (the inscription name equals the physical name once generic words are removed, e.g. 'Qutb Minar "
              f"complex' / 'Qutb Minar'): {len(strict)} groups, {sum(len(g) - 1 for g in strict)} drops"]
    lines += [f"  - {', '.join(by[i]['name'] + ' ' + i for i in g)}" for g in sorted(strict)]
    lines += [f"total ids that would be dropped: {len(dropped_all)}; groups where a tag moves to the keeper: {moved_tags}"]
    refs = []
    for pat in ("Tests/**/*.swift", "Roampass/**/*.swift", "docs/*.md", "Scripts/*.py"):
        for f in ROOT.glob(pat):
            t = f.read_text(encoding="utf-8", errors="ignore")
            hit = [i for i in dropped_all if i in t or i.replace("wd:", "") in t and False]
            if hit:
                refs.append((str(f.relative_to(ROOT)), hit))
    lines += ["", "dropped ids referenced in source / tests / docs / scripts:"] + [f"- {f}: {h}" for f, h in refs]
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "Scripts/admin/data/duplicates-probe.md"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("B-strict", len(strict), sum(len(g) - 1 for g in strict))
    print(f"A groups {len(ga)} ({sum(len(g) - 1 for g in ga)} drops), B groups {len(gb)} ({sum(len(g) - 1 for g in gb)} drops), "
          f"tags move in {moved_tags} groups, art conflicts "
          f"{sum(1 for i in dropped_all if i in ART)}, source refs {len(refs)}")


if __name__ == "__main__":
    main()
