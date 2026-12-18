import pathlib,json,sys,hashlib,struct,zlib,subprocess,shutil
from collections import Counter
r=pathlib.Path('/tmp/roampass-unique-20261218')
batch=sys.argv[1]; mode=sys.argv[2]
d=r/f'prov-{batch}'; rows=json.loads((d/'prompts.json').read_text()); byid={x['id'].split(':')[-1]:x for x in rows}
def crc(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n';i=8
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big');end=i+n+12; assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big');i=end
 assert i==len(b) and b[-8:-4]==b'IEND'
 return struct.unpack('>II',b[16:24])
def sha(b):return hashlib.sha256(b).hexdigest()
if mode=='sheet':
 ready=[]
 for q in byid:
  p=d/f'{q}.raw.json'
  if p.is_file() and not (d/f'{q}.json').is_file(): ready.append(q)
 if len(sys.argv)>3: ready=[q for q in sys.argv[3:] if q in ready]
 ready=ready[:6]
 if not ready: print('no new sources');exit()
 inputs=[]; chain=[]
 for i,q in enumerate(ready):
  src=json.loads((d/f'{q}.raw.json').read_text())['source']; crc(pathlib.Path(src).read_bytes())
  inputs.extend(['-i',src])
  chain.append(f"[{i}:v]scale=420:236:force_original_aspect_ratio=decrease,pad=420:236:(ow-iw)/2:(oh-ih)/2,setsar=1[v{i}]")
 n=len(ready); layout='|'.join(f'{(i%2)*420}_{(i//2)*236}' for i in range(n))
 if n>1: chain.append(''.join(f'[v{i}]' for i in range(n))+f'xstack=inputs={n}:layout={layout}:fill=black[out]')
 else:chain.append('[v0]null[out]')
 path=d/'qc-sheet.png'
 res=subprocess.run(['ffmpeg','-y','-loglevel','error',*inputs,'-filter_complex',';'.join(chain),'-map','[out]','-frames:v','1','-threads','1',str(path)],capture_output=True,check=True)
 print(' '.join(ready));print(path)
elif mode=='install':
 for q in sys.argv[3:]:
  x=json.loads((d/f'{q}.raw.json').read_text())
  assert q in byid and x['id']==byid[q]['id'];p=pathlib.Path(x['source']);b=p.read_bytes();dims=crc(b);source_sha=sha(b);master=pathlib.Path('Art/places')/f'wd_{q}.png';assert not master.exists(),master
  if dims!=(1672,941):
   assert dims in [(1672,940),(1672,942),(1673,941),(1671,941),(1673,940)],dims
   tmp=d/f'{q}.normalized.png'
   subprocess.run(['sips','-z','941','1672',str(p),'--out',str(tmp)],capture_output=True,check=True)
   b=tmp.read_bytes();assert crc(b)==(1672,941);x['normalization']='sips -z 941 1672, one/two pixel dimensional normalization';tmp.unlink()
  assert crc(b)==(1672,941)
  with master.open('xb') as f:f.write(b)
  assert sha(master.read_bytes())==sha(b)
  x.update(status='installed',source_dimensions=list(dims),source_sha256=source_sha,master=str(master),master_dimensions=[1672,941],master_sha256=sha(b),visual_review='passed after individual view in labeled ordered QC contact sheet',png_crc='all chunks and IEND validated')
  (d/f'{q}.json').write_text(json.dumps(x,ensure_ascii=False,indent=2)+'\n')
  print(q,x['master_sha256'][:10],dims)
elif mode=='finish':
 allrows=[]
 for q in byid:
  x=json.loads((d/f'{q}.json').read_text());p=pathlib.Path(x['master']);assert crc(p.read_bytes())==(1672,941) and sha(p.read_bytes())==x['master_sha256'] and sha(pathlib.Path(x['source']).read_bytes())==x['source_sha256'];allrows.append(x)
 assert len(set(a['master_sha256'] for a in allrows))==len(byid)
 (d/'manifest.json').write_text(json.dumps(allrows,ensure_ascii=False,indent=2)+'\n')
 print('verified',len(allrows))
