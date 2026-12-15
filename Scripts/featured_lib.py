"""Shared importance-score and featured-set logic (used by rank_probe.py and apply_featured.py).
Standard library only. Pure functions: no file writes."""
import json, math, collections, os, time
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, 'Roampass', 'Resources')
CATALOG = os.path.join(RES, 'catalog.json')
DETAILS = os.path.join(RES, 'details.json')
TOP_FRAC, SMALL_COUNTRY, MIN_GUARANTEE, CAP, POP_RULE = 0.35, 120, 40, 1200, 5


def load_json_retry(path, tries=8, delay=1.0):
    """Read JSON; retry on parse errors (a crawler rewrites details.json atomically)."""
    for i in range(tries):
        try:
            with open(path) as f:
                return json.load(f)
        except (json.JSONDecodeError, UnicodeDecodeError, FileNotFoundError):
            if i == tries - 1:
                raise
            time.sleep(delay)


def load_inputs():
    cat = load_json_retry(CATALOG)
    det = load_json_retry(DETAILS)['details']
    return cat, det


def is_unesco(p):
    """World Heritage place: the `unesco` tag (owner variant C) or, for old catalogs, the world_heritage subtype."""
    return 'unesco' in (p.get('interests') or ()) or p.get('subtype') == 'world_heritage'


def score(p, det):
    d = det.get(p['id'], {})
    pop = p.get('pop') or 0
    s = math.log2(1 + pop)
    sub, kind = p.get('subtype'), p.get('kind')
    s += (3 if is_unesco(p) else 0) + {'national_park': 2, 'national_monument': 1, 'wilderness': 1,
          'national_forest': 1}.get(sub, 0)
    if kind == 'landmark' and not is_unesco(p) and (sub == 'monument' or p.get('biome') == 'historic'):
        s += 0.5
    a = d.get('areaSquareKm')
    if a and a > 0 and kind != 'landmark':
        s += min(1.0, max(0.0, math.log10(a) / 4))   # 10,000 km2 -> +1
    y = d.get('inceptionYear')
    if y and y < 1900: s += 0.5
    if (d.get('summary') or '').strip(): s += 0.5
    return s

def annotate(places, det):
    """Add _pop/_score/_cc/_rank/_pct/_feat to each place dict; return {country: sorted list}."""
    for p in places:
        p['_pop'] = p.get('pop') or 0
        p['_score'] = score(p, det)
        p['_cc'] = p['countryCodes'][0] if p.get('countryCodes') else '??'
    by = collections.defaultdict(list)
    for p in places: by[p['_cc']].append(p)
    for cc, L in by.items():
        L.sort(key=lambda p: (-p['_score'], -p['_pop'], p['name'], p['id']))
        n = len(L)
        for i, p in enumerate(L):
            p['_rank'] = i + 1
            p['_pct'] = (i + 1) / n
            want = (p['_pct'] <= TOP_FRAC or is_unesco(p)
                    or (p.get('kind') == 'national' and n < SMALL_COUNTRY))
            p['_feat'] = want
        feat = [p for p in L if p['_feat']]
        if n >= MIN_GUARANTEE and len(feat) < MIN_GUARANTEE:
            for p in L[:MIN_GUARANTEE]: p['_feat'] = True
        feat = [p for p in L if p['_feat']]
        if len(feat) > CAP:
            for p in feat[CAP:]:   # L is score-sorted; World Heritage places always stay featured
                if not is_unesco(p): p['_feat'] = False
    # A country listed anywhere in countryCodes (not only first) with >= MIN_GUARANTEE places keeps >= MIN_GUARANTEE featured.
    anywhere = collections.defaultdict(list)
    for p in places:
        for c in set(p.get('countryCodes') or []): anywhere[c].append(p)
    for c, L in anywhere.items():
        if len(L) >= MIN_GUARANTEE:
            have = sum(1 for p in L if p['_feat'])
            if have < MIN_GUARANTEE:
                for p in sorted(L, key=lambda p: (-p['_score'], -p['_pop'], p['name'], p['id'])):
                    if have >= MIN_GUARANTEE: break
                    if not p['_feat']:
                        p['_feat'] = True; have += 1
    return by
