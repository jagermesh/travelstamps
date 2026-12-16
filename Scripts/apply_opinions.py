#!/usr/bin/env python3
"""Adds the AI opinion ratings to Roampass/Resources/catalog.json (data only; the app does not use them for behaviour).

Reads ONLY Scripts/opinions/claude-sonnet.json and Scripts/opinions/gpt-6.2.json (each: "places": id -> {f, rg, rgc, rc, rcc, conf, n}).
Every place found in a file gets  "ai": {"claude": [f, rg, rgc, rc, rcc], "gpt": [f, rg, rgc, rc, rcc]}  in exactly that order, f as 0/1,
ratings as in the source; conf and n are not copied. A missing model file is skipped; a place without an opinion from a model omits that
key, from neither omits "ai". Deterministic and idempotent (an existing "ai" is replaced). Run after apply_featured.py (which calls it).
Usage: python3 Scripts/apply_opinions.py"""
import json, os, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CATALOG = os.path.join(os.path.dirname(HERE), 'Roampass', 'Resources', 'catalog.json')
SOURCES = (('claude', os.path.join(HERE, 'opinions', 'claude-sonnet.json')), ('gpt', os.path.join(HERE, 'opinions', 'gpt-6.2.json')))
FIELDS = ('f', 'rg', 'rgc', 'rc', 'rcc')


def load_models():
    models = {}
    for key, path in SOURCES:
        if not os.path.exists(path):
            print(f'  opinions: {path} missing, skipped', file=sys.stderr)
            continue
        models[key] = json.load(open(path, encoding='utf-8')).get('places', {})
    return models


def row(o):
    v = [o[k] for k in FIELDS]
    v[0] = 1 if v[0] in (1, True) else 0
    return v


def apply(places, models=None):
    models = load_models() if models is None else models
    counts = {k: 0 for k in models}
    anyai = 0
    for p in places:
        p.pop('ai', None)
        ai = {}
        for key, _ in SOURCES:
            o = models.get(key, {}).get(p['id'])
            if o is not None and all(k in o for k in FIELDS):
                ai[key] = row(o)
                counts[key] += 1
        if ai:
            p['ai'] = ai
            anyai += 1
    return counts, anyai


PRESET = 'balanced-7500'   # owner decision: Scripts/opinions/ai_featured.config.json preset used for ai_featured / ai_rating / ai_confidence / ai_review
LEGACY_KEYS = ('afeat', 'arate', 'aconf', 'arev')   # earlier names, removed on every run
AI_KEYS = ('ai_featured', 'ai_rating', 'ai_confidence', 'ai_review')
STATS = {}


EXCLUSIONS = os.path.join(HERE, 'ai_featured_exclusions.json')
EXCLUDED = []
RETIRED_FORCED = []
NO_OPINION = []


def load_exclusions():
    if not os.path.exists(EXCLUSIONS):
        return []
    d = json.load(open(EXCLUSIONS, encoding='utf-8'))
    if d.get('version') != 1:
        sys.exit(f"ai_featured_exclusions.json: unsupported version {d.get('version')!r}")
    return [r for r in d.get('rules', []) if r.get('ai_featured') is False]


def excluded(p, rules):
    for r in rules:
        if 'countryCodesContain' in r:
            if not set(r['countryCodesContain']) <= set(p.get('countryCodes', [])):
                continue
        elif p.get('countryCodes') != r.get('countryCodes'):
            continue
        if 'subtypes' not in r and 'interests' not in r:
            return True
        if p.get('subtype') in r.get('subtypes', []) or set(p.get('interests', [])) & set(r.get('interests', [])):
            return True
    return False


