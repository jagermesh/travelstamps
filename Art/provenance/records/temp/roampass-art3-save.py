import json,hashlib,shutil,pathlib,struct,sys
p=pathlib.Path('Art/art-round-3-plan.json'); a=json.loads(p.read_text()); reg=pathlib.Path('Art/generic/generic.json'); b=json.loads(reg.read_text())
for entry in json.load(sys.stdin):
 if not entry.get('path'): print('FAILED',entry['file']); continue
 x=next(x for x in a if x['file']==entry['file'])
 src=pathlib.Path(entry['path']); dest=pathlib.Path(x['file'])
 if dest.exists(): print('EXISTS',dest); continue
 data=src.read_bytes(); w,h=struct.unpack('>II',data[16:24])
 if (w,h)!=(1672,941) and abs(w-1672)<=1 and abs(h-941)<=1:
  import subprocess,tempfile
  temp=pathlib.Path(tempfile.mkdtemp(prefix='roampass-art-resize-'))/src.name
  subprocess.run(['sips','-z','941','1672',str(src),'--out',str(temp)],check=True,stdout=subprocess.DEVNULL)
  src=temp; data=src.read_bytes()
 assert struct.unpack('>II',data[16:24])==(1672,941),(src,struct.unpack('>II',data[16:24]))
 shutil.copyfile(src,dest); x['status']='done'; x['sha256']=hashlib.sha256(data).hexdigest()
 if x['kind']=='generic' and not any(y['file']==dest.name for y in b): b.append({'biome':x['biome'],'climate':x['climate'],'file':dest.name})
 print('DONE',dest)
 p.write_text(json.dumps(a,indent=2,ensure_ascii=False)+'\n'); reg.write_text(json.dumps(b,indent=2,ensure_ascii=False)+'\n')
import subprocess
subprocess.run(['python3','/tmp/roampass-art3-docs.py'],check=True)
