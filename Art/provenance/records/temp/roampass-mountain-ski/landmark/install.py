import hashlib,json,pathlib,struct,subprocess,sys,zlib,os,shutil
root=pathlib.Path('/Users/jagermesh/projects/iphone-apps/trailstamp'); work=pathlib.Path('/tmp/roampass-mountain-ski/landmark');
def png_check(p):
 data=p.read_bytes(); assert data[:8]==b'\x89PNG\r\n\x1a\n'; ptr=8; dims=None; end=False
 while ptr<len(data):
  assert ptr+12<=len(data); n=struct.unpack('>I',data[ptr:ptr+4])[0]; tag=data[ptr+4:ptr+8]; finish=ptr+12+n
  assert finish<=len(data); assert zlib.crc32(data[ptr+4:ptr+8+n])==struct.unpack('>I',data[ptr+8+n:finish])[0]
  if tag==b'IHDR': dims=struct.unpack('>II',data[ptr+8:ptr+16])
  if tag==b'IEND': end=True; assert finish==len(data)
  ptr=finish
 assert end and dims
 return dims,hashlib.sha256(data).hexdigest()
for q in sys.argv[1:]:
 meta=json.loads((work/'candidates'/f'{q}.json').read_text()); source=pathlib.Path(meta['path']); dims,sourcehash=png_check(source); dst=root/'Art'/'places'/f'wd_{q}.png';
 if dst.exists(): print(f'{q} already exists'); continue
 tmp=dst.with_suffix('.png.landmark-temp');
 if dims==(1672,941): shutil.copyfile(source,tmp)
 else: subprocess.run(['sips','-z','941','1672',str(source),'--out',str(tmp)],check=True,capture_output=True)
 finaldims,finalhash=png_check(tmp); assert finaldims==(1672,941)
 try: os.link(tmp,dst)
 finally: tmp.unlink(missing_ok=True)
 meta.update({'dimensions':list(finaldims),'original_dimensions':list(dims),'original_sha256':sourcehash,'sha256':finalhash,'destination':str(dst.relative_to(root)),'visual_qa':'accepted; checked by agent'});(work/f'{q}.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)); print('installed',q,meta['name'],dims,finalhash)
