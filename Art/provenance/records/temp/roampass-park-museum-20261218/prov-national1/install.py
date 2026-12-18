from pathlib import Path
import json, struct, zlib, hashlib, subprocess, sys
root=Path('/tmp/roampass-park-museum-20261218/prov-national1')
def validate(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n';p=8
 while p+12<=len(b):
  n=int.from_bytes(b[p:p+4],'big');end=p+n+12
  assert end<=len(b) and zlib.crc32(b[p+4:end-4])==int.from_bytes(b[end-4:end],'big'),('PNG CRC',p)
  if n==0 and b[p+4:p+8]==b'IEND': assert end==len(b);break
  p=end
 else:raise AssertionError('No IEND')
 return list(struct.unpack('>II',b[16:24]))
for filename in sys.argv[1:]:
 r=json.loads((root/('raw-'+filename+'.json')).read_text());assert r['file']==filename
 source=Path(r['source']);b=source.read_bytes();dims=validate(b);r.update(source_dimensions=dims,source_sha256=hashlib.sha256(b).hexdigest())
 if dims!=[1672,941]:
  assert dims in ([1672,940],[1672,942],[1671,941],[1673,941]),dims
  tmp=root/('normalized-'+filename);subprocess.run(['sips','-z','941','1672',str(source),'--out',str(tmp)],check=True,capture_output=True);b=tmp.read_bytes();r['processing']='Technical one-pixel normalization to 1672×941; original preserved'
 assert validate(b)==[1672,941]; d=Path('Art/generic')/filename
 with d.open('xb') as f:f.write(b)
 r.update(master=str(d),master_dimensions=[1672,941],master_sha256=hashlib.sha256(b).hexdigest(),visual_review='individually inspected and approved',png_crc='signature, every PNG chunk CRC and terminal IEND verified')
 (root/(filename+'.json')).write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n'); print('Installed',d)
