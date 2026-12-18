from pathlib import Path
import json, hashlib, struct, zlib, subprocess, sys
root=Path('/tmp/roampass-top300-20261218')
def checked(data):
 if data[:8]!=b'\x89PNG\r\n\x1a\n':raise RuntimeError('Not PNG')
 size=struct.unpack('>II',data[16:24])
 i=8
 while i+12<=len(data):
  n=int.from_bytes(data[i:i+4],'big'); end=i+12+n
  assert end<=len(data) and zlib.crc32(data[i+4:end-4])==int.from_bytes(data[end-4:end],'big'), 'PNG CRC'
  if n==0 and data[i+4:i+8]==b'IEND':
   assert end==len(data),'Extra trailing bytes';return size
  i=end
 raise RuntimeError('No IEND')
def rows(batch):
 return {line.split('\t')[2].split(':')[1]:line.split('\t') for line in (root/f'batch-{batch}.tsv').read_text().splitlines()}
def records(batch):
 allowed=rows(batch)
 records=[]
 for p in sorted((root/f'prov-{batch}').glob('Q*.json')):
  r=json.loads(p.read_text());i=r['id'].split(':')[1]
  assert i in allowed and r['name']==allowed[i][0] and r['country']==allowed[i][1],(i,'metadata mismatch')
  records.append((p,r))
 return records
def review(batch):
 r=[(p,d) for p,d in records(batch) if not d.get('visual_review')]
 links=root/f'qc-b-source-{batch}'; links.mkdir(exist_ok=True)
 for x in range(0,len(r),6):
  group=r[x:x+6]; ps=[]
  for p,d in group:
   src=Path(d['source']); data=src.read_bytes(); size=checked(data)
   assert size in [(1672,941),(1672,940),(1672,942)],(p,size)
   link=links/(d['id'].split(':')[1]+'.png')
   if link.exists() or link.is_symlink():link.unlink()
   link.symlink_to(src);ps.append(str(link))
  f=root/f'qc-b-{batch}-{x//6}.png'
  exe=Path('/tmp/roampass-cities-review-sheet')
  cmd=[str(exe)] if exe.is_file() else ['swift','/tmp/roampass-cities-review-sheet.swift']
  subprocess.run(cmd+[str(f)]+ps,check=True)
  print(f, ' '.join(d['id'].split(':')[1] for p,d in group),flush=True)
def install(batch,ids):
 allowed=rows(batch); seen={}
 for p,r in records(batch):
  i=r['id'].split(':')[1]
  if i not in ids:continue
  if r.get('visual_review'):raise RuntimeError('already installed '+i)
  src=Path(r['source']);data=src.read_bytes(); sz=checked(data);sourcehash=hashlib.sha256(data).hexdigest(); d=Path('Art/places')/f'wd_{i}.png';assert not d.exists(),d
  if sz!=(1672,941):
   assert sz in [(1672,940),(1672,942)],sz
   tmp=root/f'prov-{batch}'/f'{i}-normalized.tmp.png'
   subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE); data=tmp.read_bytes(); assert checked(data)==(1672,941);tmp.unlink()
  assert checked(data)==(1672,941)
  with d.open('xb') as f:f.write(data)
  assert hashlib.sha256(d.read_bytes()).hexdigest()==hashlib.sha256(data).hexdigest()
  r.update(source_sha256=sourcehash,source_dimensions=list(sz),master=str(d),master_sha256=hashlib.sha256(data).hexdigest(),master_dimensions=[1672,941],png_crc='verified',png_iend='verified',visual_review='accepted',technical_normalization=(sz!=(1672,941)))
  p.write_text(json.dumps(r,indent=2,ensure_ascii=False));seen[i]=r;print(i,'verified and installed')
 assert set(ids)==set(seen),(ids,seen)
def finalize(batch):
 rs=records(batch); q=rows(batch)
 assert set(x['id'].split(':')[1] for p,x in rs)==set(q),(len(rs),len(q))
 hashes=set();manifest=[]
 for p,r in rs:
  i=r['id'].split(':')[1];assert r.get('visual_review')=='accepted';data=Path(r['master']).read_bytes();assert checked(data)==(1672,941); h=hashlib.sha256(data).hexdigest();assert h==r['master_sha256'] and h not in hashes,(i,h);hashes.add(h);assert hashlib.sha256(Path(r['source']).read_bytes()).hexdigest()==r['source_sha256']
  manifest.append(r)
 (root/f'prov-{batch}'/'manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False));print('DONE',batch,len(rs),len(hashes))
if __name__=='__main__':
 cmd,batch,*args=sys.argv[1:]
 if cmd=='review':review(batch)
 elif cmd=='install':install(batch,args)
 elif cmd=='finalize':finalize(batch)
