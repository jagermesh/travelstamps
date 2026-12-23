#!/usr/bin/env python3
"""Wikipedia article titles per place and language (from Wikidata sitelinks, CC0) plus the country -> main language table.

Languages = spec set (en, de, fr, es, it, ja, zh, pt, ru, uk) plus the official languages (P37 -> Wikimedia code P424) of every
country present in the catalog. Same politeness and cache as collect_signals.py. Output: Scripts/ratings/titles.json and
Scripts/ratings/country_langs.json. Network: Wikidata only.
"""
import argparse
import json
import sys

import collect_signals as cs
import lib

SPEC_LANGS = ["en", "de", "fr", "es", "it", "ja", "zh", "pt", "ru", "uk"]
COUNTRY_LANG_QUERY = "SELECT ?iso ?code WHERE { ?c wdt:P297 ?iso . ?c wdt:P37 ?l . ?l wdt:P424 ?code }"


def titles_query(ids, langs):
    vals = " ".join("wd:" + i for i in ids)
    return ("SELECT ?item ?name ?proj WHERE { VALUES ?item { %s } ?s schema:about ?item ; schema:isPartOf ?proj ; schema:name ?name . "
            "FILTER(REGEX(STR(?proj), \"^https://(%s)[.]wikipedia[.]org/$\")) }" % (vals, "|".join(sorted(langs))))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--pace", type=float, default=2.5)
    args = ap.parse_args()
    cat = lib.load_catalog(args.catalog)
    places = cat["places"]
    ids = sorted(p["id"][3:] for p in places)
    countries = sorted({c for p in places for c in p.get("countryCodes", [])})
    f = cs.Fetcher(args.pace)
    rec = f.get("country_langs", COUNTRY_LANG_QUERY)
    if rec is None:
        sys.exit("country language query failed; rerun to resume")
    cl = {}
    for b in rec["response"]["results"]["bindings"]:
        iso, code = b["iso"]["value"], b["code"]["value"]
        if iso in countries and code.isascii() and code.replace("-", "").isalpha():
            cl.setdefault(iso, set()).add(code)
    cl = {k: sorted(v) for k, v in sorted(cl.items())}
    cl.setdefault("UA", [])
    if "uk" not in cl["UA"]:
        cl["UA"] = sorted(cl["UA"] + ["uk"])
    langs = sorted(set(SPEC_LANGS) | {c for v in cl.values() for c in v})
    cs.log("%d countries with a language, %d Wikipedia languages in the set" % (len(cl), len(langs)))
    titles, missing = {}, 0
    for k in range(0, len(ids), cs.BATCH):
        q = titles_query(ids[k:k + cs.BATCH], langs)
        r = f.get("titles", q)
        if r is None:
            missing += 1
            continue
        for b in r["response"]["results"]["bindings"]:
            lang = b["proj"]["value"].split("//")[1].split(".")[0]
            titles.setdefault(b["item"]["value"].rsplit("/", 1)[-1], {})[lang] = b["name"]["value"]
        if (k // cs.BATCH) % 10 == 0:
            cs.log("titles batch %d/%d (http=%d)" % (k // cs.BATCH + 1, (len(ids) + cs.BATCH - 1) // cs.BATCH, f.http_calls))
    lib.write_json_atomic(lib.RATINGS + "/country_langs.json", {"spec": SPEC_LANGS, "countries": cl,
                                                              "note": "P37 official languages mapped through P424; UA forced to include uk"})
    lib.write_json_atomic(lib.RATINGS + "/titles.json", {"meta": {"catalogSha256": lib.sha256_file(args.catalog), "langs": langs,
                                                                  "missingBatches": missing},
                                                         "titles": titles})
    cs.log("wrote titles for %d places, missing batches %d" % (len(titles), missing))
    return 0 if not missing else 2


if __name__ == "__main__":
    sys.exit(main())
