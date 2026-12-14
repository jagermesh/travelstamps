#!/usr/bin/env python3
"""READ-ONLY probe for the seven interests beaches, skiResorts, sacredPlaces, airports, entertainmentParks,
zoosAndGardens, diveSites. Reports counts per threshold, the chosen catalog / tag thresholds and 15 samples.
Output data: Scripts/.cache/probe_interests2.json (never touches catalog.json). Wikidata CC0 only."""
import collections, json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_catalog as b
import probe_interests as pi

OUT = b.CACHE / "probe_interests2.json"
# name: (seed groups, collect minsl, tag target, catalog target, score ("sl" or property), forced qids, new subtype)
SPECS = {
    "beaches": (["Q40080"], 3, 50, 220, "sl", [], "beach"),
    "skiResorts": (["Q130003"], 2, 50, 200, "sl", [], "ski_resort"),
    "sacredPlaces": (["Q2977", "Q163687", "Q32815", "Q44539", "Q697295", "Q44613", "Q160742", "Q34627", "Q15135589"], 15,
                     60, 300, "sl", ["Q5806", "Q1218", "Q237"], "sacred_site"),
    "airports": (["Q1248784"], 5, 60, 250, "P3872", [], "airport"),
    "entertainmentParks": (["Q2416723", "Q194195"], 3, 40, 150, "sl", [], "theme_park"),
    "zoosAndGardens": (["Q43501", "Q167346"], 3, 50, 220, "sl", [], "zoo/garden"),
    "diveSites": (["Q852190", "Q7180402", "Q334743", "Q11292", "Q985843"], 3, 40, 120, "sl", [], "dive_site"),
}
SUBTYPE_OF = {"Q43501": "zoo", "Q167346": "garden"}


def main():
    result = {}
    only = sys.argv[1:] or list(SPECS)
    for name in only:
        seeds, minsl, ttag, tcat, score, forced, subtype = SPECS[name]
        print(f"\n=== {name} (new subtype {subtype}) ===")
        items = {}
        for s in seeds:  # per seed class closure, so seeds with their own sitelink floor stay separate
            for q, it in pi.collect([s], minsl).items():
                items.setdefault(q, it)
        miss = [f for f in forced if f not in items]
        if miss:  # forced items outside the class closure (Mecca, Jerusalem, Vatican City)
            vals = " ".join("wd:" + f for f in miss)
            for r in b.sparql(f"SELECT ?item ?sl ?coord ?c WHERE {{ VALUES ?item {{ {vals} }} ?item wikibase:sitelinks ?sl . "
                              f"?item wdt:P625 ?coord . OPTIONAL {{ ?item wdt:P17 ?c }} }}", False)["results"]["bindings"]:
                q = b.qid(r["item"]["value"])
                it = items.setdefault(q, dict(sl=int(r["sl"]["value"]), wkt=r["coord"]["value"], cs=set()))
                if "c" in r:
                    it["cs"].add(b.qid(r["c"]["value"]))
        gone = pi.ended(list(items)) if len(items) < 6000 else set()
        items = {q: it for q, it in items.items() if q not in gone and pi.cc_of(it)}
        if score != "sl":
            vals = pi.plain_numeric(items, score)
            for q, it in items.items():
                it["score"] = vals.get(q, 0)
        else:
            for q, it in items.items():
                it["score"] = it["sl"]
        ranked = sorted(items, key=lambda q: (-items[q]["score"], int(q[1:])))
        n = len(ranked)

        def thr(target):
            if target >= n:
                return 0
            return items[ranked[target - 1]]["score"]
        tag_t, cat_t = thr(ttag), thr(tcat)
        tagged = [q for q in ranked if items[q]["score"] >= tag_t and items[q]["score"] > 0]
        catalog = [q for q in ranked if items[q]["score"] >= cat_t and items[q]["score"] > 0]
        for f in forced:
            if f in gone:
                continue
            if f not in tagged and f in items:
                tagged.append(f)
            if f not in catalog and f in items:
                catalog.append(f)
        lab = pi.labels(catalog)
        incat = [q for q in catalog if "wd:" + q in pi.CAT]
        gain = [q for q in tagged if "wd:" + q in pi.CAT]
        cnt = collections.Counter(pi.cc_of(items[q])[0] for q in tagged)
        print(f"  collected {n} (after dropping ended/no-country {len(gone)} ended); score >= {cat_t:g} -> catalog {len(catalog)} "
              f"({len(incat)} already in the catalog); score >= {tag_t:g} -> tagged {len(tagged)} ({len(gain)} existing places gain the tag)")
        print("  tagged country split:", cnt.most_common(8))
        for t in sorted({tag_t, cat_t}):
            pass
        print("  existing subtype of the tagged places already in the catalog:",
              dict(collections.Counter(pi.CAT["wd:" + q]["subtype"] for q in gain).most_common(5)))
        print("  samples:")
        for q in tagged[:15]:
            print(f"    {q:>10} {lab.get(q, '?')[:44]:44} {items[q]['score']:>12,.0f} {','.join(pi.cc_of(items[q])):8}"
                  + (f" [catalog: {pi.CAT['wd:' + q]['subtype']}]" if "wd:" + q in pi.CAT else ""))
        print("  just below the tag cut:", [(lab.get(q) or pi.labels([q]).get(q, q))[:28] for q in ranked[len(tagged):len(tagged) + 6]])
        result[name] = dict(tag_threshold=tag_t, catalog_threshold=cat_t, tagged=tagged, catalog=catalog,
                            items={q: dict(score=items[q]["score"], sl=items[q]["sl"], wkt=items[q]["wkt"],
                                           cc=pi.cc_of(items[q])) for q in catalog})
    old = json.loads(OUT.read_text()) if OUT.exists() else {}
    old.update(result)
    OUT.write_text(json.dumps(old, ensure_ascii=False))


if __name__ == "__main__":
    main()
