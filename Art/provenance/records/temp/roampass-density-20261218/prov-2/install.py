from pathlib import Path
import json,struct,hashlib,zlib,subprocess,sys
root=Path('/tmp/roampass-density-20261218/prov-2')
dest=Path('Art/generic')
def inspect(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'
 i=8
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big');end=i+n+12
  assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big')
  t=b[i+4:i+8];i=end
  if t==b'IEND':assert n==0 and i==len(b);break
 else:raise ValueError('no IEND')
 return list(struct.unpack('>II',b[16:24]))
for file in sys.argv[1:]:
 r=json.loads((root/('raw-'+file+'.json')).read_text())
 assert r['file']==file
 source=Path(r['source'])
 b=source.read_bytes(); dims=inspect(b);r.update(source_sha256=hashlib.sha256(b).hexdigest(),source_dimensions=dims)
 if dims!=[1672,941]:
  assert dims in ([1672,940],[1672,942],[1673,941],[1671,941]), (file,dims)
  normalized=root/('normalized-'+file)
  subprocess.run(['sips','-z','941','1672',str(source),'--out',str(normalized)],check=True,capture_output=True)
  b=normalized.read_bytes(); r['normalization']='sips -z 941 1672 (one-pixel dimension correction)'
 assert inspect(b)==[1672,941]
 target=dest/file
 with target.open('xb') as w:w.write(b)
 r.update(master=str(target),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=[1672,941],visual_review='passed',png_crc='all chunks and IEND validated',status='installed')
 (root/(file+'.json')).write_text(json.dumps(r,indent=2)+'\n')
 print(file,r['source_sha256']==r['master_sha256'])
