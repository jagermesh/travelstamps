from pathlib import Path
import json,hashlib,struct,zlib,subprocess,sys
root=Path('/tmp/roampass-next300-20261218'); dest=Path('Art/places')
def checked(data):
 assert data[:8]==b'\x89PNG\r\n\x1a\n','PNG signature'; size=struct.unpack('>II',data[16:24]); i=8
 while i+12<=len(data):
  n,t=struct.unpack('>I4s',data[i:i+8]); end=i+12+n; assert end<=len(data) and zlib.crc32(data[i+4:end-4])==int.from_bytes(data[end-4:end],'big'),'PNG CRC'
  if t==b'IEND':
   assert end==len(data);return size
  i=end
 raise ValueError('IEND missing')
def rows(batch):return {row.split('\t')[2].split(':')[1]:row.split('\t') for row in (root/f'batch-{batch}.tsv').read_text().splitlines()}
def source_records(batch):
 allowed=rows(batch); records=[]
 for p in sorted((root/f'raw-{batch}').glob('Q*.json')):
  try:r=json.loads(p.read_text())
  except json.JSONDecodeError:continue
  i=r['id'].split(':')[1]; assert i in allowed and r['name']==allowed[i][0] and r['country']==allowed[i][1],i
  records.append((p,r))
 return records
def review(batch):
 rs=[(p,r) for p,r in source_records(batch) if not (dest/f'wd_{r["id"].split(":")[1]}.png').exists()][:8]
 if not rs: print('Nothing pending');return
 links=root/f'qc-b-source-{batch}';links.mkdir(exist_ok=True);ps=[]
 for p,r in rs:
  src=Path(r['source']);sz=checked(src.read_bytes());assert abs(sz[0]-1672)<=1 and abs(sz[1]-941)<=1,(p,sz)
  link=links/(r['id'].split(':')[1]+'.png')
  if link.is_symlink():link.unlink()
  link.symlink_to(src);ps.append(str(link))
 f=root/f'qc-b-{batch}.png'; exe=Path('/tmp/roampass-cities-review-sheet');cmd=[str(exe)] if exe.is_file() else ['swift','/tmp/roampass-cities-review-sheet.swift'];subprocess.run(cmd+[str(f)]+ps,check=True)
 print(f);print('\n'.join(r['id'].split(':')[1]+'\t'+r['name'] for p,r in rs))
def install(batch,ids):
 seen=set()
 for p,r in source_records(batch):
  i=r['id'].split(':')[1]
  if i not in ids:continue
  d=dest/f'wd_{i}.png';assert not d.exists(),d;src=Path(r['source']); data=src.read_bytes();sz=checked(data);sourcehash=hashlib.sha256(data).hexdigest()
  if sz!=(1672,941):
   assert abs(sz[0]-1672)<=1 and abs(sz[1]-941)<=1,sz
   tmp=root/f'prov-{batch}'/f'{i}-normalized.tmp.png';subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True);data=tmp.read_bytes();assert checked(data)==(1672,941);tmp.unlink()
  assert checked(data)==(1672,941)
  with d.open('xb') as f:f.write(data)
  h=hashlib.sha256(data).hexdigest();assert hashlib.sha256(d.read_bytes()).hexdigest()==h
  r.update(source_sha256=sourcehash,source_dimensions=list(sz),master=str(d),master_sha256=h,master_dimensions=[1672,941],png_crc='verified',png_iend='verified',visual_review='accepted',technical_normalization=(sz!=(1672,941)))
  (root/f'prov-{batch}'/(i+'.json')).write_text(json.dumps(r,indent=2,ensure_ascii=False)+'\n');seen.add(i);print('installed',i,r['name'])
 assert seen==set(ids),(ids,seen)
 print('installed total',sum((dest/f'wd_{i}.png').exists() for i in rows(batch)),'/',len(rows(batch)))
def finalize(batch):
 targets=rows(batch);records=[];hashes=set()
 for i,row in targets.items():
  p=root/f'prov-{batch}'/(i+'.json');r=json.loads(p.read_text());d=dest/f'wd_{i}.png';data=d.read_bytes();h=hashlib.sha256(data).hexdigest();assert checked(data)==(1672,941) and h==r['master_sha256'] and h not in hashes and r['id']==row[2] and r['name']==row[0] and r['visual_review']=='accepted';hashes.add(h);assert hashlib.sha256(Path(r['source']).read_bytes()).hexdigest()==r['source_sha256'];records.append(r)
 (root/f'prov-{batch}'/'manifest.json').write_text(json.dumps(records,indent=2,ensure_ascii=False)+'\n');print('DONE',batch,len(records),len(hashes))
if __name__=='__main__':
 action,batch,*ids=sys.argv[1:]
 if action=='review':review(batch)
 elif action=='install':install(batch,ids)
 elif action=='finalize':finalize(batch)
