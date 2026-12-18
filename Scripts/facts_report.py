#!/usr/bin/env python3
"""Offline report of the facts cache (Scripts/collect_facts.py) -> support/facts-probe.md. Reads catalog.json and Scripts/.cache/facts/*, changes nothing else."""
import collections
import json
import re
import sys

import build_catalog as bc

CACHE = bc.CACHE / "facts"
OUT = bc.ROOT / "support" / "facts-probe.md"
UNIT = {"Q712226": ("km2", 1.0), "Q35852": ("km2", 0.01), "Q25343": ("km2", 1e-6), "Q81292": ("km2", 0.00404686), "Q232291": ("km2", 2.58999),
        "Q11573": ("m", 1.0), "Q3710": ("m", 0.3048), "Q828224": ("m", 1000.0), "Q253276": ("m", 1609.344), "Q174728": ("m", 0.01), "Q218593": ("m", 0.0254),
        "Q174789": ("m", 0.001), "Q177974": ("m", 0.9144)}
SUPER = re.compile(r"\b(tallest|longest|oldest|largest|highest|biggest|deepest|smallest|widest|first|busiest|most visited)\b", re.I)
FUN = [  # field, fun/dry, one-line reason, display wording, subtypes it makes sense for
    ("population", "fun", "scale of a city at a glance", "Population 278,349 (2020)", "cities, capitals"),
    ("inception", "fun", "age of a place or building", "Founded 1832 / Founded 12th century", "all"),
    ("opened", "fun", "opening date of bridges, museums, towers", "Opened 1889", "buildings, bridges, towers, museums, airports"),
    ("heritage", "fun", "UNESCO inscription year", "UNESCO World Heritage since 1979", "all with UNESCO"),
    ("namedAfter", "fun", "story behind the name", "Named after Saint Louis IX", "cities, parks, mountains, buildings"),
    ("nickname", "fun", "memorable local name", "Known as the Big Apple", "cities, landmarks"),
    ("motto", "fun", "short quotable line", "Motto: Ad astra per aspera", "cities"),
    ("architect", "fun", "who built the landmark", "Architect Gustave Eiffel", "buildings, towers, bridges, cathedrals, castles"),
    ("style", "fun", "recognisable architecture label", "Gothic Revival", "buildings, sacred sites, castles"),
    ("height", "fun", "records and scale", "Height 330 m", "towers, skyscrapers, lighthouses, cathedrals"),
    ("floors", "fun", "skyscraper trivia", "102 floors", "skyscrapers"),
    ("length", "fun", "bridge and tunnel scale", "Length 2,737 m", "bridges, tunnels, rivers"),
    ("elevation", "fun", "mountain height, altitude of a town", "Elevation 4,478 m", "mountains, cities, ski resorts, passes"),
    ("prominence", "fun", "how much a peak stands out", "Prominence 1,042 m", "mountains"),
    ("area", "fun", "size of parks and lakes", "Area 3,472 km2", "parks, lakes, reserves, cities"),
    ("highestPoint", "fun", "the top of a park or range", "Highest point: Mount Whitney", "parks, ranges"),
    ("visitors", "fun", "popularity (annual, with year)", "12 million visitors a year (2019)", "parks, museums, attractions"),
    ("discoverer", "fun", "who discovered or invented it (sparse)", "Discovered by ...", "caves, sites"),
    ("significantEvent", "fun candidate", "events tied to a place (noisy)", "Event: Battle of ...", "sites"),
    ("participantIn", "fun candidate", "hosted Olympics, expos", "Hosted the 2012 Summer Olympics", "cities"),
    ("collectionSize", "fun", "museum scale", "Collection of 3 million objects", "museums"),
    ("dedicatedTo", "dry", "church dedications read like a database row", "Dedicated to Saint Peter", "sacred sites"),
    ("products", "dry", "rarely clean", "-", "cities"),
    ("founder", "fun", "who founded the city or institution", "Founded by Peter the Great", "cities, museums"),
    ("dissolved", "dry", "mostly historic items; only useful to filter", "-", "-"),
]


