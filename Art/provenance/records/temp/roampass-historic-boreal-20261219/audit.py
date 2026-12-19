from pathlib import Path
import json,re,collections
ROOT=Path.cwd()
catalog=json.loads((ROOT/'Roampass/Resources/catalog.json').read_text())
by_id={p['id']:p for p in catalog['places']}
swift=(ROOT/'Roampass/Core/Climate.swift').read_text()
def extract_map(name):
 section=swift.split(f'let {name}:',1)[1].split(']',2)[-1] if False else swift.split(f'let {name}:',1)[1].split('\n    ]',1)[0]
 return dict(re.findall(r'"([a-z_]+)": "([a-z_]+)"',section))
biome=extract_map('categories');sub=extract_map('subtypeCategories')
region_section=swift.split('let cityRegionCategories:',1)[1].split('\n    ]',1)[0]
regions={cc:cat for cat,chunk in re.findall(r'"(city[a-z]+)": \[([^\]]*)\]',region_section,re.S) for cc in re.findall(r'"([A-Z]{2})"',chunk)}
assert len(sub)==41 or len(sub)>30
climates=['polar','boreal','temperate','subtropical','tropical']
def climate(lat):
 a=abs(lat)
 return 'tropical' if a<23 else 'subtropical' if a<35 else 'temperate' if a<55 else 'boreal' if a<=66 else 'polar'
bundle=ROOT/'Roampass/Resources/PlaceArt'
available=collections.defaultdict(list)
paths={}
for f in (ROOT/'Art/generic').glob('*.png'):
 m=re.fullmatch(r'([a-z]+)_([a-z]+)_(\d+)\.png',f.name)
 assert m,f
 cat,c,n=m.groups();n=int(n)
 available[cat,c].append(n)
 paths[cat,c,n]=f.name
for v in available.values():v.sort()
def fnv(s):
 h=14695981039346656037
 for b in s.encode():h=((h^b)*1099511628211)&0xffffffffffffffff
 return h
def pick(p):
 c=climate(p['latitude']);category=p['subtype'];cc=(p.get('countryCodes') or [''])[0]
 cats=[]
 if category=='city' and cc in regions:cats.append(regions[cc])
 if category in sub:cats.append(sub[category])
 if p['biome'] in biome:cats.append(biome[p['biome']])
 for cat in cats:
  poss=[x for x in climates if available[cat,x]]
  if not poss:continue
  best=min(poss,key=lambda x:(abs(climates.index(x)-climates.index(c)),abs(climates.index(x)-2),climates.index(x)))
  ns=available[cat,best];n=ns[fnv(p['id'])%len(ns)]
  return paths[cat,best,n],cat,c,best,len(ns)
 return '', '',c,'',0
# Count the active catalog's actual generic assignments after the new masters are bundled.
named=set()
for f in (ROOT/'Art/places').glob('*.png'):
 m=re.fullmatch(r'(wd_Q\d+)(?:_(?:spring|summer|fall|winter))?\.png',f.name)
 if m:named.add(m[1].replace('wd_','wd:',1))
groups=collections.Counter();wanted=collections.Counter();feat=collections.Counter();noart=[]
for p in catalog['places']:
 if p.get('retired') or p['id'] in named:continue
 f,cat,c,best,n=pick(p)
 if f:
  groups[cat,best]+=1
  wanted[cat,c]+=1
  feat[cat,best]+=bool(p.get('ai_featured',False))
 else:noart.append(p['id'])
print('active generic places',sum(groups.values()),'no fallback',len(noart),'named',len(named))
rows=[]
for (cat,cl),count in groups.items():
 n=len(available[cat,cl])
 if n<=3 and (count>=30 or count/n>=15):
  rows.append((cat,cl,n,count,feat[cat,cl],round(count/n,1)))
rows.sort(key=lambda x:(-x[5],-x[3],x[0]))
for r in rows:print(*r)
print('no exact climate (>=15 places):')
missing=sorted([(cat,cl,count) for (cat,cl),count in wanted.items() if not available[cat,cl] and count>=15],key=lambda x:-x[2])
for r in missing:print(*r)
print('divesite:',[(cl,len(available['divesite',cl]),wanted['divesite',cl],groups['divesite',cl]) for cl in climates])
Path('/tmp/roampass-historic-boreal-20261219/audit-results.json').write_text(json.dumps({'groups':rows,'missing':missing,'divesite':[(cl,len(available['divesite',cl]),wanted['divesite',cl],groups['divesite',cl]) for cl in climates],'generic_places':sum(groups.values()),'noart':len(noart)},indent=2))
