import sys,json,struct,zlib,hashlib,subprocess,tempfile,shutil
from pathlib import Path
p=Path(__file__).parent
cwd=Path.cwd()
def verified(path):
 b=path.read_bytes()
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 i=8
 while i+12<=len(b):
  size=int.from_bytes(b[i:i+4],'big')
  end=i+12+size
  assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big')
  if b[i+4:i+8]==b'IEND':
   assert size==0 and end==len(b)
   return b, struct.unpack('>II',b[16:24])
  i=end
 raise ValueError("IEND absent")
for f in sorted((p/'candidates').glob('*.json')):
 if len(sys.argv)>2 and f.stem not in sys.argv[2:]:continue
 out=p/f.name
 if out.exists():continue
 a=json.loads(f.read_text())
 if not a.get("path") or not Path(a["path"]).is_file():continue
 src=Path(a["path"])
 b,dims=verified(src)
 if sys.argv[1]=='thumb':
  t=(p/'preview');t.mkdir(exist_ok=True)
  dst=t/(f.stem+'.png')
  if not dst.exists(): subprocess.run(['sips','-Z','500',str(src),'--out',str(dst)],check=True,capture_output=True)
  print(f.stem,dims)
 else:
  target=cwd/'Art/generic-drafts'/(f.stem+'.png')
  assert not target.exists(),target
  if dims != (1672,941):
   assert abs(dims[0]-1672)<2 and abs(dims[1]-941)<2,dims
   with tempfile.TemporaryDirectory() as d:
    new=Path(d)/'resized.png';subprocess.run(['sips','-z','941','1672',str(src),'--out',str(new)],check=True,capture_output=True)
    b,dims=verified(new)
  assert dims==(1672,941)
  with target.open('xb') as o:o.write(b)
  a.update(file=str(target.relative_to(cwd)), dimensions=list(dims), sha256=hashlib.sha256(b).hexdigest())
  out.write_text(json.dumps(a,ensure_ascii=False,indent=2)+'\n')
  print(target)
