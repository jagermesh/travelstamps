#!/usr/bin/env python3
"""Catalog + tag sets for the interests beaches, skiResorts, sacredPlaces, airports, entertainmentParks,
zoosAndGardens and diveSites (Wikidata CC0 only). Used by build_catalog.py (special job "new_interests");
probe_interests2.py shows the numbers. The catalog gets the popular places (CATALOG threshold), the tag only the
super-popular tops (TAG threshold, no per-country caps); ski resorts are tagged from a curated QID list."""
import sys

import build_catalog as b
import probe_interests as pi

# interest: (seed classes, collect minsl, catalog threshold, tag threshold, score, forced tags, subtype)
SPECS = {
    "beaches": (["Q40080"], 3, 7, 14, "sl", [], "beach"),
    "skiResorts": (["Q130003"], 2, 7, None, "sl", [], "ski_resort"),
    "sacredPlaces": (["Q2977", "Q163687", "Q32815", "Q44539", "Q697295", "Q44613", "Q160742", "Q34627", "Q15135589"],
                     15, 36, 61, "sl", ["Q5806", "Q1218", "Q237"], "sacred_site"),  # Mecca, Jerusalem, Vatican City
    "airports": (["Q1248784"], 5, 9_900_000, 41_200_000, "P3872", [], "airport"),
    "entertainmentParks": (["Q2416723", "Q194195"], 3, 9, 22, "sl", [], "theme_park"),
    "zoosAndGardens": (["Q43501", "Q167346"], 3, 12, 22, "sl", [], "zoo"),
    "diveSites": (["Q852190", "Q7180402", "Q334743", "Q11292", "Q985843"], 3, 10, None, "sl", [], "dive_site"),
}
DIVE_TAG_COUNT = 40
# Owner decision 2026-12-14: well-known resorts, spread over countries (max 8 per country). Wikidata QIDs.
SKI_CURATED = {
    "Q83236": "Chamonix", "Q290817": "Courchevel", "Q207589": "Val-d'Isère", "Q330899": "Tignes", "Q259283": "Megève",
    "Q914361": "Méribel", "Q214364": "Alpe d'Huez", "Q1026835": "Val Thorens",
    "Q27494": "Zermatt", "Q68986": "St. Moritz", "Q688517": "Verbier", "Q68097": "Davos", "Q64004": "Grindelwald",
    "Q68236": "Klosters",
    "Q264665": "Kitzbühel", "Q659996": "Sankt Anton am Arlberg", "Q664330": "Ischgl", "Q570486": "Sölden",
    "Q253042": "Saalbach-Hinterglemm",
    "Q41158": "Cortina d'Ampezzo", "Q34993": "Courmayeur", "Q40871": "Livigno", "Q40516": "Bormio", "Q10302": "Sestriere",
    "Q127043": "Garmisch-Partenkirchen",
    "Q205842": "Aspen", "Q747987": "Vail", "Q482993": "Park City", "Q904354": "Breckenridge", "Q1641728": "Telluride",
    "Q2182804": "Palisades Tahoe", "Q983604": "Mammoth Lakes",
    "Q203122": "Whistler", "Q58337": "Banff", "Q142082": "Mont-Tremblant",
    "Q1204586": "Niseko", "Q1011157": "Hakuba",
    "Q271138": "Åre", "Q262837": "Levi", "Q534256": "Sierra Nevada", "Q1918034": "Grandvalira", "Q167843": "Portillo",
    "Q613602": "Queenstown", "Q1013176": "Thredbo", "Q188624": "Pyeongchang", "Q391159": "Bansko", "Q144786": "Zakopane",
    "Q2139428": "Kranjska Gora", "Q266071": "Krasnaya Polyana", "Q1025272": "Gulmarg",
}
# Not dive sites: islands, reefs without diving, raised / museum / memorial ships, oil-spill and disaster wrecks, deep wrecks.
DIVE_EXCLUDE = {"Q46879", "Q130895", "Q212975", "Q544894", "Q671602", "Q1545509", "Q2004262", "Q473794", "Q1354330",
                "Q1607814", "Q2420611", "Q23905739", "Q1032062", "Q155222", "Q556313", "Q1354883", "Q1757204", "Q539614",
                "Q2697074", "Q5135586"}
