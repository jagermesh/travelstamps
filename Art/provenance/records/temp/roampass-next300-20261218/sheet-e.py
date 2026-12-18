import sys,json,subprocess
from pathlib import Path
r=Path('/tmp/roampass-next300-20261218')
all=[]
for i in (5,11):
 p=r/f'prov-{i:02}'
 for s in sorted(p.glob('Q*-raw.json')):
  q=s.stem.removesuffix('-raw')
  if (p/f'{q}.json').exists() or (p/f'{q}-rejected.json').exists(): continue
  data=json.loads(s.read_text())
  if data.get('source'):all.append((i,q,data['name'],data['source']))
subset=all[:int(sys.argv[1]) if len(sys.argv)>1 else 9]
if not subset:print('No pending');sys.exit()
cmd=['ffmpeg','-hide_banner','-loglevel','error','-y','-filter_complex_threads','1']
for i,q,n,p in subset:cmd+=['-threads','1','-i',p]
chain=';'.join(f'[{j}:v]scale=480:270[s{j}]' for j in range(len(subset)))
if len(subset)>1:chain+=';'+''.join(f'[s{j}]' for j in range(len(subset)))+f'xstack=inputs={len(subset)}:layout='+ '|'.join(f'{(j%3)*480}_{(j//3)*270}' for j in range(len(subset)))+':fill=black[out]'
else:chain+=';[s0]null[out]'
cmd+=['-filter_complex',chain,'-map','[out]','-frames:v','1','-q:v','2',str(r/'sheet-e.jpg')]
subprocess.run(cmd,check=True)
print('\n'.join(f'{j+1} ({j//3+1},{j%3+1}) {i} {q} {n}' for j,(i,q,n,p) in enumerate(subset)))
