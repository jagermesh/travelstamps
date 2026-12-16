#!/usr/bin/env python3
"""(Scope: only pairs whose ids are all listed in Scripts/dedupe_scope.json, the 15,075 places the owner approved on 2026-12-14;
places added later, such as the Cities layer, are never merged here.)
Duplicate places (owner decision 2026-12-14). Dropped places are removed from `places`; `aliases` maps each
dropped id to its keeper ("wd:Qdropped": "wd:Qkept", sorted, no chains) so existing visits keep working.

Rule A: same normalised name + same primary country + < 3 km (groups whose members are all well known (pop >= 15) and not
        World Heritage are "two famous places with one name": left alone).
Rule B-strict: a world_heritage INSCRIPTION whose name tokens (generic words removed) equal a better-known physical place
        within 2 km in the same country: the inscription is dropped, the physical place is kept.
Keeper (rule A): bundled art > interest tags > sitelinks (pop) > lowest QID. Interest tags of dropped places move to the keeper."""
import math
import re
import sys
import unicodedata
from collections import defaultdict

import build_catalog as bc

GENERIC = {"the", "of", "and", "de", "la", "le", "du", "des", "del", "di", "von", "der", "und", "national", "park", "site",
           "historic", "historical", "state", "monument", "memorial", "world", "heritage", "old", "town", "city", "centre",
           "center", "with", "its", "in", "at", "area", "conservation", "nature", "reserve"}
KEEP_BOTH = {"mont ventoux"}  # owner: a mountain and a regional nature park are different places
# strict rule B applies only to these 11 inscriptions (owner-approved list): a living city retyped from world_heritage to city
# must never make its own separate UNESCO entry (Historic centre of Verona / Quito / Cusco ...) look like a duplicate
B_STRICT_DROPS = {"wd:Q445649", "wd:Q726803", "wd:Q2601433", "wd:Q2707802", "wd:Q3034552", "wd:Q3320442", "wd:Q15728389",
                  "wd:Q24082981", "wd:Q15726304", "wd:Q11288310", "wd:Q135448360"}
REVOKED = {"wd:Q3678423", "wd:Q8343766", "wd:Q28502997"}  # separate UNESCO entries of Verona, Quito, Cusco: kept (owner: cities must be cities, inscriptions stay)
MANUAL_ALIASES = {"wd:Q2627792": "wd:Q19253",  # owner: Lake Peipus appears twice; stored visits are never rewritten
                  # UNESCO inscription entries of national parks fold into the park entry (the unesco tag moves to the keeper)
                  "wd:Q57072712": "wd:Q474205",   # Iguazu National Park World Heritage Site
                  "wd:Q64705367": "wd:Q620593",   # Goreme National Park and the Rock Sites of Cappadocia
                  "wd:Q115409303": "wd:Q741636",  # Coiba (inscription) -> Coiba National Park
                  "wd:Q65937857": "wd:Q12217059", # Sanganeb + Dungonab (inscription) -> Sanganeb Marine National Park
                  "wd:Q63863168": "wd:Q191824",   # Redwood National and State Parks (inscription) -> Redwood National Park; the three state parks stay separate
                  "wd:Q211778": "wd:Q11811449",
                  # owner-approved true duplicates (2026-12-15), same object, same name; the older / featured id survives, tags move to it
                  "wd:Q64617589": "wd:Q207945",   # Rila Monastery (UNESCO item) -> Rila Monastery
                  "wd:Q33707919": "wd:Q36433",    # Porto (city seat item) -> Porto
                  "wd:Q23696223": "wd:Q51103",    # Cali (duplicate item) -> Cali
                  "wd:Q65130425": "wd:Q212773"}   # Antigua Guatemala (UNESCO item) -> Antigua Guatemala
ALIASES = {}
REPORT = {"groupsA": 0, "groupsB": 0, "review": [], "tags_moved": 0, "art_conflicts": [], "art_lost": [], "lines": []}


def art_ids():
    ids = {re.sub(r"^wd_", "wd:", f.stem) for f in (bc.ROOT / "Roampass/Resources/PlaceArt/places").glob("*.heic")}
    ids |= {re.sub(r"^wd_", "wd:", f.stem) for f in (bc.ROOT / "Art/places").glob("*.png")}
    return ids


def norm(s):
    s = unicodedata.normalize("NFKD", s.lower())
    return re.sub(r"[^a-z0-9 ]", " ", "".join(c for c in s if not unicodedata.combining(c)))


def key(s):
    return " ".join(norm(s).split())


def tokens(s):
    return {w for w in norm(s).split() if w not in GENERIC and len(w) > 1}


def km(a, b):
    dx = (a["longitude"] - b["longitude"]) * math.cos(math.radians((a["latitude"] + b["latitude"]) / 2)) * 111.32
    return math.hypot(dx, (a["latitude"] - b["latitude"]) * 110.574)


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


