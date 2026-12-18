import hashlib, json, struct, subprocess, sys, tempfile, zlib
from pathlib import Path
root=Path('/tmp/roampass-singleton-art/ukc')
def dims(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 return struct.unpack('>II',b[16:24])
for id in sys.argv[1:]:
 row=json.loads((root/'candidates'/f'{id}.json').read_text())
 src=Path(row['path'])
 b=src.read_bytes(); orig=dims(b)
 dst=Path(f'Art/places/wd_{id}.png')
 if orig != (1672,941):
  assert max(abs(orig[0]-1672), abs(orig[1]-941)) <= 2, orig
  with tempfile.TemporaryDirectory() as d:
   p=Path(d)/'normal.png'; subprocess.run(['sips','-z','941','1672',str(src),'--out',str(p)],check=True,capture_output=True); b=p.read_bytes()
 assert dims(b)==(1672,941)
 i=8
 while True:
  n=int.from_bytes(b[i:i+4],'big'); end=i+12+n
  assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big')
  if b[i+4:i+8]==b'IEND':
   assert end==len(b); break
  i=end
 try:
  with dst.open('xb') as f: f.write(b)
 except FileExistsError:
  assert dst.read_bytes()==b,dst
 row.update(file=str(dst),size=[1672,941],original_size=list(orig),sha256=hashlib.sha256(b).hexdigest())
 (root/f'{id}.json').write_text(json.dumps(row,ensure_ascii=False,indent=2)+'\n')
 print(dst,row['sha256'])
