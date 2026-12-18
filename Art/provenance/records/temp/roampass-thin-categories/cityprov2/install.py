import json, pathlib, hashlib, struct, zlib, shutil, subprocess, sys
root=pathlib.Path('/Users/jagermesh/projects/iphone-apps/trailstamp')
base=pathlib.Path('/tmp/roampass-thin-categories/cityprov2')
(base/'installed').mkdir(exist_ok=True)
(base/'thumbs').mkdir(exist_ok=True)
(base/'normalized').mkdir(exist_ok=True)
for id in sys.argv[1:]:
 c=json.loads((base/'candidates'/f'{id}.json').read_text())
 src=pathlib.Path(c['path'])
 dst=root/'Art'/'places'/f'wd_{id}.png'
 assert src.is_file(),src
 assert not dst.exists(),dst
 data=src.read_bytes()
 assert data[:8]==b'\x89PNG\r\n\x1a\n'
 width,height=struct.unpack('>II',data[16:24])
 if (width,height)!=(1672,941):
  assert abs(width-1672)<=2 and abs(height-941)<=2,(width,height)
  src=base/'normalized'/f'{id}.png'
  subprocess.run(['sips','-z','941','1672',c['path'],'--out',str(src)],check=True,capture_output=True)
  data=src.read_bytes()
 assert struct.unpack('>II',data[16:24])==(1672,941)
 pos=8; end=False
 while pos<len(data):
  n=struct.unpack('>I',data[pos:pos+4])[0]
  assert (pos+12+n)<=len(data)
  assert struct.unpack('>I',data[pos+8+n:pos+12+n])[0]==zlib.crc32(data[pos+4:pos+8+n])
  end=data[pos+4:pos+8]==b'IEND'
  pos+=12+n
  if end: break
 assert end and pos==len(data)
 with open(dst,'xb') as f: f.write(data)
 c.update(destination=str(dst),sha256=hashlib.sha256(data).hexdigest(),dimensions=[1672,941])
 (base/'installed'/f'{id}.json').write_text(json.dumps(c,indent=2))
 print(id,dst.stat().st_size,c['sha256'])
