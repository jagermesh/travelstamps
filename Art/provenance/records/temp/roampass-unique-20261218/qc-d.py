import json,sys,struct,subprocess,zlib,hashlib,os
from pathlib import Path
root=Path('/tmp/roampass-unique-20261218'); cmd=sys.argv[1]; batch=sys.argv[2]; prov=root/f'prov-{batch}';prov.mkdir(exist_ok=True)
rows=[dict(zip(('name','country','id','rating'),s.split('\t'))) for s in (root/f'batch-{batch}.tsv').read_text().splitlines()]; lookup={x['id'].split(':')[1]:x for x in rows}
def rec(q):
 r=json.loads((prov/f'raw-{q}.json').read_text());assert r['id']==lookup[q]['id'] and r['name']==lookup[q]['name'] and r['status']=='generated' and r['source'];return r

def png_check(path):
 b=path.read_bytes();assert b[:8]==b'\x89PNG\r\n\x1a\n',path
 i=8;dims=None
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big');end=i+n+12;t=b[i+4:i+8];d=b[i+8:end-4];assert end<=len(b) and zlib.crc32(t+d)==int.from_bytes(b[end-4:end],'big'),path
  if t==b'IHDR':dims=struct.unpack('>II',d[:8])
  if t==b'IEND':assert n==0 and end==len(b),path;return dims,hashlib.sha256(b).hexdigest()
  i=end
 raise ValueError('Invalid IEND '+str(path))

def chunk(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
def state(q):
 if (prov/f'{q}.json').exists():return 'installed'
 p=prov/f'raw-{q}.json'
 if p.exists():return json.loads(p.read_text())['status']
 return 'pending'
if cmd=='remaining':
 for q in lookup:
  if state(q)!='installed':print(q,lookup[q]['name'],state(q))
elif cmd=='sheet':
 qq=sys.argv[3:] or [q for q in lookup if state(q)=='generated'][:6];assert qq
 W=1200;H=((len(qq)+1)//2)*345;rgb=bytearray(b'\x18\x1a\x20'*(W*H))
 for i,q in enumerate(qq):
  r=rec(q);p=Path(r['source']);print(q,r['name'],png_check(p));out=prov/f'{q}.bmp';subprocess.run(['sips','-Z','592','-s','format','bmp',str(p),'--out',str(out)],check=True,capture_output=True)
  b=out.read_bytes();offset=struct.unpack_from('<I',b,10)[0];_,w,h,planes,bpp,comp,_=struct.unpack_from('<IiiHHII',b,14);assert planes==1 and bpp==24 and comp==0
  stride=((3*w+3)//4)*4;hgt=abs(h);tx=(i%2)*600+4;ty=(i//2)*345+4
  for y in range(hgt):
   sy=y if h<0 else hgt-1-y;v=b[offset+sy*stride:offset+sy*stride+w*3];p=bytearray(w*3);p[::3]=v[2::3];p[1::3]=v[1::3];p[2::3]=v[::3];start=(ty+y)*W*3+tx*3;rgb[start:start+w*3]=p
 data=b''.join(b'\x00'+rgb[i*W*3:(i+1)*W*3] for i in range(H));out=prov/('sheet-'+qq[0]+'.png');out.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(data,3))+chunk(b'IEND',b''));print('SHEET',out)
elif cmd=='install':
 for q in sys.argv[3:]:
  r=rec(q);src=Path(r['source']);dims,h=png_check(src);source=src;norm=False;dst=Path('Art/places')/f'wd_{q}.png';assert not dst.exists(),dst
  if dims!=(1672,941):
   assert abs(dims[0]-1672)<=1 and abs(dims[1]-941)<=1,(src,dims);source=prov/f'{q}-normalized.png';subprocess.run(['sips','-z','941','1672',str(src),'--out',str(source)],check=True,capture_output=True);norm=True
  outdims,master_hash=png_check(source);assert outdims==(1672,941),(source,outdims)
  tmp=dst.with_name('.'+dst.name+f'.unique-{batch}.tmp');tmp.write_bytes(source.read_bytes())
  try:os.link(tmp,dst)
  finally:tmp.unlink()
  assert png_check(dst)==(outdims,master_hash)
  r.update(master=str(dst),source_sha256=h,source_dimensions=list(dims),master_sha256=master_hash,master_dimensions=list(outdims),normalized_dimensions=norm,generation='built-in OpenAI ImageGen',visual_review='passed',png_crc='passed',status='installed');(prov/f'{q}.json').write_text(json.dumps(r,indent=2,ensure_ascii=False)+'\n');print(q,r['name'],master_hash[:12],norm,flush=True)
elif cmd=='manifest':
 results=[json.loads((prov/f'{q}.json').read_text()) for q in lookup];assert len({x['master_sha256'] for x in results})==len(rows)
 for q,r in zip(lookup,results):assert r['id']==lookup[q]['id'] and png_check(Path(r['master']))==(tuple(r['master_dimensions']),r['master_sha256']) and png_check(Path(r['source']))[1]==r['source_sha256']
 (prov/'manifest.json').write_text(json.dumps(results,ensure_ascii=False,indent=2)+'\n');print('DONE',batch,len(results))
