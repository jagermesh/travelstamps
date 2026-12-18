import json,subprocess,sys
from pathlib import Path
root=Path('/tmp/roampass-national-parks-20261217/prov-cities2')
qids=sys.argv[1:]; assert len(qids)>1
cmd=['ffmpeg','-y','-v','error','-filter_complex_threads','1']
for q in qids:
 info=json.loads((root/(q+'.json')).read_text()); print(q,info['name']); cmd+=['-threads','1','-i',info['source']]
scales=';'.join(f'[{k}:v]scale=550:309,setsar=1[v{k}]' for k in range(len(qids)))
inputs=''.join(f'[v{k}]' for k in range(len(qids)))
layout='|'.join(f'{k%2*550}_{k//2*309}' for k in range(len(qids)))
filter_complex=scales+';'+inputs+f'xstack=inputs={len(qids)}:layout={layout}:fill=black'
out=root/('review-'+qids[0]+'.jpg')
subprocess.run(cmd+['-filter_complex',filter_complex,'-frames:v','1','-q:v','2',str(out)],check=True)
print(out)
