from pathlib import Path
import json, hashlib, struct, zlib, subprocess, sys
root=Path('/tmp/roampass-density-20261218/prov-4')
rows=json.loads((root/'prompts.json').read_text())
def valid(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 d=struct.unpack('>II',b[16:24]); at=8
 while at+12<=len(b):
  n=int.from_bytes(b[at:at+4],'big');end=at+12+n
  assert end<=len(b) and zlib.crc32(b[at+4:end-4])==int.from_bytes(b[end-4:end],'big')
  if n==0 and b[at+4:at+8]==b'IEND':assert end==len(b);return d
  at=end
 raise ValueError('No IEND')
if sys.argv[1]=='sheet':
 ids=sys.argv[2:]
 # 2x2 or single-row contact sheet at 600 x 338 pixels per card, all independently visible.
 if not ids:sys.exit(0)
 records=[json.loads((root/('raw-'+f.replace('.png','.json'))).read_text()) for f in ids]
 args=['ffmpeg','-y','-v','error']
 for r in records:args+=['-i',r['source']]
 filters=[]
 for j,r in enumerate(records):filters.append(f'[{j}:v]scale=700:394:force_original_aspect_ratio=decrease,pad=700:394:(ow-iw)/2:(oh-ih)/2:black[v{j}]')
 if len(records)>1:
  layouts='|'.join(f'{(i%2)*700}_{(i//2)*394}' for i in range(len(records)))
  filters.append(''.join(f'[v{i}]' for i in range(len(records)))+f'xstack=inputs={len(records)}:layout={layouts}:fill=white[out]')
 else:filters.append('[v0]null[out]')
 dst=root/('sheet-'+ids[0].replace('.png','')+'.jpg')
 args+=['-filter_complex',';'.join(filters),'-map','[out]','-frames:v','1','-q:v','2',str(dst)]
 subprocess.run(args,check=True,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
 print(dst)
elif sys.argv[1]=='install':
 for f in sys.argv[2:]:
  r=json.loads((root/('raw-'+f.replace('.png','.json'))).read_text());p=Path(r['source']);b=p.read_bytes();d=valid(b)
  r.update(source_sha256=hashlib.sha256(b).hexdigest(),source_dimensions=list(d))
  if d!=(1672,941):
   assert d in [(1672,940),(1672,942),(1671,941),(1673,941)],(f,d)
   tmp=root/('normalized-'+f);subprocess.run(['sips','-z','941','1672',str(p),'--out',str(tmp)],check=True,capture_output=True);b=tmp.read_bytes();assert valid(b)==(1672,941);r['normalization']='Resize to 1672×941 for master format'
  q=Path('Art/generic')/f
  with q.open('xb') as fh:fh.write(b)
  r.update(master=str(q),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=[1672,941],status='installed',visual_review='passed',png_crc='all chunks and IEND validated')
  assert hashlib.sha256(q.read_bytes()).hexdigest()==r['master_sha256']
  (root/f.replace('.png','.json')).write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n');print('installed',q)
elif sys.argv[1]=='final':
 records=[]
 for row in rows:
  f=row['file'];r=json.loads((root/f.replace('.png','.json')).read_text());assert r['file']==f and r['prompt']==row['prompt'];assert valid(Path(r['master']).read_bytes())==(1672,941);assert hashlib.sha256(Path(r['master']).read_bytes()).hexdigest()==r['master_sha256'];assert hashlib.sha256(Path(r['source']).read_bytes()).hexdigest()==r['source_sha256'];records.append(r)
 assert len(set(r['master_sha256'] for r in records))==len(records)
 assert len(set(r['source_sha256'] for r in records))==len(records)
 (root/'manifest.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n');print('verified',len(records))
