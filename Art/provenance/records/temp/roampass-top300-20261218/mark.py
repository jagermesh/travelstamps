from pathlib import Path
import re,struct,zlib,tempfile,stat
root=Path('/tmp/roampass-top300-20261218');report=Path('support/cities-art-missing.md');art=Path('Art/places')
ids={r.split('\t')[2] for r in (root/'all.tsv').read_text().splitlines()}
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
def ready(id):
 k=id.replace(':','_');return valid(art/(k+'.png')) or any(valid(p) for p in art.glob(k+'_*.png'))
done={i for i in ids if ready(i)}; old=report.read_text(); s=re.sub(r'^- \[ \] (.*?\((wd:Q\d+),[^\n]*)$',lambda m:'- [x] '+m[1] if m[2] in done else m[0],old,flags=re.M)
# Remove completed subtype subsections while retaining their parent until all 300 are complete.
parts=re.split(r'(?=^#{2,3} )',s,flags=re.M); out=[]; inside=False; removed=0
for p in parts:
 if p.startswith('## '):inside=p.startswith('## Следующая волна индивидуальных картинок')
 if inside and p.startswith('### '):
  states=re.findall(r'^- \[([ xX])\]',p,re.M)
  if states and all(x.lower()=='x' for x in states):removed+=1;continue
 out.append(p)
s=''.join(out)
if done==ids:
 s=re.sub(r'^## Следующая волна индивидуальных картинок[^\n]*\n.*?(?=^## |\Z)','',s,flags=re.M|re.S)
if s!=old:
 with tempfile.NamedTemporaryFile(mode='w',encoding='utf-8',dir=report.parent,prefix='.art-queue-',delete=False) as f:f.write(s);tmp=Path(f.name)
 tmp.chmod(stat.S_IMODE(report.stat().st_mode))
 if report.read_text()==old:tmp.replace(report)
 else:tmp.unlink();print('Concurrent edit; retry')
print(f'Top300: {len(done)}/{len(ids)}; closed subgroups: {removed}',flush=True)