PROPOSAL = """
## Proposed final field list (all new fields optional in PlaceDetails, additive)

| field | verdict | shown as | where it makes sense |
|---|---|---|---|
| population (latest by point in time, year in brackets; preferred rank wins) | fun | Population 278,349 (2020) | cities, capitals; skip when the year is before 2000 (stale) or the statement has no date |
| inception | fun | Founded 1832 / Founded in the 12th century / Founded 753 BCE (precision decides the wording) | cities, sites, parks (as "Established"), museums |
| opened | fun | Opened 1889 | bridges, towers, museums, airports (only when different from inception) |
| UNESCO inscription year | fun | UNESCO World Heritage since 1979 | places with P1435 = World Heritage Site and a start time (1,148) |
| namedAfter | fun | Named after George Washington | cities, parks, mountains (2,677, but some values are generic words; filter by label length and "tower"-like items) |
| nickname (English text only) | fun | Known as "Chocolate City" | cities, landmarks (79) |
| motto | fun | Motto: Justitia Omnibus | cities (121) |
| architect, style | fun | Architect Bonanno Pisano; Romanesque | buildings, sacred sites, castles, museums (973 / 894) |
| height | fun | Height 58 m | towers, skyscrapers, lighthouses, waterfalls, cathedrals |
| floors | fun | 102 floors | skyscrapers (107) |
| length | fun | Length 2,737 m | bridges, tunnels, lakes (units converted to m / km) |
| elevation, prominence | fun | Elevation 4,478 m, prominence 1,042 m | mountains, passes, ski resorts, cities (prominence only for peaks, 207) |
| area | fun | Area 3,472 km2 | parks, lakes, reserves (convert ha, m2, acres, sq mi; hide values under 0.05 km2: tiny sites print "0.0") |
| highestPoint | fun | Highest point: Mytikas | parks, ranges (383) |
| visitors (latest by year) | fun | 1.1 million visitors a year (2025) | parks, museums, castles (874, 695 from 2015 or later) |
| collectionSize | fun | Collection of 3 million objects | museums (130) |
| founder | fun | Founded by Ludwig II | castles, cities, museums (663) |
| dissolved | dry | not shown | only used to hide historic items |
| dedicatedTo, products | dry | not shown | read like database rows |

Up to five more fields found while sampling (all fun, with coverage):
1. First ascent (from `significant event: first ascent`): 87 mountains and parks; wording "First ascent 1786" needs the point-in-time qualifier (not extracted yet).
2. UNESCO inscription year (see above): 1,148 places.
3. "Largest city" class on `instance of`: 118 places, wording "Largest city in the country" (the only clean superlative class; other classes ("highest point" 18) are a handful).
4. Waterfall height and lake length/area: waterfalls 59% have a height, lakes 97% an area and 74% a length.
5. Hosted events (`participant in`, 23: Olympics, expos): too sparse now, revisit.

## Open points for the owner

- Wording of precision: "Founded 1832" for year precision, "Founded in the 12th century" for century precision, BCE years as "753 BCE".
- Stale or undated populations (143 with no date, 35 older than 2000): show without a year, or hide.
- Several values (inception: 1,018 places, heights: 110, preferred populations: 47): we show one value (preferred rank, else the latest) and never mix metropolitan and city figures.
- Everything stays CC0 Wikidata and is shown as plain facts; no text from Wikipedia is added here.
"""


def lab(labels, q):
    return labels.get(q) or None


def year(t):
    m = re.match(r"([+-])(\d+)-", t)
    return (-1 if m.group(1) == "-" else 1) * int(m.group(2)) if m else None


def latest(stmts):
    """Preferred rank first, else the latest point in time, else the first statement."""
    pref = [s for s in stmts if s["r"] == "p"] or stmts
    dated = [(year(s["q"]["P585"][0]["t"]), s) for s in pref if "P585" in s.get("q", {})]
    return max(dated, key=lambda x: x[0] or -10 ** 9)[1] if dated else pref[0]


def conv(v, kind):
    u = UNIT.get(v.get("u"))
    if not u or u[0] != kind:
        return None
    return v["a"] * u[1]


