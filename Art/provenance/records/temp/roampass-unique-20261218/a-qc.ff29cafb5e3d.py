import json,sys,hashlib,struct,zlib,subprocess,re
from pathlib import Path
root=Path('/tmp/roampass-unique-20261218')
b=sys.argv[1]
recdir=root/('prov-'+b)
rows={r.split('\t')[2]:r.split('\t') for r in (root/f'batch-{b}.tsv').read_text().splitlines()}
def check(p):
    data=Path(p).read_bytes()
    if data[:8]!=b'\x89PNG\r\n\x1a\n': raise ValueError('not png')
    w,h=struct.unpack('>II',data[16:24])
    i=8
    while i+12<=len(data):
      n,t=struct.unpack_from('>I4s',data,i)
      j=i+n+12
      assert j<=len(data) and zlib.crc32(data[i+4:j-4])&0xffffffff==struct.unpack_from('>I',data,j-4)[0],('CRC',p,t)
      i=j
      if t==b'IEND':
          assert n==0 and i==len(data),('IEND',p)
          return data,w,h
    raise ValueError('missing IEND')
def fix_source(item,record):
    hint=item.get('hint','')
    m=re.findall(r'/[^\s\"\'<>]*?/generated_images/[^\s\"\'<>]*?\.png',hint)
    if m and item.get('source')!=m[-1]:
        item['source']=m[-1]
        record.write_text(json.dumps(item,indent=2,ensure_ascii=False)+'\n')
    return item.get('source')
if sys.argv[2]=='sheet':
    paths=[]
    for line in rows:
      q=line[3:]
      record=recdir/f'raw-{q}.json'
      if not record.exists() or (recdir/f'{q}.json').exists():continue
      item=json.loads(record.read_text()); source=fix_source(item,record)
      if not source or not Path(source).is_file(): print('SOURCE UNAVAILABLE',q,source);continue
      rejected=recdir/f'rejected-{q}.json'
      if rejected.exists() and json.loads(rejected.read_text()).get('source')==source:continue
      path=recdir/(q+'.preview.png')
      if path.is_symlink() and str(path.readlink())!=source:path.unlink()
      if not path.exists():path.symlink_to(source)
      paths.append(str(path))
    for j in range(0,len(paths),9):
      sheet=recdir/f'qc-sheet-{j//9}.png'
      subprocess.run(['/tmp/roampass-cities-review-sheet',str(sheet),*paths[j:j+9]],check=True)
      print(sheet,','.join(Path(p).name.split('.')[0] for p in paths[j:j+9]))
elif sys.argv[2]=='install':
    for q in sys.argv[3:]:
      record=recdir/('raw-'+q+'.json');item=json.loads(record.read_text());fix_source(item,record)
      assert item['id'] in rows and item['name']==rows[item['id']][0]
      source=Path(item['source']);data,w,h=check(source)
      source_hash=hashlib.sha256(data).hexdigest()
      out=Path('Art/places')/(item['id'].replace(':','_')+'.png')
      assert not out.exists() and not any(out.parent.glob(out.stem+'_*.png')),out
      if (w,h)!=(1672,941):
          assert abs(w-1672)<=1 and abs(h-941)<=1,(w,h)
          tmp=recdir/(q+'.normalized.png')
          subprocess.run(['sips','-z','941','1672',str(source),'--out',str(tmp)],check=True,capture_output=True)
          master_data,mw,mh=check(tmp);assert (mw,mh)==(1672,941)
          item['normalization']='Technical resize of generator output by one pixel to exact master dimensions; original retained'
      else:master_data=data
      with out.open('xb') as f:f.write(master_data)
      assert hashlib.sha256(out.read_bytes()).hexdigest()==hashlib.sha256(master_data).hexdigest()
      item.update(status='installed',source_sha256=source_hash,source_dimensions=[w,h],master=str(out),master_sha256=hashlib.sha256(master_data).hexdigest(),master_dimensions=[1672,941],visual_review='passed',png_crc='all chunks and IEND validated')
      (recdir/(q+'.json')).write_text(json.dumps(item,indent=2,ensure_ascii=False)+'\n')
      print(out)
elif sys.argv[2]=='manifest':
    files=[json.loads((recdir/(id[3:]+'.json')).read_text()) for id in rows]
    assert all(item['status']=='installed' for item in files)
    assert len({item['master_sha256'] for item in files})==len(rows)
    for item in files:
      assert hashlib.sha256(Path(item['master']).read_bytes()).hexdigest()==item['master_sha256']
      assert hashlib.sha256(Path(item['source']).read_bytes()).hexdigest()==item['source_sha256']
      assert check(Path(item['master']))[1:]==(1672,941)
    (recdir/'manifest.json').write_text(json.dumps(files,indent=2,ensure_ascii=False)+'\n')
    print(len(files),'verified unique masters',recdir/'manifest.json')
