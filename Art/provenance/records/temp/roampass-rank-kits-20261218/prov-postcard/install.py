from pathlib import Path
import json,hashlib,struct,zlib,subprocess,sys
root=Path('/tmp/roampass-rank-kits-20261218/prov-postcard')
dest=Path('Art/ranks/postcard')
def check(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'; at=8; ihdr=None
 while at+12<=len(b):
  n=int.from_bytes(b[at:at+4],'big');end=at+12+n;kind=b[at+4:at+8]
  assert end<=len(b) and zlib.crc32(b[at+4:end-4])==int.from_bytes(b[end-4:end],'big')
  if kind==b'IHDR':
   ihdr=struct.unpack('>IIBBBBB',b[at+8:end-4]);assert n==13
  if kind==b'IEND':
   assert n==0 and end==len(b) and ihdr
   return list(ihdr)
  at=end
 raise ValueError('Missing IEND')
def alpha(path,w,h):
 rgba=subprocess.run(['ffmpeg','-v','error','-threads','1','-i',str(path),'-frames:v','1','-f','rawvideo','-pix_fmt','rgba','pipe:1'],check=True,capture_output=True).stdout
 assert len(rgba)==w*h*4
 a=rgba[3::4]
 c=24
 corners=[a[y*w+x] for x in [*range(c),*range(w-c,w)] for y in [*range(c),*range(h-c,h)]]
 pts=[i for i,v in enumerate(a) if v>=128]
 bbox=[min(i%w for i in pts),min(i//w for i in pts),max(i%w for i in pts),max(i//w for i in pts)]
 dx=bbox[2]-bbox[0]+1; dy=bbox[3]-bbox[1]+1
 info={'corner_alpha_max':max(corners),'transparent_pixels':sum(v==0 for v in a),'opaque_fraction':len(pts)/len(a),'alpha_bbox':bbox,'width_fraction':dx/w,'height_fraction':dy/h,'center_alpha':a[(h//2)*w+w//2]}
 assert info['corner_alpha_max']<=2 and info['transparent_pixels']>0 and info['center_alpha']>=240,info
 assert .63<dx/w<.99 and .80<dy/h<.999 and .3<info['opaque_fraction']<.82,info
 assert bbox[0]>0 and bbox[1]>0 and bbox[2]<w-1 and bbox[3]<h-1,info
 return info
for key in sys.argv[1:]:
 r=json.loads((root/('raw-'+key+'.json')).read_text())
 source=Path(r['source'])
 b=source.read_bytes(); dims=check(b); assert dims[0]==dims[1],dims
 r.update(source_sha256=hashlib.sha256(b).hexdigest(),source_dimensions=dims[:2],source_color_type=dims[3])
 tmp=root/('normalized-'+key+'.png')
 subprocess.run(['sips','-s','format','png','-z','540','540',str(source),'--out',str(tmp)],check=True,capture_output=True)
 b=tmp.read_bytes();dims=check(b);assert dims[:2]==[540,540] and dims[3]==6,dims
 info=alpha(tmp,*dims[:2])
 out=dest/(key+'.png')
 r.update(master=str(out),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=dims[:2],master_color_type=dims[3],transparency=info,png_crc='signature, all chunks CRC, IEND verified',normalization='sips -s format png -z 540 540: technical resize only')
 if not out.exists():
  with out.open('xb') as f:f.write(b)
 assert hashlib.sha256(out.read_bytes()).hexdigest()==r['master_sha256']
 r.update(status='installed',visual_review='approved at large and small sizes after individual and contact sheet review')
 (root/(key+'.json')).write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n')
 print(key,info)
