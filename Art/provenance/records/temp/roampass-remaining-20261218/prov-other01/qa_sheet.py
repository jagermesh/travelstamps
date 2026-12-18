from pathlib import Path
import json,subprocess,sys
base=Path('/tmp/roampass-remaining-20261218/prov-other01')
rows=json.loads(Path(sys.argv[1]).read_text()); out=Path(sys.argv[2]); args=['ffmpeg','-loglevel','error']
for id,n,t in rows: args+=['-i',f'generated_images/exec-{t}.png']
filt=';'.join(f'[{i}:v]scale=420:236[v{i}]' for i in range(len(rows)))+';' + ''.join(f'[v{i}]' for i in range(len(rows)))+'xstack=inputs='+str(len(rows))+':layout='+'|'.join(f'{i%3*420}_{i//3*236}' for i in range(len(rows)))+'[out]'
subprocess.run(args+['-filter_complex',filt,'-map','[out]','-frames:v','1',str(out)],check=True)
