import hashlib, json, pathlib, struct, subprocess, sys, tempfile, zlib
root = pathlib.Path('/tmp/roampass-generic-final-section/p5')
art = pathlib.Path('Art/generic')
id = sys.argv[1]
manifest = root / f'{id}.json'
record = json.loads(manifest.read_text())
source = pathlib.Path(record['path'])
data = source.read_bytes()
assert data[:8] == b'\x89PNG\r\n\x1a\n'
size = struct.unpack('>II', data[16:24])
if size != (1672,941):
    assert abs(size[0]-1672) <= 1 and abs(size[1]-941) <= 1, size
    with tempfile.TemporaryDirectory() as tmp:
        dest = pathlib.Path(tmp) / 'normalized.png'
        subprocess.run(['sips','-z','941','1672',str(source),'--out',str(dest)],check=True,capture_output=True)
        data = dest.read_bytes()
assert struct.unpack('>II',data[16:24]) == (1672,941)
i = 8
while i < len(data):
    n = int.from_bytes(data[i:i+4],'big')
    e = i+12+n
    assert e <= len(data)
    assert zlib.crc32(data[i+4:e-4]) == int.from_bytes(data[e-4:e],'big')
    i = e
assert i == len(data) and data[-8:-4] == b'IEND'
out = art / f'{id}.png'
with out.open('xb') as f: f.write(data)
record.update(file=str(out), sha256=hashlib.sha256(out.read_bytes()).hexdigest(), width=1672, height=941, original_dimensions=list(size), visual_review=sys.argv[2])
manifest.write_text(json.dumps(record,ensure_ascii=False,indent=2)+'\n')
print(out,size,record['sha256'])