def main():
    cat = {p["id"][3:]: p for p in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"] if p["id"].startswith("wd:")}
    labels = json.load(open(CACHE / "labels.json"))
    facts = {}
    for f in sorted(CACHE.glob("entities-*.json")):
        facts.update(json.load(open(f))["places"])
    n = len(cat)
    has = {q: set(facts.get(q, {})) for q in cat}
    sub = collections.Counter(p["subtype"] for p in cat.values())
    fields = [x[0] for x in FUN]
    L = ["# Facts probe (phase 1)", "",
         f"Source: Wikidata (CC0), `Scripts/collect_facts.py` (wbgetentities, claims only), report by `Scripts/facts_report.py`. Places with a Wikidata id: {n}; with at least one fun field: {sum(1 for q in cat if has[q] - {'instanceOf', 'dissolved'})}. The app, Core, tests and bundled data are not touched. Fields marked fun/dry as proposed; the owner decides.", "",
         "## Coverage per field (places that have it)", "", "| field | fun / dry | reason | places | share |", "|---|---|---|---|---|"]
    for f, kind, why, wording, subs in FUN:
        c = sum(1 for q in cat if f in has[q])
        L.append(f"| {f} | {kind} | {why} | {c} | {100 * c / n:.1f}% |")
    # superlatives from P31 labels
    sup = collections.Counter()
    sup_places = {}
    for q in cat:
        for s in facts.get(q, {}).get("instanceOf", []):
            l = lab(labels, s["v"].get("q"))
            if l and SUPER.search(l):
                sup[l] += 1
                sup_places.setdefault(l, []).append(cat[q]["name"])
    L += ["", f"Superlative classes found in `instance of` (tallest, longest, oldest ...): {sum(sup.values())} statements, {len(sup)} classes.", ""]
    for l, c in sup.most_common(15):
        L.append(f"- {l}: {c} (e.g. {', '.join(sup_places[l][:3])})")
    top = [s for s, _ in sub.most_common(14)]
    L += ["", "## Coverage per subtype (share of places having the field)", "", "| subtype | places | " + " | ".join(["population", "inception", "opened", "heritage", "area", "elevation", "height", "length", "architect", "style", "visitors", "namedAfter", "nickname"]) + " |",
          "|---|---|" + "---|" * 13]
    cols = ["population", "inception", "opened", "heritage", "area", "elevation", "height", "length", "architect", "style", "visitors", "namedAfter", "nickname"]
    for s in top:
        qs = [q for q in cat if cat[q]["subtype"] == s]
        L.append(f"| {s} | {len(qs)} | " + " | ".join(f"{100 * sum(1 for q in qs if c in has[q]) / len(qs):.0f}%" for c in cols) + " |")
    # city population bands
    city_q = [q for q, p in cat.items() if p["subtype"] in ("city", "capital")]
    bands = [("< 50k", 0, 50000), ("50-150k", 50000, 150000), ("150-500k", 150000, 500000), ("500k-2M", 500000, 2000000), ("2M+", 2000000, 10 ** 12)]
    cnt, nopop, stale = collections.Counter(), 0, collections.Counter()
    for q in city_q:
        st = facts.get(q, {}).get("population")
        if not st:
            nopop += 1
            continue
        s = latest(st)
        pop = s["v"]["a"]
        y = year(s["q"]["P585"][0]["t"]) if "P585" in s.get("q", {}) else None
        for name, lo, hi in bands:
            if lo <= pop < hi:
                cnt[name] += 1
        if y is None:
            stale["no year"] += 1
        elif y < 2000:
            stale["before 2000"] += 1
    L += ["", "## City population bands", "", f"Cities and capitals in the catalog: {len(city_q)}; with a population statement: {len(city_q) - nopop}; without: {nopop}.", "",
          "| band | cities |", "|---|---|"] + [f"| {b} | {cnt[b]} |" for b, _, _ in bands]
    L += ["", f"Latest-statement year: {stale['no year']} with no point in time, {stale['before 2000']} older than 2000 (stale).", ""]
    # samples
    def best(sub_names, extra):
        cand = [q for q in cat if cat[q]["subtype"] in sub_names and extra in has[q]]
        cand.sort(key=lambda q: (-len(has[q] - {"instanceOf"}), int(q[1:])))
        return cand[0] if cand else None
    def render(q):
        p, f = cat[q], facts.get(q, {})
        out = [f"**{p['name']}** (wd:{q}, {p['subtype']}, {p['countryCodes'][0]})"]
        for name, stmts in f.items():
            if name in ("instanceOf",):
                continue
            vals = []
            for s in (stmts if name in ("architect", "style", "namedAfter", "nickname", "participantIn", "significantEvent") else [latest(stmts)]):
                v = s["v"]
                if "a" in v:
                    kind = "km2" if name == "area" else "m"
                    cv = conv(v, kind)
                    t = (f"{cv:,.1f} {kind}" if cv is not None else f"{v['a']:,.0f} ({labels.get(v.get('u')) or v.get('u')})")
                    if "P585" in s.get("q", {}):
                        t += f" ({year(s['q']['P585'][0]['t'])})"
                elif "t" in v:
                    t = f"{v['t'][:11]} (precision {v['p']})"
                elif "q" in v:
                    t = labels.get(v["q"]) or v["q"]
                else:
                    t = v.get("s", "")
                vals.append(t)
            out.append(f"  - {name}: {'; '.join(vals[:4])}")
        return "\n".join(out)
    L += ["## Samples (one place per kind, the richest record)", ""]
    for title, names, key in (("City", ("city", "capital"), "nickname"), ("Castle", ("castle",), "architect"), ("Park", ("national_park",), "area"), ("Mountain", ("mountain",), "prominence"),
                              ("Bridge/tower", ("bridge", "tower", "skyscraper"), "height")):
        q = best(names, key)
        L += [f"### {title}", "", "```", render(q) if q else "(none)", "```", ""]
    # oddities
    odd = collections.Counter()
    ex = {}
    for q in cat:
        f = facts.get(q, {})
        if "population" in f and len([s for s in f["population"] if s["r"] == "p"]) > 1:
            odd["several preferred populations"] += 1; ex.setdefault("several preferred populations", cat[q]["name"])
        for s in f.get("inception", []):
            v = s["v"]
            if "t" in v:
                if v["t"].startswith("-"):
                    odd["BCE inception"] += 1; ex.setdefault("BCE inception", cat[q]["name"])
                if v["p"] < 9:
                    odd["inception coarser than a year (decade/century/millennium)"] += 1; ex.setdefault("inception coarser than a year (decade/century/millennium)", cat[q]["name"])
        if len(f.get("inception", [])) > 1:
            odd["several inception statements"] += 1; ex.setdefault("several inception statements", cat[q]["name"])
        if len(f.get("height", [])) > 1:
            odd["several heights"] += 1; ex.setdefault("several heights", cat[q]["name"])
        for k in ("area", "elevation", "height", "length"):
            for s in f.get(k, []):
                if "a" in s["v"] and conv(s["v"], "km2" if k == "area" else "m") is None:
                    odd[f"{k} in an unconverted unit"] += 1; ex.setdefault(f"{k} in an unconverted unit", f"{cat[q]['name']} ({s['v'].get('u')})"); break
    L += ["## Conflicts and oddities", "", "| case | places | example |", "|---|---|---|"] + [f"| {k} | {v} | {ex[k]} |" for k, v in odd.most_common()]
    # extra numbers for the proposal
    unesco = [q for q in cat if any(x["v"].get("q") == "Q9259" for x in facts.get(q, {}).get("heritage", []))]
    unesco_y = [q for q in unesco if any(x["v"].get("q") == "Q9259" and "P580" in x.get("q", {}) for x in facts[q]["heritage"])]
    first = [q for q in cat if any((lab(labels, x["v"].get("q")) or "") == "first ascent" for x in facts.get(q, {}).get("significantEvent", []))]
    vis_recent = [q for q in cat if "visitors" in has[q] and (lambda s: "P585" in s.get("q", {}) and year(s["q"]["P585"][0]["t"]) >= 2015)(latest(facts[q]["visitors"]))]
    nick_en = [q for q in cat if any(x["v"].get("l") == "en" for x in facts.get(q, {}).get("nickname", []))]
    pop_recent = [q for q in city_q if "population" in has[q] and (lambda s: "P585" in s.get("q", {}) and year(s["q"]["P585"][0]["t"]) >= 2015)(latest(facts[q]["population"]))]
    L += ["", "## Numbers behind the proposal", "",
          f"- UNESCO World Heritage statements (P1435 = World Heritage Site): {len(unesco)} places, {len(unesco_y)} with an inscription year (start time). The other `heritage` values are national or regional designations and are not shown.",
          f"- First ascent: {len(first)} places carry a `significant event: first ascent` statement (year/climber only as a qualifier, not extracted here).",
          f"- Visitors with a year of 2015 or later: {len(vis_recent)} of {sum(1 for q in cat if 'visitors' in has[q])}.",
          f"- Population with a year of 2015 or later: {len(pop_recent)} of {len(city_q) - nopop} cities.",
          f"- Nicknames with an English text: {len(nick_en)}.", ""]
    OUT.write_text("\n".join(L) + "\n" + PROPOSAL, encoding="utf-8")
    print("wrote", OUT, file=sys.stderr)


if __name__ == "__main__":
    main()
