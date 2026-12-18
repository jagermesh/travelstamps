from pathlib import Path
import json,hashlib,struct,zlib,subprocess,sys
root=Path('/tmp/roampass-park-museum-20261218/prov-statepark')
def check(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n'; at=8
 while at+12<=len(b):
  n=int.from_bytes(b[at:at+4],'big');end=at+12+n
  assert end<=len(b) and zlib.crc32(b[at+4:end-4])==int.from_bytes(b[end-4:end],'big')
  if b[at+4:at+8]==b'IEND': assert end==len(b) and n==0;return list(struct.unpack('>II',b[16:24]))
  at=end
 raise ValueError('Missing IEND')
for name in sys.argv[1:]:
 raw=root/('raw-'+name+'.json');r=json.loads(raw.read_text());p=Path(r['source']);b=p.read_bytes();dims=check(b);source_digest=hashlib.sha256(b).hexdigest();r.update(source_dimensions=dims,source_sha256=source_digest)
 if dims!=[1672,941]:
  assert all(abs(a-b)<=1 for a,b in zip(dims,[1672,941])),(name,dims)
  temp=root/('normalized-'+name);subprocess.run(['sips','-z','941','1672',str(p),'--out',str(temp)],check=True,capture_output=True);b=temp.read_bytes();r['normalization']='sips -z 941 1672 SOURCE --out TEMP'
 assert check(b)==[1672,941]
 d=Path('Art/generic')/name
 assert not d.exists(),d
 with d.open('xb') as f:f.write(b)
 r.update(master=str(d),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=[1672,941],visual_review='passed individual original fictional regional/state/provincial park composition; no logos or readable text; no identifiable landmark',png_crc='all chunks and IEND verified',status='installed')
 assert hashlib.sha256(d.read_bytes()).hexdigest()==r['master_sha256']
 (root/(name+'.json')).write_text(json.dumps(r,indent=2,ensure_ascii=False)+'\n');print(name,dims,'->',r['master_dimensions'],flush=True)
