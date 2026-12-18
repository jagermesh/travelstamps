import hashlib,json,struct,subprocess,sys,tempfile
from pathlib import Path
from shutil import copy2
base=Path('/tmp/roampass-film-resume/p3')
for id in sys.argv[2:]:
 q=id if id.startswith('wd_') else 'wd_'+id
 c=base/'candidates'/f'{q}.json'
 e=json.loads(c.read_text())
 src=Path(e['path'])
 if sys.argv[1]=='preview':
  subprocess.run(['sips','-Z','480',str(src),'--out',str(c.with_name(q+'-preview.png'))],check=True,capture_output=True)
 else:
  dest=Path('Art/places')/f'{q}.png'
  orig=src.read_bytes()
  assert orig[:8]==b'\x89PNG\r\n\x1a\n'
  dims=struct.unpack('>II',orig[16:24])
  if dest.exists():
   raise RuntimeError(f'exists {dest}')
  with tempfile.TemporaryDirectory() as d:
   tmp=Path(d)/dest.name
   if dims==(1672,941):
    copy2(src,tmp)
   elif dims==(1672,940):
    subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True)
   else:
    raise ValueError(dims)
   data=tmp.read_bytes()
   assert struct.unpack('>II',data[16:24])==(1672,941)
   with dest.open('xb') as f:
    f.write(data)
  e.update(id=q,file=str(dest),source_dimensions=list(dims),size=[1672,941],sha256=hashlib.sha256(data).hexdigest())
  (base/f'{q}.json').write_text(json.dumps(e,ensure_ascii=False,indent=2)+'\n')
  print('Installed',q,dims)
