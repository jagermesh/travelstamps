import hashlib,json,struct,zlib,re,subprocess,tempfile
from pathlib import Path
import sys
rec=json.load(sys.stdin)
root=Path('/tmp/roampass-national-parks-20261217/prov-parks1')
source=Path(re.search(r' as (/[^\n]+\.png) by default',rec['output_hint'])[1])
assert source.is_file(),source
id=rec['id']; assert re.fullmatch(r'Q\d+',id)
dest=Path('Art/places')/f'wd_{id}.png'; assert not dest.exists(),dest

def check(data):
    assert data[:8]==b'\x89PNG\r\n\x1a\n'
    w,h=struct.unpack('>II',data[16:24]); i=8
    while i+12<=len(data):
        n=int.from_bytes(data[i:i+4],'big'); end=i+12+n
        assert end<=len(data)
        assert zlib.crc32(data[i+4:end-4])==int.from_bytes(data[end-4:end],'big')
        if data[i+4:i+8]==b'IEND':
            assert n==0 and end==len(data)
            return w,h
        i=end
    raise ValueError('missing IEND')
source_data=source.read_bytes(); dimensions=check(source_data); data=source_data
if dimensions!=(1672,941):
    assert abs(dimensions[0]-1672)<=2 and abs(dimensions[1]-941)<=2,dimensions
    with tempfile.TemporaryDirectory(dir=root) as t:
        normalized=Path(t)/'normalized.png'
        subprocess.run(['sips','-z','941','1672',str(source),'--out',str(normalized)],check=True,capture_output=True)
        data=normalized.read_bytes()
assert check(data)==(1672,941)
with dest.open('xb') as f: f.write(data)
assert dest.read_bytes()==data
metadata={'id':id,'prompt':rec['prompt'],'source':str(source),'source_dimensions':dimensions,'source_sha256':hashlib.sha256(source_data).hexdigest(),'master':str(dest),'master_sha256':hashlib.sha256(data).hexdigest(),'master_dimensions':[1672,941],'visual_qa':'pass','mode':'built-in OpenAI image generation'}
(root/f'{id}.json').write_text(json.dumps(metadata,indent=2,ensure_ascii=False)+'\n')
print(id,dimensions,metadata['master_sha256'])
