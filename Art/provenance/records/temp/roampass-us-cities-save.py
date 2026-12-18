import json,hashlib,shutil,pathlib,struct,sys,subprocess,tempfile,re,collections
root=pathlib.Path('.'); p=root/'Art/art-us-cities-plan.json'; a=json.loads(p.read_text()); reg=root/'Art/generic/generic.json'; b=json.loads(reg.read_text())
entry=json.load(sys.stdin); x=next(x for x in a if x['file']==entry['file']);src=pathlib.Path(entry['path']);dest=root/x['file']
if dest.exists(): raise SystemExit('Refusing to overwrite existing master '+str(dest))
data=src.read_bytes();w,h=struct.unpack('>II',data[16:24])
if (w,h)!=(1672,941) and abs(w-1672)<=1 and abs(h-941)<=1:
 t=pathlib.Path(tempfile.mkdtemp(prefix='roampass-us-cities-'))/src.name
 subprocess.run(['sips','-z','941','1672',str(src),'--out',str(t)],check=True,stdout=subprocess.DEVNULL);src=t;data=src.read_bytes()
assert struct.unpack('>II',data[16:24])==(1672,941),(src,w,h)
shutil.copyfile(src,dest);x['status']='done';x['sha256']=hashlib.sha256(data).hexdigest();x['generated_source']=str(pathlib.Path(entry['path']))
if x['kind']=='generic':
 assert not any(y['file']==dest.name for y in b)
 b.append({'biome':x['biome'],'climate':x['climate'],'file':dest.name})
p.write_text(json.dumps(a,indent=2,ensure_ascii=False)+'\n');reg.write_text(json.dumps(b,indent=2,ensure_ascii=False)+'\n')
d=root/'docs/art-style.md';s=d.read_text();climates=['polar','boreal','temperate','subtropical','tropical'];c=collections.Counter((r['biome'],r['climate']) for r in b);order=list(dict.fromkeys(r['biome'] for r in b));n=len(list((root/'Art/places').glob('*.png')))
table='| Art category | Polar | Boreal | Temperate | Subtropical | Tropical |\n| --- | ---: | ---: | ---: | ---: | ---: |\n'
for k in order:table+='| '+k+' | '+' | '.join(str(c[k,y]) if c[k,y] else '–' for y in climates)+' |\n'
table+='| **Total** | '+' | '.join('**'+str(sum(c[k,y] for k in order))+'**' for y in climates)+' |'
s=re.sub(r'The generic artwork registry comprises \d+ distinct variants in \d+ art-category/climate groups:',f'The generic artwork registry comprises {len(b)} distinct variants in {len(c)} art-category/climate groups:',s)
s=re.sub(r'\| Art category \| Polar[^\n]*\n(?:\|[^\n]*\n)+',table+'\n',s,count=1)
s=re.sub(r'The named master collection contains \d+ individually generated PNG compositions',f'The named master collection contains {n} individually generated PNG compositions',s)
s=re.sub(r'\d+ files at the time of writing',f'{n} files at the time of writing',s)
s=re.sub(r'(generic art-category/climate illustrations.*?, )\d+ files\)',lambda m:m.group(1)+f'{len(b)} files)',s)
s=s.replace(' and `Art/art-round-5-plan.json`;',', `Art/art-round-5-plan.json` and `Art/art-us-cities-plan.json`;')
d.write_text(s)
print('DONE',dest)
if pathlib.Path('/tmp/roampass-us-cities-pause').exists(): raise SystemExit(75)
