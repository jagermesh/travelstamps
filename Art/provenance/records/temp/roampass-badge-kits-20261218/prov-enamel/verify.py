import hashlib, json, pathlib, struct, zlib

base = pathlib.Path('/tmp/roampass-badge-kits-20261218')
root = base / 'prov-enamel'
assets = pathlib.Path('Art/badges/enamel')
keys = [line.split('\t')[0] for line in (base / 'enamel.tsv').read_text().splitlines() if line]
assert len(keys) == 31
assert set(p.stem for p in assets.glob('*.png')) == set(keys)
records = []
def check_png(path):
    b = path.read_bytes()
    assert b[:8] == b'\x89PNG\r\n\x1a\n'
    i = 8
    header = None
    while i + 12 <= len(b):
        size = int.from_bytes(b[i:i+4], 'big')
        end = i + size + 12
        kind = b[i+4:i+8]
        assert end <= len(b)
        assert zlib.crc32(b[i+4:end-4]) == int.from_bytes(b[end-4:end], 'big')
        if kind == b'IHDR':
            assert size == 13
            header = struct.unpack('>IIBBBBB', b[i+8:end-4])
        if kind == b'IEND':
            assert end == len(b) and size == 0 and header is not None
            return header
        i = end
    raise ValueError(path)
for key in keys:
    rec = json.loads((root / (key + '.json')).read_text())
    master = assets / (key + '.png')
    source = pathlib.Path(rec['source'])
    assert rec['key'] == key and rec['master'] == str(master)
    assert hashlib.sha256(master.read_bytes()).hexdigest() == rec['master_sha256']
    assert hashlib.sha256(source.read_bytes()).hexdigest() == rec['source_sha256']
    assert check_png(master)[:4] == (540, 540, 8, 6)
    assert list(check_png(source)[:2]) == rec['source_dimensions']
    assert rec['transparency']['corner_alpha_max'] == 0
    assert rec['transparency']['transparent_pixels'] > 0
    assert rec['status'] == 'installed'
    assert rec['visual_review'].startswith('passed')
    records.append(rec)
assert len({rec['master_sha256'] for rec in records}) == 31
assert len({rec['source_sha256'] for rec in records}) == 31
(root / 'manifest.json').write_text(json.dumps(records, indent=2, ensure_ascii=False) + '\n')
print('31 exact files, unique source/master hashes, PNG integrity, 540x540 RGBA and transparency checks complete.')
print('Manifest:', root / 'manifest.json')
