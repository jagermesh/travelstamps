import argparse,hashlib,json,pathlib,shutil,struct,subprocess,tempfile,re
p=argparse.ArgumentParser()
p.add_argument('ids',nargs='+')
p.add_argument('--recover',action='store_true')
args=p.parse_args()
root=pathlib.Path('/tmp/roampass-film-finish/c')
for q in args.ids:
 assert re.fullmatch(r'Q\d+',q)
 c=root/'candidates'/f'{q}.json'
 if args.recover:
  for d in (pathlib.Path('/tmp/roampass-film-resume'),pathlib.Path('/tmp/roampass-film-full')):
   for f in sorted(d.rglob('*.json')):
    if f.stem not in (q,f'wd_{q}'):continue
    z=json.loads(f.read_text())
    x=z.get('path') or z.get('source') or z.get('generated_source')
    if x and pathlib.Path(x).is_file():
     r=dict(z,path=x)
     break
   else:continue
   break
  else:raise RuntimeError(q)
 else:r=json.loads(c.read_text())
 src=pathlib.Path(r['path'])
 dst=pathlib.Path(f'Art/places/wd_{q}.png')
 if dst.exists():
  print(dst,'already present')
  continue
 b=src.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n'
 size=struct.unpack('>II',b[16:24]); assert size in ((1672,940),(1672,941))
 with tempfile.TemporaryDirectory() as td:
  f=src
  if size!=(1672,941):
   f=pathlib.Path(td,'resized.png')
   subprocess.run(['sips','-z','941','1672',str(src),'--out',str(f)],check=True,capture_output=True)
  b=f.read_bytes(); assert struct.unpack('>II',b[16:24])==(1672,941)
  with dst.open('xb') as o:o.write(b)
 record=dict(id='wd:'+q,file=str(dst),path=str(src),prompt=r.get('prompt'),sha256=hashlib.sha256(b).hexdigest(),size=[1672,941],original_size=list(size),mode='recovered' if args.recover else 'generated')
 (root/f'wd_{q}.json').write_text(json.dumps(record,ensure_ascii=False,indent=2)+'\n')
 print(dst,record['sha256'])