BIOME = {"beach": "coast", "ski_resort": "mountain", "sacred_site": "historic", "airport": "city", "theme_park": "city",
         "zoo": "plains", "garden": "forest", "dive_site": "coast"}


def _collect_seed(seed, minsl):
    return pi.collect([seed], minsl)


def build_sets(refresh=False, keep_country=frozenset()):
    """Return (rows, tags, subtypes): rows = SPARQL-binding-like dicts for the catalog places, tags = {qid: set(interests)},
    subtypes = {qid: new subtype}."""
    rows, tags, subtypes = [], {}, {}
    ccmap = b.country_map(refresh)
    for name, (seeds, minsl, cat_t, tag_t, score, forced, subtype) in SPECS.items():
        items, origin = {}, {}
        for s in seeds:
            for q, it in _collect_seed(s, minsl).items():
                if q not in items:
                    items[q] = it
                    origin[q] = s
        if name == "skiResorts":
            missing = [q for q in SKI_CURATED if q not in items]
            vals = " ".join("wd:" + q for q in missing)
            if missing:
                for r in b.sparql(f"SELECT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . "
                                  f"?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}", refresh)["results"]["bindings"]:
                    q = b.qid(r["item"]["value"])
                    it = items.setdefault(q, dict(sl=int(r["sl"]["value"]), wkt=r["coord"]["value"], cs=set()))
                    if "c" in r:
                        it["cs"].add(b.qid(r["c"]["value"]))
        for f in forced:
            if f not in items:
                for r in b.sparql(f"SELECT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ wd:{f} }} ?item wikibase:sitelinks ?sl . "
                                  f"?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}", refresh)["results"]["bindings"]:
                    it = items.setdefault(f, dict(sl=int(r["sl"]["value"]), wkt=r["coord"]["value"], cs=set()))
                    if "c" in r:
                        it["cs"].add(b.qid(r["c"]["value"]))
        gone = pi.ended(list(items)) if len(items) < 6000 else set()
        items = {q: it for q, it in items.items() if q not in gone and (q in SKI_CURATED or q in forced or pi.cc_of(it))}
        if name == "diveSites":
            items = {q: it for q, it in items.items() if q not in DIVE_EXCLUDE}
        if score != "sl":
            vals = pi.plain_numeric(items, score)
            for q, it in items.items():
                it["score"] = vals.get(q, 0)
        else:
            for q, it in items.items():
                it["score"] = it["sl"]
        ranked = sorted(items, key=lambda q: (-items[q]["score"], int(q[1:])))
        if name == "diveSites":
            tag_t = items[ranked[DIVE_TAG_COUNT - 1]]["score"]
        catalog = [q for q in ranked if items[q]["score"] >= cat_t and items[q]["score"] > 0]
        if name == "skiResorts":
            tagged = [q for q in SKI_CURATED if q in items]
            catalog += [q for q in tagged if q not in catalog]
        else:
            tagged = [q for q in ranked if items[q]["score"] >= tag_t and items[q]["score"] > 0]
            for f in forced:
                if f in items and f not in tagged:
                    tagged.append(f)
                if f in items and f not in catalog:
                    catalog.append(f)
        for q in catalog:
            it = items[q]
            sub = subtype
            if name == "zoosAndGardens":
                sub = "zoo" if origin.get(q) == "Q43501" else "garden"
            subtypes[q] = sub
            cs = [] if q in keep_country else sorted(it["cs"])  # capitals keep the country of the capitals job
            for c in cs or [None]:
                row = {"item": {"value": "http://www.wikidata.org/entity/" + q}, "sl": {"value": str(it["sl"])},
                       "coord": {"value": it["wkt"]}}
                if c:
                    row["c"] = {"value": "http://www.wikidata.org/entity/" + c}
                rows.append(row)
        for q in tagged:
            tags.setdefault(q, set()).add(name)
        print(f"  {name}: catalog {len(catalog)}, tagged {len(tagged)}", file=sys.stderr)
    return rows, tags, subtypes
