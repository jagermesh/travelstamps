import json,re,subprocess
from pathlib import Path
w=Path('/tmp/roampass-singleton-art/uka')
for p in sorted((w/'candidates').glob('*.json')):
 d=json.loads(p.read_text())
 s=re.search(r' as (/[^\n]*?\.png) by default',d['hint'])
 if not s: print('NO MATCH',p);continue
 d['path']=s.group(1);p.write_text(json.dumps(d))
 t=w/(p.stem+'-thumb.png')
 if t.exists(): continue
 subprocess.run(['sips','-Z','600',d['path'],'--out',str(t)],check=True,capture_output=True)
 print(t)
