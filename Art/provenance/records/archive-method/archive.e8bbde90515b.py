from pathlib import Path
from collections import defaultdict,Counter
import json,hashlib,shutil,re,datetime,stat,os
root=Path.cwd(); work=Path('/tmp/roampass-provenance-work'); archive=root/'Art/provenance'; records_dir=archive/'records'; archive.mkdir(exist_ok=True); records_dir.mkdir(exist_ok=True)

def sha(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for chunk in iter(lambda:f.read(1024*1024),b''):h.update(chunk)
 return h.hexdigest()
def write_jsonl(p,rows):
 tmp=p.with_suffix(p.suffix+'.tmp');tmp.write_text(''.join(json.dumps(r,ensure_ascii=False,sort_keys=True)+'\n' for r in rows),encoding='utf-8');tmp.replace(p)
def load_jsonl(p):return [json.loads(l) for l in p.read_text().splitlines() if l.strip()]

assets=load_jsonl(work/'assets.jsonl'); originals=load_jsonl(work/'originals.jsonl'); asset_by_path={a['path']:a for a in assets}; asset_by_basename=defaultdict(list); asset_by_hash=defaultdict(list); orig_by_path={a['path']:a for a in originals}; orig_by_hash=defaultdict(list)
for a in assets:asset_by_basename[Path(a['path']).name].append(a['path']);asset_by_hash[a['sha256']].append(a['path'])
for o in originals:orig_by_hash[o['sha256']].append(o['path'])

# Preserve every distinct generated original not already represented by an identical project master.
orig_dir=archive/'originals'; orig_dir.mkdir(exist_ok=True)
for o in originals:
 matched=asset_by_hash.get(o['sha256'],[]);o['identical_project_assets']=matched
 if matched:o['preserved_at']=matched[0]
 else:
  target=orig_dir/(o['sha256']+Path(o['path']).suffix)
  if not target.exists():
   shutil.copyfile(root/o['path'],target);assert sha(target)==o['sha256'],target
  o['preserved_at']=str(target.relative_to(root))

# Snapshot only project-local artwork production records, never unrelated chat or build logs.
folders=['roampass-ch-ua-cities','roampass-city-de-me','roampass-city-us-ca','roampass-dca-fix','roampass-film-art','roampass-film-art-next','roampass-film-final17','roampass-film-finish','roampass-film-full','roampass-film-resume','roampass-film-sheets-review','roampass-generic-final-section','roampass-heritage-art','roampass-lakes-batch','roampass-last-two-lakes','roampass-mountain-ski','roampass-national-parks-20261217','roampass-national-parks-review','roampass-norway-art','roampass-recover','roampass-remaining-20261218','roampass-singleton-art','roampass-streets-art','roampass-thin-categories','roampass-top300-20261218','roampass-next300-20261218','roampass-unique-20261218','roampass-regional-cities-20261218','roampass-park-museum-20261218','roampass-density-20261218','roampass-badge-kits-20261218','roampass-rank-kits-20261218','roampass-art-repairs-20261219','roampass-historic-boreal-20261219','roampass-ukraine-cities-20261219','roampass-new-places-20261221','roampass-badge-export-20261221']
text_ext={'.json','.jsonl','.tsv','.csv','.txt','.md','.py','.log'}
record_sources=[]
for name in folders:
 for p in sorted((Path('/tmp')/name).rglob('*')):
  if p.is_file() and p.suffix.lower() in text_ext and p.stat().st_size<5_000_000:
   record_sources.append((p,'temp/'+str(p.relative_to('/tmp'))))
for p in sorted(Path('/tmp').glob('roampass-*')):
 if p.is_file() and p.suffix.lower() in text_ext- {'.log'} and p.stat().st_size<5_000_000:
  t=p.read_text(errors='ignore').lower()
  if any(k in t for k in ['generated_images','image_gen','painterly','sha256','provenance','travel-postcard']):record_sources.append((p,'temp/'+p.name))
for p in sorted((root/'Art').glob('*.json')):record_sources.append((p,'project/'+str(p.relative_to(root))))
for p in sorted((root/'docs').glob('*art*.md')):record_sources.append((p,'project/'+str(p.relative_to(root))))
for p in [root/'Art/generic/generic.json',root/'Art/art-country-category-audit.csv',root/'Art/postcards/README.md',root/'Art/badges/README.md',root/'Art/badges/styles.json',root/'Art/ranks/README.md',root/'Art/ranks/styles.json',root/'docs/art-priority.csv',root/'Scripts/opinions/art-plan-top.md',root/'Scripts/opinions/art-plan-interests.md']:
 if p.is_file():record_sources.append((p,'project/'+str(p.relative_to(root))))
for p in sorted(work.glob('*.py')):record_sources.append((p,'archive-method/'+p.name))
record_inventory=[]
for src,rel in record_sources:
 dest=records_dir/rel; digest=sha(src)
 if dest.exists() and sha(dest)!=digest:dest=dest.with_name(dest.stem+'.'+digest[:12]+dest.suffix)
 if not dest.exists():dest.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,dest)
 assert sha(dest)==digest,dest
 record_inventory.append({'record':str(dest.relative_to(archive)),'source_location':str(src.relative_to(root)) if src.is_relative_to(root) else str(src),'sha256':digest,'bytes':src.stat().st_size})
