#!/usr/bin/env python3
"""Mark non-featured places in Roampass/Resources/catalog.json with "feat": false (featured places get no key).
Scoring/selection logic is shared with rank_probe.py (Scripts/featured_lib.py). Idempotent, atomic, offline.
Usage: python3 Scripts/apply_featured.py"""
import collections, json, os, sys, tempfile
from featured_lib import CATALOG, load_inputs, annotate, TOP_FRAC, MIN_GUARANTEE

MIN_PLACES = 12000


def serialize(cat):
    # Matches build_catalog.py output: compact separators, raw UTF-8, trailing newline.
    return (json.dumps(cat, separators=(',', ':'), ensure_ascii=False) + '\n').encode('utf-8')


HISTORIC = {'archaeological_site', 'castle', 'temple', 'mosque', 'cathedral', 'basilica', 'gate'}


def group_of(p):
    """Core base group (approximate): national/regional/protected by kind, landmarks by subtype."""
    if p['kind'] == 'national': return 'nationalParks'
    if p['kind'] == 'regional': return 'stateRegional'
    if p['kind'] == 'protected': return 'natureReserves'
    if p['subtype'] in HISTORIC: return 'historicSites'
    if p['subtype'] == 'world_heritage': return 'worldHeritage'
    if p['subtype'] in ('city', 'capital', 'airport'): return 'none (interest only)'
    return 'landmarks'


def write_scores(places, work, overrides, score_fn):
    """Scripts/ratings/featured-scores.json: deterministic build artifact (no timestamps) for the admin grid."""
    by_cc = collections.defaultdict(list)
    for w in work:
        if '_score' not in w:
            w['_score'] = score_fn(w, DET[0])
        if not w.get('retired'):
            by_cc[w['_cc']].append(w)
    rank = {}
    for cc, L in by_cc.items():
        L.sort(key=lambda w: (-w['_score'], w['id']))
        for i, w in enumerate(L, 1):
            rank[w['id']] = (i, round(i / len(L), 4))
    out = {}
    for p, w in zip(places, work):
        r = rank.get(w['id'], (None, None))
        by = w.get('_by') if w['_feat'] else 'not featured'
        if p.get('retired'): by = 'not featured'
        out[p['id']] = {'score': round(float(w['_score']), 4), 'pop': p.get('pop') or 0, 'country': w['_cc'], 'rank': r[0], 'percentile': r[1],
                        'group': group_of(p), 'decided_by': by or 'rule', 'override': p['id'] in overrides}
    path = os.path.join(os.path.dirname(__file__), 'ratings', 'featured-scores.json')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        f.write(json.dumps(out, sort_keys=True, separators=(',', ':'), ensure_ascii=False) + '\n')


DET = [None]


