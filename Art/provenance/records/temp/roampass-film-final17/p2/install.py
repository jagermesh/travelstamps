from pathlib import Path
import csv, hashlib, json, shutil, struct, subprocess, sys, tempfile
base=Path('/tmp/roampass-film-final17/p2')
allowed={r['file_name'] for r in csv.DictReader(base.parent.joinpath('2.csv').open())}
for j in sys.argv[1:]:
 path=Path(j)
 r=json.loads(path.read_text())
 id=path.stem.removeprefix('wd_')
 name=f'wd_{id}.png'
 assert name in allowed
 src=Path(r['path'])
 out=Path('Art/places')/name
 def pngdims(data):
  assert data[:8]==bytes.fromhex('89504E470D0A1A0A')
  return struct.unpack('>II',data[16:24])
 if out.exists():
  print('existing',out)
  continue
 raw=src.read_bytes()
 dims=pngdims(raw)
 with tempfile.TemporaryDirectory(dir=base) as d:
  tmp=Path(d)/name
  if dims==(1672,941): shutil.copyfile(src,tmp)
  else: subprocess.run(['sips','--resampleHeightWidth','941','1672',str(src),'--out',str(tmp)], check=True)
  cooked=tmp.read_bytes()
  assert pngdims(cooked)==(1672,941)
  try:
   with out.open('xb') as f: f.write(cooked)
  except FileExistsError:
   print('existing',out)
   continue
 r.update(id='wd:'+id,file=str(out),size=[1672,941],original_size=dims,sha256=hashlib.sha256(cooked).hexdigest())
 (base/(id+'.json')).write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n')
 print('installed',out)
