#!/usr/bin/env python3
"""Data-only classification fixes (art audit docs/art-catalog-audit.md, owner-approved cases). Ids never change.

1. Modern cities typed archaeological_site / castle although they carry a city tag (cities, capitals, regionalCities) become
   subtype city, biome city (tags kept). World heritage entries keep their subtype (reported), real archaeological objects stay.
2. Mount Damavand: subtype mountain. 3. Biomes that contradict the place: Dinosaur Provincial Park (badlands), Danube Delta,
   Ancient and Primeval Beech Forests (natural biomes; subtype and group are untouched)."""
import sys

CITY_TAGS = {"cities", "capitals", "regionalCities"}
KEEP_SUBTYPE = {"wd:Q638445", "wd:Q5788", "wd:Q5724"}  # Chersonesus: an ancient city (archaeological object), tagged only through a P36 statement
SUBTYPE_FIX = {"wd:Q40758": "mountain",  # Mount Damavand
               "wd:Q39671": "monument",
               "wd:Q5788": "archaeological_site", "wd:Q5724": "archaeological_site"}  # Petra, Anuradhapura: ruined cities = Historic sites  # Stonehenge: owner wants it in Landmarks (not Historic sites)
BIOME_FIX = {"wd:Q5788": "historic", "wd:Q5724": "historic", "wd:Q289466": "canyon", "wd:Q184429": "wetland", "wd:Q156011": "forest"}
# owner 2026-12-14: "cities must be cities" (living cities typed world_heritage) and ancient/ruined cities are Historic sites
LIVING_WH = {"wd:Q2028", "wd:Q2844", "wd:Q2900", "wd:Q5582862", "wd:Q66485", "wd:Q190165", "wd:Q203197", "wd:Q9427", "wd:Q179570",
             "wd:Q36160", "wd:Q867586", "wd:Q500189", "wd:Q237"}  # Verona, Brasilia, Quito, Cusco, Jaipur, Luang Prabang, Kandy, Timbuktu, Kairouan, Hoi An, Salt, M'banza-Kongo, Vatican City
ANCIENT_WH = {"wd:Q5788", "wd:Q5724"}  # Petra, Anuradhapura
REPORT = {"city": [], "kept_wh": [], "ancient": [], "living_wh": [], "subtype": [], "biome": []}


def apply(places):
    for k in REPORT:
        REPORT[k].clear()
    for p in places:
        if p["kind"] != "landmark" or not set(p.get("interests", [])) & CITY_TAGS or p["subtype"] in ("city", "capital"):
            continue
        if p["subtype"] == "world_heritage" and p["id"] in ANCIENT_WH:
            REPORT["ancient"].append(p["id"])  # ruined / ancient former cities: Historic sites (owner)
            p["subtype"] = "archaeological_site"
        elif p["subtype"] == "world_heritage" and p["id"] in LIVING_WH:
            REPORT["living_wh"].append((p["id"], "capital" if "capitals" in p.get("interests", []) else "city"))
            p["subtype"] = "capital" if "capitals" in p.get("interests", []) else "city"
            p["biome"] = "city"
        elif p["subtype"] == "world_heritage":
            REPORT["kept_wh"].append(p["id"])
        elif p["subtype"] in ("archaeological_site", "castle") and p["id"] not in KEEP_SUBTYPE:
            REPORT["city"].append((p["id"], p["subtype"]))
            p["subtype"], p["biome"] = "city", "city"
    for p in places:
        if p["id"] in SUBTYPE_FIX and p["subtype"] != SUBTYPE_FIX[p["id"]]:
            REPORT["subtype"].append((p["id"], p["subtype"], SUBTYPE_FIX[p["id"]]))
            p["subtype"] = SUBTYPE_FIX[p["id"]]
        if p["id"] in BIOME_FIX and p["biome"] != BIOME_FIX[p["id"]]:
            REPORT["biome"].append((p["id"], p["biome"], BIOME_FIX[p["id"]]))
            p["biome"] = BIOME_FIX[p["id"]]
    print(f"  classification fixes: {len(REPORT['city'])} to city, {len(REPORT['living_wh'])} living world_heritage cities retyped, "
          f"{len(REPORT['ancient'])} ancient to archaeological_site, {len(REPORT['kept_wh'])} world_heritage kept, "
          f"{len(REPORT['subtype'])} subtype, {len(REPORT['biome'])} biome", file=sys.stderr)
