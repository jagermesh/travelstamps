from pathlib import Path
import sys,json,subprocess,hashlib,struct,zlib,shutil
root=Path('/tmp/roampass-top300-20261218');batch=sys.argv[1];action=sys.argv[2];prov=root/('prov-'+batch);dest=Path('Art/places');rows=[l.split('\t') for l in (root/('batch-'+batch+'.tsv')).read_text().splitlines()]; targets={r[2].split(':')[1]:r for r in rows}
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def check(p):
 b=p.read_bytes();assert b[:8]==b'\x89PNG\r\n\x1a\n';i=8;dims=None
 while i+12<=len(b):
  n,t=struct.unpack('>I4s',b[i:i+8]);end=i+n+12;assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big'),str(p)
  if t==b'IHDR':dims=struct.unpack('>II',b[i+8:i+16])
  if t==b'IEND':assert end==len(b);return dims
  i=end
 raise ValueError('IEND missing '+str(p))
if action=='sheet':
 recs=[]
 for q in targets:
  p=prov/(q+'.json')
  if p.exists() and not (dest/('wd_'+q+'.png')).exists():
   try:r=json.loads(p.read_text());src=Path(r['source']);d=check(src);recs.append((q,src))
   except Exception as e:print('QC unavailable',q,repr(e))
 recs=recs[:12]
 if not recs:print('Nothing pending');sys.exit()
 command=['ffmpeg','-hide_banner','-loglevel','error','-y','-filter_complex_threads','1']
 for q,src in recs:command.extend(['-threads','1','-i',str(src)])
 filters=';'.join(f'[{i}:v]scale=400:225[s{i}]' for i in range(len(recs)))
 if len(recs)>1:
  layout='|'.join(f'{(i%4)*400}_{(i//4)*225}' for i in range(len(recs)))
  filters+=';'+''.join(f'[s{i}]' for i in range(len(recs)))+f'xstack=inputs={len(recs)}:layout={layout}:fill=black[out]'
 else:filters+=';[s0]null[out]'
 out=root/(f'qc-{batch}.jpg');command+=['-filter_complex',filters,'-map','[out]','-frames:v','1','-q:v','3',str(out)]
 subprocess.run(command,check=True);print(out);print('\n'.join(f'{q}\t{targets[q][0]}' for q,_ in recs))
elif action=='install':
 for q in sys.argv[3:]:
  assert q in targets,q; p=prov/(q+'.json');r=json.loads(p.read_text());src=Path(r['source']);r['source_sha256']=sha(src);d=check(src);r['source_dimensions']=d;dst=dest/('wd_'+q+'.png');assert not dst.exists(),dst
  if d==(1672,941):shutil.copyfile(src,dst)
  elif d in {(1672,940),(1672,942)}:
   tmp=prov/(q+'-normalized.png');subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True);assert check(tmp)==(1672,941);shutil.move(tmp,dst);r['normalization']='One-pixel height normalization; original preserved.'
  else:raise ValueError('Unexpected dimensions '+str(d))
  assert check(dst)==(1672,941);r.update(master=str(dst),master_sha256=sha(dst),master_dimensions=[1672,941],visual_qa='pass',mode='built-in OpenAI image generation',png_crc='verified');p.write_text(json.dumps(r,ensure_ascii=False,indent=2));print('installed',q,targets[q][0])
 print('installed total',sum((dest/('wd_'+q+'.png')).exists() for q in targets),'/',len(targets))
elif action=='manifest':
 result=[];seen=set()
 for q in targets:
  d=dest/('wd_'+q+'.png');r=json.loads((prov/(q+'.json')).read_text());assert check(d)==(1672,941) and sha(d)==r['master_sha256'] and sha(Path(r['source']))==r['source_sha256'];assert r['id']==targets[q][2];assert r['master_sha256'] not in seen;seen.add(r['master_sha256']);result.append(r)
 (prov/'manifest.json').write_text(json.dumps(result,ensure_ascii=False,indent=2));print('OK',len(result),'exact IDs, verified CRC, unique hashes and provenance.')
