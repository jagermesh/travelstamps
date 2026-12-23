"""Install generated art into the rating >= 7.5 queue; read JSON results from stdin."""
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
queue = root / 'support/analyze/rating-art/queue.json'
archive = root / 'Art/provenance/records/rating-7-5-2026-12-22'


def info(path):
    data = path.read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n' and data[12:16] == b'IHDR', path
    return {'sha256': hashlib.sha256(data).hexdigest(), 'dimensions': list(struct.unpack('>II', data[16:24])), 'bytes': len(data), 'c2pa_chunk_present': b'caBX' in data, 'c2pa_openai_marker': b'OpenAI' in data}


def save(data):
    temp = queue.with_suffix('.tmp')
    temp.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    temp.replace(queue)
    path = queue.with_name('progress.csv')
    temp = path.with_suffix('.tmp')
    fields = ['number', 'key', 'place_id', 'name', 'country_code', 'country', 'region', 'subtype', 'rating', 'target', 'status', 'visual_review', 'sha256', 'source', 'error']
    with temp.open('w', encoding='utf-8-sig', newline='') as f:
        w = csv.DictWriter(f, fields, extrasaction='ignore')
        w.writeheader()
        w.writerows(data['places'])
    temp.replace(path)


items = json.load(sys.stdin)
with (archive / 'generation.lock').open('a') as lock:
    fcntl.flock(lock, fcntl.LOCK_EX)
    data = json.loads(queue.read_text())
    rows = {row['key']: row for row in data['places']}
    for item in items:
        row = rows[item['key']]
        target = root / row['target']
        if target.exists():
            if row['status'] != 'done':
                row['status'] = 'already_present'
                row['sha256'] = info(target)['sha256']
                row['visual_review'] = 'previously_reviewed' if item.get('reused') else 'verify_existing'
                row.pop('error', None)
            print('present', row['key'])
            continue
        row['prompt'] = item.get('prompt', row.get('prompt', ''))
        try:
            if item.get('error'):
                raise ValueError(item['error'])
            m = re.search(r'(exec-[a-f0-9-]+\.png)', item.get('output_hint', ''))
            if not m:
                raise ValueError('No generated source path')
            source = root / 'generated_images' / m.group(1)
            assert source.parent.resolve() == (root / 'generated_images').resolve()
            src = info(source)
            dims = src['dimensions']
            if dims == [1672, 941]:
                with target.open('xb') as f, source.open('rb') as g:
                    shutil.copyfileobj(g, f)
                transform = 'byte-identical copy'
            else:
                if abs(dims[0] / dims[1] - 1672 / 941) > 0.01:
                    raise ValueError(f'Unexpected aspect ratio {dims}')
                preservation = root / 'Art/provenance/originals' / (src['sha256'] + '.png')
                if not preservation.exists():
                    shutil.copy2(source, preservation)
                with tempfile.TemporaryDirectory() as tmp:
                    corrected = pathlib.Path(tmp) / 'corrected.png'
                    subprocess.run(['sips', '-z', '941', '1672', str(source), '--out', str(corrected)], check=True, capture_output=True)
                    assert info(corrected)['dimensions'] == [1672, 941]
                    with target.open('xb') as f, corrected.open('rb') as g:
                        shutil.copyfileobj(g, f)
                transform = f'sips resize {dims}; original preserved at {preservation.relative_to(root)}'
            dst = info(target)
            assert dst['dimensions'] == [1672, 941]
            assert transform != 'byte-identical copy' or src['sha256'] == dst['sha256']
            record = {'key': row['key'], 'place_id': row['place_id'], 'name': row['name'], 'country_code': row['country_code'], 'rating': row['rating'], 'source_path': str(source.relative_to(root)), 'target_path': row['target'], 'prompt': row['prompt'], 'tool': 'OpenAI built-in image_gen', 'source': src, 'master': dst, 'transformation': transform, 'timestamp': datetime.datetime.now(datetime.timezone.utc).isoformat(), 'status': 'generated_pending_visual_review'}
            if item.get('recovered'):
                record['source_mapping'] = 'inferred after interrupted tool session'
                record['mapping_review'] = item.get('notes', '')
            with (archive / 'generation.jsonl').open('a', encoding='utf-8') as f:
                f.write(json.dumps(record, ensure_ascii=False) + '\n')
            row.update(status='done', sha256=dst['sha256'], source=str(source.relative_to(root)), dimensions=dst['dimensions'])
            row.pop('error', None)
            print('installed', row['key'], dst['sha256'][:12])
        except Exception as e:
            row['status'] = 'retry'
            row['error'] = str(e)[:750]
            with (archive / 'failed-generations.jsonl').open('a', encoding='utf-8') as f:
                f.write(json.dumps({'key': row['key'], 'prompt': row['prompt'], 'error': row['error'], 'output_hint': item.get('output_hint', ''), 'timestamp': datetime.datetime.now(datetime.timezone.utc).isoformat()}, ensure_ascii=False) + '\n')
            print('retry', row['key'], row['error'][:160])
        save(data)
    save(data)
