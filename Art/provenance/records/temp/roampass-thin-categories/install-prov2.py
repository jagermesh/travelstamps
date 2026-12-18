import json,sys,struct,zlib,hashlib,subprocess,pathlib,tempfile
rows=json.loads(sys.argv[1]); root=pathlib.Path('Art/generic'); prov=pathlib.Path('/tmp/roampass-thin-categories/prov2');prov.mkdir(exist_ok=True)
def validate(data):
 assert data[:8]==b'\x89PNG\r\n\x1a\n'; assert struct.unpack('>II',data[16:24])==(1672,941)
 j=8
 while j<len(data):
  n=struct.unpack('>I',data[j:j+4])[0]; kind=data[j+4:j+8]; end=j+8+n; assert end+4<=len(data); assert zlib.crc32(data[j+4:end])==struct.unpack('>I',data[end:end+4])[0]; j=end+4
  if kind==b'IEND': assert j==len(data); return
 raise AssertionError('No IEND')
for r in rows:
 src=pathlib.Path(r['src']); dest=root/r['f']; assert not dest.exists(); data=src.read_bytes(); source_digest=hashlib.sha256(data).hexdigest()
 if struct.unpack('>II',data[16:24])!=(1672,941):
  with tempfile.TemporaryDirectory(prefix='np-') as td:
   t=pathlib.Path(td)/'resized.png';subprocess.run(['sips','-z','941','1672',str(src),'--out',str(t)],check=True,capture_output=True);data=t.read_bytes()
 validate(data); dest.open('xb').write(data)
 r.update(source_sha256=source_digest,sha256=hashlib.sha256(data).hexdigest(),master=str(dest)); (prov/(dest.stem+'.json')).write_text(json.dumps(r,indent=2))
 print(dest)
