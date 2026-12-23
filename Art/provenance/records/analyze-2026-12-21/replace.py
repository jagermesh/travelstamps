import json,sys,pathlib,hashlib,struct,shutil,subprocess,tempfile,fcntl,datetime,re
root=pathlib.Path.cwd();plan=root/'support/analyze/art-production.json';archive=root/'Art/provenance/records/analyze-2026-12-21'
def info(p):
 b=p.read_bytes();assert b[:8]==b'\x89PNG\r\n\x1a\n';return {'sha256':hashlib.sha256(b).hexdigest(),'dimensions':list(struct.unpack('>II',b[16:24])),'bytes':len(b),'c2pa_chunk_present':b'caBX' in b,'c2pa_openai_marker':b'OpenAI' in b}
items=json.load(sys.stdin)
with (archive/'generation.lock').open('a') as lf:
 fcntl.flock(lf,fcntl.LOCK_EX);rows=json.loads(plan.read_text());by={x['key']:x for x in rows}
 for rec in items:
  key=rec['key'];x=by[key];assert x['status']=='done';p=root/x['target'];prior=info(p);assert prior['sha256']==x['sha256'];m=re.search(r'exec-[a-f0-9-]+\.png',rec['output_hint']);assert m;src=root/'generated_images'/m.group();new=info(src)
  prior_archive=root/'Art/provenance/originals'/f"{prior['sha256']}.png"
  if not prior_archive.exists():shutil.copy2(p,prior_archive)
  with tempfile.TemporaryDirectory() as td:
   work=pathlib.Path(td)/'image.png'; transform='byte-identical copy';
   if new['dimensions']==[1672,941]:shutil.copy2(src,work)
   elif abs(new['dimensions'][0]/new['dimensions'][1]-1672/941)<0.01:
    original=root/'Art/provenance/originals'/f"{new['sha256']}.png"
    if not original.exists():shutil.copy2(src,original)
    subprocess.run(['sips','-z','941','1672',str(src),'--out',str(work)],check=True,capture_output=True);transform='sips dimension correction, source kept at '+str(original.relative_to(root))
   else:raise ValueError('unexpected dimensions')
   dst=info(work);assert dst['dimensions']==[1672,941];tmp=p.with_suffix('.revision.tmp');shutil.copy2(work,tmp);tmp.replace(p)
  r={'key':key,'name':x['name'],'place_id':x['place_id'],'country_code':x['country_code'],'target_path':x['target'],'source_path':str(src.relative_to(root)),'tool':'OpenAI built-in image_gen','prompt':rec['prompt'],'source':new,'master':dst,'transformation':transform,'prior_master':prior,'prior_master_archived_at':str(prior_archive.relative_to(root)),'reason':'Geographic accuracy review revision','timestamp':datetime.datetime.now(datetime.timezone.utc).isoformat(),'status':'revision_generated_pending_visual_review'}
  with (archive/'generation.jsonl').open('a') as f:f.write(json.dumps(r,ensure_ascii=False)+'\n')
  x.update(prompt=rec['prompt'],source=str(src.relative_to(root)),sha256=dst['sha256'],dimensions=dst['dimensions'],visual_review='revision_pending'); print('replaced',key,dst['sha256'][:12])
 tmp=plan.with_suffix('.tmp');tmp.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n');tmp.replace(plan)
