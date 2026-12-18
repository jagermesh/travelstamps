from pathlib import Path
import hashlib,json,struct,collections
root=Path.cwd(); work=Path('/tmp/roampass-provenance-work')
def info(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  while True:
   b=f.read(1024*1024)
   if not b:break
   h.update(b)
 d={'path':str(p.relative_to(root)),'sha256':h.hexdigest(),'bytes':p.stat().st_size}
 if p.suffix.lower()=='.png':
  with p.open('rb') as f:
   if f.read(8)!=b'\x89PNG\r\n\x1a\n':raise ValueError(p)
   d['c2pa_chunk_present']=False; d['c2pa_openai_marker']=False
   while True:
    b=f.read(8)
    if len(b)!=8:break
    n,t=struct.unpack('>I4s',b)
    if t==b'IHDR':
     d['dimensions']=list(struct.unpack('>II',f.read(8))); f.seek(n-8+4,1)
    elif t==b'caBX':
     c=f.read(n);d['c2pa_chunk_present']=True;d['c2pa_openai_marker']=b'c2pa' in c and b'OpenAI' in c;f.seek(4,1)
    elif t==b'IEND':break
    else:f.seek(n+4,1)
 return d
assets=sorted(p for p in (root/'Art').rglob('*') if p.is_file() and p.suffix.lower() in {'.png','.jpg','.jpeg','.webp','.svg','.pdf'} and 'provenance' not in p.relative_to(root/'Art').parts)
assets+=sorted(p for p in (root/'Roampass/Resources/Assets.xcassets').rglob('*') if p.is_file() and p.suffix.lower() in {'.png','.jpg','.jpeg','.webp','.svg','.pdf'})
originals=sorted((root/'generated_images').glob('*.png'))
for label,paths in [('assets',assets),('originals',originals)]:
 out=work/(label+'.jsonl')
 with out.open('w') as f:
  for i,p in enumerate(paths,1):
   f.write(json.dumps(info(p),ensure_ascii=False)+'\n')
   if i%500==0:print(label,i,'/',len(paths),flush=True)
 print(label,len(paths),flush=True)
a=[json.loads(l) for l in (work/'assets.jsonl').read_text().splitlines()];o=[json.loads(l) for l in (work/'originals.jsonl').read_text().splitlines()];hs={x['sha256'] for x in a};unmatched={x['sha256']:x for x in o if x['sha256'] not in hs};print('Unmatched original hashes',len(unmatched),'size MiB',round(sum(x['bytes'] for x in unmatched.values())/1024**2));print('Matching original hashes',len({x['sha256'] for x in o}&hs))
