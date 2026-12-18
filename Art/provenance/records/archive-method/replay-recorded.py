from pathlib import Path
import concurrent.futures,json,hashlib,subprocess,struct
w=Path('/tmp/roampass-provenance-work');items=json.loads((w/'recorded-source-candidates.json').read_text())
def verify(args):
 i,r=args; tested=[]
 for j,c in enumerate(r['candidates']):
  p=Path(c['path']); out=w/f'recorded-replay-{i}-{j}.png';res=subprocess.run(['sips','-z','941','1672',str(p),'--out',str(out)],capture_output=True);computed=hashlib.sha256(out.read_bytes()).hexdigest() if res.returncode==0 and out.is_file() else None
  tested.append({'source':c['path'],'source_sha256':c['source_sha256'],'source_dimensions':c['source_dimensions'],'replayed_sha256':computed,'byte_identical_replay':computed==r['master_sha256']})
  if computed==r['master_sha256']:break
 return {'master':r['master'],'master_sha256':r['master_sha256'],'replay_command':'sips -z 941 1672 SOURCE --out REPLAY','tested':tested,'byte_identical_replay':any(t['byte_identical_replay'] for t in tested)}
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:out=list(ex.map(verify,enumerate(items)))
(w/'recorded-source-replays.json').write_text(json.dumps(out,indent=2)+'\n');print('Exact reproduction:',sum(r['byte_identical_replay'] for r in out),'/',len(out));print('Not reproduced:',[r['master'] for r in out if not r['byte_identical_replay']])
