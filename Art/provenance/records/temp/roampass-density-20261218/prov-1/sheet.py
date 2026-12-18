from pathlib import Path
import json,subprocess,sys
root=Path('/tmp/roampass-density-20261218/prov-1')
files=[p for p in sorted(root.glob('raw-*.json')) if not (root/(p.name[4:])).exists()]
files=files[:6]; num=int(sys.argv[1]);print('Pending raw candidates:',len(files)); assert files
rows=[json.loads(p.read_text()) for p in files]; args=['ffmpeg','-y','-v','error','-threads','1']
for row in rows:args += ['-i',row['source']]
if len(rows)==1:filter='[0:v]scale=480:270,setsar=1[out]'
else:
 filter=';'.join(f'[{i}:v]scale=480:270,setsar=1[v{i}]' for i in range(len(rows)))+';' + ''.join(f'[v{i}]' for i in range(len(rows)))+f'xstack=inputs={len(rows)}:layout='+'|'.join(f'{(i%3)*480}_{(i//3)*270}' for i in range(len(rows)))+':fill=white[out]'
path=root/f'qc-sheet-{num}.jpg';args+=['-filter_complex',filter,'-map','[out]','-frames:v','1','-q:v','2',str(path)];subprocess.run(args,check=True,capture_output=True)
(root/f'qc-sheet-{num}.json').write_text(json.dumps([r['file'] for r in rows],indent=2)+'\n');print(path);print('\n'.join(f'{i+1}. {row["file"]} - {row["scene"]}' for i,row in enumerate(rows)))
