import json, pathlib, subprocess
p=pathlib.Path('/tmp/roampass-film-resume/p1')
for f in sorted((p/'candidates').glob('*.json')):
 if (p/f'wd_{f.name}').exists(): continue
 x=json.loads(f.read_text()); src=pathlib.Path(x['path'])
 if not src.is_file():continue
 out=p/f'{f.stem}.png'
 if not out.exists():
  subprocess.run(['sips','-Z','510',str(src),'--out',str(out)],check=True,stdout=subprocess.DEVNULL)
 print(f.stem,out)
