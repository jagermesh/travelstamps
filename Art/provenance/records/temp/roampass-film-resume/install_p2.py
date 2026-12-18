import hashlib,json, pathlib,struct,subprocess,tempfile,sys
out=pathlib.Path('/tmp/roampass-film-resume/p2')
out.mkdir(exist_ok=True)
def install(id):
 dst=pathlib.Path('Art/places')/f'wd_{id}.png'
 newer=out/'candidates'/f'{id}.json'
 older=pathlib.Path('/tmp/roampass-film-full/part-3/candidates')/f'wd_{id}.json'
 source_record=newer if newer.exists() else older
 rec=json.loads(source_record.read_text()); p=pathlib.Path(rec['path'])
 data=p.read_bytes()
 assert data[:8]==b'\x89PNG\r\n\x1a\n'
 size=struct.unpack('>II',data[16:24])
 with tempfile.TemporaryDirectory() as t:
  if size==(1672,940):
   img=pathlib.Path(t)/'normalized.png'
   subprocess.run(['sips','-z','941','1672',str(p),'--out',str(img)],check=True,capture_output=True)
   data=img.read_bytes()
  assert struct.unpack('>II',data[16:24])==(1672,941), (id,size)
  if dst.exists(): assert dst.read_bytes()==data, dst
  else:
   with dst.open('xb') as f: f.write(data)
 rec.update(id='wd:'+id,file=str(dst),size=[1672,941],original_size=list(size),sha256=hashlib.sha256(data).hexdigest())
 if source_record==older: rec['mode']='recovered generated artwork'
 (out/f'wd_{id}.json').write_text(json.dumps(rec,ensure_ascii=False,indent=2)+'\n')
 print(id,size,rec['sha256'][:12])
for id in sys.argv[1:]: install(id)
