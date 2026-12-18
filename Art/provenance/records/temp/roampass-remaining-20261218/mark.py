from pathlib import Path
import re,zlib,struct,tempfile,stat
root=Path('/tmp/roampass-remaining-20261218'); report=Path('support/cities-art-missing.md'); art=Path('Art/places')
def ids(file):return {r.split('\t')[2] for r in (root/file).read_text().splitlines()}
cities=ids('all-cities.tsv'); dives=ids('dive_site.tsv'); gardens=ids('garden.tsv'); towers=ids('skyscraper.tsv'); other=ids('all-other.tsv')
def valid(p):
    if not p.is_file():return False
    b=p.read_bytes()
    if len(b)<32 or b[:8]!=b'\x89PNG\r\n\x1a\n' or struct.unpack('>II',b[16:24])!=(1672,941):return False
    i=8
    while i+12<=len(b):
        n=int.from_bytes(b[i:i+4],'big'); end=i+n+12
        if end>len(b) or zlib.crc32(b[i+4:end-4])!=int.from_bytes(b[end-4:end],'big'):return False
        if n==0 and b[i+4:i+8]==b'IEND':return end==len(b)
        i=end
    return False

def ready(id):
    k=id.replace(':','_'); return valid(art/(k+'.png')) or any(valid(p) for p in art.glob(k+'_*.png'))
done={i for i in cities|dives|gardens|towers|other if ready(i)}
old=report.read_text(); s=re.sub(r'^- \[ \] (.*?\b(wd:Q\d+)\)[^\n]*)$',lambda m:'- [x] '+m[1] if m[2] in done else m[0],old,flags=re.M)
city,sep,tail=s.partition('\n---\n'); assert sep

def prune(content):
    parts=re.split(r'(?=^## )',content,flags=re.M); out=[parts[0]]; n=0
    for p in parts[1:]:
        states=re.findall(r'^- \[([ xX])\]',p,re.M)
        if states and all(x.lower()=='x' for x in states):n+=1
        else:out.append(p)
    return ''.join(out),n
city,a=prune(city); tail,b=prune(tail)
pending={m[1] for m in re.finditer(r'^- \[ \] .*?\b(wd:Q\d+)\)',city,re.M)}
count=len(re.findall(r'^## ',city,re.M))
city=re.sub(r'^\*\*Осталось нарисовать: [^\n]+\*\*\.$',f'**Осталось нарисовать: {len(pending)} городов в {count} секциях по странам**.',city,flags=re.M)
s=city.rstrip('\n')+'\n'+sep+tail
if s!=old:
    with tempfile.NamedTemporaryFile(mode='w',encoding='utf-8',dir=report.parent,prefix='.cities-art-update-',delete=False) as f:
        f.write(s); p=Path(f.name)
    p.chmod(stat.S_IMODE(report.stat().st_mode))
    if report.read_text()==old:p.replace(report)
    else:p.unlink(); print('Concurrent edit; retry')
print(f'Cities: {len(done&cities)}/{len(cities)}; dive: {len(done&dives)}/{len(dives)}; gardens: {len(done&gardens)}/{len(gardens)}; towers: {len(done&towers)}/{len(towers)}; other: {len(done&other)}/{len(other)}; removed: {a+b}',flush=True)
