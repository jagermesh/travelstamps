"""Validate independent RPS JSON batches and write deterministic merged pilot opinions."""
import argparse
import collections
import hashlib
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def validate_value(value, context):
    assert isinstance(value, dict) and set(value) == {'score', 'confidence'}, context
    score, confidence = value['score'], value['confidence']
    assert type(confidence) is int and 0 <= confidence <= 3, context
    if score is None:
        assert confidence == 0, context
    else:
        assert type(score) in (int, float) and math.isfinite(score) and 0 <= score <= 10, context
        assert abs(score * 10 - round(score * 10)) < 1e-8 and confidence > 0, context
    return score


def validate_record(answer, row, values):
    key = row['id']
    expected = {'id', 'rps_global', 'rps_country', 'rps_interest', 'rps_country_interest'}
    assert expected <= set(answer) <= expected | {'note'}, key
    if 'note' in answer:
        assert isinstance(answer['note'], str) and len(answer['note'].split()) <= 16, key
    groups = set(row['interests'])
    if row['base_group'] is not None:
        groups.add(row['base_group'])
    countries = {c['code'] for c in row['countries']}
    assert set(answer['rps_country']) == countries, key
    assert set(answer['rps_interest']) == groups, key
    assert set(answer['rps_country_interest']) == countries, key
    values['global'].append(validate_value(answer['rps_global'], (key, 'global')))
    for cc in countries:
        values['country'].append(validate_value(answer['rps_country'][cc], (key, cc)))
        assert set(answer['rps_country_interest'][cc]) == groups, (key, cc)
        for g in groups:
            values['country_interest'].append(validate_value(answer['rps_country_interest'][cc][g], (key, cc, g)))
    for g in groups:
        values['interest'].append(validate_value(answer['rps_interest'][g], (key, g)))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('model', help='independent model subdirectory name')
    args = parser.parse_args()
    assert args.model not in ('input', '.', '..') and Path(args.model).name == args.model
    manifest = json.loads((ROOT / 'input/MANIFEST.json').read_text())
    merged = []
    values = collections.defaultdict(list)
    for batch in manifest['batches']:
        raw = (ROOT / 'input' / batch['file']).read_bytes()
        assert hashlib.sha256(raw).hexdigest() == batch['sha256']
        input_rows = json.loads(raw)
        answers = json.loads((ROOT / args.model / batch['file']).read_text())
        assert isinstance(answers, list) and [o['id'] for o in answers] == batch['ids'], batch['file']
        for row, answer in zip(input_rows, answers):
            validate_record(answer, row, values)
        merged.extend(answers)
        print(batch['file'], len(answers), 'valid')
    assert len(merged) == manifest['pilot_count'] == len({a['id'] for a in merged})
    summary = {}
    for axis, scores in values.items():
        known = [s for s in scores if s is not None]
        summary[axis] = {'values': len(scores), 'known': len(known), 'unknown': len(scores)-len(known), 'mean_known': round(sum(known)/len(known), 3) if known else None}
    result = {'model': args.model, 'method': manifest['method'], 'catalog_sha256': manifest['catalog_sha256'], 'places': merged, 'summary': summary}
    path = ROOT / f'{args.model}.json'
    path.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
    print(len(merged), 'places;', sum(v['values'] for v in summary.values()), 'context scores;', sum(v['unknown'] for v in summary.values()), 'unknown; wrote', path)
    print(json.dumps(summary, ensure_ascii=False))


if __name__ == '__main__':
    main()
