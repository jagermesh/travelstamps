import pathlib,struct,hashlib,json,shutil,subprocess,sys
for name in sys.argv[1:]:
 src=pathlib.Path('/tmp/roampass-aurora')/(name+'.png'); dest=pathlib.Path('Art/generic')/src.name
 b=src.read_bytes(); w,h=struct.unpack('>II',b[16:24])
 if (w,h)!=(1672,941):
  assert abs(w-1672)<=1 and abs(h-941)<=1
  fix=src.with_suffix('.fixed.png'); subprocess.run(['sips','-z','941','1672',str(src),'--out',str(fix)],check=True,stdout=subprocess.DEVNULL);src=fix;b=src.read_bytes()
 assert struct.unpack('>II',b[16:24])==(1672,941)
 backup=pathlib.Path('/tmp/roampass-aurora')/('original-'+dest.name)
 if not backup.exists():shutil.copyfile(dest,backup)
 shutil.copyfile(src,dest)
 p=pathlib.Path('Art/generic-plan.json'); data=json.loads(p.read_text())
 for x in data:
  if x.get('file')==dest.name:
   x['sha256']=hashlib.sha256(b).hexdigest();x['revision']='2026-12-14: aurora removed outside polar band' if 'boreal' in name else '2026-12-14: aurora reserved for selected polar variants'
 p.write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')
 print('REPLACED',dest)
