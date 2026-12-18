from pathlib import Path
from collections import Counter
import json,re,struct,zlib,hashlib,subprocess
root=Path('/tmp/roampass-park-museum-20261218'); generic=Path('Art/generic')
rows=[line.split('\t') for line in (root/'all-generic.tsv').read_text().splitlines()]; named='Art/places/wd_Q1134188.png'; paths=[str(generic/x[0]) for x in rows]+[named]; assert len(rows)==49
manifest_files={'statepark.tsv':'prov-statepark','nationalpark-1.tsv':'prov-national1','nationalpark-2.tsv':'prov-national2','museum.tsv':'prov-museum'}
def digest(p): return hashlib.sha256(Path(p).read_bytes()).hexdigest()
seen=[];sources=[]
for f,d in manifest_files.items():
 entries=json.loads((root/d/'manifest.json').read_text()); expected={a[0]:a for a in [l.split('\t') for l in (root/f).read_text().splitlines()]};
 if d=='prov-museum': expected['wd_Q1134188.png']=None
 assert len(entries)==len(expected),d
 assert {x['file'] for x in entries}==set(expected),(d, set(expected)^{x['file'] for x in entries})
 for a in entries:
  key=a['file']; row=expected[key]; actual=named if row is None else 'Art/generic/'+key
  assert a['master']==actual and a['prompt'].strip() and a['status'] in {'installed','generated'},(d,key)
  if row is not None:
   assert (a.get('category',a.get('biome')),a['climate'],a['typology'],a['scene'])==tuple(row[1:]),key
  else:
   assert a['id']=='wd:Q1134188' and a['name']=='Corning Museum of Glass' and a['official_sources'] and '120(a)' in a['rights_context']
  assert digest(a['source'])==a['source_sha256'] and digest(actual)==a['master_sha256'],key
  assert tuple(a['master_dimensions'])==(1672,941)
  seen.append(a['master_sha256']);sources.append(a['source_sha256'])
assert len(seen)==len(set(seen))==len(sources)==len(set(sources))==50
for f in paths:
 b=Path(f).read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n';i=8; n_chunks=0; dim=None
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big');end=i+n+12;ty=b[i+4:i+8]; assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big'),f
  if ty==b'IHDR': dim=struct.unpack('>II',b[i+8:i+16])
  n_chunks+=1;i=end
  if ty==b'IEND': assert n==0 and i==len(b);break
 assert dim==(1672,941) and ty==b'IEND',f
r=json.loads((generic/'generic.json').read_text()); c=Counter((x['biome'],x['climate']) for x in r); cats=sorted({x['biome'] for x in r});cl=['polar','boreal','temperate','subtropical','tropical']
assert len(r)==len({x['file'] for x in r})==651 and {x['file'] for x in r}=={x.name for x in generic.glob('*.png')}
assert all(set(x)=={'biome','climate','file'} and re.fullmatch(rf"{x['biome']}_{x['climate']}_\d{{2}}\.png",x['file']) for x in r)
assert len(cats)==64 and len(c)==208
for f,k,t,_,_ in rows: assert {'biome':k,'climate':t,'file':f} in r
s=Path('docs/art-style.md').read_text(); assert '651 distinct variants in 208 art-category/climate groups (64 art categories)' in s
for k in cats: assert '| '+k+' | '+' | '.join(str(c[k,climate]) if c[k,climate] else '–' for climate in cl)+' |' in s,k
assert '| **Total** | '+' | '.join('**'+str(sum(c[k,climate] for k in cats))+'**' for climate in cl) + ' |' in s
assert not re.search(r'^- \[ \]',Path('support/cities-art-missing.md').read_text(),re.M)
print('AUDIT PASS: 50 targets exact manifest prompts, source/master hashes, PNG dimensions+CRC+IEND; all distinct; registry exact 651/64/208; docs table exact; checklist zero.',flush=True)
for j,start in enumerate(range(0,len(paths),6)):
 group=paths[start:start+6];print(j,*(Path(f).name for f in group),flush=True); n=len(group)
 if n==1: continue
 args=['ffmpeg','-y','-v','error'];
 for f in group:args+=['-i',f]
 filt=';'.join(f'[{i}:v]scale=500:281:flags=lanczos[a{i}]' for i in range(n))+';'+''.join(f'[a{i}]' for i in range(n))+f'xstack=inputs={n}:layout='+'|'.join(f'{i%2*500}_{i//2*281}' for i in range(n))+':fill=black'
 args+=['-filter_complex',filt,'-frames:v','1','-q:v','2',f'/tmp/roampass-pm-review-{j}.jpg'];subprocess.run(args,check=True)
