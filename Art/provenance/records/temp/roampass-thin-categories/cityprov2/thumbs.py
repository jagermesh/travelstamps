import json, pathlib, subprocess
b=pathlib.Path('/tmp/roampass-thin-categories/cityprov2')
(b/'thumbs').mkdir(exist_ok=True)
for m in (b/'candidates').glob('*.json'):
 c=json.loads(m.read_text()); t=b/'thumbs'/f'{m.stem}.png'
 if c.get('path') and not t.exists():
  subprocess.run(['sips','-Z','450',c['path'],'--out',str(t)],capture_output=True)
print('Pending:',*[p.stem for p in sorted((b/'thumbs').glob('*.png')) if not (b/'installed'/f'{p.stem}.json').exists()])
