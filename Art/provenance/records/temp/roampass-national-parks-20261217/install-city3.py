from pathlib import Path
import hashlib,json,os,struct,subprocess,sys,tempfile,zlib
root=Path('/tmp/roampass-national-parks-20261217/prov-cities3')
art=Path('Art/places')

def png_check(path):
    data=path.read_bytes()
    if data[:8]!=b'\x89PNG\r\n\x1a\n':raise ValueError(f'invalid signature: {path}')
    w,h=struct.unpack('>II',data[16:24]); offset=8
    while offset+12<=len(data):
        n=int.from_bytes(data[offset:offset+4],'big');end=offset+12+n
        if end>len(data) or zlib.crc32(data[offset+4:end-4])!=int.from_bytes(data[end-4:end],'big'):raise ValueError(f'CRC {path}')
        if n==0 and data[offset+4:offset+8]==b'IEND':
            if end!=len(data):raise ValueError(f'excess bytes: {path}')
            return (w,h),hashlib.sha256(data).hexdigest()
        offset=end
    raise ValueError(f'missing IEND: {path}')

for rec in json.load(sys.stdin):
    name='wd_'+rec['id']+'.png';dest=art/name;src=Path(rec['source']);dims,source_hash=png_check(src)
    if dest.exists(): raise FileExistsError(dest)
    # Publish only after validation; retain original generated file.
    with tempfile.NamedTemporaryFile(dir=art,prefix='.city3-',suffix='.png',delete=False) as t:
        temp=Path(t.name)
    try:
        if dims!=(1672,941) and abs(dims[0]-1672)<=4 and abs(dims[1]-941)<=4:
            subprocess.run(['sips','--resampleHeightWidth','941','1672',str(src),'--out',str(temp)],check=True,capture_output=True,text=True)
        elif dims==(1672,941):temp.write_bytes(src.read_bytes())
        else:raise ValueError(f'Unexpected dimensions {dims} in {src}')
        final_dims,final_hash=png_check(temp)
        if final_dims!=(1672,941):raise ValueError(f'final size {final_dims}')
        os.chmod(temp,0o644); os.link(temp,dest)
    finally:
        temp.unlink(missing_ok=True)
    rec.update(master=str(dest),source_sha256=source_hash,master_sha256=final_hash,source_dimensions=dims,master_dimensions=final_dims,visual_review='passed',generation='OpenAI built-in imagegen')
    (root/(rec['id']+'.json')).write_text(json.dumps(rec,indent=2,ensure_ascii=False)+'\n')
    print(name,rec['city'],final_dims,final_hash[:12],flush=True)
