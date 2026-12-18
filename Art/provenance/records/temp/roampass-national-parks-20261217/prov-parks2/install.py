from pathlib import Path
import hashlib,struct,zlib,shutil,sys,subprocess,os,tempfile

def check(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'; dims=struct.unpack('>II',b[16:24]); pos=8
 while pos<len(b):
  n=int.from_bytes(b[pos:pos+4],'big'); end=pos+12+n; assert end<=len(b) and zlib.crc32(b[pos+4:end-4])==int.from_bytes(b[end-4:end],'big'); pos=end
 assert b[-8:-4]==b'IEND'; return dims
id,src=sys.argv[1:]; src=Path(src); dest=Path('Art/places')/f'wd_{id}.png'; b=src.read_bytes(); dims=check(b)
assert not dest.exists();
if dims==(1672,941):
 with tempfile.NamedTemporaryFile(dir=dest.parent,prefix='.'+dest.stem,suffix='.png',delete=False) as f:
  f.write(b); t=Path(f.name)
else:
 assert dims==(1672,940),dims
 with tempfile.NamedTemporaryFile(dir=dest.parent,prefix='.'+dest.stem,suffix='.png',delete=False) as f:t=Path(f.name)
 subprocess.run(['sips','-z','941','1672',str(src),'--out',str(t)],check=True)
assert check(t.read_bytes())==(1672,941); os.chmod(t,0o644); os.link(t,dest); t.unlink()
print(id,dims,hashlib.sha256(dest.read_bytes()).hexdigest())
