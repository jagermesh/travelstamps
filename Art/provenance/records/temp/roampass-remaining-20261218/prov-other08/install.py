import sys,struct,zlib,hashlib,shutil,json,subprocess
from pathlib import Path
root=Path('/tmp/roampass-remaining-20261218/prov-other08')
def inspect(p):
 b=p.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n'; dims=struct.unpack('>II',b[16:24]); i=8
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big'); e=i+12+n; assert e<=len(b) and zlib.crc32(b[i+4:e-4])==int.from_bytes(b[e-4:e],'big'),p
  if b[i+4:i+8]==b'IEND': assert e==len(b) and n==0,p; return dims,hashlib.sha256(b).hexdigest()
  i=e
 raise ValueError('No IEND')
for arg in sys.argv[1:]:
 q,fn=arg.split('=',1); src=Path('generated_images')/fn; dst=Path('Art/places')/('wd_'+q+'.png'); assert not dst.exists(),dst
 dims,sha=inspect(src); temp=root/(q+'.tmp.png')
 if dims!=(1672,941):
  assert abs(dims[0]-1672)<=4 and abs(dims[1]-941)<=4,dims
  subprocess.run(['sips','-z','941','1672',str(src),'--out',str(temp)],check=True,capture_output=True)
 else: shutil.copyfile(src,temp)
 dd,sh=inspect(temp); assert dd==(1672,941)
 with dst.open('xb') as f:f.write(temp.read_bytes())
 temp.unlink()
 (root/(q+'.json')).write_text(json.dumps({'qid':q,'source':str(src.resolve()),'source_sha256':sha,'source_dimensions':dims,'master':str(dst),'master_sha256':sh,'master_dimensions':dd,'visual_review':'passed'},indent=2))
 print(q,dims,sh[:12])