def apply(places, old_ids=None, prev_aliases=None):
    import apply_overrides
    IGNORED = apply_overrides.ignored_groups()  # groups the admin tool marked "not a duplicate"
    art = art_ids()
    by = {p["id"]: p for p in places}
    protected = {"wd:" + q for q in bc.OWNER_ADDED_IDS}
    cell = defaultdict(list)
    for p in places:
        cell[(round(p["latitude"] / 0.1), round(p["longitude"] / 0.1))].append(p)
    A, B = [], []
    for p in places:
        cx, cy = round(p["latitude"] / 0.1), round(p["longitude"] / 0.1)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for q in cell[(cx + dx, cy + dy)]:
                    if q["id"] <= p["id"]:
                        continue
                    if old_ids and (p["id"] not in old_ids or q["id"] not in old_ids):
                        continue  # only pairs that already existed (new Cities-layer places are never merged)
                    d = km(p, q)
                    if d > 3:
                        continue
                    same_cc = p["countryCodes"][0] == q["countryCodes"][0]
                    if same_cc and key(p["name"]) == key(q["name"]):
                        A.append((p["id"], q["id"]))
                    elif d <= 2 and same_cc and (p["subtype"] == "world_heritage") != (q["subtype"] == "world_heritage"):
                        wh, ph = (p, q) if p["subtype"] == "world_heritage" else (q, p)
                        tw, tp_ = tokens(wh["name"]), tokens(ph["name"])
                        if tp_ and tp_ == tw and (ph.get("pop") or 0) > (wh.get("pop") or 0):
                            B.append((wh["id"], ph["id"]))
    old_ids = (set(old_ids) | set(prev_aliases or {})) if old_ids else old_ids
    order = lambda p: (p["id"] not in art, not p.get("interests"), -(p.get("pop") or 0), int(p["id"][4:]))
    drop_to = {}
    for d, k in (prev_aliases or {}).items():  # earlier decisions are kept (the jobs bring the dropped ids back every build)
        if d in by and k in by and d not in REVOKED:
            drop_to[d] = k
    for d, k in MANUAL_ALIASES.items():
        if d in by and k in by:
            drop_to[d] = k
    lines = REPORT["lines"]
    for g in sorted(groups_of(A)):
        if any(i in drop_to for i in g):
            continue
        if any(i in IGNORED for i in g):
            REPORT["review"].append(["ignored (overrides) " + i for i in sorted(g)])
            continue
        ps = sorted((by[i] for i in g), key=order)
        if key(ps[0]["name"]) in KEEP_BOTH or (all((x.get("pop") or 0) >= 15 for x in ps) and not any(x["subtype"] == "world_heritage" for x in ps)):
            REPORT["review"].append([x["name"] + " " + x["id"] for x in ps])
            continue
        keep = ps[0]
        REPORT["groupsA"] += 1
        for d in ps[1:]:
            drop_to[d["id"]] = keep["id"]
        lines.append("A keep " + fmt(keep, art) + " | drop " + "; ".join(fmt(d, art) for d in ps[1:]))
    for wh, ph in sorted(set(B)):
        if wh in drop_to or ph in drop_to or wh in protected or wh not in B_STRICT_DROPS:
            continue
        REPORT["groupsB"] += 1
        drop_to[wh] = ph
        lines.append("B keep " + fmt(by[ph], art) + " | drop " + fmt(by[wh], art))
    # no chains: resolve to the final keeper
    def final(i):
        seen = set()
        while i in drop_to and i not in seen:
            seen.add(i)
            i = drop_to[i]
        return i
    for d in list(drop_to):
        drop_to[d] = final(d)
    for d, k in drop_to.items():
        pd, pk = by[d], by[k]
        extra = [t for t in pd.get("interests", []) if t not in pk.get("interests", [])]
        if extra:
            REPORT["tags_moved"] += 1
            tags = set(pk.get("interests", [])) | set(extra)
            pk["interests"] = [i for i in bc.INTEREST_ORDER if i in tags]
        if d in art and k in art:
            REPORT["art_conflicts"].append((d, k))
        elif d in art:
            REPORT["art_lost"].append((d, k))
        if pd.get("feat") is False and pk.get("feat") is not False:
            pass
        if pd.get("feat") is not False and pk.get("feat") is False:
            pk.pop("feat", None)
    ALIASES.clear()
    ALIASES.update(dict(sorted(drop_to.items(), key=lambda kv: int(kv[0][4:]))))
    places[:] = [p for p in places if p["id"] not in drop_to]
    print(f"  duplicates: {len(drop_to)} dropped, A groups {REPORT['groupsA']}, B-strict {REPORT['groupsB']}, "
          f"tags moved {REPORT['tags_moved']}, art conflicts {len(REPORT['art_conflicts'])}, art lost {len(REPORT['art_lost'])}",
          file=sys.stderr)
    return ALIASES


def fmt(p, art):
    tags = ",".join(p.get("interests", []))
    return f"{p['id']} {p['name']!r} [{p['subtype']}, sl {p.get('pop', 0)}{', art' if p['id'] in art else ''}{', tags ' + tags if tags else ''}]"
