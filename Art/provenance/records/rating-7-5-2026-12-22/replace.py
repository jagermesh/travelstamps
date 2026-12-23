"""Install reviewed revisions while retaining original master bytes and exact recorded prompts."""
import csv
import datetime
import fcntl
import hashlib
import json
import pathlib
import re
import shutil
import struct
import subprocess
import sys
import tempfile

root = pathlib.Path.cwd()
archive = root / 'Art/provenance/records/rating-7-5-2026-12-22'
queue = root / 'support/analyze/rating-art/queue.json'


def info(p):
    b = p.read_bytes()
    assert b[:8] == b'\x89PNG\r\n\x1a\n' and b[12:16] == b'IHDR'
    return {'sha256': hashlib.sha256(b).hexdigest(), 'dimensions': list(struct.unpack('>II', b[16:24])), 'bytes': len(b), 'c2pa_chunk_present': b'caBX' in b, 'c2pa_openai_marker': b'OpenAI' in b}


items = json.load(sys.stdin)
with (archive / 'generation.lock').open('a') as lf:
    fcntl.flock(lf, fcntl.LOCK_EX)
    data = json.loads(queue.read_text())
    by = {x['key']: x for x in data['places']}
    for rec in items:
        key = rec['key']
        x = by[key]
        assert x['status'] == 'done' and x['visual_review'] == 'revision_required'
        target = root / x['target']
        prior = info(target)
        assert prior['sha256'] == x['sha256']
        try:
            if rec.get('error'):
                raise ValueError(rec['error'])
            m = re.search(r'exec-[a-f0-9-]+\.png', rec.get('output_hint',''))
            assert m
            src = root / 'generated_images' / m.group()
            new = info(src)
            prior_archive = root / 'Art/provenance/originals' / (prior['sha256'] + '.png')
            if not prior_archive.exists():
                shutil.copy2(target, prior_archive)
            with tempfile.TemporaryDirectory() as td:
                work = pathlib.Path(td) / 'image.png'
                transform = 'byte-identical copy'
                if new['dimensions'] == [1672, 941]:
                    shutil.copy2(src, work)
                elif abs(new['dimensions'][0] / new['dimensions'][1] - 1672 / 941) < .01:
                    original = root / 'Art/provenance/originals' / (new['sha256'] + '.png')
                    if not original.exists():
                        shutil.copy2(src, original)
                    subprocess.run(['sips', '-z', '941', '1672', str(src), '--out', str(work)], check=True, capture_output=True)
                    transform = 'sips dimension correction, source kept at ' + str(original.relative_to(root))
                else:
                    raise ValueError('unexpected dimensions')
                dst = info(work)
                assert dst['dimensions'] == [1672, 941]
                temp = target.with_suffix('.revision.tmp')
                shutil.copy2(work, temp)
                temp.replace(target)
            record = {'key': key, 'place_id': x['place_id'], 'name': x['name'], 'country_code': x['country_code'], 'rating': x['rating'], 'target_path': x['target'], 'source_path': str(src.relative_to(root)), 'tool': 'OpenAI built-in image_gen', 'prompt': rec['prompt'], 'source': new, 'master': dst, 'transformation': transform, 'prior_master': prior, 'prior_master_archived_at': str(prior_archive.relative_to(root)), 'reason': rec['reason'], 'timestamp': datetime.datetime.now(datetime.timezone.utc).isoformat(), 'status': 'revision_generated_pending_visual_review'}
            with (archive / 'generation.jsonl').open('a', encoding='utf-8') as out:
                out.write(json.dumps(record, ensure_ascii=False) + '\n')
            x.update(prompt=rec['prompt'], source=str(src.relative_to(root)), sha256=dst['sha256'], dimensions=dst['dimensions'], visual_review='revision_pending')
            print('replaced', key, dst['sha256'][:12])
        except Exception as e:
            with (archive / 'failed-generations.jsonl').open('a', encoding='utf-8') as out:
                out.write(json.dumps({'key': key, 'prompt': rec['prompt'], 'error': str(e), 'output_hint': rec.get('output_hint',''), 'timestamp': datetime.datetime.now(datetime.timezone.utc).isoformat()}, ensure_ascii=False)+'\n')
            print('revision failed', key, str(e)[:150])
    temp = queue.with_suffix('.tmp')
    temp.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    temp.replace(queue)
    fields = ['number', 'key', 'place_id', 'name', 'country_code', 'country', 'region', 'subtype', 'rating', 'target', 'status', 'visual_review', 'sha256', 'source', 'error']
    path = queue.with_name('progress.csv')
    temp = path.with_suffix('.tmp')
    with temp.open('w', encoding='utf-8-sig', newline='') as out:
        w = csv.DictWriter(out, fields, extrasaction='ignore')
        w.writeheader()
        w.writerows(data['places'])
    temp.replace(path)
