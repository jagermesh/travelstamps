#!/usr/bin/env python3
"""Offline report from Scripts/.cache/probe_cities_pop.json (see probe_cities_pop.py) against catalog.json: new cities by population x sitelinks,
candidate rules, per-country top 10, samples, and a featured-rate estimate. Prints Markdown tables to stdout; changes nothing."""
import collections
import json
import sys

import build_catalog as bc

EU = set("AL AD AT BY BE BA BG HR CY CZ DK EE FI FR DE GR HU IS IE IT XK LV LI LT LU MT MD MC ME NL MK NO PL PT RO SM RS SK SI ES SE CH UA GB VA RU TR".split()) - {"TR"}
POPS = [150000, 200000, 250000, 300000, 400000, 500000]
SLS = [0, 10, 20, 30, 40]
ADMIN_NAME = bc.re.compile(r"metropolitan|province|^greater |^metro |new area|municipality|district|borough|county|prefecture|region|urban area|^city of ", bc.re.I)
MARK = {"Q40435": "Buffalo NY", "Q49218": "Rochester NY", "Q80041": "Sedona", "Q43421": "Richmond VA"}


def grp(r):
    return "US" if "US" in r["cc"] else ("Europe" if set(r["cc"]) & EU else "rest")


def main():
    rows = json.load(open(bc.CACHE / "probe_cities_pop.json"))
    cat = {p["id"][3:]: p for p in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]}
    aliases = {k[3:] for k in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json")).get("aliases", {})}
    all_new = [r for r in rows if r["id"] not in cat and r["id"] not in aliases and r["cc"]]
    new = [r for r in all_new if not ADMIN_NAME.search(r["name"])]
    print(f"Left out as administrative areas, not cities (metro areas, provinces, municipalities, districts, boroughs; by name): {len(all_new) - len(new)} of {len(all_new)}; e.g. " + "; ".join(r["name"] for r in sorted(all_new, key=lambda r: -r["pop"]) if ADMIN_NAME.search(r["name"]))[:400] + "\n")
    print(f"cities with population >= 150k (Wikidata, living): {len(rows)}; already in the catalog: {sum(1 for r in rows if r['id'] in cat)}; NEW: {len(new)}\n")
    for g in ("all", "US", "Europe", "rest"):
        sub = [r for r in new if g == "all" or grp(r) == g]
        print(f"### New cities: {g} (rows = population >=, columns = sitelinks >=)\n")
        print("| pop \\ sl | " + " | ".join(f">={s}" for s in SLS) + " |\n|---|" + "---|" * len(SLS))
        for p in POPS:
            print(f"| {p:,} | " + " | ".join(str(sum(1 for r in sub if r["pop"] >= p and r["sl"] >= s)) for s in SLS) + " |")
        print()
    # featured-rate estimate: ai_featured share among catalog cities by sitelink band
    bands = [(0, 10), (10, 20), (20, 30), (30, 40), (40, 10 ** 9)]
    rate = {}
    for lo, hi in bands:
        c = [p for p in cat.values() if p["subtype"] in ("city", "capital") and lo <= p.get("pop", 0) < hi]
        rate[(lo, hi)] = (sum(bool(p.get("ai_featured")) for p in c) / len(c) if c else 0.0, len(c))
    print("### Featured rate of cities already in the catalog by sitelinks (estimate for the new ones)\n")
    print("| sitelinks | catalog cities | ai_featured share |\n|---|---|---|")
    for (lo, hi), (r, n) in rate.items():
        print(f"| {lo}-{hi - 1 if hi < 10**9 else '+'} | {n} | {r:.0%} |")
    print()
    est = lambda sel: sum(rate[b][0] for r in sel for b in bands if b[0] <= r["sl"] < b[1])
    rules = {
        "A: US, population >= 200k": lambda r: "US" in r["cc"] and r["pop"] >= 200000,
        "B: worldwide, population >= 300k and sitelinks >= 20": lambda r: r["pop"] >= 300000 and r["sl"] >= 20,
        "C: worldwide, population >= 500k": lambda r: r["pop"] >= 500000,
    }
    for name, f in rules.items():
        sel = sorted([r for r in new if f(r)], key=lambda r: (-r["pop"]))
        cnt = collections.Counter(c for r in sel for c in r["cc"][:1])
        print(f"### Rule {name}\n\nNew cities: **{len(sel)}**; estimated to pass the featured rule: about **{est(sel):.0f}** ({est(sel) / max(1, len(sel)):.0%}).\n")
        print("Top 10 countries: " + ", ".join(f"{c} {n}" for c, n in cnt.most_common(10)) + "\n")
        print("25 samples (largest first): " + "; ".join(f"{r['name']} ({r['cc'][0] if r['cc'] else '?'}, {r['pop'] / 1000:.0f}k, sl {r['sl']})" for r in sel[:25]) + "\n")
        print("Marked: " + ", ".join(f"{n}: " + ("IN" if any(r["id"] == q for r in sel) else ("already in catalog" if q in cat else "out")) for q, n in MARK.items()) + "\n")
    print("### The marked cities\n\n| city | in catalog | population | sitelinks |\n|---|---|---|---|")
    byid = {r["id"]: r for r in rows}
    for q, n in MARK.items():
        r = byid.get(q)
        print(f"| {n} ({q}) | {'yes' if q in cat else 'no'} | {int(r['pop']):,} | {r['sl']} |" if r else f"| {n} ({q}) | {'yes' if q in cat else 'no'} | below 150k or no P1082 | - |")


if __name__ == "__main__":
    main()
