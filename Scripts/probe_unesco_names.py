#!/usr/bin/env python3
"""Read-only: famous monuments that may exist in the catalog only under a long UNESCO name. Prints candidates."""
import json
import build_catalog as bc
NAMES = ["Acropolis of Athens","Parthenon","Old City of Jerusalem","Dome of the Rock","Western Wall","Colosseum","Roman Forum","Machu Picchu","Petra","Angkor Wat","Chichen Itza","Taj Mahal","Great Wall of China","Palace of Versailles","Mont-Saint-Michel","Alhambra","Sagrada Família","Tower of London","Statue of Liberty","Moscow Kremlin","Red Square","Great Pyramid of Giza","Hagia Sophia","Cologne Cathedral","Borobudur","Pompeii","Leaning Tower of Pisa","Forbidden City","Potala Palace","Himeji Castle","Persepolis","Mesa Verde","Independence Hall","Edinburgh Castle","Brandenburg Gate","Vatican City","St. Peter's Basilica","Notre-Dame de Paris","Eiffel Tower","Easter Island","Sydney Opera House","Kiyomizu-dera","Itsukushima Shrine","Prambanan","Bagan","Ephesus","Abu Simbel","Valley of the Kings","Karnak","Teotihuacan","Tikal","Chartres Cathedral","Bamiyan","Hampi","Konark Sun Temple","Red Fort","Sigiriya","Ajanta Caves","Lalibela","Great Zimbabwe","Robben Island","Fatehpur Sikri","Bodh Gaya","Meteora","Delphi","Olympia"]
def main():
    cat = {p["id"]: p for p in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"]}
    byname = {}
    for p in cat.values(): byname.setdefault(p["name"].lower(), p)
    for n in NAMES:
        q = f'''SELECT ?item ?sl ?co ?tl WHERE {{ ?item rdfs:label "{n}"@en ; wikibase:sitelinks ?sl . FILTER(?sl>=30) OPTIONAL {{ ?item wdt:P625 ?co }} OPTIONAL {{ ?item wdt:P31 ?t . ?t rdfs:label ?tl FILTER(LANG(?tl)="en") }} }} ORDER BY DESC(?sl) LIMIT 8'''
        try: rows = bc.sparql(q, False)["results"]["bindings"]
        except Exception as e: print(n, "ERR"); continue
        seen = {}
        for r in rows:
            i = bc.qid(r["item"]["value"]); d = seen.setdefault(i, [r["sl"]["value"], r.get("co", {}).get("value"), []])
            if "tl" in r: d[2].append(r["tl"]["value"])
        out = []
        for i, (sl, co, ts) in list(seen.items())[:2]:
            c = cat.get("wd:" + i)
            out.append((i, sl, "coord" if co else "NO-COORD", ts[:2], (c["name"], c["subtype"]) if c else "NOT IN CATALOG"))
        print(n, "|", out, "| catalog name match:", (byname[n.lower()]["id"], byname[n.lower()]["subtype"]) if n.lower() in byname else None)
main()
