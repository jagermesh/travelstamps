#!/usr/bin/env python3
"""Build Roampass/Resources/geo.json: boundary polygons for the "Check in here" feature (the app tests the device
position against them on the device; nothing here is used at run time over the network).

Sources (only these; redistributable licences recorded in README-catalog.md):
  wikidata-p3896  Wikidata property P3896 "geoshape" -> Wikimedia Commons "Data:*.map" pages, CC0 1.0. Only maps whose
                  own `license` field is CC0-1.0 and whose description does not mention OpenStreetMap are used.
  nps             National Park Service Land Resources Division boundary data (nps_boundary, public ArcGIS feature
                  service), US Government work, public domain; credited "National Park Service".
No OpenStreetMap, no Protected Planet / WDPA, nothing else.

Usage:  python3 Scripts/build_geo.py --probe        read-only: coverage per source/kind, sample, size estimate
        python3 Scripts/build_geo.py                writes Roampass/Resources/geo.json (about 6 MB budget)
Raw downloads are cached in Scripts/.cache-geo/ (gitignored like .cache); rerun is offline once cached.
"""
import argparse
import hashlib
import json
import math
import re
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_catalog as bc
import catalog_io

ROOT = bc.ROOT
CACHE = Path(__file__).resolve().parent / ".cache-geo"
OUT = ROOT / "Roampass" / "Resources" / "geo.json"
UA = "Roampass-catalog-builder/1.0"
TOLERANCE_M = 75.0          # Douglas-Peucker tolerance
MIN_RING_KM2 = 0.02         # drop rings / holes smaller than this (slivers) unless it is the only ring
BUDGET_BYTES = 6_000_000
NPS_URL = ("https://services1.arcgis.com/fBc8EJBxQRMcHlei/arcgis/rest/services/"
           "NPS_Land_Resources_Division_Boundary_and_Tract_Data_Service/FeatureServer/2/query")
_last = [0.0]


def http_get(url, data=None, tries=6):
    key = hashlib.sha1((url + (data or b"").decode()).encode()).hexdigest()
    path = CACHE / (key + ".json")
    if path.exists():
        return path.read_text(encoding="utf-8")
    CACHE.mkdir(exist_ok=True)
    delay = 10.0
    for _ in range(tries):
        wait = 2.0 - (time.time() - _last[0])
        if wait > 0:
            time.sleep(wait)
        _last[0] = time.time()
        req = urllib.request.Request(url, data=data, headers={"User-Agent": UA})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                body = r.read().decode("utf-8")
            path.write_text(body, encoding="utf-8")
            return body
        except Exception as e:  # noqa: BLE001 - network flakiness, retry
            code = getattr(e, "code", None)
            if code in (404, 410):
                path.write_text("null", encoding="utf-8")
                return "null"
            print(f"  retry ({type(e).__name__} {code}) {url[:90]}", file=sys.stderr)
            time.sleep(delay)
            delay *= 2
    return None


# --- geometry ------------------------------------------------------------------------------------
def ring_area_km2(ring):
    if len(ring) < 4:
        return 0.0
    lat0 = sum(p[1] for p in ring) / len(ring)
    kx, ky = 111.32 * math.cos(math.radians(lat0)), 110.574
    s = 0.0
    for (x1, y1), (x2, y2) in zip(ring, ring[1:]):
        s += x1 * kx * y2 * ky - x2 * kx * y1 * ky
    return abs(s) / 2


def dp(points, eps):
    """Douglas-Peucker on [(x, y)] in metres; iterative, keeps the endpoints."""
    n = len(points)
    if n < 3:
        return list(range(n))
    keep = [False] * n
    keep[0] = keep[-1] = True
    stack = [(0, n - 1)]
    while stack:
        a, b = stack.pop()
        ax, ay = points[a]
        bx, by = points[b]
        dx, dy = bx - ax, by - ay
        L2 = dx * dx + dy * dy
        best, idx = -1.0, -1
        for i in range(a + 1, b):
            px, py = points[i]
            if L2 == 0:
                d = math.hypot(px - ax, py - ay)
            else:
                t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / L2))
                d = math.hypot(px - (ax + t * dx), py - (ay + t * dy))
            if d > best:
                best, idx = d, i
        if best > eps:
            keep[idx] = True
            stack.append((a, idx))
            stack.append((idx, b))
    return [i for i, k in enumerate(keep) if k]


