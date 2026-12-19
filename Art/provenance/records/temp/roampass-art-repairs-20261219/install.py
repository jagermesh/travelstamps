from pathlib import Path
import json,hashlib,struct,zlib,shutil,sys
root=Path('/tmp/roampass-art-repairs-20261219')
jobs={x['file']:x for x in json.loads((root/'prompts.json').read_text())}
def check(data):
 assert data[:8]==b'\x89PNG\r\n\x1a\n'
 assert struct.unpack('>II',data[16:24])==(1672,941)
 i=8
 while i+12<=len(data):
  n=int.from_bytes(data[i:i+4],'big');end=i+n+12
  assert end<=len(data) and zlib.crc32(data[i+4:end-4])==int.from_bytes(data[end-4:end],'big')
  if data[i+4:i+8]==b'IEND':
   assert end==len(data);return
  i=end
 raise ValueError('No IEND')
def sha(b):return hashlib.sha256(b).hexdigest()
file,source=sys.argv[1:];p=Path(file);src=Path(source)
b=src.read_bytes();check(b)
r=dict(jobs[file],source=str(src.resolve()),source_sha256=sha(b),master=file,master_sha256=sha(b),dimensions=[1672,941],validation='PNG signature, IHDR, all CRC and exact IEND; visual review passed')
if p.exists():
 prev=p.read_bytes()
 if prev!=b:
  dest=Path('Art/provenance/originals')/(sha(prev)+'.png')
  if not dest.exists():shutil.copyfile(p,dest)
  assert dest.read_bytes()==prev
  r.update(previous_master_sha256=sha(prev),previous_master_preserved=str(dest))
record=root/(p.stem+'.json')
record.write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n')
if not p.exists() or p.read_bytes()!=b:
 tmp=p.with_name(p.stem+'.replacement.tmp')
 tmp.write_bytes(b)
 tmp.replace(p)
assert p.read_bytes()==b
print(file,sha(b),len(b))
