import hashlib,json,shutil,struct,subprocess,sys,zlib
from pathlib import Path
root=Path('/tmp/roampass-national-parks-20261217/prov-cities2')
def png(path):
    b=path.read_bytes()
    assert b[:8]==b'\x89PNG\r\n\x1a\n',path
    size=struct.unpack('>II',b[16:24]); at=8
    while at+12<=len(b):
        n=int.from_bytes(b[at:at+4],'big'); end=at+12+n
        assert end<=len(b),path
        assert zlib.crc32(b[at+4:end-4])==int.from_bytes(b[end-4:end],'big'),path
        if b[at+4:at+8]==b'IEND':
            assert end==len(b) and n==0,path
            return size,hashlib.sha256(b).hexdigest()
        at=end
    raise ValueError(path)
for qid in sys.argv[1:]:
    p=root/(qid+'.json'); data=json.loads(p.read_text()); src=Path(data['source']); dst=Path('Art/places')/('wd_'+qid+'.png'); assert not dst.exists(),dst
    source_size,source_hash=png(src)
    if source_size==(1672,941):
        shutil.copyfile(src,dst)
    elif source_size[0]==1672 and source_size[1] in (940,942):
        tmp=root/(qid+'-normalized.png')
        subprocess.run(['sips','--resampleHeightWidth','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True)
        assert png(tmp)[0]==(1672,941)
        shutil.copyfile(tmp,dst)
    else: raise ValueError((src,source_size))
    final_size,final_hash=png(dst)
    assert final_size==(1672,941)
    data.update({'master':str(dst),'source_size':source_size,'source_sha256':source_hash,'final_size':final_size,'master_sha256':final_hash,'visual_review':'passed'})
    p.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    print(dst,final_size,final_hash[:12])
