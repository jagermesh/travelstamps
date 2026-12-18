from pathlib import Path
from collections import Counter
import re,json,struct,zlib,tempfile

root=Path('/tmp/roampass-mountain-ski')
art=Path('Art/places')
q=Path('support/cities-art-missing.md')
ids={}
for f in [*root.glob('mountain-*.tsv'),*root.glob('ski-*.tsv'),*root.glob('landmark-*.tsv'),*root.glob('lake-*.tsv'),*root.glob('eu-b*.tsv')]:
    for row in f.read_text().splitlines():
        fields=row.split('\t'); ident=fields[1] if f.stem.startswith('eu-') else fields[2]
        ids[ident]=f.stem.startswith('eu-')
def ready(ident):
    f=art/(ident.replace(':','_')+'.png')
    if not f.is_file():return False
    b=f.read_bytes()
    if len(b)<32 or b[:8]!=b'\x89PNG\r\n\x1a\n' or struct.unpack('>II',b[16:24])!=(1672,941): return False
    i=8
    while i+12<=len(b):
        n=int.from_bytes(b[i:i+4],'big'); e=i+12+n
        if e>len(b) or zlib.crc32(b[i+4:e-4])!=int.from_bytes(b[e-4:e],'big'):return False
        if n==0 and b[i+4:i+8]==b'IEND':return e==len(b)
        i=e
    return False
done={ident for ident in ids if ready(ident)}
s=q.read_text(); before=s
s=re.sub(r'^- \[ \] (.*?\b(wd:Q\d+)\)[^\n]*)$', lambda m:'- [x] '+m[1] if m[2] in done else m[0],s,flags=re.M)
city,marker,tail=s.partition('\n---\n')
assert marker and '# Другие места и секции' in tail

def prune_completed(content):
    sections=re.split(r'(?=^## )', content, flags=re.M)
    remaining=[sections[0]]
    removed=[]
    for section in sections[1:]:
        states=re.findall(r'^- \[([ xX])\]',section,re.M)
        if states and all(state.lower()=='x' for state in states):
            removed.append(section.splitlines()[0])
        else:
            remaining.append(section)
    return ''.join(remaining),removed

city,closed_cities=prune_completed(city)
tail,closed_other=prune_completed(tail)
remaining_ids=set(re.findall(r'^- \[ \] .*?\b(wd:Q\d+)\)',city,re.M))
country_count=len(re.findall(r'^## ',city,re.M))
city=re.sub(r'В списке \*\*\d+ секций по странам\*\*\. Число в заголовке страны — размер исходной очереди\. Галочка означает, что именной PNG уже появился в проекте\.', 'Полностью готовые группы удаляются из списка. Число в заголовке страны — размер очереди на момент её создания. Галочка означает, что именной PNG уже появился в проекте.',city)
city=re.sub(r'^\*\*(?:Прогресс по списку|Осталось нарисовать): [^\n]+\*\*\.$',f'**Осталось нарисовать: {len(remaining_ids)} городов в {country_count} секциях по странам**.',city,flags=re.M)
if len(re.findall(r'^- \[[ xX]\] .*?\(wd:Q345204\)',city,re.M))<2:
    city=re.sub(r'^Dakhla \(wd:Q345204\).*?\n\n','',city,flags=re.M)
s=city.rstrip('\n')+'\n'+marker+tail
if s!=before:
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', dir=q.parent, prefix='.cities-art-update-', delete=False) as stream:
        stream.write(s)
        tmp=Path(stream.name)
    if q.read_text()==before:
        tmp.replace(q)
    else:
        tmp.unlink()
        print('Concurrent report edit; will retry next iteration')
landmark_ids={line.split('\t')[2] for f in root.glob('landmark-*.tsv') for line in f.read_text().splitlines()}
lake_ids={line.split('\t')[2] for f in root.glob('lake-*.tsv') for line in f.read_text().splitlines()}
mountain_ids={k for k in ids if not ids[k]}-landmark_ids-lake_ids
print('Mountains/ski:',len(done&mountain_ids),'of',len(mountain_ids),'; Europe:',sum(ids[k] for k in done),'of',sum(ids.values()),'; Landmarks:',len(done&landmark_ids),'of',len(landmark_ids),'; Lakes:',len(done&lake_ids),'of',len(lake_ids),'; closed groups:',len(closed_cities)+len(closed_other))
