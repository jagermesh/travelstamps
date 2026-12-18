import json,sys,subprocess
from pathlib import Path
d=Path('/tmp/roampass-singleton-art/ukc')
out=d/'review'
out.mkdir(parents=True,exist_ok=True)
for p in (d/'candidates').glob('*.json'):
 if (d/p.name).exists():continue
 x=json.loads(p.read_text())
 f=out/(p.stem+'.png')
 if not f.exists():
  subprocess.run(['sips','-Z','570',x['path'],'--out',str(f)],check=True,capture_output=True)
 print(p.stem,str(f))
