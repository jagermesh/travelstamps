import hashlib,json,os,shutil,struct,subprocess,sys,tempfile
from pathlib import Path
ident=sys.argv[1]
manifest=Path('/tmp/roampass-film-full/part-1')/(ident+'.json')
r=json.loads(manifest.read_text())
s=Path(r['path'])
d=Path('Art/places')/(ident+'.png')
def dim(p):
 b=p.read_bytes()[:24]
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 return struct.unpack('>II',b[16:24])
ow,oh=dim(s)
with tempfile.TemporaryDirectory() as tmp:
 f=s
 if (ow,oh)==(1672,940):
  f=Path(tmp)/'normalized.png'
  subprocess.run(['sips','-z','941','1672',str(s),'--out',str(f)],check=True,capture_output=True)
 assert dim(f)==(1672,941),(s,dim(f))
 if d.exists() and d.read_bytes()!=f.read_bytes():
  raise RuntimeError('different existing file: '+str(d))
 if not d.exists():
  with tempfile.NamedTemporaryFile(dir=d.parent,prefix='.'+d.stem,suffix='.stage',delete=False) as stage:
   stage.write(f.read_bytes())
  os.replace(stage.name,d)
r.update(file=str(d),original_dimensions=[ow,oh],dimensions=list(dim(d)),sha256=hashlib.sha256(d.read_bytes()).hexdigest())
manifest.write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n')
print(d)
