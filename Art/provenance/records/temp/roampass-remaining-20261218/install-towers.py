from pathlib import Path
import json,hashlib,zlib,struct,shutil,subprocess,sys
root=Path('/tmp/roampass-remaining-20261218'); rows=json.loads(Path(sys.argv[1]).read_text()); q=root/'prov-towers';q.mkdir(exist_ok=True)
def checked(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n';i=8
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big');end=i+n+12;assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big');i=end
 assert b[-8:-4]==b'IEND' and i==len(b)
for r in rows:
 p=Path(r['source']);b=p.read_bytes();checked(b);r['source_sha256']=hashlib.sha256(b).hexdigest(); d=Path('Art/places/wd_'+r['id']+'.png')
 if d.exists():
  assert (q/(r['id']+'.json')).exists(),d
  continue
 if struct.unpack('>II',b[16:24])!=(1672,941):
  assert struct.unpack('>II',b[16:24]) in [(1672,940),(1672,942)],p
  tmp=root/(r['id']+'.png');subprocess.run(['sips','-z','941','1672',str(p),'--out',str(tmp)],check=True,capture_output=True);b=tmp.read_bytes();checked(b);r['normalization']='Resize to 1672×941 for master format'
 assert struct.unpack('>II',b[16:24])==(1672,941);d.write_bytes(b);r.update(master=str(d),sha256=hashlib.sha256(b).hexdigest());(q/(r['id']+'.json')).write_text(json.dumps(r,indent=2));print(d)
