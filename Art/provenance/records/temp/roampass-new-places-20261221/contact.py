from pathlib import Path
import subprocess,json,sys
p=Path('/tmp/roampass-new-places-20261221')
n=sys.argv[1]; files=sys.argv[2:]
inputs=[json.loads((p/f).read_text()) for f in files]
w,h=560,315
filt=';'.join(f'[{i}:v]scale={w}:{h}:flags=lanczos[v{i}]' for i in range(len(inputs)))+';'+''.join(f'[v{i}]' for i in range(len(inputs)))+f'xstack=inputs={len(inputs)}:layout='+'|'.join(f'{i%2*w}_{i//2*h}' for i in range(len(inputs)))+'[o]'
out=p/f'review-{n}.jpg'
args=['ffmpeg','-hide_banner','-loglevel','error','-y']
for x in inputs:args+=['-i',x['source']]
args+=['-filter_complex',filt,'-map','[o]','-frames:v','1','-q:v','2',str(out)]
subprocess.run(args,check=True)
print(out,[(x['id'],x['name']) for x in inputs])