def main():
    cat, det = load_inputs()
    DET[0] = det
    places = cat['places']
    if len(places) < MIN_PLACES:
        sys.exit(f'refusing: catalog has {len(places)} places (< {MIN_PLACES})')
    for p in places:
        p.pop('feat', None)
    work = [dict(p) for p in places]          # scoring annotates copies, never the catalog records
    # Places that belong only to the switchable Cities layer (tag regionalCities and nothing else) do not take part in the
    # ranking: they are featured only when their score reaches the lowest featured score of their country (i.e. they would
    # be notable without the layer), so the Cities layer does not push existing places out of the featured set.
    # New places tagged only `museums` are never featured (existing ones keep the normal rules).
    scope = set(json.load(open(os.path.join(os.path.dirname(__file__), 'dedupe_scope.json'))))
    import lake_set
    museums = [w for w in work if w.get('interests') == ['museums'] and w['id'] not in scope]
    # New places tagged only `lakes` are never featured unless very popular (sitelinks >= lake_set.FAMOUS_SL); those join the
    # Cities-layer rule (featured only above the country's top-35% score).
    museums += [w for w in work if w.get('interests') == ['lakes'] and w['id'] not in scope and (w.get('pop') or 0) < lake_set.FAMOUS_SL]
    # Same for new places tagged only `waterfalls` (existing waterfall places keep the normal rules).
    import waterfall_set
    museums += [w for w in work if w.get('interests') == ['waterfalls'] and w['id'] not in scope and (w.get('pop') or 0) < waterfall_set.FAMOUS_SL]
    for w in museums:
        w['_cc'] = w['countryCodes'][0] if w.get('countryCodes') else '??'
        w['_feat'] = False
    drop = {w['id'] for w in museums}
    is_layer = lambda w: w.get('interests') in (['regionalCities'], ['lakes']) or (w.get('interests') == ['waterfalls'] and w['id'] not in scope)
    layer = [w for w in work if is_layer(w) and w['id'] not in drop]
    base = [w for w in work if not is_layer(w) and w['id'] not in drop]
    annotate(base, det)
    from featured_lib import is_unesco
    for w in base:
        w['_by'] = ('unesco always' if is_unesco(w) else 'rule') if w['_feat'] else ''
    from featured_lib import score
    import math
    floor, per = {}, collections.defaultdict(list)
    for w in base:
        per[w['_cc']].append(w['_score'])
    for cc, L in per.items():   # score of the last place inside the top TOP_FRAC of the country (without the layer)
        L.sort(reverse=True)
        floor[cc] = L[max(0, math.ceil(TOP_FRAC * len(L)) - 1)]
    for w in layer:
        w['_cc'] = w['countryCodes'][0] if w.get('countryCodes') else '??'
        w['_feat'] = score(w, det) >= floor.get(w['_cc'], 1e9)
        w['_by'] = 'rule' if w['_feat'] else ''
    work = base + layer + museums
    # a country listed anywhere in countryCodes with >= MIN_GUARANTEE places keeps >= MIN_GUARANTEE featured
    for w in layer:
        w['_pop'] = w.get('pop') or 0
        w['_score'] = score(w, det)
    for w in museums:
        w['_pop'] = w.get('pop') or 0
        w['_score'] = score(w, det)
    # Guarantee (minimal top-up): a country listed anywhere in countryCodes with >= MIN_GUARANTEE active places keeps >= MIN_GUARANTEE
    # featured places, counted exactly like FeaturedDataTests (every featured place counts). Only the shortfall is added, picking
    # base-group places first (not city/capital/airport, not museum-only/lake-only extras), then the extras, then cities/airports;
    # inside a tier the best score, then pop.
    NOT_BASE = {'city', 'capital', 'airport'}
    anywhere = collections.defaultdict(list)
    for w in base + layer + museums:
        for c in set(w.get('countryCodes') or []):
            anywhere[c].append(w)
    drop_ids = {w['id'] for w in museums}
    LAYER_TAGS = {'lighthouses', 'castles', 'mountains', 'diveSites', 'caves', 'beaches', 'skiResorts', 'sacredPlaces',
                  'entertainmentParks', 'zoosAndGardens'}   # "not featured unless popular" interests: last resort only
    def tier(w):
        if set(w.get('interests') or ()) & LAYER_TAGS and w['subtype'] != 'world_heritage':
            return 3
        if w['subtype'] in NOT_BASE:
            return 2
        return 1 if w['id'] in drop_ids else 0
    added = collections.Counter()
    def top_up(pool, key, tag):
        for c, L in sorted(pool.items()):
            if len(L) >= MIN_GUARANTEE:
                have = sum(1 for w in L if w['_feat'])
                for w in sorted(L, key=key):
                    if have >= MIN_GUARANTEE:
                        break
                    if not w['_feat']:
                        w['_feat'] = True
                        w['_by'] = 'guarantee pass 1' if tag == 'p1' else 'guarantee pass 2'
                        have += 1
                        added[(tag, c)] += 1
    # pass 1 (as before): base + layer places, best score first
    pool1 = collections.defaultdict(list)
    for w in base + layer:
        for c in set(w.get('countryCodes') or []):
            pool1[c].append(w)
    top_up(pool1, lambda w: (-w['_score'], -w['_pop'], w['name'], w['id']), 'p1')
    # pass 2: the test counts every active place of a country (also museum-only / lake-only extras), so a country that is still
    # short gets only the missing places: base-group places first, then the extras, then cities/airports; best score, then pop.
    top_up(anywhere, lambda w: (tier(w), -w['_score'], -w['_pop'], w['name'], w['id']), 'p2')
    print('guarantee pass 1 added', sum(v for (t, c), v in added.items() if t == 'p1'), '; pass 2 added per country:',
          {c: v for (t, c), v in sorted(added.items()) if t == 'p2'}, 'total', sum(v for (t, c), v in added.items() if t == 'p2'))
    byid = {w['id']: w for w in work}
    work = [byid[p['id']] for p in places]
    import apply_overrides  # admin-tool `feat` overrides win over the rules; retired places are never featured
    ov = apply_overrides.feat_overrides()
    for pid, v in ov.items():
        if pid in byid:
            byid[pid]['_feat'] = bool(v)
            byid[pid]['_by'] = 'override'
    for p in places:
        if p.get('retired'):
            byid[p['id']]['_feat'] = False
    write_scores(places, work, ov, score)
    kc, kf = collections.Counter(), collections.Counter()
    cc_tot, cc_feat = collections.Counter(), collections.Counter()
    nfeat = 0
    for p, w in zip(places, work):
        kc[p['kind']] += 1
        cc_tot[w['_cc']] += 1
        if w['_feat']:
            nfeat += 1
            kf[p['kind']] += 1
            cc_feat[w['_cc']] += 1
        else:
            p['feat'] = False
    if isinstance(cat.get('counts'), dict):
        cat['counts']['featuredCount'] = nfeat
    data = serialize(cat)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(CATALOG), prefix='.catalog.', suffix='.tmp')
    try:
        with os.fdopen(fd, 'wb') as f:
            f.write(data)
        os.chmod(tmp, os.stat(CATALOG).st_mode & 0o777)
        os.replace(tmp, CATALOG)
    except BaseException:
        if os.path.exists(tmp): os.unlink(tmp)
        raise
    print(f'featured {nfeat}/{len(places)} ({nfeat/len(places):.1%}); wrote {CATALOG} ({len(data)} bytes)')
    for k in kc:
        print(f'  {k}: {kf[k]}/{kc[k]}')
    for cc in ('US', 'CA', 'AU'):
        print(f'  {cc}: {cc_feat[cc]}/{cc_tot[cc]}')
    import apply_opinions  # AI opinion ratings (data only); runs after the featured flags
    apply_opinions.main()
    import sync_art_overrides  # owner rule: named art means featured; a new art batch must not leave the catalog out of sync
    if not sync_art_overrides.check():
        sys.exit(1)


if __name__ == '__main__':
    main()
