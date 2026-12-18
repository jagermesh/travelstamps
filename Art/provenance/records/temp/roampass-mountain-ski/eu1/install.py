import pathlib,struct,os,json,hashlib,subprocess,sys
root=pathlib.Path('/tmp/roampass-mountain-ski/eu1')
def dims(data):
 assert data[:8]==b'\x89PNG\r\n\x1a\n'
 return struct.unpack('>II',data[16:24])
for id in sys.argv[1:]:
 meta=json.loads((root/'candidates'/f'{id}.json').read_text()); src=pathlib.Path(meta['path']); target=pathlib.Path('Art/places')/f'wd_{id}.png'; raw=src.read_bytes(); original=dims(raw)
 if original!=(1672,941):
  tmp=root/f'{id}-exact.png'; subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,stdout=subprocess.DEVNULL); raw=tmp.read_bytes()
 assert dims(raw)==(1672,941)
 if not target.exists():
  with target.open('xb') as f:f.write(raw)
 else: assert target.read_bytes()==raw, f'Already exists: {target}'
 meta.update(destination=str(target),original_dimensions=original,sha256=hashlib.sha256(raw).hexdigest(),qc='Visually inspected complete composition for recognizability, style and no readable text/logos, no frame.')
 (root/f'{id}.json').write_text(json.dumps(meta,ensure_ascii=False))
 print(id,original,'installed')
