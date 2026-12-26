#!/usr/bin/env python3
"""US state (`region`) for US ski resorts that Wikidata places in no administrative division.

Wikidata items such as Snow Summit or Kirkwood have P17 = United States but no P131 / P276 statement, so the P131 walk of
`build_catalog.regions_for` finds no first-level division. Rule: a place that is tagged `skiResorts`, has country codes exactly
["US"] and no region gets the name of the Natural Earth admin-1 unit (`iso_a2` US, public domain) that contains its coordinate
(even-odd point-in-polygon on the unit's rings). No unit contains the point (coast, data gap): the place stays without a region
and is reported. Natural Earth files live in Scripts/.cache-outlines/ (downloaded by build_outlines.py, never bundled).
Places that already have a region are never touched."""
import os
import sys

import outlines_shp as shp

HERE = os.path.dirname(os.path.abspath(__file__))
NE = os.path.join(HERE, ".cache-outlines", "ne_10m_admin_1_states_provinces", "ne_10m_admin_1_states_provinces")


def _inside(x, y, rings):
    hit = False
    for ring in rings:
        j = len(ring) - 1
        for i in range(len(ring)):
            xi, yi = ring[i]
            xj, yj = ring[j]
            if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
                hit = not hit
            j = i
    return hit


def apply(places):
    """Set `region` on the matching places; return (assigned {id: state}, unplaced [ids])."""
    todo = [p for p in places if "skiResorts" in p.get("interests", []) and p["countryCodes"] == ["US"] and not p.get("region")]
    if not todo:
        return {}, []
    if not os.path.exists(NE + ".shp"):
        print("  us_ski_regions: Natural Earth admin-1 not found (run build_outlines.py once); skipped", file=sys.stderr)
        return {}, [p["id"] for p in todo]
    rows, shapes = shp.read_dbf(NE + ".dbf"), shp.read_shp(NE + ".shp")
    units = [(r["name"], rings) for r, rings in zip(rows, shapes) if r.get("iso_a2") == "US" and rings]
    assigned, unplaced = {}, []
    for p in todo:
        x, y = p["longitude"], p["latitude"]
        names = sorted(n for n, rings in units if _inside(x, y, rings))
        if len(names) == 1:
            p["region"] = names[0]
            assigned[p["id"]] = names[0]
        else:
            unplaced.append(p["id"])
    print(f"  us_ski_regions: {len(assigned)} US ski resorts got a state from Natural Earth, {len(unplaced)} left empty {unplaced}",
          file=sys.stderr)
    return assigned, unplaced
