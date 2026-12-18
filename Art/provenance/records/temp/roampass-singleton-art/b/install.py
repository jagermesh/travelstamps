import hashlib, json, os, struct, subprocess, sys, zlib
from pathlib import Path
d=Path('/tmp/roampass-singleton-art/b')
def dim(p):
    b=p.read_bytes()
    assert b[:8]==b'\x89PNG\r\n\x1a\n' and b[12:16]==b'IHDR',p
    dimensions=struct.unpack('>II',b[16:24])
    i=8
    while i+12<=len(b):
        n=int.from_bytes(b[i:i+4],'big')
        e=i+12+n
        assert e<=len(b) and zlib.crc32(b[i+4:e-4])==int.from_bytes(b[e-4:e],'big'),p
        if b[i+4:i+8]==b'IEND':
            assert n==0 and e==len(b),p
            return dimensions
        i=e
    raise ValueError(f'No IEND in {p}')
for q in sys.argv[1:]:
    m=json.loads((d/'candidates'/f'{q}.json').read_text())
    src=Path(m['path'])
    size=dim(src)
    data=src.read_bytes()
    if size!=(1672,941):
        assert abs(size[0]-1672)<=2 and abs(size[1]-941)<=2,(q,size)
        out=d/'review'/f'{q}.normal.png'
        subprocess.run(['sips','-z','941','1672',str(src),'--out',str(out)],check=True,capture_output=True)
        assert dim(out)==(1672,941)
        data=out.read_bytes()
    target=Path('Art/places')/f'wd_{q}.png'
    m.update(file=str(target),size=[1672,941],original_size=list(size),sha256=hashlib.sha256(data).hexdigest())
    with target.open('xb') as f:f.write(data)
    assert dim(target)==(1672,941) and target.read_bytes()==data
    (d/f'{q}.json').write_text(json.dumps(m,ensure_ascii=False,indent=2)+'\n')
    print(q,size,'=> verified')