def apply_ai_featured(places):
    """ai_featured / ai_rating / ai_confidence / ai_review from Scripts/opinions/ai_featured.py (recomputed here, never read from the preview file).
    Manual overrides (Scripts/overrides.json feat true/false) win for ai_featured. UNESCO is not special-cased."""
    sys.path.insert(0, os.path.join(HERE, 'opinions'))
    import ai_featured as af
    C = json.load(open(os.path.join(HERE, 'opinions', 'ai_featured.config.json')))
    C['models'] = [m for m in C['models'] if os.path.exists(os.path.join(HERE, 'opinions', m + '.json'))]
    if not C['models']:
        print('  opinions: no model file, ai_featured skipped', file=sys.stderr)
        return
    cfg = af.deep_merge(C['defaults'], C['presets'][PRESET])
    world, over, art, models = af.load_world(os.path.dirname(HERE), C)
    res = af.run_preset(PRESET, cfg, world, over, art, models)
    review = set(res['reviewAll'])
    STATS.update(forced=len([i for i in over if i in world]), preset=PRESET)
    rules = load_exclusions()
    EXCLUDED.clear(); RETIRED_FORCED.clear(); NO_OPINION.clear()
    for p in places:
        for k in AI_KEYS + LEGACY_KEYS:
            p.pop(k, None)
        i = p['id']
        scored = i in res['rating']
        # every place gets an explicit bool: no opinion = false unless a manual override says true
        p['ai_featured'] = (i in res['featured']) if scored else over.get(i) is True
        if p['ai_featured'] and over.get(i) is not True and excluded(p, rules):  # after the score, before manual overrides (true wins)
            p['ai_featured'] = False
            EXCLUDED.append(i)
        if p.get('retired') and p['ai_featured']:  # a retired place is never featured (as apply_featured.py does for feat)
            p['ai_featured'] = False
            RETIRED_FORCED.append(i)
        if not scored:
            NO_OPINION.append(i)
            continue
        p['ai_rating'] = round(res['rating'][i], 2)
        p['ai_confidence'] = round(res['conf'][i], 2)
        if i in review:
            p['ai_review'] = True


COUNTRY_ONLY = os.path.join(HERE, 'country_only.json')


def apply_country_only(places):
    """Optional boolean `countryOnly: true` (absent = false) on the ids of Scripts/country_only.json; removed from every other place."""
    ids = {e[0] for e in json.load(open(COUNTRY_ONLY, encoding='utf-8'))['ids']} if os.path.exists(COUNTRY_ONLY) else set()
    n = 0
    for p in places:
        p.pop('countryOnly', None)
        if p['id'] in ids:
            p['countryOnly'] = True
            n += 1
    return n


def main():
    raw = open(CATALOG, 'rb').read()
    cat = json.loads(raw)
    counts, anyai = apply(cat['places'])
    apply_ai_featured(cat['places'])
    n_country_only = apply_country_only(cat['places'])
    P0 = cat['places']
    if isinstance(cat.get('counts'), dict) and any('ai_featured' in p for p in P0):
        cat['counts']['oldFeaturedCount'] = sum(1 for p in P0 if p.get('feat') is not False)   # old-algorithm flag (feat)
        cat['counts']['featuredCount'] = sum(1 for p in P0 if p.get('ai_featured'))            # the AI featured flag
    data = (json.dumps(cat, separators=(',', ':'), ensure_ascii=False) + '\n').encode('utf-8')
    if data != raw:
        fd, tmp = tempfile.mkstemp(dir=os.path.dirname(CATALOG), prefix='.catalog.', suffix='.tmp')
        try:
            with os.fdopen(fd, 'wb') as f:
                f.write(data)
            os.chmod(tmp, os.stat(CATALOG).st_mode & 0o777)
            os.replace(tmp, CATALOG)
        except BaseException:
            if os.path.exists(tmp): os.unlink(tmp)
            raise
    P = cat['places']
    print(f'opinions: {counts}, places with ai {anyai}/{len(P)}; ai_featured {sum(1 for p in P if p.get("ai_featured"))}, ai_review {sum(1 for p in P if p.get("ai_review"))}, overrides {STATS.get("forced")}, excluded by rule {len(EXCLUDED)}, retired forced {len(RETIRED_FORCED)}, no opinion {len(NO_OPINION)}, countryOnly {n_country_only}; catalog.json {len(data)} bytes')


if __name__ == '__main__':
    main()