# Include any earlier snapshot retained during a subsequent refresh in the record inventory.
seen={r['record'] for r in record_inventory}
for p in sorted(records_dir.rglob('*')):
 if p.is_file() and str(p.relative_to(archive)) not in seen:record_inventory.append({'record':str(p.relative_to(archive)),'sha256':sha(p),'bytes':p.stat().st_size,'retained_previous_snapshot':True})
write_jsonl(archive/'record-files.jsonl',sorted(record_inventory,key=lambda r:r['record']))

# Extract prompt/evidence rows from structured records, preserving original path and JSON pointer.
# A file name alone links a historical record, never establishes that it describes the final bytes.
ref_rows=[]; linked=defaultdict(list); source_links=defaultdict(set); source_file_index={}; supplemental=[]
asset_hash_pattern=re.compile(r'^[0-9a-fA-F]{64}$'); qid_pattern=re.compile(r'^(?:wd:|wd_)?(Q\d+)$'); gen_pattern=re.compile(r'generated_images/[^\s\"\']+?\.png',re.I)
source_key=re.compile(r'(source|original|path|hint|revision|input|reference|generated)',re.I)

def candidate_asset(value):
 if not isinstance(value,str) or '\n' in value or len(value)>1024:return []
 v=value.replace('\u005c','/'); v=v.removeprefix(str(root)+'/')
 if v in asset_by_path:return [v]
 if v.startswith('Art/generic-drafts/'):
  w=v.replace('Art/generic-drafts/','Art/generic/',1)
  if w in asset_by_path:return [w]
 # Only explicit Art path or an asset basename, never source directories or textual prompt examples.
 if '/' in v and not v.startswith('Art/') and not v.startswith('Roampass/'):return []
 if v.endswith('.png') and len(asset_by_basename.get(Path(v).name,[]))==1:return asset_by_basename[Path(v).name]
 if qid_pattern.fullmatch(v):
  p='Art/places/wd_'+qid_pattern.fullmatch(v)[1]+'.png';return [p] if p in asset_by_path else []
 if re.fullmatch(r'[a-z]+_[a-z]+_\d{2}',v):
  p='Art/generic/'+v+'.png';return [p] if p in asset_by_path else []
 return []

def source_info(value):
 if not isinstance(value,str):return []
 matches=[]
 for m in gen_pattern.findall(value):
  if m in orig_by_path:matches.append(orig_by_path[m])
 # Record paths to generated or intermediate originals living in the temp directories.
 if value.startswith('/tmp/roampass-') and value.endswith('.png') and '\n' not in value and len(value)<1024:
  p=Path(value)
  if p.is_file():
   if value not in source_file_index:
    digest=sha(p); matches_asset=asset_by_hash.get(digest,[]); target=orig_dir/(digest+'.png');
    if not matches_asset and not target.exists():shutil.copyfile(p,target);assert sha(target)==digest
    info={'path':value,'sha256':digest,'bytes':p.stat().st_size,'identical_project_assets':matches_asset,'preserved_at':matches_asset[0] if matches_asset else str(target.relative_to(root)),'kind':'recorded_temporary_source'}
    source_file_index[value]=info;supplemental.append(info)
   matches.append(source_file_index[value])
 return matches

def walk(obj,ptr,record,context_key=''):
 if isinstance(obj,list):
  for i,x in enumerate(obj):walk(x,ptr+'/'+str(i),record,context_key)
 elif isinstance(obj,dict):
  values={k:v for k,v in obj.items() if isinstance(v,str)}; prompts={k:v for k,v in values.items() if ('prompt' in k.lower() or k in ('revision','instruction')) and v.strip()}; hashes={k:v.lower() for k,v in values.items() if asset_hash_pattern.fullmatch(v)}
  sources={}
  for k,v in values.items():
   if source_key.search(k) or 'generated_images/' in v:
    for x in source_info(v):sources[x['path']]=x
  if prompts or hashes or sources:
   candidates=set(); direct_hashes=set(hashes.values()); source_hashes={x['sha256'] for x in sources.values()}
   for k,v in values.items():
    if k.lower() in {'id','qid','place_id','placeid','k','file','filename','target','destination','dest','master','master_path','output','output_path','asset','asset_path','name'}:candidates.update(candidate_asset(v))
   if context_key:candidates.update(candidate_asset(context_key))
   for h in direct_hashes|source_hashes:candidates.update(asset_by_hash.get(h,[]))
   if candidates or sources or prompts:
    entry={'record':record,'json_pointer':ptr or '/', 'prompts':prompts,'recorded_hashes':hashes,'source_paths':sorted(sources),'source_hashes':{k:x['sha256'] for k,x in sorted(sources.items())},'asset_links':[]}
    for p in sorted(candidates):
     h=asset_by_path[p]['sha256'];kind='hash_matches_record' if h in direct_hashes else 'byte_identical_source' if h in source_hashes else 'asset_name_only'
     entry['asset_links'].append({'asset':p,'match':kind}); linked[p].append((len(ref_rows),kind,bool(prompts),bool(sources)))
     for src in sources.values():source_links[src['path']].add(p)
    ref_rows.append(entry)
  for k,v in obj.items():
   if isinstance(v,(dict,list)):walk(v,ptr+'/'+k.replace('~','~0').replace('/','~1'),record,k)
