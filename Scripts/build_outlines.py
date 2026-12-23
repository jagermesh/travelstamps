#!/usr/bin/env python3
"""Builds Roampass/Resources/outlines.json: simplified outline geometry for award medals (our own derived data).

Source: Natural Earth 1:10m cultural vectors (public domain; credit "Natural Earth"), ONLY these two files, downloaded once into
Scripts/.cache-outlines/ (never bundled): ne_10m_admin_0_countries.zip and ne_10m_admin_1_states_provinces.zip
(https://naciscdn.org/naturalearth/10m/cultural/, the project's official download host). Standard library only.

Output (JSON, compact; see Scripts/README-catalog.md):
  {"version":1,"quant":1000,"source":...,
   "countries":   {"FR": SHAPE, ...}             193 UN member states, ISO 3166-1 alpha-2 keys
   "continents":  {"africa": SHAPE, ...}         africa asia europe northAmerica oceania southAmerica (Russia excluded from europe and asia)
   "subdivisions":{"US": {"Alaska": SHAPE, ...}, "CA": {...}, "AU": {...}}}   keyed by the catalog `region` names
  SHAPE = {"ar": width/height of the shape's own bounding box (projected), "p": [POLYGON,...], "tiny"?: true, "c"?: [lon, lat]}
  POLYGON = [RING, hole RING, ...] with RING = [x0,y0,x1,y1,...] integers 0..1000 (x across the shape's bounding-box width, y from the
  top = north (0) to the bottom (1000), so the renderer stretches by `ar`). Rings are implicitly closed.
Projection: per shape equirectangular with cos(mid-latitude) correction (x = lon * cos(lat0), y = lat); Albers equal-area conic
(29.5/45.5, lon0 -96, lat0 23) for the US country and the contiguous US states, a regional Albers (55/65, lon0 -154) for Alaska.
Shapes crossing the antimeridian are unwrapped first (largest longitude gap). Only the main land cluster is kept: rings are chained
while their bounding boxes lie within 3 degrees of the cluster (so overseas territories fall away); rings smaller than 0.04% of the
cluster area are dropped, except that the largest ring always stays. Douglas-Peucker with an adaptive tolerance.
Usage: python3 Scripts/build_outlines.py [--check]"""
import json, math, os, sys, urllib.request, zipfile

import outlines_shp as shp

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CACHE = os.path.join(HERE, '.cache-outlines')
OUT = os.path.join(ROOT, 'Roampass', 'Resources', 'outlines.json')
BASE = 'https://naciscdn.org/naturalearth/10m/cultural/'
FILES = ('ne_10m_admin_0_countries', 'ne_10m_admin_1_states_provinces')

# the 193 UN member states (ISO 3166-1 alpha-2); Kosovo, Taiwan, Palestine, Vatican, Western Sahara are not members
UN = set("""AF AL DZ AD AO AG AR AM AU AT AZ BS BH BD BB BY BE BZ BJ BT BO BA BW BR BN BG BF BI CV KH CM CA CF TD CL CN CO KM CG CD CR CI HR CU CY CZ
DK DJ DM DO EC EG SV GQ ER EE SZ ET FJ FI FR GA GM GE DE GH GR GD GT GN GW GY HT HN HU IS IN ID IR IQ IE IL IT JM JP JO KZ KE KI KP KR KW KG LA LV
LB LS LR LY LI LT LU MG MW MY MV ML MT MH MR MU MX FM MD MC MN ME MA MZ MM NA NR NP NL NZ NI NE NG MK NO OM PK PW PA PG PY PE PH PL PT QA RO RU RW
KN LC VC WS SM ST SA SN RS SC SL SG SK SI SB SO ZA SS ES LK SD SR SE CH SY TJ TZ TH TL TG TO TT TN TR TM TV UG UA AE GB US UY UZ VU VE VN YE ZM ZW""".split())
CONTINENTS = {  # our own table, same as Roampass/Core/Continent.swift (Antarctica has no outline)
    'africa': "DZ AO BJ BW BF BI CV CM CF TD KM CG CD CI DJ EG GQ ER SZ ET GA GM GH GN GW KE LS LR LY MG MW ML MR MU YT MA MZ NA NE NG RE RW SH ST SN SC SL SO ZA SS SD TZ TG TN UG EH ZM ZW",
    'asia': "AF AM AZ BH BD BT BN KH CN GE HK IN ID IR IQ IL JP JO KZ KW KG LA LB MO MY MV MN MM NP KP OM PK PS PH QA SA SG KR LK SY TW TJ TH TL TR TM AE UZ VN YE CX CC IO",
    'europe': "AL AD AT BY BE BA BG HR CY CZ DK EE FO FI FR DE GI GR GG VA HU IS IE IM IT JE XK LV LI LT LU MT MD MC ME NL MK NO PL PT RO RU SM RS SK SI ES SJ SE CH UA GB AX",
    'northAmerica': "AG BS BB BZ CA CR CU DM DO SV GD GT HT HN JM MX NI PA KN LC VC TT US AI AW BM BQ VG KY CW GL GP MQ MS PR BL MF PM SX TC VI UM",
    'oceania': "AU FJ KI MH FM NR NZ PW PG WS SB TO TV VU AS CK PF GU MP NC NU NF PN TK WF",
    'southAmerica': "AR BO BR CL CO EC FK GF GY PY PE SR UY VE"}
