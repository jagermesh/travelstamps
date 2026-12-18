import csv, hashlib, json, pathlib, shutil, struct, subprocess, sys, tempfile
P=pathlib.Path
base=P('/tmp/roampass-film-finish/b')
rows={P(r['file_name']).stem.removeprefix('wd_'):r for i in (3,4) for r in csv.DictReader(open(f'/tmp/roampass-film-resume/{i}.csv'))}
def install(id,rec):
 j=json.loads(rec.read_text())
 source=P(j['path'])
 dst=P('Art/places')/rows[id]['file_name']
 if dst.exists(): return
 def size(p):
  with p.open('rb') as f: data=f.read(24)
  assert data[:8]==b'\x89PNG\r\n\x1a\n'
  return struct.unpack('>II',data[16:24])
 w,h=size(source)
 with tempfile.TemporaryDirectory() as d:
  staged=P(d)/'image.png'
  if (w,h)==(1672,941): shutil.copyfile(source,staged)
  else:
   assert abs(w/h-1672/941)<.01,(id,w,h)
   subprocess.run(['sips','-z','941','1672',str(source),'--out',str(staged)],capture_output=True,check=True)
  assert size(staged)==(1672,941)
  with dst.open('xb') as f: f.write(staged.read_bytes())
 digest=hashlib.sha256(dst.read_bytes()).hexdigest()
 out=dict(j,id=id,file=str(dst),dimensions=[1672,941],sha256=digest,source_dimensions=[w,h])
 (base/(id+'.json')).write_text(json.dumps(out,ensure_ascii=False)+'\n')
 print(id,rows[id]['place'],digest[:8])
if len(sys.argv)==3 and sys.argv[2].endswith('.json'):
 install(sys.argv[1],P(sys.argv[2]))
else:
 for id in sys.argv[1:]:install(id,base/'candidates'/(id+'.json'))
