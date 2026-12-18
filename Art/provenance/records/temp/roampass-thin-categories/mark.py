import re,json,struct,zlib,tempfile
from pathlib import Path
from collections import Counter
root=Path('/tmp/roampass-thin-categories')
registry=Path('Art/generic/generic.json')
report=Path('support/cities-art-missing.md')
generic=[tuple(row.split('\t')) for f in sorted(root.glob('generic-*.tsv')) for row in f.read_text().splitlines()]
cities=[tuple(row.split('\t')) for f in sorted(root.glob('cities-*.tsv')) for row in f.read_text().splitlines()]

def ready(path):
    if not path.is_file(): return False
    b=path.read_bytes()
    if len(b)<32 or b[:8]!=b'\x89PNG\r\n\x1a\n' or struct.unpack('>II',b[16:24])!=(1672,941): return False
    at=8
    while at+12<=len(b):
        n=int.from_bytes(b[at:at+4],'big'); end=at+12+n
        if end>len(b) or zlib.crc32(b[at+4:end-4])!=int.from_bytes(b[end-4:end],'big'): return False
        if n==0 and b[at+4:at+8]==b'IEND': return end==len(b)
        at=end
    return False

def swap(path,old,new):
    if old==new: return
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', dir=path.parent, prefix='.'+path.stem+'-',delete=False) as f:
        f.write(new); tmp=Path(f.name)
    if path.read_text()==old: tmp.replace(path)
    else: tmp.unlink(); print('Concurrent edit detected, will retry')

good=[(cat,cl,name) for cat,cl,name in generic if ready(registry.parent/name)]
goodcities={i for _,i,_ in cities if ready(Path('Art/places')/(i.replace(':','_')+'.png')) or any(ready(p) for p in Path('Art/places').glob(i.replace(':','_')+'_*.png'))}
old=registry.read_text(); rows=json.loads(old); existing={x['file']:x for x in rows}
assert len(existing)==len(rows)
for cat,cl,name in good:
    spec={'biome':cat,'climate':cl,'file':name}
    if name in existing: assert existing[name]==spec
    else: rows.append(spec)
new=json.dumps(sorted(rows,key=lambda x:x['file']),indent=2,ensure_ascii=False)+'\n'
swap(registry,old,new)
registered={x['file'] for x in json.loads(registry.read_text())}
counts=Counter(cat for cat,cl,name in good if name in registered); targets=Counter(cat for cat,cl,name in generic)
closed={cat for cat,n in targets.items() if counts[cat]==n}|{'nationalpreserve','nationalseashore','basilica'}
old=report.read_text(); parts=re.split(r'(?=^## )',old,flags=re.M); out=[]
for section in parts:
    if section.startswith('## Новые общие картинки: тонкие категории'):
        section=re.sub(r'^- \[ \] ([a-z]+)\b',lambda m:'- [x] '+m[1] if m[1] in closed else m[0],section,flags=re.M)
    elif section.startswith('## Новые города (правило B'):
        section=re.sub(r'^- \[ \] (.*?\b(wd:Q\d+)\))$',lambda m:'- [x] '+m[1] if m[2] in goodcities else m[0],section,flags=re.M)
    else:
        out.append(section); continue
    states=re.findall(r'^- \[([ xX])\]',section,flags=re.M)
    if not states or any(x==' ' for x in states):out.append(section)
    else: print('Removed completed group:',section.splitlines()[0])
swap(report,old,''.join(out))
print(f'Generic: {len(good)}/{len(generic)}; cities: {len(goodcities)}/{len(cities)}; registry: {len(registered)}',flush=True)
