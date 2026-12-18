from pathlib import Path
import subprocess,json,sys
root=Path('/tmp/roampass-badge-kits-20261218/prov-postcard')
out=Path(sys.argv[1]);keys=sys.argv[2:]
Wcell=220;Hcell=200;cols=min(4,len(keys));rows=(len(keys)+cols-1)//cols;W=Wcell*cols;H=Hcell*rows
sheet=bytearray(bytes([235,241,246])*(W*H))
def composite(raw,w,h,ox,oy,bg):
 for y in range(h):
  for x in range(w):
   off=(y*w+x)*4;target=((oy+y)*W+ox+x)*3;a=raw[off+3]
   sheet[target:target+3]=bytes((raw[off+c]*a+bg[c]*(255-a)+127)//255 for c in range(3))
for i,key in enumerate(keys):
 r=json.loads((root/('raw-'+key+'.json')).read_text()); source=r['source']
 def scaled(size):
  raw=subprocess.run(['ffmpeg','-v','error','-i',source,'-vf',f'scale={size}:{size}:flags=lanczos','-frames:v','1','-f','rawvideo','-pix_fmt','rgba','pipe:1'],check=True,capture_output=True).stdout
  assert len(raw)==size*size*4
  return raw
 x=i%cols*Wcell;y=i//cols*Hcell
 composite(scaled(150),150,150,x+6,y+7,[235,241,246])
 composite(scaled(56),56,56,x+160,y+14,[235,241,246])
 composite(scaled(56),56,56,x+160,y+80,[26,36,52])
subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-video_size',f'{W}x{H}','-i','pipe:0','-frames:v','1',str(out)],input=bytes(sheet),check=True)
print('\n'.join(f'{i+1}: {k}' for i,k in enumerate(keys)))
