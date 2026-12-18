from pathlib import Path
import hashlib,struct,zlib,json,sys
r=Path('/tmp/roampass-remaining-20261218'); a=Path('Art/places'); rows=[]
for f in ['all-other.tsv']:
 for row in (r/f).read_text().splitlines():
  name,country,id,category=row.split('\t'); rows.append(dict(name=name,country=country,id=id,group=category,filename=id.replace(':','_')+'.png'))
assert len(rows)==262 and len({x['id'] for x in rows})==262
errors=[]; missing=[]; hashes={x['hash']:x['id'] for x in json.loads((r/'review/inventory.json').read_text())['verified']}; verified=[]
for row in rows:
 p=a/row['filename']
 if not p.is_file():missing.append(row);continue
 b=p.read_bytes()
 try:
  assert b[:8]==b'\x89PNG\r\n\x1a\n'; at=8; count=0; ended=False
  while at<len(b):
   assert at+12<=len(b); size=int.from_bytes(b[at:at+4],'big'); end=at+12+size; assert end<=len(b); typ=b[at+4:at+8]; data=b[at+8:at+8+size]; assert zlib.crc32(typ+data)==int.from_bytes(b[end-4:end],'big'); at=end; count+=1
   if count==1: assert typ==b'IHDR' and size==13 and struct.unpack('>II',data[:8])==(1672,941)
   if typ==b'IEND': assert size==0 and at==len(b);ended=True;break
  assert ended
  h=hashlib.sha256(b).hexdigest(); assert h not in hashes, f'duplicate with {hashes.get(h)}';hashes[h]=row['id'];row['hash']=h;verified.append(row)
 except Exception as e: errors.append({'id':row['id'],'error':str(e)})
(r/'review-other/inventory.json').write_text(json.dumps({'verified':verified,'missing':missing,'errors':errors},indent=2))
print('Verified',len(verified),'missing',len(missing),'errors',errors)
