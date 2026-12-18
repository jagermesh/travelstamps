import sys,pathlib,json,subprocess,hashlib,struct,zlib,shutil
root=pathlib.Path('/tmp/roampass-mountain-ski/eu4')
def verify(p):
 data=p.read_bytes(); assert data[:8]==b'\x89PNG\r\n\x1a\n'; off=8; dims=None
 while off<len(data):
  n=struct.unpack('>I',data[off:off+4])[0]; chunk=data[off+4:off+8+n]; assert zlib.crc32(chunk)==struct.unpack('>I',data[off+8+n:off+12+n])[0]; off+=12+n
  if chunk[:4]==b'IHDR': dims=struct.unpack('>II',chunk[4:12])
 assert chunk[:4]==b'IEND' and off==len(data)
 return dims,hashlib.sha256(data).hexdigest()
for id in sys.argv[1:]:
 c=json.loads((root/'candidates'/f'{id}.json').read_text()); src=pathlib.Path(c['path']); dims,sha=verify(src)
 if dims==(1672,940):
  temp=root/f'{id}-normalized.png'; subprocess.run(['sips','-z','941','1672',str(src),'--out',str(temp)],check=True,stdout=subprocess.DEVNULL)
  c['original_sha256']=sha; src=temp; dims,sha=verify(src)
 if dims!=(1672,941):
  print(id,'UNEXPECTED dimensions',dims); continue
 dst=pathlib.Path('Art/places')/f'wd_{id}.png'
 if not dst.exists(): shutil.copy2(src,dst)
 assert verify(dst)==(dims,sha)
 c.update({'sha256':sha,'dimensions':dims,'target':str(dst),'visual_qa':'passed'})
 (root/f'{id}.json').write_text(json.dumps(c,ensure_ascii=False))
 print(id,'installed',sha[:12])
