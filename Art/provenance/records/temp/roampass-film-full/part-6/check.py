import csv,hashlib,json,shutil,struct,subprocess,sys,tempfile,os
from pathlib import Path
stage=Path(__file__).parent
root=Path.cwd()
csv_path=root/'docs/art-new-places.csv'
priority_path=root/'docs/art-priority.csv'
ranked=list(csv.DictReader(priority_path.open())) if priority_path.exists() else []
csv_rows=list(csv.DictReader(csv_path.open())) if csv_path.exists() else ranked
priority={r['file_name']:int(r['rank']) for r in ranked}
rows={r['file_name'][:-4]:r for r in csv_rows}
pending=sorted([p for p in stage.glob('Q*.json') if not (root/'Art/places'/('wd_'+p.stem+'.png')).is_file()],key=lambda p:priority.get('wd_'+p.stem+'.png',999))
def png_size(path):
 with path.open('rb') as f:
  h=f.read(24)
 if h[:8]!=b'\x89PNG\r\n\x1a\n': raise Exception(f'not a PNG {path}')
 return struct.unpack('>II',h[16:24])
if len(sys.argv)==1:
 new=pending[:8]
 if not new: print('NO PENDING');sys.exit()
 cmd=['ffmpeg','-v','error','-y']
 for p in new:
  data=json.loads(p.read_text()); cmd.extend(['-i',data['path']]); print(p.stem,rows.get('wd_'+p.stem,{}).get('place',''),png_size(Path(data['path'])))
 shape='|'.join(f'{(i%3)*400}_{(i//3)*225}' for i in range(len(new)))
 filt=';'.join(f'[{i}:v]scale=400:225,setsar=1[v{i}]' for i in range(len(new)))
 if len(new)>1:filt+=';'+''.join(f'[v{i}]' for i in range(len(new)))+f'xstack=inputs={len(new)}:layout={shape}:fill=white[out]'
 else:filt+=';[v0]null[out]'
 subprocess.run(cmd+['-filter_complex_threads','1','-filter_complex',filt,'-map','[out]','-frames:v','1',str(stage/'review.jpg')],check=True)
else:
 for i in sys.argv[1:]:
  assert i.startswith('Q') and i[1:].isdigit()
  m=json.loads((stage/(i+'.json')).read_text())
  src=Path(m['path'])
  dst=root/'Art/places'/('wd_'+i+'.png')
  d=png_size(src)
  with tempfile.TemporaryDirectory() as tmp:
   if d!=(1672,941):
    assert abs(d[0]/d[1] - 1672/941)<.01,(i,d)
    norm=Path(tmp)/'normalized.png'
    subprocess.run(['sips','-z','941','1672',str(src),'--out',str(norm)],check=True,capture_output=True)
    src=norm
   assert png_size(src)==(1672,941)
   with src.open('rb') as stream,dst.open('xb') as out:shutil.copyfileobj(stream,out)
   m.update(file=str(dst.relative_to(root)),size=[1672,941],original_size=list(d),sha256=hashlib.sha256(dst.read_bytes()).hexdigest())
   (stage/(i+'.json')).write_text(json.dumps(m,ensure_ascii=False)+'\n')
   print('saved',dst.name)
