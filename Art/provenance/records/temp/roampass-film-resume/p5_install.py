from pathlib import Path
import json, tempfile, shutil, hashlib, struct, subprocess, sys
def dims(p):
 d=p.read_bytes()[:24]
 assert d[:8]==b'\x89PNG\r\n\x1a\n'
 return struct.unpack('>II',d[16:24])
for id in sys.argv[1:]:
 m=Path('/tmp/roampass-film-resume/p5')/f'{id}.json'
 r=json.loads(m.read_text())
 src=Path(r['path'])
 dst=Path('Art/places')/f'wd_{id}.png'
 size=dims(src)
 with tempfile.TemporaryDirectory() as td:
  working=src
  if size==(1672,940):
   working=Path(td)/'normalized.png'
   subprocess.run(['sips','-z','941','1672',str(src),'--out',str(working)],check=True,capture_output=True)
  assert dims(working)==(1672,941),(src,size)
  if dst.exists(): assert dst.read_bytes()==working.read_bytes(),dst
  else: shutil.copyfile(working,dst)
 r.update(file=str(dst),sha256=hashlib.sha256(dst.read_bytes()).hexdigest(),dimensions=list(dims(dst)),source_dimensions=list(size))
 if id=='Q334263': r['mode']='previously generated candidate recovered'
 m.write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n')
 print(dst, size)
