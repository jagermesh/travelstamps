import hashlib,json,struct,subprocess,sys,tempfile,zlib
from pathlib import Path
work=Path('/tmp/roampass-generic-final-section/p1')
art=Path('Art/generic-drafts')
allowed={r.split('\t')[0].removesuffix('.png') for r in (work.parent/'1.tsv').read_text().splitlines()}
def dims(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 return struct.unpack('>II',b[16:24])
def verify(b):
 assert dims(b)==(1672,941)
 i=8
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big');e=i+n+12
  assert e<=len(b) and zlib.crc32(b[i+4:e-4])==int.from_bytes(b[e-4:e],'big')
  if b[i+4:i+8]==b'IEND':
   assert n==0 and e==len(b)
   return
  i=e
 raise ValueError('Missing IEND')
def run(k):
 assert k in allowed
 m=json.loads((work/'candidates'/f'{k}.json').read_text());p=Path(m['path']);target=art/f'{k}.png'
 b=p.read_bytes();size=dims(b)
 if size!=(1672,941):
  assert all(abs(x-y)<=1 for x,y in zip(size,(1672,941))),size
  with tempfile.TemporaryDirectory() as td:
   out=Path(td)/'normalized.png'
   subprocess.run(['sips','-z','941','1672',str(p),'--out',str(out)],check=True,capture_output=True)
   b=out.read_bytes()
 verify(b)
 with target.open('xb') as stream:stream.write(b)
 m.update(file=str(target),sha256=hashlib.sha256(b).hexdigest(),dimensions=list(dims(b)),source_dimensions=list(size))
 (work/f'{k}.json').write_text(json.dumps(m,ensure_ascii=False,indent=2)+'\n')
 print(target,size,m['sha256'][:10])
for k in sys.argv[1:]:run(k)
