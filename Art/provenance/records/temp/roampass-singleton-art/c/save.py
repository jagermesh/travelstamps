import sys,json,hashlib,struct,subprocess,zlib
from pathlib import Path
d=Path('/tmp/roampass-singleton-art/c')
for q in sys.argv[1:]:
 m=json.loads((d/'candidates'/f'{q}.json').read_text()); p=Path(m['path']); a=p.read_bytes()
 wh=struct.unpack('>II',a[16:24]); m['source_dimensions']=wh
 if wh!=(1672,941):
  assert abs(wh[0]-1672)<3 and abs(wh[1]-941)<3,wh
  p=d/f'{q}.png';subprocess.run(['sips','-z','941','1672',m['path'],'--out',str(p)],capture_output=True,check=True);a=p.read_bytes()
 assert a[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',a[16:24])==(1672,941)
 i=8
 while i+12<=len(a):
  n=int.from_bytes(a[i:i+4],'big'); e=i+12+n
  assert e<=len(a) and zlib.crc32(a[i+4:e-4])==int.from_bytes(a[e-4:e],'big')
  if a[i+4:i+8]==b'IEND':
   assert n==0 and e==len(a);break
  i=e
 else:raise ValueError('missing IEND')
 o=Path('Art/places',f'wd_{q}.png')
 with o.open('xb') as f:f.write(a)
 m.update(output=str(o),sha256=hashlib.sha256(a).hexdigest(),dimensions=[1672,941]); (d/f'{q}.json').write_text(json.dumps(m,ensure_ascii=False,indent=2)+'\n')
 print(o)
