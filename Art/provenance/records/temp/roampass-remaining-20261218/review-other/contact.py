import json,subprocess,sys,concurrent.futures
from pathlib import Path
r=Path('/tmp/roampass-remaining-20261218/review-other'); a=Path('Art/places')
inv=json.loads((r/'inventory.json').read_text()); prior=set()
for m in sorted(r.glob('contact-*.json')):
 prior.update(i['id'] for i in json.loads(m.read_text()))
new=[i for i in inv['verified'] if i['id'] not in prior]
start=len(list(r.glob('contact-*.json')))
if not new: print('No new images');sys.exit(0)
# 4 by 4 at 400x225 plus 6-pixel gaps, 1600 total pixel width
sets=[new[i:i+16] for i in range(0,len(new),16)]
def make(q):
 idx,rows=q;out=r/f'contact-{idx:03}.jpg'; cmd=['ffmpeg','-y','-v','error','-filter_complex_threads','1']
 for x in rows:cmd+=['-threads','1','-i',str(a/x['filename'])]
 scale=';'.join(f'[{i}:v]scale=394:222,setsar=1,pad=400:228:3:3:white[v{i}]' for i in range(len(rows)))
 if len(rows)>1: filters=scale+';'+''.join(f'[v{i}]' for i in range(len(rows)))+'xstack=inputs='+str(len(rows))+':layout='+'|'.join(f'{i%4*400}_{i//4*228}' for i in range(len(rows)))+':fill=white'
 else:filters=scale[:-4]
 subprocess.run(cmd+['-filter_complex',filters,'-frames:v','1','-q:v','3',str(out)],check=True,stdout=subprocess.DEVNULL)
 (r/f'contact-{idx:03}.json').write_text(json.dumps(rows,indent=2));return idx
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:
 print('Sheets: ',list(ex.map(make,enumerate(sets,start))))
