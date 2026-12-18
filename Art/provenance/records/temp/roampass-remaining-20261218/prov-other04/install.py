import hashlib,json,os,struct,subprocess,sys,tempfile,zlib
from pathlib import Path
root=Path.cwd()
prov=Path('/tmp/roampass-remaining-20261218/prov-other04')
def png_check(path):
    b=path.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n',path
    pos=8; dims=None
    while pos<len(b):
        length=int.from_bytes(b[pos:pos+4],'big'); end=pos+12+length
        assert end<=len(b),path
        name=b[pos+4:pos+8]; data=b[pos+8:end-4]; crc=int.from_bytes(b[end-4:end],'big')
        assert zlib.crc32(name+data)==crc,path
        if name==b'IHDR': dims=struct.unpack('>II',data[:8])
        pos=end
        if name==b'IEND':
            assert pos==len(b) and length==0,path
            return dims,hashlib.sha256(b).hexdigest()
    raise ValueError('Missing IEND '+str(path))
for x in json.load(sys.stdin):
    src=Path(x['path']); dst=root/'Art/places'/('wd_'+x['id']+'.png'); assert not dst.exists(),dst
    size,source_hash=png_check(src)
    normalized=False
    source=src
    if size!=(1672,941):
        assert abs(size[0]-1672)<=1 and abs(size[1]-941)<=1,(src,size)
        source=prov/('normalized_'+x['id']+'.png')
        subprocess.run(['sips','--resampleHeightWidth','941','1672',str(src),'--out',str(source)],check=True,capture_output=True)
        normalized=True
    size,final_hash=png_check(source); assert size==(1672,941),(source,size)
    b=source.read_bytes(); tmp=dst.with_name('.'+dst.name+'.other04.tmp'); tmp.write_bytes(b)
    # Hard link atomically publishes without overwriting an existing artwork path.
    try: os.link(tmp,dst)
    finally: tmp.unlink()
    assert png_check(dst)==(size,final_hash)
    x.update(master=str(dst),source_sha256=source_hash,master_sha256=final_hash,normalized=normalized,visual_review='passed')
    (prov/(x['id']+'.json')).write_text(json.dumps(x,indent=2,ensure_ascii=False)+'\n')
    print(x['id'],x['city'],size,'normalized' if normalized else 'original',final_hash[:12])
