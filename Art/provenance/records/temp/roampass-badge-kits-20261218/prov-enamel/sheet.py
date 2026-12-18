from pathlib import Path
import json,subprocess,sys
root=Path('/tmp/roampass-badge-kits-20261218/prov-enamel'); files=[p for p in sorted(root.glob('raw-*.json')) if not (root/(p.name[4:])).exists()]; files=files[:6];num=int(sys.argv[1]);assert files
rows=[json.loads(p.read_text()) for p in files]; args=['ffmpeg','-y','-v','error','-threads','1'];size=240
for row in rows:args+=['-i',row['source']]
filters=[]
for i,row in enumerate(rows):
 filters.append(f'color=c=0xe9eef3:s={size}x{size}[bg{i}]');filters.append(f'[{i}:v]scale={size}:{size}:flags=lanczos,setsar=1,format=rgba[im{i}]');filters.append(f'[bg{i}][im{i}]overlay=0:0:shortest=1[v{i}]')
if len(rows)==1:filters.append('[v0]null[out]')
else:filters.append(''.join(f'[v{i}]' for i in range(len(rows)))+f'xstack=inputs={len(rows)}:layout='+'|'.join(f'{(i%3)*size}_{(i//3)*size}' for i in range(len(rows)))+':fill=white[out]')
path=root/f'qc-sheet-{num}.jpg';args+=['-filter_complex',';'.join(filters),'-map','[out]','-frames:v','1','-q:v','2',str(path)];subprocess.run(args,check=True,capture_output=True)
(root/f'qc-sheet-{num}.json').write_text(json.dumps([r['key'] for r in rows],indent=2)+'\n');print(path);print('\n'.join(f'{i+1}. {r["key"]}: {r["motif"]}' for i,r in enumerate(rows)))
