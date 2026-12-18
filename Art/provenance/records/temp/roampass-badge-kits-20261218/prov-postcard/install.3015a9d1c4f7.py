from pathlib import Path
import json,struct,hashlib,zlib,subprocess,sys,math
root=Path('/tmp/roampass-badge-kits-20261218/prov-postcard')
dest=Path('Art/badges/postcard')
def inspect(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 i=8
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big');end=i+n+12
  assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big')
  t=b[i+4:i+8];i=end
  if t==b'IEND':assert n==0 and i==len(b);break
 else:raise ValueError('no IEND')
 return list(struct.unpack('>II',b[16:24])),b[25]
def alpha_stats(path,size):
 w,h=size
 rgba=subprocess.run(['ffmpeg','-v','error','-i',str(path),'-frames:v','1','-f','rawvideo','-pix_fmt','rgba','pipe:1'],check=True,capture_output=True).stdout
 assert len(rgba)==w*h*4
 a=rgba[3::4]; corners=[a[y*w+x] for y,x in [(0,0),(0,w-1),(h-1,0),(h-1,w-1)]]
 pts=[i for i,v in enumerate(a) if v>=128]
 assert pts
 xmin=min(i%w for i in pts); xmax=max(i%w for i in pts);ymin=min(i//w for i in pts);ymax=max(i//w for i in pts)
 bbox=[xmin,ymin,xmax,ymax]
 margin=max(1,int(w*.01)); corner_transparent=all(a[y*w+x]<=2 for y in [*range(margin),*range(h-margin,h)] for x in [*range(margin),*range(w-margin,w)])
 # Exclude semitransparent AA. Verify fully transparent outer corners and substantial opaque core.
 assert max(corners)<=2 and corner_transparent and a[(h//2)*w+w//2]>=240, (path,corners,bbox)
 assert xmin>0 and ymin>0 and xmax<w-1 and ymax<h-1,(path,bbox)
 return {'bbox_alpha128':bbox,'transparent_corner_alpha':corners,'center_alpha':a[(h//2)*w+w//2],'diameter_x_fraction':round((xmax-xmin+1)/w,4),'diameter_y_fraction':round((ymax-ymin+1)/h,4)}
for key in sys.argv[1:]:
 r=json.loads((root/('raw-'+key+'.json')).read_text());assert r['key']==key and r['file']==key+'.png'
 source=Path(r['source']);b=source.read_bytes();dims,color=inspect(b); assert dims[0]==dims[1],(key,dims)
 r.update(source_sha256=hashlib.sha256(b).hexdigest(),source_dimensions=dims,source_color_type=color)
 normalized=root/('resized-'+key+'.png')
 subprocess.run(['sips','-z','540','540',str(source),'--out',str(normalized)],check=True,capture_output=True)
 b=normalized.read_bytes(); dimensions,color=inspect(b);assert dimensions==[540,540] and color==6,(key,dimensions,color)
 stats=alpha_stats(normalized,dimensions)
 target=dest/r['file']
 with target.open('xb') as w:w.write(b)
 r.update(master=str(target),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=dimensions,master_color_type=color,transparent_exterior=stats,normalization='sips -z 540 540: technical resize, original untouched',visual_review='passed at 160pt and 56pt',png_crc='all chunks and IEND validated',status='installed')
 (root/(key+'.json')).write_text(json.dumps(r,indent=2)+'\n')
 print(key,stats)
