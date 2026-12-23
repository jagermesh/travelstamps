import json, sys, pathlib, hashlib, struct, shutil, subprocess, tempfile, fcntl, datetime, re, csv, os
root=pathlib.Path.cwd(); plan=root/'support/analyze/art-production.json'; archive=root/'Art/provenance/records/analyze-2026-12-21'; archive.mkdir(parents=True,exist_ok=True)
records=archive/'generation.jsonl'; lock=archive/'generation.lock'
def png_info(p):
 b=p.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n' and b[12:16]==b'IHDR',p
 return {'sha256':hashlib.sha256(b).hexdigest(),'dimensions':list(struct.unpack('>II',b[16:24])),'bytes':len(b),'c2pa_chunk_present':b'caBX' in b,'c2pa_openai_marker':b'OpenAI' in b}
def write_progress(data):
 temp=plan.with_suffix('.tmp');temp.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n');temp.replace(plan)
 csvpath=plan.with_name('art-progress.csv');temp=csvpath.with_suffix('.tmp');
 with temp.open('w',encoding='utf-8-sig',newline='') as f:
  fields=['key','place_id','name','country_code','priority','status','visual_review','target','sha256','source','error'];w=csv.DictWriter(f,fields,extrasaction='ignore');w.writeheader();w.writerows(data)
 temp.replace(csvpath)
input=json.load(sys.stdin); input=[input] if isinstance(input,dict) else input
with lock.open('a') as lf:
 fcntl.flock(lf,fcntl.LOCK_EX);data=json.loads(plan.read_text());by={r['key']:r for r in data}
 for item in input:
  key=item.get('key') or item.get('id');r=by[key];
  if r['status'] in ('done','already_present'):print('skip',key);continue
  prompt=item['prompt'];r['prompt']=prompt
  if item.get('error'):
   r['error']=str(item['error'])[:1000];r['status']='retry';print('retry',key,r['error'][:160]);continue
  hint=item['output_hint'];m=re.search(r'(exec-[a-f0-9-]+\.png)',hint)
  if not m:print('source missing in response',key);r['status']='retry';r['error']=str(hint)[:500];continue
  # The output path is provided by the image tool; validate the filename and source directory before copying.
  p=root/'generated_images'/m.group(1);assert p.parent.resolve()==(root/'generated_images').resolve(),p
  if not p.is_file():print('source not yet available',key,p);r['status']='retry';r['error']='source file missing';continue
  target=root/r['target']; target.parent.mkdir(parents=True,exist_ok=True)
  if target.exists():
   r['status']='already_present';r['sha256']=png_info(target)['sha256'];print('already present',key);continue
  src=png_info(p);size=src['dimensions'];transform='byte-identical copy'; candidate=p
  if size!=[1672,941]:
   if abs(size[0]/size[1]-1672/941)>0.01:
    r['status']='retry';r['error']=f'Unexpected aspect ratio {size}';print('bad aspect',key,size);continue
   preservation=root/'Art/provenance/originals'/f"{src['sha256']}.png"
   if not preservation.exists():shutil.copy2(p,preservation)
   with tempfile.TemporaryDirectory() as tmp:
    corrected=pathlib.Path(tmp)/'corrected.png';subprocess.run(['sips','-z','941','1672',str(p),'--out',str(corrected)],check=True,capture_output=True)
    assert png_info(corrected)['dimensions']==[1672,941]
    with target.open('xb') as o,corrected.open('rb') as f:shutil.copyfileobj(f,o)
   transform=f'sips resize from {size[0]}x{size[1]} to 1672x941; source bytes preserved at {preservation.relative_to(root)}'
  else:
   with target.open('xb') as o,p.open('rb') as f:shutil.copyfileobj(f,o)
  dst=png_info(target);assert dst['dimensions']==[1672,941];assert transform!='byte-identical copy' or src['sha256']==dst['sha256']
  record={'key':key,'place_id':r['place_id'],'name':r['name'],'country_code':r['country_code'],'source_path':str(p.relative_to(root)),'target_path':str(target.relative_to(root)),'prompt':prompt,'tool':'OpenAI built-in image_gen','source':src,'master':dst,'transformation':transform,'timestamp':datetime.datetime.now(datetime.timezone.utc).isoformat(),'status':'generated_pending_visual_review'}
  with records.open('a',encoding='utf-8') as f:f.write(json.dumps(record,ensure_ascii=False)+'\n')
  r['status']='done';r['sha256']=dst['sha256'];r['source']=str(p.relative_to(root));r['dimensions']=dst['dimensions'];r.pop('error',None)
  print('installed',key,r['target'],dst['sha256'][:12])
 write_progress(data)