CONTINENT_EXCLUDE = {'europe': {'RU'}, 'asia': {'RU'}}   # owner decision
SUBDIV = {'US': 50, 'CA': 13, 'AU': 8}
AU8 = ['Queensland', 'New South Wales', 'Western Australia', 'Victoria', 'Tasmania', 'South Australia', 'Northern Territory', 'Australian Capital Territory']
RENAME = {'Québec': 'Quebec'}
CLUSTER_GAP = 3.0        # degrees
DROP_FRACTION = 0.0004   # rings below this share of the cluster area are dropped
TINY_KM2 = 2500          # whole-country land area below this: tiny=true
MAX_PTS = {'country': 200, 'continent': 320, 'region': 170}
MIN_PTS = 24


def fetch():
    os.makedirs(CACHE, exist_ok=True)
    for f in FILES:
        z = os.path.join(CACHE, f + '.zip')
        if not os.path.exists(z):
            req = urllib.request.Request(BASE + f + '.zip', headers={'User-Agent': 'outline-builder/1.0'})
            with urllib.request.urlopen(req, timeout=300) as r, open(z, 'wb') as o:
                o.write(r.read())
        d = os.path.join(CACHE, f)
        if not os.path.exists(os.path.join(d, f + '.shp')):
            os.makedirs(d, exist_ok=True)
            zipfile.ZipFile(z).extractall(d)


def load(f):
    d = os.path.join(CACHE, f, f)
    return shp.read_dbf(d + '.dbf'), shp.read_shp(d + '.shp')


def polygons(rings):
    """ESRI rings -> [[outer, hole, ...], ...]: clockwise (negative signed area) = outer, otherwise hole assigned to the outer containing it."""
    outers, holes = [], []
    for r in rings:
        if len(r) < 4:
            continue
        (outers if shp.area(r) < 0 else holes).append(r[:-1] if r[0] == r[-1] else r)
    polys = [[o] for o in outers]
    for h in holes:
        for p in sorted(polys, key=lambda p: abs(shp.area(p[0]))):
            if inside(h[0], p[0]):
                p.append(h)
                break
    return polys


