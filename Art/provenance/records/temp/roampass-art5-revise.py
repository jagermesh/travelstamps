import json,hashlib,shutil,pathlib,struct,sys,subprocess,tempfile
p=pathlib.Path('Art/art-round-5-plan.json');rows=json.loads(p.read_text());e=json.load(sys.stdin);x=next(x for x in rows if x['file']==e['file']);src=pathlib.Path(e['path']);dest=pathlib.Path(x['file']);assert x['status']=='revision_pending'
b=src.read_bytes();w,h=struct.unpack('>II',b[16:24])
if (w,h)!=(1672,941):
 assert abs(w-1672)<=1 and abs(h-941)<=1
 t=pathlib.Path(tempfile.mkdtemp(prefix='roampass-art5-revision-'))/src.name;subprocess.run(['sips','-z','941','1672',str(src),'--out',str(t)],check=True,stdout=subprocess.DEVNULL);src=t;b=src.read_bytes()
assert struct.unpack('>II',b[16:24])==(1672,941)
x['original_sha256']=x['sha256'];x['revision']='Remove large foreground traveler; retain original cityscape and painting.';x['revision_source']=str(src)
shutil.copyfile(src,dest);x['sha256']=hashlib.sha256(b).hexdigest();x['status']='done'
p.write_text(json.dumps(rows,indent=2,ensure_ascii=False)+'\n')
print('Revised',dest)