def simplify_ring(ring, eps=TOLERANCE_M):
    if len(ring) > 1 and ring[0] == ring[-1]:
        ring = ring[:-1]
    if len(ring) < 3:
        return None
    lat0 = sum(p[1] for p in ring) / len(ring)
    kx, ky = 111320.0 * math.cos(math.radians(lat0)), 110574.0
    pts = [(p[0] * kx, p[1] * ky) for p in ring]
    # close the ring for DP, then open again
    idx = dp(pts + [pts[0]], eps)
    out = [ring[i] for i in idx if i < len(ring)]
    if len(out) < 3:
        return None
    out = [[round(p[0], 5), round(p[1], 5)] for p in out]
    # drop consecutive duplicates created by rounding
    ded = [out[0]]
    for p in out[1:]:
        if p != ded[-1]:
            ded.append(p)
    if len(ded) < 3:
        return None
    return ded + [ded[0]]


def simplify_geometry(geom):
    """Polygon / MultiPolygon -> simplified MultiPolygon coordinates, or None."""
    if not geom:
        return None
    if geom["type"] == "Polygon":
        polys = [geom["coordinates"]]
    elif geom["type"] == "MultiPolygon":
        polys = geom["coordinates"]
    else:
        return None
    out = []
    for poly in polys:
        rings = []
        for k, ring in enumerate(poly):
            area = ring_area_km2(ring)
            if k > 0 and area < MIN_RING_KM2:
                continue  # tiny hole
            s = simplify_ring(ring)
            if s is None or ring_area_km2(s) <= 0:
                continue
            rings.append(s)
        if rings and (ring_area_km2(rings[0]) >= MIN_RING_KM2 or len(polys) == 1):
            out.append(rings)
    return out or None


def geom_json(multi):
    if len(multi) == 1:
        return {"type": "Polygon", "coordinates": multi[0]}
    return {"type": "MultiPolygon", "coordinates": multi}


def bbox_of(multi):
    xs = [p[0] for poly in multi for ring in poly for p in ring]
    ys = [p[1] for poly in multi for ring in poly for p in ring]
    return min(xs), min(ys), max(xs), max(ys)


