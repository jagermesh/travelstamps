import json, sys, hashlib, subprocess, tempfile, shutil, struct
from pathlib import Path

root = Path('/tmp/roampass-city-de-me/me')
ids = {'Q115276', 'Q171080', 'Q173338', 'Q174237', 'Q189969', 'Q193103', 'Q223469', 'Q393309', 'Q498895'}

def check(path):
    data = path.read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', path
    return struct.unpack('>II', data[16:24])

def save(id):
    assert id in ids
    record_path = root / (id + '.json')
    record = json.loads(record_path.read_text())
    source = Path(record['path'])
    out = Path('Art/places') / ('wd_' + id + '.png')
    orig = check(source)
    with tempfile.TemporaryDirectory() as tmp:
        if orig == (1672, 940):
            scaled = Path(tmp) / out.name
            subprocess.run(['sips', '-z', '941', '1672', str(source), '--out', str(scaled)], check=True, capture_output=True)
        else:
            scaled = source
        assert check(scaled) == (1672, 941), (id, orig, check(scaled))
        if out.exists():
            assert out.read_bytes() == scaled.read_bytes(), f'Existing file differs: {out}'
        else:
            with out.open('xb') as dest, scaled.open('rb') as inp:
                shutil.copyfileobj(inp, dest)
    record.update(file=str(out), sha256=hashlib.sha256(out.read_bytes()).hexdigest(), dimensions=[1672,941], source_dimensions=list(orig))
    record_path.write_text(json.dumps(record, ensure_ascii=False, indent=2) + '\n')
    print(id, out, orig, record['sha256'])

for id in sys.argv[1:]:
    save(id)
