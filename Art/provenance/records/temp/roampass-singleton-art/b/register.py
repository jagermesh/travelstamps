import sys,json,subprocess
from pathlib import Path
d=Path('/tmp/roampass-singleton-art/b')
(d/'candidates').mkdir(exist_ok=True)
prompts=json.loads((d/'source-prompts.json').read_text())
for i in range(1,len(sys.argv),2):
 q,x=sys.argv[i:i+2];p=(Path('generated_images')/f'exec-{x}.png').resolve()
 assert p.is_file(),p
 (d/'candidates'/f'{q}.json').write_text(json.dumps({'id':q,'path':str(p),'prompt':prompts['base']+prompts[q]},ensure_ascii=False))
 subprocess.run(['sips','-Z','520',str(p),'--out',str(d/'review'/f'{q}.png')],check=True,capture_output=True)
