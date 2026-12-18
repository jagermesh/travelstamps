from pathlib import Path
import hashlib,struct,zlib,sys,subprocess,tempfile

def check(b):
    assert b[:8]==b'\x89PNG\r\n\x1a\n'
    size=struct.unpack('>II',b[16:24]); at=8
    while at+12<=len(b):
        n=int.from_bytes(b[at:at+4],'big'); end=at+12+n
        assert end<=len(b) and zlib.crc32(b[at+4:end-4])==int.from_bytes(b[end-4:end],'big'); at=end
    assert at==len(b) and b[-8:-4]==b'IEND'
    return size
for pair in sys.argv[1:]:
    id,filename=pair.split('='); src=Path('generated_images')/filename; dst=Path('Art/places')/('wd_'+id+'.png'); b=src.read_bytes(); size=check(b)
    if size!=(1672,941):
        assert size in ((1672,940),(1672,942)), size
        with tempfile.TemporaryDirectory() as d:
            tmp=Path(d)/'out.png'; subprocess.run(['sips','--resampleHeightWidth','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True); b=tmp.read_bytes(); assert check(b)==(1672,941)
    assert not dst.exists(), dst
    with dst.open('xb') as f:f.write(b)
    print(dst,hashlib.sha256(b).hexdigest(),size)
