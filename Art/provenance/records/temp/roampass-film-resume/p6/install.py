import json,sys,pathlib,subprocess,struct,hashlib,tempfile
p=pathlib.Path('/tmp/roampass-film-resume/p6')
def dims(data):
 assert data[:8]==b'\x89PNG\r\n\x1a\n'
 return struct.unpack('>II',data[16:24])
for q in sys.argv[1:]:
 info=json.loads((p/f'{q}.candidate.json').read_text()); src=pathlib.Path(info['path']); data=src.read_bytes(); size=dims(data)
 if size==(1672,940):
  with tempfile.TemporaryDirectory() as t:
   neo=pathlib.Path(t)/'fit.png'
   subprocess.run(['sips','-z','941','1672',str(src),'--out',str(neo)],check=True,capture_output=True)
   data=neo.read_bytes()
 assert dims(data)==(1672,941),(q,dims(data))
 out=pathlib.Path(f'Art/places/wd_{q}.png')
 if out.exists(): assert out.read_bytes()==data,out
 else:
  with out.open('xb') as w: w.write(data)
 info.update(id=f'wd:{q}',file=str(out),dimensions=[1672,941],source_dimensions=list(size),sha256=hashlib.sha256(data).hexdigest())
 (p/f'wd_{q}.json').write_text(json.dumps(info,ensure_ascii=False,indent=2)+'\n')
 print(out)
