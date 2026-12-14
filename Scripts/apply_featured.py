#!/usr/bin/env python3
"""Mark non-featured places in Trailstamp/Resources/catalog.json with "feat": false (featured places get no key).
Scoring/selection logic is shared with rank_probe.py (Scripts/featured_lib.py). Idempotent, atomic, offline.
Usage: python3 Scripts/apply_featured.py"""
import collections, json, os, sys, tempfile
from featured_lib import CATALOG, load_inputs, annotate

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
    annotate(work, det)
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
