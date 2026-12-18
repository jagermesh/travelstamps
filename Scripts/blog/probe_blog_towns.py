#!/usr/bin/env python3
"""Candidates for the 48 blog towns (travel stories): exact English/mul label or English alias + the blog's country, Wikidata CC0 only,
cached through build_catalog.sparql. Prints candidates; resolution is by hand (the chosen ids go into owner_landmarks.json; candidates are written to blog_candidates.json). Network: one query per country group."""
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


CACHE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".cache-film", "blog-search.json")
_cache = json.load(open(CACHE)) if os.path.exists(CACHE) else {}
EXTRA = {  # stories about a place that is not a town name: name -> country
    "Yaremche": "UA", "Pyramidenkogel": "AT", "Tscheppaschlucht": "AT", "Affenberg Landskron": "AT", "Sofiyivka Park": "UA",
    "Bukskyi Canyon": "UA", "Chernobyl": "UA", "Plitvice Lakes National Park": "HR", "Lake Lauerz": "CH", "Gnipen": "CH", "Buachaille Etive Mòr": "GB"}


def search(label):
    """wbsearchentities (English, top 7): the Wikidata API, cached; a failure is not cached."""
    import time, urllib.parse, urllib.request
    if label not in _cache:
        url = "https://www.wikidata.org/w/api.php?" + urllib.parse.urlencode(
            {"action": "wbsearchentities", "search": label, "language": "en", "uselang": "en", "limit": 7, "format": "json"})
        for attempt in range(3):
            try:
                time.sleep(2.0)
                req = urllib.request.Request(url, headers={"User-Agent": bc.USER_AGENT})
                _cache[label] = [x["id"] for x in json.load(urllib.request.urlopen(req, timeout=60)).get("search", [])]
                break
            except Exception as e:
                print("  search retry", label, repr(e)[:80], file=sys.stderr); time.sleep(20)
        else:
            return []
        os.makedirs(os.path.dirname(CACHE), exist_ok=True)
        json.dump(_cache, open(CACHE, "w"))
    return _cache[label]


def main():
    names = {n: (cc, ex) for n, (cc, ex) in TOWNS.items()}
    names.update({n: (cc, []) for n, cc in EXTRA.items()})
    cand = {n: [q for l in sorted({n, *ex}) for q in search(l)] for n, (cc, ex) in names.items()}
    allq = sorted({q for v in cand.values() for q in v}, key=lambda q: int(q[1:]))
    info = {}
    for k in range(0, len(allq), 100):
        vals = " ".join("wd:" + q for q in allq[k:k + 100])
        q = f"""SELECT ?i ?sl ?co ?cc ?tl ?cl WHERE {{ VALUES ?i {{ {vals} }} ?i wikibase:sitelinks ?sl . OPTIONAL {{ ?i wdt:P625 ?co }}
  OPTIONAL {{ ?i wdt:P17 ?c . ?c wdt:P297 ?cc }} OPTIONAL {{ ?i wdt:P31 ?t . ?t rdfs:label ?tl FILTER(LANG(?tl)="en") }} OPTIONAL {{ ?i rdfs:label ?cl FILTER(LANG(?cl)="en") }} }}"""
        for r in bc.sparql(q, False)["results"]["bindings"]:
            i = bc.qid(r["i"]["value"])
            e = info.setdefault(i, {"sl": int(r["sl"]["value"]), "coord": r.get("co", {}).get("value"), "label": r.get("cl", {}).get("value"), "cc": set(), "classes": set()})
            if "cc" in r: e["cc"].add(r["cc"]["value"])
            if "tl" in r: e["classes"].add(r["tl"]["value"])
    out = {}
    for n, (cc, ex) in names.items():
        rows = [dict(qid=q, **{k: (sorted(v) if isinstance(v, set) else v) for k, v in info[q].items()}) for q in dict.fromkeys(cand[n]) if q in info and cc in info[q]["cc"]]
        rows.sort(key=lambda r: -r["sl"])
        out[n] = {"country": cc, "candidates": rows}
        print(n, cc, "|", [(r["qid"], r["label"], r["sl"], bool(r["coord"]), r["classes"][:2]) for r in rows[:5]], flush=True)
    json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "blog_candidates.json"), "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
