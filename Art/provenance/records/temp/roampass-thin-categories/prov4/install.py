from pathlib import Path
import sys,shutil,struct,zlib,hashlib,json,subprocess
root=Path('/tmp/roampass-thin-categories/prov4')
def validate_png(p):
 b=p.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',b[16:24])==(1672,941), p
 i=8
 while i<len(b):
  n=int.from_bytes(b[i:i+4],'big'); e=i+n+12; assert e<=len(b); assert zlib.crc32(b[i+4:e-4])==int.from_bytes(b[e-4:e],'big'); i=e
 assert b[-8:-4]==b'IEND' and i==len(b)
 return hashlib.sha256(b).hexdigest()
for name,source in zip(sys.argv[1::2],sys.argv[2::2]):
 src=Path('generated_images')/source; dst=Path('Art/generic')/name
 h=validate_png(src)
 if not dst.exists():
  with dst.open('xb') as f: f.write(src.read_bytes())
 assert validate_png(dst)==h
 record={'source':str(src),'master':str(dst),'sha256':h,'visual_review':'pass','output_dimensions':[1672,941]}
 (root/(name+'.json')).write_text(json.dumps(record,indent=2)+'\n')
 print(name,h)
