"""Validate the completed set of rating >= 7.5 masters and their evidence."""
import collections
import datetime
import hashlib
import json
import pathlib
import struct
import zlib

root = pathlib.Path.cwd()
archive = root / 'Art/provenance/records/rating-7-5-2026-12-22'
queue = json.loads((root / 'support/analyze/rating-art/queue.json').read_text())
rows = queue['places']
records = [json.loads(line) for line in (archive / 'generation.jsonl').read_text().splitlines() if line]
reviews = [json.loads(line) for line in (archive / 'visual-review.jsonl').read_text().splitlines() if line]
latest = {r['key']: r for r in records}
latest_review = {r['key']: r for r in reviews}
relocations = [json.loads(line) for line in (root / 'Art/provenance/records/analyze-2026-12-21/relocations.jsonl').read_text().splitlines() if line]
assert len({r['key'] for r in rows}) == len(rows) == 319


def png(path):
    data = path.read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n' and data[12:16] == b'IHDR'
    size = list(struct.unpack('>II', data[16:24]))
    off = 8
    end = False
    while off < len(data):
        n = struct.unpack('>I', data[off:off+4])[0]
        kind = data[off+4:off+8]
        chunk = data[off+8:off+8+n]
        crc = struct.unpack('>I', data[off+8+n:off+12+n])[0]
        assert len(chunk) == n and zlib.crc32(kind+chunk)&0xffffffff == crc
        off += 12+n
        if kind == b'IEND':
            assert off == len(data)
            end = True
            break
    assert end
    return {'sha256': hashlib.sha256(data).hexdigest(), 'dimensions': size, 'openai_marker': b'OpenAI' in data, 'bytes': len(data)}


errors = []
hashes = collections.defaultdict(list)
for row in rows:
    try:
        assert row['status'] in ('done', 'already_present'), row['status']
        assert row['visual_review'] == 'passed', row['visual_review']
        master = png(root / row['target'])
        assert master['dimensions'] == [1672, 941]
        assert master['sha256'] == row['sha256']
        hashes[master['sha256']].append(row['key'])
        review = latest_review[row['key']]
        assert review['verdict'] == 'passed' and review['sha256'] == master['sha256']
        if row['status'] == 'already_present':
            assert any(row['target'] in json.dumps(r) and row['key'] in json.dumps(r) and master['sha256'] in json.dumps(r) for r in relocations), 'prior relocation record not found'
        else:
            record = latest[row['key']]
            assert record['target_path'] == row['target'] and record['place_id'] == row['key']
            assert record['prompt'] == row['prompt'] and record['prompt']
            assert record['master']['sha256'] == master['sha256']
            source = root / record['source_path']
            if not source.exists():
                source = root / row['target'] if record['source']['sha256'] == master['sha256'] else root / 'Art/provenance/originals' / (record['source']['sha256'] + '.png')
            image = png(source)
            assert image['sha256'] == record['source']['sha256']
            assert row['sha256'] == record['master']['sha256']
    except Exception as e:
        errors.append({'key': row['key'], 'error': repr(e)})
for sha, keys in hashes.items():
    if len(keys) > 1:
        errors.append({'keys': keys, 'error': 'duplicate master SHA-256'})
summary = {'requested': len(rows), 'named_pngs_verified':len(hashes), 'new_generated_masters':sum(r['status']=='done' for r in rows), 'reused_drafts':sum(r['status']=='already_present' for r in rows), 'generation_records':len(records), 'revisions':sum('prior_master' in r for r in records), 'recovered_associations':sum(r.get('source_mapping')=='inferred after interrupted tool session' for r in records), 'visual_reviews_passed':sum(r['visual_review']=='passed' for r in rows), 'errors':errors, 'verified_at':datetime.datetime.now(datetime.timezone.utc).isoformat()}
(archive / 'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2) + '\n')
print(json.dumps({**summary,'errors':errors[:20]},ensure_ascii=False))
if errors:raise SystemExit(1)
