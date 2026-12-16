#!/usr/bin/env python3
"""Candidates for the 48 blog towns (travel stories): exact English/mul label or English alias + the blog's country, Wikidata CC0 only,
cached through build_catalog.sparql. Prints candidates; resolution is by hand (see blog_towns.json). Network: one query per country group."""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import build_catalog as bc

TOWNS = {  # name -> (ISO country, extra label spellings)
 "Arth": ("CH", []), "Baar": ("CH", []), "Bergamo": ("IT", []), "Bourg-en-Lavaux": ("CH", []), "Buky": ("UA", []), "Cama": ("CH", []),
 "Cantine di Gandria": ("CH", []), "Cavergno": ("CH", []), "Civenna": ("IT", []), "Cully": ("CH", []), "Dallenwil": ("CH", []),
 "Deauville": ("FR", []), "Duisburg": ("DE", []), "Epesses": ("CH", []), "Ferlach": ("AT", []), "Foroglio": ("CH", []), "Goldau": ("CH", []),
 "Guarda": ("CH", []), "Hochstuckli": ("CH", ["Hochstuckli"]), "Keutschach am Wörthersee": ("AT", []), "Krumpendorf am Wörthersee": ("AT", []),
 "Lauerz": ("CH", []), "Lienz": ("AT", []), "Liverpool": ("GB", []), "Lugano": ("CH", []), "Manchester": ("GB", []), "Marezige": ("SI", []),
 "Montreux": ("CH", []), "Napf": ("CH", []), "Nazaré": ("PT", []), "Oberägeri": ("CH", []), "Oberarth": ("CH", []), "Pietra Ligure": ("IT", []),
 "Plitvički Ljeskovac": ("HR", []), "Realp": ("CH", []), "Sachseln": ("CH", []), "Sattel": ("CH", []), "Savona": ("IT", []),
 "Sviatohirsk": ("UA", ["Svyatohirsk", "Sviatohirsk"]), "Trouville": ("FR", ["Trouville-sur-Mer"]), "Trub": ("CH", []), "Uman": ("UA", []),
 "Unterägeri": ("CH", []), "Varigotti": ("IT", []), "Velden am Wörthersee": ("AT", []), "Villach": ("AT", []), "Wildspitz": ("CH", []),
 "Wirzweli": ("CH", []),
}


def main():
    out = {}
    for name, (cc, extra) in TOWNS.items():
        labels = sorted({name, *extra})
        vals = " ".join(f'"{l}"@en "{l}"@mul "{l}"@de' for l in labels)
        q = f"""SELECT ?i ?sl ?co ?tl ?cl WHERE {{ VALUES ?n {{ {vals} }} {{ ?i rdfs:label ?n }} UNION {{ ?i skos:altLabel ?n }}
  ?i wdt:P17 ?c . ?c wdt:P297 "{cc}" . ?i wikibase:sitelinks ?sl . OPTIONAL {{ ?i wdt:P625 ?co }}
  OPTIONAL {{ ?i wdt:P31 ?t . ?t rdfs:label ?tl FILTER(LANG(?tl)="en") }} OPTIONAL {{ ?i rdfs:label ?cl FILTER(LANG(?cl)="en") }} }}"""
        rows = bc.sparql(q, False)["results"]["bindings"]
        d = {}
        for r in rows:
            i = bc.qid(r["i"]["value"])
            e = d.setdefault(i, {"sl": int(r["sl"]["value"]), "coord": r.get("co", {}).get("value"), "classes": set(), "label": r.get("cl", {}).get("value")})
            if "tl" in r: e["classes"].add(r["tl"]["value"])
        out[name] = {k: {**v, "classes": sorted(v["classes"])} for k, v in d.items()}
        print(name, cc, "|", [(k, v["sl"], bool(v["coord"]), sorted(v["classes"])[:3]) for k, v in sorted(d.items(), key=lambda kv: -kv[1]["sl"])][:6], flush=True)
    json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "blog_candidates.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
