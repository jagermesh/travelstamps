from pathlib import Path
import json,sys,hashlib,struct,zlib,subprocess
root=Path('/tmp/roampass-top300-20261218');batch,*ids=sys.argv[1:];p=root/f'prov-{batch}'
def validate(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n';i=8
 while i+12<=len(b):
  n,t=struct.unpack_from('>I4s',b,i);j=i+n+12;assert j<=len(b) and zlib.crc32(b[i+4:j-4])&0xffffffff==struct.unpack_from('>I',b,j-4)[0];i=j
  if t==b'IEND':assert i==len(b);break
 else:raise ValueError('IEND missing')
 return struct.unpack_from('>II',b,16)
for i in ids:
 d=json.loads((p/'pending'/f'{i}.json').read_text());assert d['id']==f'wd:{i}'
 source=Path(d['source']);b=source.read_bytes();dim=validate(b);d.update(source_sha256=hashlib.sha256(b).hexdigest(),source_dimensions=dim)
 if dim!=(1672,941):
  assert dim in [(1672,940),(1672,942)],dim;out=p/f'normalized-{i}.png';subprocess.run(['sips','-z','941','1672',str(source),'--out',str(out)],check=True,capture_output=True);b=out.read_bytes();dim=validate(b);d['normalization']='One-pixel height technical normalization, original retained'
 assert dim==(1672,941);target=Path('Art/places')/f'wd_{i}.png'; assert not target.exists() and not any(target.parent.glob(f'wd_{i}_*.png'))
 with target.open('xb') as f:f.write(b)
 d.update(master=str(target),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=dim,visual_review='accepted',crc_iend='verified');(p/f'{i}.json').write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n');print(i,d['name'])
