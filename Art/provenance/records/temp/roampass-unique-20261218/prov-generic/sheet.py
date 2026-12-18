from pathlib import Path
import json,subprocess,sys
r=Path('/tmp/roampass-unique-20261218/prov-generic'); rows=[]
for p in sorted(r.glob('raw-*.png.json')):
 obj=json.loads(p.read_text()); n=obj['filename'];
 if (r/(n+'.json')).exists() or not obj.get('source'):continue
 rows.append(obj)
if not rows:print('No unreviewed sources');exit(0)
rows=rows[:8];out=r/('sheet-'+sys.argv[1]+'.png');subprocess.run([str(r/'qc-sheet'),str(out)]+[x['filename']+'\t'+x['source'] for x in rows],check=True);print('\n'.join(x['filename'] for x in rows));print(out)
