from pathlib import Path
import hashlib,json,struct,subprocess,sys
base = Path('/tmp/roampass-film-full/part-1')
rows=[]
for f in sorted(base.glob('wd_Q*.json')):
 try:r=json.loads(f.read_text())
 except json.JSONDecodeError:continue
 if 'sha256' not in r:continue
 p=Path(r['file']);b=p.read_bytes()
 assert b[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',b[16:24])==(1672,941)
 assert r['sha256']==hashlib.sha256(b).hexdigest(),p
 rows.append(r)
seen=base/'reviewed.ids'
reviewed=set(seen.read_text().splitlines()) if seen.exists() else set()
fresh=[r for r in rows if r['id'] not in reviewed][:12]
print('Validated',len(rows),'of 44')
if fresh:
 cols=min(3,len(fresh))
 x,y=330,186
 layout='|'.join(f'{i%cols*x}_{i//cols*y}' for i in range(len(fresh)))
 args=['ffmpeg','-hide_banner','-loglevel','error','-y']
 for r in fresh: args+=['-i',r['file']]
 if len(fresh)>1:
  filters=[f'[{i}:v]scale={x}:{y},setsar=1[v{i}]' for i in range(len(fresh))]
  filters.append(''.join(f'[v{i}]' for i in range(len(fresh)))+f'xstack=inputs={len(fresh)}:layout={layout}:fill=0xEEF2F6[vout]')
  args+=['-filter_complex_threads','1','-filter_complex',';'.join(filters),'-map','[vout]']
 else:args+=['-vf',f'scale={x}:{y}']
 args+=['-frames:v','1','-q:v','2',str(base/'qa.jpg')]
 subprocess.run(args,check=True)
 (base/'qa.ids').write_text('\n'.join(r['id'] for r in fresh)+'\n')
 for i,r in enumerate(fresh,1):print(i,r['id'],r['name'])