for r in sorted(record_inventory,key=lambda x:x['record']):
 p=archive/r['record']
 try:
  if p.suffix=='.json':walk(json.loads(p.read_text()),'',r['record'])
  elif p.suffix=='.jsonl':
   for i,l in enumerate(p.read_text().splitlines()):walk(json.loads(l),'/'+str(i),r['record'])
 except (ValueError,UnicodeDecodeError):continue
for i,row in enumerate(ref_rows):row['record_index']=i
write_jsonl(archive/'generation-records.jsonl',ref_rows)
for o in originals+supplemental:o['linked_assets_from_records']=sorted(source_links.get(o['path'],set()))
write_jsonl(archive/'originals.jsonl',originals+supplemental)
replay_rows=[]
for replay_file in ['recovered-sources.json','recorded-source-replays.json']:
 f=archive/replay_file
 if f.is_file():
  for item in json.loads(f.read_text()):
   if item.get('byte_identical_replay'):
    replay_rows.append((replay_file,item))
replays_by_asset=defaultdict(list)
for replay_file,item in replay_rows:
 if item['master'] in asset_by_path and asset_by_path[item['master']]['sha256']==item['master_sha256']:
  replays_by_asset[item['master']].append({'record':replay_file,'master_sha256':item['master_sha256']})
for a in assets:
 a['verified_transformation_records']=replays_by_asset.get(a['path'],[])
 matches=linked.get(a['path'],[]);a['identical_generation_outputs']=orig_by_hash.get(a['sha256'],[]);a['record_indexes']=[x[0] for x in matches];a['matched_hash_record_indexes']=[x[0] for x in matches if x[1]!='asset_name_only'];a['prompt_record_indexes']=[x[0] for x in matches if x[2]];a['hash_linked_prompt_record_indexes']=[x[0] for x in matches if x[2] and x[1]!='asset_name_only'];a['source_record_indexes']=[x[0] for x in matches if x[3]]
write_jsonl(archive/'assets.jsonl',assets)
main=[a for a in assets if a['path'].startswith(('Art/places/','Art/generic/'))];uncabx=[a for a in main if not a.get('c2pa_openai_marker')]
write_jsonl(archive/'missing-prompt-records.jsonl',[{'path':a['path'],'sha256':a['sha256'],'identical_generation_outputs':a['identical_generation_outputs'],'c2pa_openai_marker':a.get('c2pa_openai_marker',False),'record_indexes':a['record_indexes'],'verified_transformation_records':a['verified_transformation_records']} for a in main if not a['prompt_record_indexes']])
coverage={'art_assets':len(assets),'place_and_generic_masters':len(main),'original_generated_pngs':len(originals),'unique_originals_not_matching_master':len({o['sha256'] for o in originals if not o['identical_project_assets']}),'supplemental_temp_sources':len(supplemental),'raw_record_files':len(record_inventory),'indexed_records':len(ref_rows),'prompt_records':sum(bool(r['prompts']) for r in ref_rows),'masters_with_prompt_record':sum(bool(a['prompt_record_indexes']) for a in main),'masters_with_hash_linked_prompt_record':sum(bool(a['hash_linked_prompt_record_indexes']) for a in main),'masters_with_identical_generated_original':sum(bool(a['identical_generation_outputs']) for a in main),'masters_with_c2pa_openai_marker':sum(bool(a.get('c2pa_openai_marker')) for a in main),'masters_without_c2pa':len(uncabx),'without_c2pa_with_source_record':sum(bool(a['source_record_indexes']) for a in uncabx),'without_c2pa_with_hash_matched_record':sum(bool(a['matched_hash_record_indexes']) for a in uncabx),'without_c2pa_with_verified_reproduction':sum(bool(a['verified_transformation_records']) for a in uncabx),'without_c2pa_without_source_record':[a['path'] for a in uncabx if not a['source_record_indexes'] and not a['identical_generation_outputs'] and not a['verified_transformation_records']]}
(archive/'summary.json').write_text(json.dumps(coverage,indent=2,ensure_ascii=False)+'\n');print(json.dumps(coverage,indent=2,ensure_ascii=False),flush=True)
