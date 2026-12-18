import csv, hashlib, json, os, pathlib, shutil, struct, subprocess, sys, tempfile
root=pathlib.Path('/tmp/roampass-film-finish/a')
allowed={x['file_name'] for x in [r for i in [1,2] for r in csv.DictReader(open(f'/tmp/roampass-film-resume/{i}.csv'))]}
for id in sys.argv[1:]:
 name='wd_'+id+'.png'
 assert name in allowed,name
 srcinfo=json.loads((root/'candidates'/f'{id}.json').read_text())
 source=pathlib.Path(srcinfo['path'])
 target=pathlib.Path('Art/places')/name
 if target.exists():
  print('skip',target);continue
 def dims(p):
  d=p.read_bytes()[:24]; assert d[:8]==b'\x89PNG\r\n\x1a\n'; return struct.unpack('>II',d[16:24])
 size=dims(source)
 with tempfile.TemporaryDirectory() as tmp:
  candidate=source
  if size==(1672,940):
   candidate=pathlib.Path(tmp)/'corrected.png'
   subprocess.run(['sips','-z','941','1672',str(source),'--out',str(candidate)],check=True,capture_output=True)
  assert dims(candidate)==(1672,941),(id,dims(candidate))
  with target.open('xb') as out,candidate.open('rb') as inf: shutil.copyfileobj(inf,out)
 srcinfo.update(id='wd:'+id,file=str(target),size=list(dims(target)),original_size=list(size),sha256=hashlib.sha256(target.read_bytes()).hexdigest(),status='done')
 (root/f'wd_{id}.json').write_text(json.dumps(srcinfo,ensure_ascii=False,indent=2)+'\n')
 print(target,srcinfo['sha256'][:10])
