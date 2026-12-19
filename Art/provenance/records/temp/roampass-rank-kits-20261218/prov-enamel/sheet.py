from pathlib import Path
import json,subprocess,sys
root=Path('/tmp/roampass-rank-kits-20261218/prov-enamel')
rows=[json.loads(p.read_text()) for p in sorted(root.glob('raw-*.json'))]
assert rows
size=200
args=['ffmpeg','-y','-v','error','-threads','1','-filter_complex_threads','1']
for r in rows: args+=['-i',r['source']]
filters=[]
for i,row in enumerate(rows):
    filters.append(f'color=c=0xe9eef3:s={size}x{size}[bg{i}]')
    filters.append(f'[{i}:v]scale={size}:{size}:flags=lanczos,setsar=1,format=rgba[im{i}]')
    filters.append(f'[bg{i}][im{i}]overlay=0:0:shortest=1[v{i}]')
if len(rows)==1: filters.append('[v0]null[out]')
else: filters.append(''.join(f'[v{i}]' for i in range(len(rows)))+f'xstack=inputs={len(rows)}:layout='+'|'.join(f'{(i%4)*size}_{(i//4)*size}' for i in range(len(rows)))+':fill=white[out]')
path=root/'large-sheet.jpg'
args+=['-filter_complex',';'.join(filters),'-map','[out]','-frames:v','1','-q:v','2',str(path)]
subprocess.run(args,check=True,capture_output=True)
print(path)
print('\n'.join(f'{i+1}. {r["key"]}' for i,r in enumerate(rows)))
