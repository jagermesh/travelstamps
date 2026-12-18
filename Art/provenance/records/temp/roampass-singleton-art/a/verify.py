import hashlib,json,pathlib,struct,subprocess,sys,tempfile,zlib,os
root=pathlib.Path('/tmp/roampass-singleton-art/a')
def validate(data):
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    i=8; dimensions=None; ended=False
    while i < len(data):
        n,=struct.unpack('>I',data[i:i+4]); t=data[i+4:i+8]
        buf=data[i+8:i+8+n]
        assert struct.unpack('>I',data[i+8+n:i+12+n])[0]==zlib.crc32(t+buf)
        if t==b'IHDR': dimensions=struct.unpack('>II',buf[:8])
        if t==b'IEND': ended=True; break
        i+=12+n
    assert ended and dimensions is not None
    return dimensions
for id in sys.argv[2:]:
    rec=json.loads((root/'candidates'/f'{id}.json').read_text()); src=pathlib.Path(rec['path']); data=src.read_bytes()
    size=validate(data)
    if sys.argv[1]=='preview':
        p=root/'review'/f'{id}.jpg'
        subprocess.run(['sips','-Z','575','-s','format','jpeg',str(src),'--out',str(p)],check=True,capture_output=True)
        print(p,size)
        continue
    p=pathlib.Path('Art/places')/f'wd_{id}.png'
    if p.exists():print('exists',p);continue
    if size!=(1672,941):
        assert abs(size[0]-1672)<=1 and abs(size[1]-941)<=1,size
        with tempfile.TemporaryDirectory(prefix='roampass-art-') as d:
            tmp=pathlib.Path(d)/'normalized.png'
            subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True)
            data=tmp.read_bytes()
    assert validate(data)==(1672,941)
    with p.open('xb') as f:f.write(data)
    assert p.read_bytes()==data
    rec.update(file=str(p),sha256=hashlib.sha256(data).hexdigest(),size=[1672,941],original_size=size)
    (root/f'{id}.json').write_text(json.dumps(rec,indent=2,ensure_ascii=False)+'\n')
    print('installed',p,rec['sha256'])
