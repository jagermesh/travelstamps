from pathlib import Path
import subprocess,json,sys
root=Path('/tmp/roampass-density-20261218/prov-2')
out=Path(sys.argv[1]);files=sys.argv[2:]
w,h=480,270;cols=2;rows=(len(files)+cols-1)//cols;W=w*cols;H=h*rows
sheet=bytearray(W*H*3)
for i,file in enumerate(files):
 r=json.loads((root/('raw-'+file+'.json')).read_text()); source=r['source']
 raw=subprocess.run(['ffmpeg','-v','error','-i',source,'-vf','scale=480:270:flags=lanczos','-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],check=True,capture_output=True).stdout
 assert len(raw)==w*h*3
 for y in range(h):
  offset=((i//cols*h+y)*W+i%cols*w)*3
  sheet[offset:offset+w*3]=raw[y*w*3:(y+1)*w*3]
subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-video_size',f'{W}x{H}','-i','pipe:0','-frames:v','1',str(out)],input=bytes(sheet),check=True)
print('\n'.join(f'{i+1}: {f}' for i,f in enumerate(files)))
