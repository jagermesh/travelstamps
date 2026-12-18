from pathlib import Path
import struct,zlib,hashlib,json,sys,subprocess,os
base=Path('/tmp/roampass-thin-categories/cityprov1')

def pngcheck(path):
    b=path.read_bytes()
    assert b[:8]==b'\x89PNG\r\n\x1a\n',path
    dim=struct.unpack('>II',b[16:24]); pos=8
    while pos+12<=len(b):
        n=int.from_bytes(b[pos:pos+4],'big'); end=pos+12+n
        assert end<=len(b),path
        assert zlib.crc32(b[pos+4:end-4])==int.from_bytes(b[end-4:end],'big'),path
        if b[pos+4:pos+8]==b'IEND':
            assert n==0 and end==len(b),path
            return dim
        pos=end
    raise ValueError(f'Missing IEND {path}')

p=Path(sys.argv[1]); src=Path(p); qid=sys.argv[2]; meta=base/(qid+'.json'); dest=Path('Art/places')/f'wd_Q{qid}.png'
assert src.is_file()
assert not dest.exists() and not list(dest.parent.glob(f'wd_Q{qid}_*.png'))
w,h=pngcheck(src)
assert abs(w/h-1672/941)<0.04,(w,h)
tmp=base/(qid+'.temp.png')
if (w,h)==(1672,941):
    tmp.write_bytes(src.read_bytes())
else:
    subprocess.run(['sips','-s','format','png','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True)
assert pngcheck(tmp)==(1672,941)
assert not dest.exists()
# Create with exclusive access to ensure no overwrite.
with dest.open('xb') as f: f.write(tmp.read_bytes())
assert pngcheck(dest)==(1672,941)
sha=lambda a:hashlib.sha256(a.read_bytes()).hexdigest()
m=json.loads(meta.read_text());m.update({'source':str(src),'source_dimensions':[w,h],'source_sha256':sha(src),'master':str(dest),'sha256':sha(dest),'visual_qa':'Reviewed by generating agent before publication.'});meta.write_text(json.dumps(m,indent=2,ensure_ascii=False)+'\n');tmp.unlink()
print(dest,sha(dest))
