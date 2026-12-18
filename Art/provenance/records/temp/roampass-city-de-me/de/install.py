import sys, json, hashlib, struct, zlib, subprocess, shutil
from pathlib import Path
from tempfile import TemporaryDirectory
work=Path('/tmp/roampass-city-de-me/de')
def verify(raw):
 assert raw[:8]==b'\x89PNG\r\n\x1a\n'
 i=8
 while i+12<=len(raw):
  n=int.from_bytes(raw[i:i+4],'big'); end=i+12+n
  assert end<=len(raw) and zlib.crc32(raw[i+4:end-4])==int.from_bytes(raw[end-4:end],'big')
  if raw[i+4:i+8]==b'IEND':
   assert n==0 and end==len(raw)
   return struct.unpack('>II',raw[16:24])
  i=end
 raise ValueError('missing IEND')
for q in sys.argv[1:]:
 p=work/'candidates'/f'{q}.json'; c=json.loads(p.read_text()); source=Path(c['path']); destination=Path('Art/places')/f'wd_{q}.png'
 if destination.exists(): print('already exists',destination);continue
 raw=source.read_bytes(); dims=verify(raw)
 with TemporaryDirectory(dir=work) as temp:
  if dims!=(1672,941):
   adjusted=Path(temp)/'adjusted.png'
   subprocess.run(['sips','-z','941','1672',str(source),'--out',str(adjusted)],check=True,capture_output=True)
   raw=adjusted.read_bytes()
  assert verify(raw)==(1672,941)
  # Exclusive create preserves any file written by another worker.
  with destination.open('xb') as out: out.write(raw)
 sha=hashlib.sha256(raw).hexdigest()
 assert hashlib.sha256(destination.read_bytes()).hexdigest()==sha
 c.update(destination=str(destination), sha256=sha, dimensions=[1672,941], source_dimensions=list(dims))
 (work/f'{q}.json').write_text(json.dumps(c,ensure_ascii=False,indent=2)+'\n')
 print(destination,sha)
