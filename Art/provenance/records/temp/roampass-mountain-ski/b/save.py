import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import zlib
from pathlib import Path

root=Path('/tmp/roampass-mountain-ski/b')
preview=root/'review'
preview.mkdir(exist_ok=True)
art=Path('Art/places')
def validate(path, exact=False):
    data=path.read_bytes()
    assert data[:8]==b'\x89PNG\r\n\x1a\n', path
    assert data[12:16]==b'IHDR', path
    w,h=struct.unpack('>II', data[16:24])
    if exact:
        assert (w,h)==(1672,941), (path,w,h)
    i=8
    while i+12<=len(data):
        n=int.from_bytes(data[i:i+4],'big'); end=i+12+n
        assert end<=len(data), path
        assert zlib.crc32(data[i+4:end-4])==int.from_bytes(data[end-4:end],'big'), path
        if data[i+4:i+8]==b'IEND':
            assert n==0 and end==len(data), path
            return (w,h)
        i=end
    raise ValueError(path)
for q in sys.argv[2:]:
    meta=json.loads((root/'candidates'/f'{q}.json').read_text())
    source=Path(meta['path'])
    dimensions=validate(source)
    if sys.argv[1]=='preview':
        subprocess.run(['sips','-Z','680',str(source),'--out',str(preview/f'{q}.png')],check=True)
        print(q, dimensions)
        continue
    elif sys.argv[1]!='save':
        raise ValueError(sys.argv[1])
    final=art/f'wd_{q}.png'
    assert not final.exists(), final
    tmp=art/f'.wd_{q}.png.tmp'
    if dimensions==(1672,941):
        shutil.copyfile(source,tmp)
    else:
        subprocess.run(['sips','-z','941','1672','-s','format','png',str(source),'--out',str(tmp)],check=True)
    validate(tmp,exact=True)
    os.link(tmp,final)
    tmp.unlink()
    meta.update({'source_dimensions':dimensions,'target':str(final),'sha256':hashlib.sha256(final.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'visual_quality_checked':True})
    (root/f'{q}.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
    print(q, 'verified & saved',final)
