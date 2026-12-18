from pathlib import Path
import json,re,struct,zlib,tempfile,stat
from collections import Counter
root=Path('/tmp/roampass-density-20261218');registry=Path('Art/generic/generic.json');report=Path('support/cities-art-missing.md');rows=[tuple(s.split('\t')) for s in (root/'all.tsv').read_text().splitlines()]
def valid(p):
 if not p.is_file():return False
 b=p.read_bytes();i=8
 if len(b)<32 or b[:8]!=b'\x89PNG\r\n\x1a\n' or struct.unpack('>II',b[16:24])!=(1672,941):return False
 while i+12<=len(b):
  n=int.from_bytes(b[i:i+4],'big');end=i+n+12
  if end>len(b) or zlib.crc32(b[i+4:end-4])!=int.from_bytes(b[end-4:end],'big'):return False
  if n==0 and b[i+4:i+8]==b'IEND':return end==len(b)
  i=end
 return False

def swap(p,old,new):
 if new==old:return
 with tempfile.NamedTemporaryFile(mode='w',encoding='utf-8',dir=p.parent,prefix='.art-update-',delete=False) as f:f.write(new);t=Path(f.name)
 t.chmod(stat.S_IMODE(p.stat().st_mode))
 if p.read_text()==old:t.replace(p)
 else:t.unlink();print('Concurrent edit; retry')
ready=[(f,k,c,s) for f,k,c,s in rows if valid(registry.parent/f)]
old=registry.read_text();reg=json.loads(old);existing={r['file']:r for r in reg};assert len(existing)==len(reg)
for f,k,c,_ in ready:
 spec={'biome':k,'climate':c,'file':f}
 if f in existing:assert existing[f]==spec
 else:reg.append(spec)
swap(registry,old,json.dumps(sorted(reg,key=lambda r:r['file']),indent=2,ensure_ascii=False)+'\n')
registered={r['file'] for r in json.loads(registry.read_text())};counts=Counter(k for f,k,c,_ in ready if f in registered);targets=Counter(k for f,k,c,_ in rows);done={k for k in targets if counts[k]==targets[k]}
s=report.read_text();before=s; m=re.search(r'^### Г\. Общие картинки: плотность[^\n]*\n.*?(?=^### |\Z)',s,re.M|re.S)
if m:
 block=m[0]
 for k in done:block=re.sub(r'^- \[ \] (`'+re.escape(k)+r'`(?::| \(новая категория\):))',r'- [x] \1',block,flags=re.M)
 if len(done)==len(targets):block=''
 s=s[:m.start()]+block+s[m.end():];swap(report,before,s)
print(f'Density: {sum(counts.values())}/{len(rows)}; categories: {len(done)}/{len(targets)}; registry: {len(registered)}',flush=True)
