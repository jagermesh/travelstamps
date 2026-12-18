import json,hashlib,struct,pathlib,subprocess,zlib,sys
roots=('/tmp/roampass-ch-ua-cities/ch','/tmp/roampass-ch-ua-cities/ua','/tmp/roampass-city-de-me/de','/tmp/roampass-city-de-me/me','/tmp/roampass-city-us-ca/us','/tmp/roampass-city-us-ca/ca')
files=[]; failures=[]; counts={}
for root in roots:
 counts[root.rsplit('/',1)[-1]]=0
 for p in sorted(pathlib.Path(root).glob('*.json')):
  d=json.loads(p.read_text())
  f=pathlib.Path(d.get('file','Art/places/wd_'+p.stem+'.png'))
  if not f.is_file(): failures.append(('missing',str(f)));continue
  data=f.read_bytes()
  if data[:8]!=b'\x89PNG\r\n\x1a\n' or struct.unpack('>II',data[16:24])!=(1672,941):failures.append(('invalid',str(f)));continue
  if hashlib.sha256(data).hexdigest()!=d.get('sha256'):failures.append(('hash mismatch',str(f)));continue
  i=8
  while i+12<=len(data):
   n=int.from_bytes(data[i:i+4],'big');end=i+12+n
   if end>len(data) or zlib.crc32(data[i+4:end-4])!=int.from_bytes(data[end-4:end],'big'):break
   if data[i+4:i+8]==b'IEND' and n==0 and end==len(data):break
   i=end
  if i+12!=len(data) or data[i+4:i+8]!=b'IEND':failures.append(('bad crc',str(f)));continue
  files.append(str(f))
  counts[root.rsplit('/',1)[-1]]+=1
print(len(files),counts,failures)
reviewed=pathlib.Path('/tmp/roampass-cities-review-first.txt')
oldset=set(reviewed.read_text().splitlines())
newfiles=[f for f in files if f not in oldset]
print('NEW',len(newfiles))
snap=sys.argv[1]
for i in range(0,len(newfiles),12):
 subprocess.run(['/tmp/roampass-cities-review-sheet',f'/tmp/roampass-cities-review-{snap}-{i}.png',*newfiles[i:i+12]],check=True)
reviewed.write_text('\n'.join(files))
