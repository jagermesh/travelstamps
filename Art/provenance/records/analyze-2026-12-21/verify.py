from pathlib import Path
import json, csv, hashlib, struct, zlib, collections, datetime, os
root=Path.cwd();base=root/'support/analyze';archive=root/'Art/provenance/records/analyze-2026-12-21';plan=json.loads((base/'art-production.json').read_text());catalog=json.loads((root/'Roampass/Resources/catalog.json').read_text()); ids={p['id'] for p in catalog['places']}; records=[json.loads(l) for l in (archive/'generation.jsonl').open() if l.strip()];last={x['key']:x for x in records};reviews=[json.loads(l) for l in (archive/'visual-review.jsonl').open() if l.strip()];latest_reviews={x['key']:x for x in reviews};stats=collections.Counter(x['status'] for x in plan);errs=[];hashes=collections.defaultdict(list)
assert len(plan)==749 and len({x['key'] for x in plan})==749 and len({x['target'] for x in plan})==749
assert sum(not x['key'].startswith('candidate:') for x in plan)==669
assert sum(x['key'].startswith('candidate:') for x in plan)==80
relocation_path = archive/'relocations.jsonl'
relocations = [json.loads(line) for line in relocation_path.open() if line.strip()] if relocation_path.exists() else []
relocated = {record['key']: record for record in relocations}
assert len(relocated) == len(relocations)

def png(p):
 b=p.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n'; assert b[12:16]==b'IHDR'; dims=struct.unpack('>II',b[16:24]);off=8;end=False
 while off<len(b):
  n=struct.unpack('>I',b[off:off+4])[0];kind=b[off+4:off+8];data=b[off+8:off+8+n];crc=struct.unpack('>I',b[off+8+n:off+12+n])[0];assert len(data)==n and zlib.crc32(kind+data)&0xffffffff==crc, (p,kind)
  off+=12+n
  if kind==b'IEND':end=True;assert off==len(b);break
 assert end,p
 return {'sha256':hashlib.sha256(b).hexdigest(),'dimensions':list(dims),'bytes':len(b),'c2pa_chunk_present':b'caBX' in b,'c2pa_openai_marker':b'OpenAI' in b}
for x in plan:
 try:
  if x['status']!='done':raise AssertionError('unfinished '+x['status'])
  if x['visual_review']!='passed':raise AssertionError('visual review pending')
  if x['place_id']:
   assert x['place_id'] in ids and x['target']==f"Art/places/{x['place_id'].replace(':','_',1)}.png"
  else: assert x['target'].startswith('support/analyze/new-place-art/')
  master=png(root/x['target']);assert master['dimensions']==[1672,941]; assert master['sha256']==x['sha256']; hashes[master['sha256']].append(x['key']);rec=last[x['key']];assert rec['prompt']==x['prompt'] and rec['master']['sha256']==master['sha256']
  relocation = relocated.get(x['key'])
  if relocation:
   assert x['key'].startswith('candidate:') and relocation['place_id']==x['place_id']
   assert relocation['original_path']==rec['target_path'] and relocation['current_path']==x['target']
   assert relocation['sha256']==master['sha256']
  else:
   assert rec['target_path']==x['target']
  source_path=root/rec['source_path']; source_path=source_path if source_path.exists() else (root/x['target'] if rec['source']['sha256']==master['sha256'] else root/'Art/provenance/originals'/f"{rec['source']['sha256']}.png");source=png(source_path);assert source['sha256']==rec['source']['sha256'];assert latest_reviews[x['key']]['sha256']==master['sha256']
 except Exception as e:errs.append({'key':x['key'],'error':repr(e)})
for h,ks in hashes.items():
 if len(ks)>1:errs.append({'keys':ks,'error':'identical master hash'})
print('status',dict(stats),'validated unique images',len(hashes),'errors',len(errs),'latest reviews',len(latest_reviews));print('errors',errs[:20]);
if errs:raise SystemExit(1)
fields=['key','place_id','name','country_code','priority','status','visual_review','target','sha256','source','error']
with (base/'art-progress.csv').open('w',encoding='utf-8-sig',newline='') as f:w=csv.DictWriter(f,fields,extrasaction='ignore');w.writeheader();w.writerows(plan)
new=[x for x in plan if x['key'].startswith('candidate:')];fields=['country_code','name','subtype','file','stable_place_id','sha256','visual_review','source_urls','current_path']
with (base/'new-place-art/manifest.csv').open('w',encoding='utf-8-sig',newline='') as f:
 w=csv.DictWriter(f,fields);w.writeheader()
 for x in new:w.writerow(dict(country_code=x['country_code'],name=x['name'],subtype=x['subtype'],file=Path(relocated.get(x['key'],{}).get('original_path',x['target'])).name,stable_place_id=x.get('place_id') or '',sha256=x['sha256'],visual_review=x['visual_review'],source_urls=' | '.join(x['source_links']),current_path=x['target']))
summary={'requested':749,'existing_named':669,'new_place_drafts':80,'drafts_linked_to_catalog':len(relocated),'drafts_awaiting_catalog':len(new)-len(relocated),'completed':len(plan),'independently_reviewed_and_final_revisions_accepted':len(latest_reviews),'generation_events':len(records),'revision_events':len(records)-len(plan),'source_art_format':'1672x941 PNG','master_bytes':sum((root/x['target']).stat().st_size for x in plan),'source_openai_marker_count':sum(bool(last[x['key']]['source']['c2pa_openai_marker']) for x in plan),'validation_errors':errs,'validated_utc':datetime.datetime.now(datetime.timezone.utc).isoformat()}
(archive/'summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2)+'\n');print(json.dumps(summary,ensure_ascii=False,indent=2))
