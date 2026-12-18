import sys,json,struct,zlib,subprocess,hashlib,shutil,re
from pathlib import Path
root=Path('/tmp/roampass-next300-20261218')
art=Path('Art/places')
def sha(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for chunk in iter(lambda:f.read(1024*1024),b''):h.update(chunk)
 return h.hexdigest()
def validate(p):
 b=p.read_bytes()
 assert b[:8]==b'\x89PNG\r\n\x1a\n',p
 off=8; dims=None; last=False
 while off+12<=len(b):
  n=int.from_bytes(b[off:off+4],'big'); typ=b[off+4:off+8];end=off+12+n
  assert end<=len(b) and zlib.crc32(b[off+4:end-4])==int.from_bytes(b[end-4:end],'big'),p
  if typ==b'IHDR':dims=struct.unpack('>II',b[off+8:off+16])
  if typ==b'IEND':assert end==len(b) and n==0;last=True;break
  off=end
 assert dims and last,p
 return list(dims)
def candidates():
 rr=[]
 for batch in ('06','12'):
  p=root/('prov-'+batch)
  for f in sorted(p.glob('Q*.raw.json')):
   x=json.loads(f.read_text())
   m=re.search(r'/generated_images/(exec-[A-Za-z0-9-]+\.png)',x.get('hint',''))
   if m: x['source']=str(Path('generated_images',m.group(1)).resolve())
   q=x['id'].split(':')[1]
   if (p/(q+'.json')).exists() or not x.get('source'):continue
   rr.append(x)
 return rr
def save_sheet(args):
 rr=candidates()[:int(args[0])]
 if not rr: print('none');return
 w,h=480,270;cols=3;rows=(len(rr)+cols-1)//cols;W,H=w*cols,h*rows
 bitmap=bytearray([238])*(W*H*3)
 for i,x in enumerate(rr):
  p=Path(x['source']); validate(p)
  raw=subprocess.run(['ffmpeg','-v','error','-threads','1','-i',str(p),'-vf',f'scale={w}:{h}:flags=area','-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],capture_output=True,check=True).stdout;assert len(raw)==w*h*3
  c,r=i%cols,i//cols
  for y in range(h):
   offset=((r*h+y)*W+c*w)*3; bitmap[offset:offset+w*3]=raw[y*w*3:(y+1)*w*3]
 def chunk(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
 pix=b''.join(b'\0'+bitmap[row*W*3:(row+1)*W*3] for row in range(H))
 out=root/'sheet-f.png'
 out.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(pix))+chunk(b'IEND',b''))
 for x in rr:print(x['id'],x['name'],x['source'])
 print('sheet',out)
def install(ids):
 rr={r['id'].split(':')[1]:r for r in candidates()}
 for q in ids:
  x=rr[q];src=Path(x['source']);dims=validate(src)
  dest=art/('wd_'+q+'.png');assert not dest.exists(),dest
  d=root/('prov-'+x['batch'])
  if dims!=[1672,941]:
   assert abs(dims[0]-1672)<=2 and abs(dims[1]-941)<=2,(q,dims)
   tmp=d/(q+'.normalized.png')
   subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True)
   install_src=tmp
   x['processing']=f'Technical dimension normalization from {dims[0]}×{dims[1]} to 1672×941. Source retained.'
  else:install_src=src
  assert validate(install_src)==[1672,941]
  x['source_dimensions']=dims;x['source_sha256']=sha(src)
  # exclusive creation prevents overwrites of pre-existing assets.
  with dest.open('xb') as dst, install_src.open('rb') as sf:shutil.copyfileobj(sf,dst)
  assert validate(dest)==[1672,941]
  x.update(master=str(dest),master_sha256=sha(dest),master_dimensions=[1672,941],visual_review='accepted',crc_iend='verified')
  (d/(q+'.json')).write_text(json.dumps(x,ensure_ascii=False,indent=2)+'\n')
  print(q,x['name'],x['master_sha256'][:12],dims)
def manifest():
 for batch in ('06','12'):
  d=root/('prov-'+batch); expected=[line.split('\t')[2].split(':')[1] for line in (root/('batch-'+batch+'.tsv')).read_text().splitlines()]
  rec=[json.loads((d/(q+'.json')).read_text()) for q in expected if (d/(q+'.json')).exists()]
  assert all(r['id'].split(':')[1] in expected and validate(Path(r['master']))==[1672,941] and sha(Path(r['source']))==r['source_sha256'] and sha(Path(r['master']))==r['master_sha256'] for r in rec)
  assert len({r['master_sha256'] for r in rec})==len(rec)
  (d/'manifest.json').write_text(json.dumps(rec,ensure_ascii=False,indent=2)+'\n')
  print(batch,len(rec),'/',len(expected))
cmd=sys.argv[1]
if cmd=='sheet':save_sheet(sys.argv[2:])
elif cmd=='install':install(sys.argv[2:])
elif cmd=='manifest':manifest()
