import csv, hashlib, json, pathlib, shutil, struct, subprocess, sys, tempfile
m=pathlib.Path('/tmp/roampass-film-resume/p4')
r={x['file_name'].removesuffix('.png').removeprefix('wd_'):x for x in csv.DictReader(open(m.parent/'4.csv'))}
for id in sys.argv[1:]:
 if id in ('Q569877','Q1753590'):
  prev=pathlib.Path('/tmp/roampass-film-full/part-4')/f'wd_{id}.json'
  meta=json.loads(prev.read_text())
  meta['recovered_manifest']=str(prev)
 else: meta=json.loads((m/(id+'.json')).read_text())
 src=pathlib.Path(meta['path'])
 dst=pathlib.Path('Art/places')/r[id]['file_name']
 def dims(p):
  with p.open('rb') as f:data=f.read(24)
  assert data[:8] == b'\x89PNG\r\n\x1a\n',p
  return struct.unpack('>II',data[16:24])
 size=dims(src)
 with tempfile.TemporaryDirectory() as b:
  stage=src
  if size==(1672,940):
   stage=pathlib.Path(b)/'normalized.png'
   subprocess.run(['sips','-z','941','1672',str(src),'--out',str(stage)],check=True,capture_output=True)
  assert dims(stage)==(1672,941),(id,dims(stage))
  if dst.exists():
   if dst.read_bytes()!=stage.read_bytes():
    print('SKIP EXISTING DIFFERENT',dst); continue
  else:
   with dst.open('xb') as o, stage.open('rb') as i:shutil.copyfileobj(i,o)
 meta.update(id='wd:'+id, file=str(dst),size=dims(dst),original_size=size,sha256=hashlib.sha256(dst.read_bytes()).hexdigest())
 (m/(id+'.json')).write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
 print('SAVED',dst,meta['size'])
