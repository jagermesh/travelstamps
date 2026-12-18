import sys, json, struct, zlib, shutil, hashlib, subprocess, tempfile
from pathlib import Path
root=Path('/tmp/roampass-next300-20261218')
batch=sys.argv[1]
out=root/f'prov-{int(batch):02}'
expected={r['id'].replace('wd:',''):r for r in json.loads((out/'prompts.json').read_text())}
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def validate(data):
 assert data[:8]==b'\x89PNG\r\n\x1a\n'
 pos=8; chunks=[]
 while pos<len(data):
  assert pos+12<=len(data)
  n,kind=struct.unpack('>I4s',data[pos:pos+8]); end=pos+12+n
  assert end<=len(data)
  assert zlib.crc32(data[pos+4:pos+8+n])==(struct.unpack('>I',data[pos+8+n:end])[0])
  chunks.append(kind);pos=end
  if kind==b'IEND':
   assert n==0 and pos==len(data);break
 assert chunks[0]==b'IHDR' and chunks[-1]==b'IEND'
 return struct.unpack('>II',data[16:24])
for q in sys.argv[2:]:
 r=json.loads((out/f'{q}-raw.json').read_text())
 assert r['id']==expected[q]['id']
 source=Path(r['source']); target=Path(r['master'])
 assert target == Path('Art/places')/(r['id'].replace(':','_')+'.png')
 assert not target.exists()
 source_bytes=source.read_bytes(); source_size=validate(source_bytes)
 if source_size==(1672,941):
  data=source_bytes
 else:
  assert abs(source_size[0]-1672)<3 and abs(source_size[1]-941)<3,source_size
  with tempfile.TemporaryDirectory() as tmp:
   p=Path(tmp)/'master.png'
   subprocess.run(['sips','-z','941','1672',str(source),'--out',str(p)],check=True,stdout=subprocess.DEVNULL)
   data=p.read_bytes()
 assert validate(data)==(1672,941)
 with target.open('xb') as f: f.write(data)
 h=hashlib.sha256(data).hexdigest()
 assert sha(target)==h
 metadata={**r,'source_sha256':hashlib.sha256(source_bytes).hexdigest(),'master_sha256':h,'source_dimensions':list(source_size),'master_dimensions':[1672,941],'master_path':str(target),'visual_review':'accepted','png_crc_iend_verified':True,'normalization':None if data==source_bytes else 'sips -z 941 1672 (original preserved)'}
 (out/f'{q}.json').write_text(json.dumps(metadata,indent=2,ensure_ascii=False)+'\n')
 print(q,h[:12])
