import hashlib,json,pathlib,sys,struct,zlib,subprocess
base=pathlib.Path('/tmp/roampass-singleton-art/c')
for q in sys.argv[1:]:
 meta=json.loads((base/'candidates'/f'{q}.json').read_text())
 src=pathlib.Path(meta['path'])
 dst=pathlib.Path('Art/places')/f'wd_{q}.png'
 x=src.read_bytes()
 assert x.startswith(b'\x89PNG\r\n\x1a\n')
 w,h=struct.unpack('>II',x[16:24]); meta['source_dimensions']=[w,h]
 if (w,h)!=(1672,941):
  assert abs(w-1672)<3 and abs(h-941)<3,(w,h)
  tmp=base/f'resize_{q}.png'
  subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True)
  x=tmp.read_bytes()
 assert struct.unpack('>II',x[16:24])==(1672,941)
 i=8
 while i<len(x):
  n=int.from_bytes(x[i:i+4],'big');end=i+12+n
  assert end<=len(x) and zlib.crc32(x[i+4:end-4])==int.from_bytes(x[end-4:end],'big')
  if x[i+4:i+8]==b'IEND':
   assert end==len(x) and n==0
   break
  i=end
 else:raise AssertionError('Missing IEND')
 with dst.open('xb') as f:f.write(x)
 meta.update(output=str(dst),sha256=hashlib.sha256(x).hexdigest(),dimensions=[1672,941])
 (base/f'{q}.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
 print(dst)
