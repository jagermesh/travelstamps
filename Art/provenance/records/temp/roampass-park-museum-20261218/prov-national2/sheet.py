from pathlib import Path
import json,subprocess,sys
root=Path('/tmp/roampass-park-museum-20261218/prov-national2'); fs=sys.argv[1:];print('\n'.join(f'{i+1}: {f}' for i,f in enumerate(fs)))
inputs=[json.loads((root/('raw-'+f+'.json')).read_text())['source'] for f in fs]
args=['ffmpeg','-y','-v','error']
for x in inputs:args+=['-i',x]
filters=';'.join(f'[{i}:v]scale=500:281:flags=lanczos[a{i}]' for i in range(len(fs)))+';'+''.join(f'[a{i}]' for i in range(len(fs)))+f'xstack=inputs={len(fs)}:layout='+'|'.join(f'{(i%2)*500}_{(i//2)*281}' for i in range(len(fs)))+':fill=black'
args+=['-filter_complex',filters,'-frames:v','1','-q:v','2',str(root/('qc-'+fs[0].removesuffix('.png')+'.jpg'))];subprocess.run(args,check=True)
