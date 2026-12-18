from pathlib import Path
import csv,struct,zlib,json,hashlib,collections
rows=[r for r in csv.DictReader(open('docs/art-priority.csv')) if r['why']=='film location']
D=[Path('/tmp')/d for d in ('roampass-film-full','roampass-film-resume','roampass-film-finish')]
paths=collections.defaultdict(set)
for root in D:
 for p in root.rglob('*.json'):
  try: j=json.load(p.open())
  except Exception:continue
  if isinstance(j,dict) and j.get('sha256'):
   n=Path(j.get('file') or ('wd_'+p.stem.removeprefix('wd_')+'.png')).name
   paths[n].add(j['sha256'])
done=[];bad=[];missing=[]
for r in rows:
 n=r['file_name']; p=Path('Art/places')/n
 if not p.is_file(): missing.append(n);continue
 t=p.read_bytes(); i=8
 try:
  assert t[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',t[16:24])==(1672,941),'signature or dimensions'
  while i<len(t):
   a=struct.unpack('>I',t[i:i+4])[0]; assert zlib.crc32(t[i+4:i+8+a])==int.from_bytes(t[i+8+a:i+12+a], 'big'),'CRC'
   i+=12+a
  assert i==len(t) and t[-8:-4]==b'IEND','EOF'
  assert hashlib.sha256(t).hexdigest() in paths[n],'missing or inconsistent hash'
  done.append(n)
 except Exception as e:bad.append((n,str(e)))
print('valid and matching recorded SHA-256',len(done),'of',len(rows),'invalid',bad,'missing',len(missing))
