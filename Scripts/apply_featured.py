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


def main():
    cat, det = load_inputs()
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
    for w in museums:
        w['_cc'] = w['countryCodes'][0] if w.get('countryCodes') else '??'
        w['_feat'] = False
    drop = {w['id'] for w in museums}
    layer = [w for w in work if (w.get('interests') in (['regionalCities'], ['lakes'])) and w['id'] not in drop]
    base = [w for w in work if w.get('interests') not in (['regionalCities'], ['lakes']) and w['id'] not in drop]
    annotate(base, det)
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
    work = base + layer + museums
    # a country listed anywhere in countryCodes with >= MIN_GUARANTEE places keeps >= MIN_GUARANTEE featured
    for w in layer:
        w['_pop'] = w.get('pop') or 0
        w['_score'] = score(w, det)
    anywhere = collections.defaultdict(list)
    for w in base + layer:
        for c in set(w.get('countryCodes') or []):
            anywhere[c].append(w)
    for c, L in anywhere.items():
        if len(L) >= MIN_GUARANTEE:
            have = sum(1 for w in L if w['_feat'])
            for w in sorted(L, key=lambda w: (-w['_score'], -w['_pop'], w['name'], w['id'])):
                if have >= MIN_GUARANTEE:
                    break
                if not w['_feat']:
                    w['_feat'] = True
                    have += 1
    byid = {w['id']: w for w in work}
    work = [byid[p['id']] for p in places]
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


if __name__ == '__main__':
    main()