def point_in_ring(x, y, ring):
    inside = False
    for (x1, y1), (x2, y2) in zip(ring, ring[1:]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            inside = not inside
    return inside


def point_in_multi(x, y, multi):
    for poly in multi:
        if point_in_ring(x, y, poly[0]) and not any(point_in_ring(x, y, h) for h in poly[1:]):
            return True
    return False


# --- sources -------------------------------------------------------------------------------------
def wikidata_shapes(places):
    ids = [p["id"][3:] for p in places if re.fullmatch(r"wd:Q\d+", p["id"])]
    maps = {}
    for k in range(0, len(ids), 400):
        values = " ".join("wd:" + q for q in ids[k:k + 400])
        q = f"SELECT ?item ?g WHERE {{ VALUES ?item {{ {values} }} ?item wdt:P3896 ?g }}"
        for b in bc.sparql(q)["results"]["bindings"]:
            maps.setdefault("wd:" + bc.qid(b["item"]["value"]), b["g"]["value"])
    out, skipped = {}, {"licence": 0, "osm": 0, "missing": 0, "not polygon": 0}
    for pid, url in maps.items():
        title = urllib.parse.unquote_plus(url.split("/data/main/", 1)[1])
        body = http_get("https://commons.wikimedia.org/w/index.php?title=" + urllib.parse.quote(title, safe="/:") + "&action=raw")
        d = json.loads(body) if body else None
        if not d:
            skipped["missing"] += 1
            continue
        if str(d.get("license", "")).upper() != "CC0-1.0":
            skipped["licence"] += 1
            continue
        if "openstreetmap" in (str(d.get("description", "")) + str(d.get("sources", ""))).lower():
            skipped["osm"] += 1
            continue
        polys = []
        for f in (d.get("data") or {}).get("features", []):
            g = f.get("geometry") or {}
            if g.get("type") == "Polygon":
                polys.append(g["coordinates"])
            elif g.get("type") == "MultiPolygon":
                polys.extend(g["coordinates"])
        multi = simplify_geometry({"type": "MultiPolygon", "coordinates": polys}) if polys else None
        if multi is None:
            skipped["not polygon"] += 1
            continue
        out[pid] = ("wikidata-p3896", multi)
    print(f"wikidata P3896: {len(maps)} places with a geoshape, used {len(out)}, skipped {skipped}", file=sys.stderr)
    return out


def norm_name(s):
    s = re.sub(r"[^a-z0-9 ]", " ", re.sub(r"\(.*?\)", " ", s.lower()))
    drop = {"national", "park", "and", "preserve", "historical", "historic", "site", "monument", "memorial", "the", "of",
            "recreation", "area", "seashore", "lakeshore", "battlefield", "nhp", "np", "nm", "nhs", "nmem", "nra", "for", "at"}
    return {w for w in s.split() if w not in drop}


def nps_shapes(places, taken):
    feats, offset = [], 0
    while True:
        qs = urllib.parse.urlencode({"where": "1=1", "outFields": "UNIT_CODE,UNIT_NAME,PARKNAME,UNIT_TYPE", "outSR": 4326,
                                     "f": "geojson", "maxAllowableOffset": 0.0006, "resultOffset": offset,
                                     "resultRecordCount": 100})
        body = http_get(NPS_URL + "?" + qs)
        d = json.loads(body) if body else None
        if not d or not d.get("features"):
            break
        feats += d["features"]
        offset += len(d["features"])
        if len(d["features"]) < 100 and not d.get("exceededTransferLimit"):
            break
    print(f"NPS boundary features downloaded: {len(feats)}", file=sys.stderr)
    us = [p for p in places if "US" in p["countryCodes"] and p["id"] not in taken]
    out = {}
    for f in feats:
        pr = f["properties"]
        multi = simplify_geometry(f.get("geometry"))
        if not multi:
            continue
        x0, y0, x1, y1 = bbox_of(multi)
        names = [norm_name(pr.get("UNIT_NAME") or ""), norm_name(pr.get("PARKNAME") or "")]
        best, score = None, 0.0
        for p in us:
            if not (x0 - 0.2 <= p["longitude"] <= x1 + 0.2 and y0 - 0.2 <= p["latitude"] <= y1 + 0.2):
                continue
            pn = norm_name(p["name"])
            if not pn:
                continue
            sim = max((len(pn & n) / len(pn | n) for n in names if n), default=0)
            inside = point_in_multi(p["longitude"], p["latitude"], multi)
            sc = sim + (0.2 if inside else 0)
            if sim >= 0.5 and sc > score:
                best, score = p, sc
        if best and best["id"] not in out:
            out[best["id"]] = ("nps", multi)
    print(f"NPS: matched {len(out)} of {len(feats)} units to catalog places", file=sys.stderr)
    return out


def feature_json(pid, src, multi):
    return {"type": "Feature", "id": pid, "properties": {"src": src}, "geometry": geom_json(multi)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--probe", action="store_true")
    args = ap.parse_args()
    doc = catalog_io.load_catalog()
    places = [p for p in doc["places"] if not p.get("retired")]
    by_id = {p["id"]: p for p in places}
    shapes = wikidata_shapes(places)
    shapes.update(nps_shapes(places, set(shapes)))
    feats = [feature_json(pid, src, m) for pid, (src, m) in shapes.items()]
    sizes = {pid: len(json.dumps(feature_json(pid, s, m), separators=(",", ":"))) for pid, (s, m) in shapes.items()}
    total = sum(sizes.values())
    print(f"\npolygons: {len(shapes)}  total size at {TOLERANCE_M:.0f} m tolerance: {total / 1e6:.2f} MB (budget {BUDGET_BYTES / 1e6:.0f} MB)")
    for src in ("wikidata-p3896", "nps"):
        ids = [pid for pid, (s, _) in shapes.items() if s == src]
        print(f"  {src}: {len(ids)} places, {sum(sizes[i] for i in ids) / 1e6:.2f} MB")
    kinds = {}
    for pid in shapes:
        kinds[by_id[pid]["kind"]] = kinds.get(by_id[pid]["kind"], 0) + 1
    print("coverage by kind (polygons / places):",
          {k: f"{kinds.get(k, 0)}/{sum(1 for p in places if p['kind'] == k)}" for k in ("national", "regional", "protected", "landmark")})
    print("samples:", [(by_id[i]["name"], shapes[i][0], sizes[i]) for i in list(shapes)[:10]])
    big = sorted(sizes.items(), key=lambda kv: -kv[1])[:5]
    print("largest:", [(by_id[i]["name"], s) for i, s in big])
    if args.probe:
        return
    order = sorted(shapes, key=lambda pid: -(by_id[pid].get("pop") or 0))  # keep the most important places first
    kept, size = [], 2
    for pid in order:
        if size + sizes[pid] + 1 > BUDGET_BYTES:
            continue
        kept.append(pid)
        size += sizes[pid] + 1
    kept.sort(key=lambda pid: int(re.sub(r"\D", "", pid) or 0))
    fc = {"type": "FeatureCollection", "features": [feature_json(pid, *shapes[pid]) for pid in kept]}
    data = (json.dumps(fc, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8")
    changed = not OUT.exists() or OUT.read_bytes() != data
    if changed:
        OUT.write_bytes(data)
    print(f"wrote {OUT} with {len(kept)} features ({OUT.stat().st_size / 1e6:.2f} MB), dropped {len(shapes) - len(kept)} for the budget")
    catalog_io.refresh_after("geo.json", changed)


if __name__ == "__main__":
    main()
