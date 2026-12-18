import hashlib, json, os, struct, subprocess, sys, zlib
from pathlib import Path
base = Path('/tmp/roampass-ch-ua-cities/ua')
for qid in sys.argv[1:]:
    meta = json.loads((base/'candidates'/f'{qid}.json').read_text())
    src = Path(meta['path'])
    dest = Path('Art/places') / f'wd_{qid}.png'
    if dest.exists():
        print('PRESERVED',dest)
        continue
    data = src.read_bytes()
    width, height = struct.unpack('>II', data[16:24])
    assert (width, height) in ((1672, 941),(1672, 940)), (width, height)
    if height == 940:
        sized = base/'review'/f'{qid}-sized.png'
        subprocess.run(['sips','-z','941','1672',str(src),'--out',str(sized)], check=True, capture_output=True)
        data = sized.read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',data[16:24]) == (1672,941)
    i = 8
    while i+12 <= len(data):
        n = int.from_bytes(data[i:i+4], 'big')
        e = i + 12 + n
        assert e <= len(data) and zlib.crc32(data[i+4:e-4]) == int.from_bytes(data[e-4:e], 'big')
        if data[i+4:i+8] == b'IEND':
            assert n == 0 and e == len(data)
            break
        i = e
    assert i + 12 == len(data) and data[i+4:i+8] == b'IEND'
    fd = os.open(dest, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
    with os.fdopen(fd, 'wb') as dst:
        dst.write(data)
    meta.update(file=str(dest), size=[1672, 941], original_size=[width,height], sha256=hashlib.sha256(data).hexdigest(), mode='built-in imagegen')
    (base/f'{qid}.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
    print('VERIFIED',dest,meta['sha256'])
