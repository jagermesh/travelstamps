from pathlib import Path
import sys, json, hashlib, struct, zlib, subprocess
root=Path('/tmp/roampass-top300-20261218')
mode,batch,*ids=sys.argv[1:]; prov=root/f'prov-{batch}'; pending=prov/'pending'
rows={r[2].split(':')[1]:r for r in (s.split('\t') for s in (root/f'batch-{batch}.tsv').read_text().splitlines())}
def read_png(p):
 b=p.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n'; i=8; end=False; dims=None
 while i+12<=len(b):
  n,t=struct.unpack_from('>I4s',b,i); j=i+n+12; assert j<=len(b); assert zlib.crc32(b[i+4:j-4])&0xffffffff==struct.unpack_from('>I',b,j-4)[0]
  if t==b'IHDR': dims=struct.unpack_from('>II',b,i+8)
  i=j
  if t==b'IEND':end=True;break
 assert end and i==len(b) and dims; return b,dims
def record(i):
 d=json.loads((pending/f'{i}.json').read_text());assert d['id']==f'wd:{i}' and d['name']==rows[i][0]; p=Path(d['source']);assert p.exists();return d,p
if mode=='sheet':
 ids=ids or [p.stem for p in sorted(pending.glob('Q*.json')) if not (prov/f'{p.stem}.json').exists()][:6]
 if not ids: print('NO PENDING');sys.exit(0)
 cmd=['ffmpeg','-y','-v','error','-filter_complex_threads','1'];
 for i in ids:
  d,p=record(i);print(i,d['name'],read_png(p)[1]);cmd+=['-threads','1','-i',str(p)]
 scale=';'.join(f'[{i}:v]scale=600:337,setsar=1[v{i}]' for i in range(len(ids))); ins=''.join(f'[v{i}]' for i in range(len(ids))); layout='|'.join(f'{i%2*600}_{i//2*337}' for i in range(len(ids))); out=prov/f'review-{ids[0]}-{ids[-1]}.jpg'
 if len(ids)==1:subprocess.run(cmd+['-vf','scale=1100:-1','-frames:v','1','-q:v','2',str(out)],check=True)
 else:subprocess.run(cmd+['-filter_complex',scale+';'+ins+f'xstack=inputs={len(ids)}:layout={layout}:fill=black','-frames:v','1','-q:v','2',str(out)],check=True)
 print(out)
elif mode=='install':
 for i in ids:
  d,p=record(i);b,dim=read_png(p);t=Path('Art/places')/f'wd_{i}.png';assert not t.exists() and not any(t.parent.glob(f'wd_{i}_*.png'))
  d.update(source_sha256=hashlib.sha256(b).hexdigest(),source_dimensions=list(dim),master=str(t),visual_review='accepted, historical/geographic plausibility and brand-free composition',crc_iend=True)
  if dim!=(1672,941):
   assert dim in ((1672,940),(1672,942)),dim
   tmp=prov/f'normalized-{i}.png';subprocess.run(['sips','-z','941','1672',str(p),'--out',str(tmp)],check=True,capture_output=True);b,dim=read_png(tmp);d['normalization']='Technical one-pixel vertical size normalization; original preserved'
  assert dim==(1672,941)
  with t.open('xb') as f:f.write(b)
  d.update(master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=list(dim));(prov/f'{i}.json').write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n');print('INSTALLED',i,d['name'])
elif mode=='finish':
 out=[]
 for i in rows:
  d=json.loads((prov/f'{i}.json').read_text()); b,dim=read_png(Path('Art/places')/f'wd_{i}.png');assert dim==(1672,941) and d['master_sha256']==hashlib.sha256(b).hexdigest() and d['id']==f'wd:{i}';out.append(d)
 assert len({d['master_sha256'] for d in out})==len(out);(prov/'manifest.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n');print('DONE',batch,len(out))
