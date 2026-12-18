from pathlib import Path
import json,sys,os,subprocess
root=Path('/tmp/roampass-top300-20261218')
num=sys.argv[1]; p=root/f'prov-{num}'
rows=json.loads((p/'prompts.json').read_text())
ids=[r['id'] for r in rows if (p/(r['id']+'.candidate.json')).exists() and not (p/(r['id']+'.json')).exists()]
limit=int(sys.argv[2]) if len(sys.argv)>2 else 9
ids=ids[:limit]
stage=root/f'review-e{num}';stage.mkdir(exist_ok=True)
paths=[]
for i in ids:
 r=json.loads((p/(i+'.candidate.json')).read_text());src=Path(r['source']); dest=stage/(i+'.png')
 if dest.exists() or dest.is_symlink(): dest.unlink()
 dest.symlink_to(src);paths.append(str(dest))
if paths:
 out=stage/'sheet.png'; subprocess.run(['/tmp/roampass-cities-review-sheet',str(out),*paths],check=True)
 print(out);print('IDs',*ids)
else:print('none pending')
