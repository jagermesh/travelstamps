import hashlib, json, pathlib, re, struct, subprocess, sys, tempfile, zlib
root=pathlib.Path('/tmp/roampass-generic-final-section/p3')
names={line.split('\t')[0] for line in root.parent.joinpath('3.tsv').read_text().splitlines()}

def validate(data):
    assert data[:8]==b'\x89PNG\r\n\x1a\n'
    i=8
    while i+12<=len(data):
        n=int.from_bytes(data[i:i+4],'big')
        end=i+12+n
        assert end<=len(data),i
        assert zlib.crc32(data[i+4:end-4])==int.from_bytes(data[end-4:end],'big'),i
        tag=data[i+4:i+8]
        i=end
        if tag==b'IEND':
            assert i==len(data)
            return struct.unpack('>II',data[16:24])
    raise ValueError('Missing IEND')

for name in sys.argv[1:]:
    assert name in names
    m=root/f'{name}.json'
    meta=json.loads(m.read_text())
    source=pathlib.Path(meta.get('path') or re.search(r'as (/[^\n]+\.png) by default',meta['hint'])[1])
    assert source.is_file()
    width,height=validate(source.read_bytes())
    with tempfile.TemporaryDirectory() as td:
        working=source
        if (width,height)!=(1672,941):
            assert abs(width-1672)<=1 and abs(height-941)<=1,(width,height)
            working=pathlib.Path(td)/name
            subprocess.run(['sips','-z','941','1672',str(source),'--out',str(working)],check=True,capture_output=True)
        data=working.read_bytes()
        assert validate(data)==(1672,941)
        out=pathlib.Path('Art/generic-drafts')/name
        if out.exists():
            assert out.read_bytes()==data
        else:
            with out.open('xb') as f:f.write(data)
        meta.update(path=str(source),file=str(out),sha256=hashlib.sha256(data).hexdigest(),source_size=[width,height],size=[1672,941])
        m.write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
        print(name, width,height,'verified',meta['sha256'])
