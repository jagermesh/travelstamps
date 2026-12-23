"""Record independent visual review verdicts against the current master hash."""
import datetime
import json
import pathlib
import sys
import fcntl
import csv
import hashlib
root = pathlib.Path.cwd()
archive = root / 'Art/provenance/records/rating-7-5-2026-12-22'
queue = root / 'support/analyze/rating-art/queue.json'
verdicts = json.load(sys.stdin)
with (archive / 'generation.lock').open('a') as lock:
    fcntl.flock(lock, fcntl.LOCK_EX)
    data = json.loads(queue.read_text())
    rows = {row['key']: row for row in data['places']}
    for item in verdicts:
        row = rows[item['key']]
        f = root / row['target']
        sha = hashlib.sha256(f.read_bytes()).hexdigest()
        assert not row.get('sha256') or sha == row['sha256'], item['key']
        row['visual_review'] = item['verdict']
        review = {'key': item['key'], 'master_path': row['target'], 'sha256': sha, 'verdict': item['verdict'], 'reviewer': 'independent art reviewer', 'notes': item.get('notes', ''), 'timestamp': datetime.datetime.now(datetime.timezone.utc).isoformat()}
        with (archive / 'visual-review.jsonl').open('a', encoding='utf-8') as out:
            out.write(json.dumps(review, ensure_ascii=False) + '\n')
    temp = queue.with_suffix('.tmp')
    temp.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    temp.replace(queue)
    fields = ['number', 'key', 'place_id', 'name', 'country_code', 'country', 'region', 'subtype', 'rating', 'target', 'status', 'visual_review', 'sha256', 'source', 'error']
    path = queue.with_name('progress.csv')
    temp = path.with_suffix('.tmp')
    with temp.open('w', encoding='utf-8-sig', newline='') as f:
        w = csv.DictWriter(f, fields, extrasaction='ignore')
        w.writeheader()
        w.writerows(data['places'])
    temp.replace(path)
print('recorded', len(verdicts), 'reviews')
