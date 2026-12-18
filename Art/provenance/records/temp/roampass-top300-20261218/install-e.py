import hashlib,struct,zlib,json,subprocess,sys,os,tempfile
from pathlib import Path
root=Path('/tmp/roampass-top300-20261218'); p=root/f'prov-{sys.argv[1]}'
expected={r['id'] for r in json.loads((p/'prompts.json').read_text())}

def png(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 d=struct.unpack('>II',b[16:24]); i=8;end_found=False
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big'); end=i+12+n
  assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big')
  if n==0 and b[i+4:i+8]==b'IEND':
   assert end==len(b);end_found=True;break
  i=end
 assert end_found
 return d
for id in sys.argv[2:]:
 assert id in expected,id
 r=json.loads((p/(id+'.candidate.json')).read_text()); assert r['id']==id and r['prompt']
 src=Path(r['source']); b=src.read_bytes(); d=png(b); r['source_sha256']=hashlib.sha256(b).hexdigest();r['source_dimensions']=list(d)
 target=Path('Art/places')/f'wd_{id}.png'; assert not target.exists() and not list(target.parent.glob(f'wd_{id}_*.png')),target
 if d!=(1672,941):
  assert d in [(1672,940),(1672,942)],d
  with tempfile.NamedTemporaryFile(suffix='.png',dir=p,delete=False) as f: tmp=Path(f.name)
  try:
   subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True); b=tmp.read_bytes();r['normalization']='1px vertical normalization to 941'
  finally: tmp.unlink(missing_ok=True)
 assert png(b)==(1672,941)
 with target.open('xb') as fp:fp.write(b)
 r.update(master=str(target),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=[1672,941],visual_qa='pass',generator='built-in OpenAI image generation')
 (p/(id+'.json')).write_text(json.dumps(r,indent=2,ensure_ascii=False)+'\n');print(id,target)
