import hashlib,json,subprocess,sys,struct,zlib
from pathlib import Path
base=Path('/tmp/roampass-city-us-ca/us')
def validate(p):
 b=p.read_bytes(); assert b.startswith(b'\x89PNG\r\n\x1a\n'); wh=struct.unpack('>II',b[16:24]); i=8
 while i<len(b):
  n=struct.unpack('>I',b[i:i+4])[0]; chunk=b[i+4:i+8+n]
  assert (zlib.crc32(chunk)&0xffffffff)==struct.unpack('>I',b[i+8+n:i+12+n])[0]
  i+=n+12
  if chunk[:4]==b'IEND':break
 assert i==len(b) and chunk[:4]==b'IEND'
 return wh,b
for s in sorted((base/'candidates').glob('*.json')):
 d=json.loads(s.read_text()); q=d['id']; p=Path(d['path']); target=Path('Art/places')/f'wd_{q}.png'
 if target.exists():continue
 wh,b=validate(p)
 if not sys.argv[1:]:
  t=base/'review'/f'{q}.png'
  if not t.exists():
   subprocess.run(['sips','-Z','530',str(p),'--out',str(t)],check=True,stdout=subprocess.DEVNULL)
  print(q,wh,t)
 if q in sys.argv[1:]:
  if wh!=(1672,941):
   t=base/'review'/f'{q}-exact.png'
   subprocess.run(['sips','-z','941','1672',str(p),'--out',str(t)],check=True,stdout=subprocess.DEVNULL)
   wh,b=validate(t);assert wh==(1672,941)
  with target.open('xb') as f:f.write(b)
  d.update(file=str(target),size=wh,sha256=hashlib.sha256(b).hexdigest())
  (base/f'{q}.json').write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n')
  print('SAVED',q)
