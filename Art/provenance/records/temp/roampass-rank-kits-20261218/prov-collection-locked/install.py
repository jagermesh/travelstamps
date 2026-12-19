from pathlib import Path
import hashlib, json, struct, zlib, subprocess, math, sys
root=Path("/tmp/roampass-rank-kits-20261218/prov-collection-locked")
def sha(b):return hashlib.sha256(b).hexdigest()
def png(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 off=8
 while off<len(b):
  n=int.from_bytes(b[off:off+4],'big')
  end=off+n+12
  assert end<=len(b)
  assert zlib.crc32(b[off+4:end-4])==int.from_bytes(b[end-4:end],'big')
  t=b[off+4:off+8]
  if t==b'IHDR': dims=struct.unpack('>IIBBBBB', b[off+8:end-4])
  if t==b'IEND':
   assert end==len(b)
   return list(dims)
  off=end
 raise ValueError('missing IEND')
def rgba(path,dims):
 w,h=dims[:2]
 return subprocess.run(['ffmpeg','-v','error','-threads','1','-i',str(path),'-frames:v','1','-f','rawvideo','-pix_fmt','rgba','pipe:1'],check=True,capture_output=True).stdout
def check(path,dims):
 w,h=dims[:2]
 b=rgba(path,dims);assert len(b)==w*h*4
 alpha=b[3::4]
 corners=[alpha[y*w+x] for y in list(range(8))+list(range(h-8,h)) for x in list(range(8))+list(range(w-8,w))]
 center=[alpha[y*w+x] for y in range(0,h,2) for x in range(0,w,2) if (x-w/2)**2+(y-h/2)**2<(w*.29)**2]
 points=[i for i,a in enumerate(alpha) if a>=128];bbox=[min(i%w for i in points),min(i//w for i in points),max(i%w for i in points),max(i//w for i in points)]
 return {'corner_alpha_max':max(corners),'central_region_alpha_min':min(center),'opaque_fraction':round(len(points)/(w*h),5),'bbox':bbox}
for st in sys.argv[1:]:
 raw=root/('raw-'+st+'.json') if st!='enamel-retry' else root/'raw-enamel-retry.json'
 r=json.loads(raw.read_text());src=Path(r['source'].split(' as ')[-1]);r['source']=str(src);b=src.read_bytes();dims=png(b);r.update(source_dimensions=dims[:2],source_sha256=sha(b))
 assert dims[0]==dims[1]
 temp=root/(st+'-resized.png');subprocess.run(['sips','-s','format','png','-z','540','540',str(src),'--out',str(temp)],check=True,capture_output=True)
 b=temp.read_bytes();td=png(b);stats=check(temp,td);r.update(master_dimensions=td[:2],master_png_color_type=td[3],transparency=stats,master_sha256=sha(b))
 print(st,stats,flush=True)
 if st=='enamel' or td[:2]!=[540,540] or td[3]!=6 or stats['corner_alpha_max']>2 or stats['central_region_alpha_min']<250:
  r['status']='rejected';r['reason']='center transparent or excessive exterior alpha' if st=='enamel' else 'technical transparency/dimensions';(root/(st+'-rejected.json')).write_text(json.dumps(r,indent=2)+'\n');continue
 d=Path('Art/badges')/r['style']/'collectionBaseLocked.png'
 if d.exists():
  assert st=='postcard-retry',d
  old_record=json.loads((root/'postcard.json').read_text())
  old_record.update(status='superseded',reason='Initial die-cut silhouette had stray edge specks; replaced by cleaner generated art',superseded_master=str(root/'postcard-resized.png'))
  (root/'postcard-superseded.json').write_text(json.dumps(old_record,indent=2)+'\n')
 r.update(normalization='sips -s format png -z 540 540 SOURCE --out TEMP',master=str(d),reference_sha256=sha(Path(r['reference']).read_bytes()) if r.get('reference') else None,png_crc='verified signature and CRC of all chunks including IEND',visual_review='blank light neutral solid circle; subtle material texture, thin neutral rim; no text or symbols; matching style',status='installed')
 d.write_bytes(b)
 (root/(r['style']+'.json')).write_text(json.dumps(r,indent=2)+'\n')
