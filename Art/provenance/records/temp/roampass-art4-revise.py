import pathlib,sys,json,hashlib,struct,shutil,subprocess
p=pathlib.Path('Art/art-round-4-plan.json');a=json.loads(p.read_text())
for name in sys.argv[1:]:
 src=pathlib.Path('/tmp/roampass-art4-revisions')/(name+'.png');dest=pathlib.Path('Art/generic')/src.name
 b=src.read_bytes();w,h=struct.unpack('>II',b[16:24])
 if (w,h)!=(1672,941):
  assert abs(w-1672)<=1 and abs(h-941)<=1
  tmp=src.with_suffix('.fixed.png');subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,stdout=subprocess.DEVNULL);src=tmp;b=src.read_bytes()
 assert struct.unpack('>II',b[16:24])==(1672,941)
 backup=src.parent/('original-'+dest.name)
 if not backup.exists():shutil.copyfile(dest,backup)
 shutil.copyfile(src,dest)
 x=next(x for x in a if x['file']==str(dest));x['sha256']=hashlib.sha256(b).hexdigest();x['revision']='Removed decorative flags and pennants with OpenAI image edit; original composition retained.'
p.write_text(json.dumps(a,indent=2,ensure_ascii=False)+'\n')
