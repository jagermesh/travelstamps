import sys,struct,zlib,hashlib,json,os,shutil,subprocess,tempfile
from pathlib import Path
qid,source=sys.argv[1:]; source=Path(source); dst=Path('Art/places')/f'wd_{qid}.png'; log=Path(__file__).parent/f'{qid}.json'
assert source.exists() and not dst.exists(),(source,dst)
def verify(p):
 b=p.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n'; dim=struct.unpack('>II',b[16:24]); pos=8
 while pos<len(b):
  ln=int.from_bytes(b[pos:pos+4],'big');end=pos+12+ln; assert end<=len(b) and zlib.crc32(b[pos+4:end-4])==int.from_bytes(b[end-4:end],'big');
  if b[pos+4:pos+8]==b'IEND': assert ln==0 and end==len(b); return dim,hashlib.sha256(b).hexdigest()
  pos=end
 raise AssertionError('IEND missing')
dim,orig=verify(source); normalized=False
with tempfile.NamedTemporaryFile(suffix='.png',dir=dst.parent,delete=False) as f: temp=Path(f.name)
try:
 shutil.copyfile(source,temp)
 if dim!=(1672,941):
  assert abs(dim[0]-1672)<=2 and abs(dim[1]-941)<=2,dim
  subprocess.run(['sips','-z','941','1672',str(temp)],check=True,stdout=subprocess.DEVNULL); normalized=True
 finaldim,final=verify(temp); assert finaldim==(1672,941),finaldim
 os.link(temp,dst)
finally: temp.unlink(missing_ok=True)
log.write_text(json.dumps({'id':qid,'source_path':str(source),'source_sha256':orig,'master_path':str(dst),'master_sha256':final,'dimensions':finaldim,'normalized_dimensions':normalized,'generation':'built-in image_gen','visual_checked':True},indent=2))
print(qid,final)
