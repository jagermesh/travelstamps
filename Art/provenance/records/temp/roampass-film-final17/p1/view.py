import json,subprocess,sys
from pathlib import Path
b=Path('/tmp/roampass-film-final17/p1')
for id in sys.argv[1:]:
 item=json.loads((b/'candidates'/f'{id}.json').read_text())
 p=item['path'].rsplit(' as ',1)[-1]
 print(id,p)
 subprocess.run(['sips','-Z','580',p,'--out',str(b/f'preview-{id}.png')],check=True)
