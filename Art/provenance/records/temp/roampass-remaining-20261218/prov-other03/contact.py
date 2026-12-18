from pathlib import Path
import subprocess,sys
args=[x.split('=',1) for x in sys.argv[1:]]
cmd=['ffmpeg','-y','-v','error','-filter_complex_threads','1']
for q,f in args:
 print(q); cmd+=['-threads','1','-i',str(Path('generated_images')/f)]
scales=';'.join(f'[{i}:v]scale=480:270,setsar=1[v{i}]' for i in range(len(args)))
ins=''.join(f'[v{i}]' for i in range(len(args))); layout='|'.join(f'{i%2*480}_{i//2*270}' for i in range(len(args)))
out=Path('/tmp/roampass-remaining-20261218/prov-other03')/('review-'+args[0][0]+'.jpg')
subprocess.run(cmd+['-filter_complex',scales+';'+ins+f'xstack=inputs={len(args)}:layout={layout}:fill=black','-frames:v','1','-q:v','2',str(out)],check=True)
print(out)
