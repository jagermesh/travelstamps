from pathlib import Path
import json,subprocess,sys
root=Path('/tmp/roampass-badge-kits-20261218/prov-fieldpatch')
fs=sys.argv[2:]
print('\n'.join(f'{i+1}: {f}' for i,f in enumerate(fs)))
inputs=[json.loads((root/('raw-'+f+'.json')).read_text())['source'] for f in fs]
args=['ffmpeg','-y','-v','error']
for x in inputs:args+=['-i',x]
filters=';'.join(f'[{i}:v]scale=260:260:flags=lanczos[a{i}]' for i in range(len(fs)))+';'+''.join(f'[a{i}]' for i in range(len(fs)))+f'xstack=inputs={len(fs)}:layout='+'|'.join(f'{(i%4)*260}_{(i//4)*260}' for i in range(len(fs)))+':fill=black'
args+=['-filter_complex',filters,'-frames:v','1',str(root/sys.argv[1])]
subprocess.run(args,check=True)
