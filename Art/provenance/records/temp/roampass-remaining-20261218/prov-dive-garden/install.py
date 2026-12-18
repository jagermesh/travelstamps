import hashlib,struct,zlib,sys,shutil,json
from pathlib import Path
root=Path('/tmp/roampass-remaining-20261218/prov-dive-garden')
qid=sys.argv[1]; src=Path('generated_images')/sys.argv[2]; dst=Path('Art/places')/('wd_'+qid+'.png')
def valid(b):
    assert b[:8]==b'\x89PNG\r\n\x1a\n'
    i=8; size=None
    while i+12<=len(b):
        n=int.from_bytes(b[i:i+4],'big'); end=i+12+n
        assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big')
        if b[i+4:i+8]==b'IHDR':size=struct.unpack('>II',b[i+8:i+16])
        if b[i+4:i+8]==b'IEND':assert end==len(b) and n==0;return size
        i=end
    raise ValueError('Missing IEND')
b=src.read_bytes(); dim=valid(b)
assert dim==(1672,941),dim
assert not dst.exists(),dst
with dst.open('xb') as f:f.write(b)
assert dst.read_bytes()==b
record={'id':qid,'source':str(src.resolve()),'master':str(dst.resolve()),'sha256':hashlib.sha256(b).hexdigest(),'dimensions':dim}
(root/(qid+'.json')).write_text(json.dumps(record,indent=2)+'\n')
print(qid,dim,record['sha256'])
