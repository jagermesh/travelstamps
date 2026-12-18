import hashlib,json,os,re,shutil,struct,subprocess,sys,tempfile,zlib
from pathlib import Path
root=Path('/tmp/roampass-national-parks-20261217/prov-cities1')
root.mkdir(exist_ok=True)
art=Path('Art/places')

def inspect(path):
    b=path.read_bytes()
    assert b[:8]==b'\x89PNG\r\n\x1a\n',path
    assert b[12:16]==b'IHDR',path
    dims=struct.unpack('>II',b[16:24]); offset=8
    while offset+12<=len(b):
        length=int.from_bytes(b[offset:offset+4],'big'); end=offset+12+length
        assert end<=len(b) and zlib.crc32(b[offset+4:end-4])==int.from_bytes(b[end-4:end],'big'),path
        if b[offset+4:offset+8]==b'IEND':
            assert end==len(b); break
        offset=end
    else: raise ValueError('No IEND')
    return dims, hashlib.sha256(b).hexdigest()

for data in json.loads(sys.argv[1]):
    city,country,ident=data['row']; assert re.fullmatch(r'wd:Q\d+',ident)
    src=Path(data['source']); assert src.parent.name=='generated_images' and src.is_file(),src
    dst=art/(ident.replace(':','_')+'.png'); assert not dst.exists(),dst
    (width,height),original_hash=inspect(src)
    assert abs(width/height-1672/941)<0.004,(src,width,height)
    temp=root/(dst.stem+'.tmp.png')
    if (width,height)==(1672,941): shutil.copyfile(src,temp)
    else:
        result=subprocess.run(['sips','-z','941','1672',str(src),'--out',str(temp)],check=True,capture_output=True,text=True)
    dims,final_hash=inspect(temp); assert dims==(1672,941)
    assert all(json.loads(p.read_text())['master_sha256']!=final_hash for p in root.glob('*.json')),dst
    with dst.open('xb') as f: f.write(temp.read_bytes())
    temp.unlink()
    meta={'city':city,'country':country,'id':ident,'prompt':data['prompt'],'source':str(src),'source_size':[width,height],'source_sha256':original_hash,'master':str(dst),'master_sha256':final_hash,'visual_review':'accepted; independent original geographic illustration','tool':'OpenAI built-in image generation'}
    (root/(dst.stem+'.json')).write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
    print(city,dst,dims,final_hash[:14],flush=True)
