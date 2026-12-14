#!/usr/bin/env python3
"""Read-only: resolve well-known tourism-destination cities (by English label) and report whether the catalog has them."""
import json, sys
import build_catalog as bc

NAMES = ["Las Vegas","Orlando","New Orleans","Reno","Venice","Florence","Bruges","Salzburg","Cannes","Nice","Marrakesh","Dubrovnik","Cusco","Queenstown","Reykjavik","Santorini","Monaco","Split","Kotor","Siena","Verona","Heidelberg","Innsbruck","Lucerne","Interlaken","Hallstatt","Pisa","Granada","Seville","Bologna","Porto","Luxor","Petra","Varanasi","Udaipur","Jaipur","Kyoto","Luang Prabang","Siem Reap","Honolulu","San Diego","Santa Fe","Savannah","Charleston","Key West","Aspen","Banff","Whistler","Tulum","Cancún","Antigua Guatemala","Cartagena","Ushuaia","Zanzibar City","Bath","Edinburgh","York","Oxford","Cambridge","Tallinn","Bergen","Tromsø","Chamonix","Lourdes","Avignon","Aix-en-Provence","Strasbourg","Lausanne","Geneva","Hoi An","Dubai","Abu Dhabi","Macau","Sintra","Lagos","Palma"]
def main():
    cc = bc.country_map(False)
    classes = bc.subclasses(["Q515","Q13218391","Q1093829","Q486972"], False)
    cat = {p["id"]: p for p in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]} if hasattr(bc, "ROOT") else {}
    out = []
    for n in NAMES:
        q = f'''SELECT ?item ?sl ?pop ?c WHERE {{ ?item rdfs:label "{n}"@en ; wikibase:sitelinks ?sl . FILTER(?sl>=60) ?item wdt:P31/wdt:P279* wd:Q486972 . OPTIONAL{{?item wdt:P1082 ?pop}} OPTIONAL{{?item wdt:P17 ?c}} }} ORDER BY DESC(?sl) LIMIT 3'''
        try: rows = bc.sparql(q, False)["results"]["bindings"]
        except Exception as e: out.append((n, "ERR", str(e)[:60])); continue
        if not rows: out.append((n, "none")); continue
        r = rows[0]; i = bc.qid(r["item"]["value"])
        c = cc.get(bc.qid(r["c"]["value"]), ["?"])[0] if "c" in r else "?"
        p = cat.get("wd:" + i)
        out.append((n, i, c, int(float(r["pop"]["value"])) if "pop" in r and r["pop"]["type"]=="literal" else None, int(r["sl"]["value"]), (p["subtype"], p.get("interests", [])) if p else "MISSING"))
    for o in out: print(o)
main()
