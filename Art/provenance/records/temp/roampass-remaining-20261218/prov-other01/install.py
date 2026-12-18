from pathlib import Path
import struct,zlib,hashlib,shutil,json,sys,subprocess
path=Path(sys.argv[1]); entry=json.loads(path.read_text())
source=Path(entry['source']); dest=Path('Art/places/wd_'+entry['id']+'.png')
assert not dest.exists(),dest

def inspect(p):
 b=p.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n',p
 dims=struct.unpack('>II',b[16:24]); i=8
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big'); e=i+12+n
  assert e<=len(b) and zlib.crc32(b[i+4:e-4])==int.from_bytes(b[e-4:e],'big'),p
  if n==0 and b[i+4:i+8]==b'IEND':
   assert e==len(b),p
   return dims, hashlib.sha256(b).hexdigest()
  i=e
 raise AssertionError('No IEND: '+str(p))

dims,sourcehash=inspect(source)
if dims==(1672,941):
 shutil.copyfile(source,dest)
else:
 assert abs(dims[0]/dims[1]-1672/941)<0.015,(source,dims)
 temp=path.parent/(entry['id']+'.normalized.png')
 subprocess.run(['sips','--resampleHeightWidth','941','1672',str(source),'--out',str(temp)],check=True,capture_output=True)
 assert inspect(temp)[0]==(1672,941)
 shutil.copyfile(temp,dest)
mdims,masterhash=inspect(dest); assert mdims==(1672,941)
entry.update(master=str(dest),source_dimensions=dims,source_sha256=sourcehash,master_sha256=masterhash,master_dimensions=mdims)
path.write_text(json.dumps(entry,indent=2,ensure_ascii=False)+'\n')
print(entry['id'],entry['name'],mdims,masterhash[:12])
