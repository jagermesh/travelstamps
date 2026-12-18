import subprocess,sys
from pathlib import Path
root=Path('/tmp/roampass-national-parks-20261217'); output=Path('/tmp/roampass-national-parks-review'); art=Path('Art/places')
for glob in sys.argv[1:]:
 rows=[l.split('\t') for f in sorted(root.glob(glob)) for l in f.read_text().splitlines()]
 rows=[r for r in rows if (art/(r[2].replace(':','_')+'.png')).is_file()]
 for index in range(0,len(rows),6):
  batch=rows[index:index+6]; cmd=['ffmpeg','-y','-v','error','-filter_complex_threads','1']
  for n,c,i in batch:cmd+=['-threads','1','-i',str(art/(i.replace(':','_')+'.png'))]
  values=';'.join(f'[{k}:v]scale=480:270,setsar=1[v{k}]' for k in range(len(batch))); inputs=''.join(f'[v{k}]' for k in range(len(batch))); layout='|'.join(f'{k%2*480}_{k//2*270}' for k in range(len(batch)))
  filter_complex=values+';'+inputs+f'xstack=inputs={len(batch)}:layout={layout}:fill=black' if len(batch)>1 else values.replace('[v0]','')
  out=output/(glob.split('-')[0]+str(index)+'.jpg'); subprocess.run(cmd+['-filter_complex',filter_complex,'-frames:v','1','-q:v','2',str(out)],check=True)
  print(out,':',', '.join(f'{n} ({i})' for n,c,i in batch))
