import json, sys, hashlib, struct, zlib, subprocess, os
from pathlib import Path
root=Path('/tmp/roampass-top300-20261218')
b=sys.argv[1]
recdir=root/('prov-'+b)
rows={r.split('\t')[2]:r.split('\t') for r in (root/f'batch-{b}.tsv').read_text().splitlines()}
def check(p):
    data=Path(p).read_bytes()
    if data[:8]!=b'\x89PNG\r\n\x1a\n': raise ValueError('not png')
    width,height=struct.unpack('>II',data[16:24])
    pos=8
    while pos+12<=len(data):
        size=int.from_bytes(data[pos:pos+4],'big'); end=pos+12+size
        if end>len(data) or zlib.crc32(data[pos+4:end-4])!=int.from_bytes(data[end-4:end],'big'):raise ValueError('CRC')
        if data[pos+4:pos+8]==b'IEND':
            if size or end!=len(data):raise ValueError('IEND')
            return data,width,height
        pos=end
    raise ValueError('missing IEND')
if sys.argv[2]=='sheet':
    paths=[]
    for r in sorted(recdir.glob('Q*.json')):
        item=json.loads(r.read_text())
        if item.get('status')!='generated awaiting QC':continue
        dest=recdir/(item['id'].split(':')[1]+'.preview.png')
        if not dest.exists():dest.symlink_to(item['source'])
        paths.append(str(dest))
    for j in range(0,len(paths),9):
        sheet=recdir/f'qc-sheet-{j//9}.png'
        subprocess.run(['/tmp/roampass-cities-review-sheet',str(sheet),*paths[j:j+9]],check=True)
        print(sheet,','.join(Path(p).name.split('.')[0] for p in paths[j:j+9]))
elif sys.argv[2]=='install':
    for q in sys.argv[3:]:
        item=json.loads((recdir/(q+'.json')).read_text())
        assert item['id'] in rows and item['name']==rows[item['id']][0]
        source=Path(item['source']); data,w,h=check(source)
        source_hash=hashlib.sha256(data).hexdigest()
        out=Path('Art/places')/(item['id'].replace(':','_')+'.png')
        assert not out.exists(),out
        if (w,h)!=(1672,941):
            if abs(w-1672)>1 or abs(h-941)>1:raise ValueError((w,h))
            tmp=recdir/(q+'.normalized.png')
            subprocess.run(['sips','-z','941','1672',str(source),'--out',str(tmp)],check=True,capture_output=True)
            master_data,mw,mh=check(tmp);assert (mw,mh)==(1672,941)
            item['normalization']='Technical resize by one pixel to exact master dimensions'
        else:master_data=data
        with out.open('xb') as f:f.write(master_data)
        assert hashlib.sha256(out.read_bytes()).hexdigest()==hashlib.sha256(master_data).hexdigest()
        item.update(status='installed',source_sha256=source_hash,source_dimensions=[w,h],master=str(out),master_sha256=hashlib.sha256(master_data).hexdigest(),master_dimensions=[1672,941],visual_review='passed',png_crc='all chunks and IEND validated')
        (recdir/(q+'.json')).write_text(json.dumps(item,indent=2,ensure_ascii=False)+'\n')
        print(out)
elif sys.argv[2]=='manifest':
    files=[json.loads((recdir/(id.split(':')[1]+'.json')).read_text()) for id in rows]
    assert all(item['status']=='installed' for item in files)
    assert len({item['master_sha256'] for item in files})==len(rows)
    for item in files: assert hashlib.sha256(Path(item['master']).read_bytes()).hexdigest()==item['master_sha256']
    (recdir/'manifest.json').write_text(json.dumps(files,indent=2,ensure_ascii=False)+'\n')
    print(len(files),'verified unique masters',recdir/'manifest.json')