def inside(pt, ring):
    x, y = pt
    c = False
    n = len(ring)
    for i in range(n):
        x1, y1 = ring[i]; x2, y2 = ring[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            c = not c
    return c


def unwrap(polys):
    """Shift longitudes so the shape does not straddle the antimeridian (cut at the largest longitude gap)."""
    bins = [False] * 360
    for p in polys:
        for r in p[:1]:
            for x, _ in r:
                bins[int(math.floor(x + 180)) % 360] = True
    best, start, i = 0, 0, 0
    # largest run of empty bins on the circle -> the range starts right after it
    run = 0
    for k in range(720):
        if not bins[k % 360]:
            run += 1
            if run > best and run < 360:
                best, start = run, (k + 1) % 360
        else:
            run = 0
    cut = start - 180
    out = []
    for p in polys:
        out.append([[((x - cut) % 360 + cut, y) for x, y in r] for r in p])
    return out


def bbox(r):
    xs = [p[0] for p in r]; ys = [p[1] for p in r]
    return min(xs), min(ys), max(xs), max(ys)


def cluster(polys):
    """Keep the largest polygon plus those chained within CLUSTER_GAP degrees (bounding boxes), minus tiny ones."""
    if not polys:
        return polys
    polys = sorted(polys, key=lambda p: -abs(shp.area(p[0])))
    boxes = [bbox(p[0]) for p in polys]
    keep = [0]
    todo = set(range(1, len(polys)))
    grew = True
    while grew:
        grew = False
        for j in sorted(todo):
            bj = boxes[j]
            for k in keep:
                bk = boxes[k]
                if bj[0] - bk[2] <= CLUSTER_GAP and bk[0] - bj[2] <= CLUSTER_GAP and bj[1] - bk[3] <= CLUSTER_GAP and bk[1] - bj[3] <= CLUSTER_GAP:
                    keep.append(j); todo.discard(j); grew = True
                    break
    total = sum(abs(shp.area(polys[k][0])) for k in keep)
    return [polys[k] for k in keep if k == 0 or abs(shp.area(polys[k][0])) >= DROP_FRACTION * total]


def albers(lat1, lat2, lat0, lon0):
    r = math.radians
    n = (math.sin(r(lat1)) + math.sin(r(lat2))) / 2
    c = math.cos(r(lat1)) ** 2 + 2 * n * math.sin(r(lat1))
    rho0 = math.sqrt(c - 2 * n * math.sin(r(lat0))) / n
    def f(lon, lat):
        rho = math.sqrt(c - 2 * n * math.sin(r(lat))) / n
        th = n * r(lon - lon0)
        return rho * math.sin(th), rho0 - rho * math.cos(th)
    return f


ALBERS_US = albers(29.5, 45.5, 23, -96)
ALBERS_AK = albers(55, 65, 50, -154)


def project(polys, mode):
    lats = [y for p in polys for x, y in p[0]]
    lat0 = (min(lats) + max(lats)) / 2
    if mode == 'us':
        f = ALBERS_US
    elif mode == 'ak':
        f = ALBERS_AK
    else:
        k = math.cos(math.radians(lat0))
        f = lambda lon, lat: (lon * k, lat)
    return [[[f(x, y) for x, y in r] for r in p] for p in polys]


def dp(pts, tol):
    n = len(pts)
    if n < 3:
        return pts
    keep = [False] * n
    keep[0] = keep[-1] = True
    stack = [(0, n - 1)]
    while stack:
        a, b = stack.pop()
        (x1, y1), (x2, y2) = pts[a], pts[b]
        dx, dy = x2 - x1, y2 - y1
        L = math.hypot(dx, dy)
        dmax, idx = 0.0, -1
        for i in range(a + 1, b):
            x, y = pts[i]
            d = abs(dy * (x - x1) - dx * (y - y1)) / L if L else math.hypot(x - x1, y - y1)
            if d > dmax:
                dmax, idx = d, i
        if dmax > tol and idx > 0:
            keep[idx] = True
            stack.append((a, idx)); stack.append((idx, b))
    return [p for p, k in zip(pts, keep) if k]


def simplify_ring(r, tol):
    # split the closed ring at its two farthest-apart points so the first and last vertices of DP are stable
    n = len(r)
    i = max(range(n), key=lambda k: r[k][0])
    r = r[i:] + r[:i]
    j = max(range(n), key=lambda k: (r[k][0] - r[0][0]) ** 2 + (r[k][1] - r[0][1]) ** 2)
    a = dp(r[:j + 1], tol)
    b = dp(r[j:] + [r[0]], tol)
    out = a[:-1] + b[:-1]
    return out if len(out) >= 3 else r[:3]


def shape(polys, mode, maxpts, tiny_c=None):
    polys = project(polys, mode)
    allp = [p for poly in polys for r in poly for p in r]
    x0 = min(p[0] for p in allp); x1 = max(p[0] for p in allp)
    y0 = min(p[1] for p in allp); y1 = max(p[1] for p in allp)
    w, h = max(x1 - x0, 1e-9), max(y1 - y0, 1e-9)
    diag = math.hypot(w, h)
    tol = diag * 0.0015
    for _ in range(40):  # raise the tolerance until the biggest outer ring fits
        simp = [[simplify_ring(r, tol) for r in poly] for poly in polys]
        if max(len(p[0]) for p in simp) <= maxpts:
            break
        tol *= 1.25
    lo = tol
    while max(len(p[0]) for p in simp) < MIN_PTS and lo > diag * 1e-5:  # too coarse for a small shape: refine
        lo /= 1.5
        simp = [[simplify_ring(r, lo) for r in poly] for poly in polys]
    # drop holes that collapsed, quantize
    out = []
    for poly in simp:
        rings = []
        for k, r in enumerate(poly):
            q, last = [], None
            for x, y in r:
                pt = (int(round((x - x0) / w * 1000)), int(round((y1 - y) / h * 1000)))
                if pt != last:
                    q.append(pt); last = pt
            if len(q) > 1 and q[0] == q[-1]:
                q.pop()
            if len(q) >= 3:
                rings.append([v for pt in q for v in pt])
            elif k == 0:
                break
        if rings:
            out.append(rings)
    return {'ar': round(w / h, 3), 'p': out}


def land_km2(rings_all):
    s = 0.0
    for poly in rings_all:
        outer = poly[0]
        lat = sum(y for _, y in outer) / len(outer)
        a = abs(shp.area(outer)) - sum(abs(shp.area(h)) for h in poly[1:])
        s += a * (111.32 ** 2) * math.cos(math.radians(lat))
    return s


def centre(polys):
    xs = [x for p in polys for x, _ in p[0]]; ys = [y for p in polys for _, y in p[0]]
    return [round((min(xs) + max(xs)) / 2, 3), round((min(ys) + max(ys)) / 2, 3)]


CRIMEA_NAMES = {'Crimea', 'Sevastopol'}   # admin-1 units that Natural Earth files under Russia (owner decision: Ukraine)


def load_countries():
    """ISO alpha-2 -> polygons from admin-0, with the Crimean peninsula moved from Russia to Ukraine (Natural Earth default puts it in RU)."""
    d0, g0 = load(FILES[0])
    d1, g1 = load(FILES[1])
    feat = {}
    for r, g in zip(d0, g0):
        cc = r['ISO_A2_EH']
        if cc and cc != '-99':
            feat.setdefault(cc, []).extend(polygons(g))
    crimea = [p for r, g in zip(d1, g1) if r['iso_a2'] == 'RU' and r['name'] in CRIMEA_NAMES for p in polygons(g)]
    moved = []
    for p in list(feat['RU']):
        mx = sum(x for x, _ in p[0]) / len(p[0]); my = sum(y for _, y in p[0]) / len(p[0])
        if any(inside((mx, my), c[0]) for c in crimea) and bbox(p[0])[0] > 32 and bbox(p[0])[2] < 37 and bbox(p[0])[1] > 44 and bbox(p[0])[3] < 46.5:
            feat['RU'].remove(p); feat['UA'].append(p); moved.append(len(p[0]))
    print('  Crimea: moved', len(moved), 'ring(s) from RU to UA', moved, file=sys.stderr)
    return feat


def build():
    fetch()
    d1, g1 = load(FILES[1])
    feat = load_countries()
    countries, continents, subs = {}, {}, {}
    meta = {'tiny': [], 'unwrapped': [], 'main_only': []}
    for cc in sorted(UN):
        polys = feat[cc]
        full = len(polys)
        km2 = land_km2(polys)
        polys = cluster(unwrap(polys))
        mode = 'us' if cc == 'US' else 'plain'
        s = shape(polys, mode, MAX_PTS['country'])
        if km2 < TINY_KM2:
            s['tiny'] = True
            s['c'] = centre(polys)
            meta['tiny'].append(cc)
        countries[cc] = s
    for name, codes in CONTINENTS.items():
        polys = []
        for cc in codes.split():
            if cc in CONTINENT_EXCLUDE.get(name, ()) or cc not in feat:
                continue
            polys.extend(cluster(unwrap(feat[cc])) if len(feat[cc]) > 1 else feat[cc])
        polys = cluster_continent(unwrap(polys))
        continents[name] = shape(polys, 'plain', MAX_PTS['continent'])
    byname = {}
    for r, g in zip(d1, g1):
        cc = r['iso_a2']
        if cc in SUBDIV:
            byname[(cc, RENAME.get(r['name'], r['name']))] = polygons(g)
    for cc in SUBDIV:
        names = sorted(n for (c, n) in byname if c == cc)
        if cc == 'US':
            names = [n for n in names if n != 'District of Columbia']
        elif cc == 'AU':
            names = AU8
        subs[cc] = {}
        for n in sorted(names):
            polys = cluster(unwrap(byname[(cc, n)]))
            mode = 'ak' if n == 'Alaska' else ('us' if cc == 'US' and n != 'Hawaii' else 'plain')
            subs[cc][n] = shape(polys, mode, MAX_PTS['region'])
    return {'version': 1, 'quant': 1000,
            'source': 'Natural Earth 1:10m admin-0 countries and admin-1 states/provinces (public domain), simplified by Scripts/build_outlines.py',
            'countries': countries, 'continents': continents, 'subdivisions': subs}, meta


def cluster_continent(polys):
    """Continents keep every ring above the visibility threshold (no chaining limit) and drop far-flung specks."""
    if not polys:
        return polys
    polys = sorted(polys, key=lambda p: -abs(shp.area(p[0])))
    total = sum(abs(shp.area(p[0])) for p in polys)
    return [p for k, p in enumerate(polys) if k == 0 or abs(shp.area(p[0])) >= 0.0008 * total]


def verify(o):
    sizes = os.path.getsize(OUT)
    n = lambda s: sum(len(r) // 2 for p in s['p'] for r in p)
    print(f'outlines.json {sizes} bytes ({sizes / 1024:.0f} KB)')
    print('countries', len(o['countries']), 'continents', len(o['continents']), 'subdivisions', {k: len(v) for k, v in o['subdivisions'].items()})
    print('tiny', sorted(c for c, s in o['countries'].items() if s.get('tiny')))
    print('points: countries', sum(n(s) for s in o['countries'].values()), 'continents', sum(n(s) for s in o['continents'].values()),
          'subdivisions', sum(n(s) for g in o['subdivisions'].values() for s in g.values()))
    print('rings: countries', sum(len(p) for s in o['countries'].values() for p in s['p']), 'max points in a ring',
          max(len(r) // 2 for s in o['countries'].values() for p in s['p'] for r in p))
    return sizes


def simferopol():
    f = load_countries()
    res = {cc: f[cc] for cc in ('UA', 'RU')}
    pts = {'Simferopol': (34.10, 44.95), 'Donetsk': (37.80, 48.00), 'Luhansk': (39.30, 48.57), 'Melitopol': (35.37, 46.85), 'Kherson': (32.70, 46.70), 'Sevastopol': (33.52, 44.60), 'Kerch': (36.47, 45.35)}
    for name, pt in pts.items():
        print(' ', name, {cc: any(inside(pt, p[0]) and not any(inside(pt, h) for h in p[1:]) for p in polys) for cc, polys in res.items()})


if __name__ == '__main__':
    fetch()
    if "--check" in sys.argv:
        simferopol()
        sys.exit(0)
    o, meta = build()
    data = json.dumps(o, separators=(',', ':'), ensure_ascii=False, sort_keys=True) + '\n'
    changed = True
    if os.path.exists(OUT):
        with open(OUT, 'r', encoding='utf-8') as f_old:
            changed = f_old.read() != data
    with open(OUT, 'w', encoding='utf-8') as f_out:
        f_out.write(data)
    verify(o)
    simferopol()
    import catalog_io
    catalog_io.refresh_after("outlines.json", changed)
