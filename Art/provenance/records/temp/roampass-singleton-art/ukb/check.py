import hashlib
import json
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import zlib

root=Path('/tmp/roampass-singleton-art/ukb')
def inspect(path):
    b=path.read_bytes()
    assert b.startswith(b'\x89PNG\r\n\x1a\n'), path
    size=struct.unpack('>II',b[16:24])
    pos=8
    while pos+12 <= len(b):
        n=int.from_bytes(b[pos:pos+4],'big'); end=pos+12+n
        assert end<=len(b),path
        assert zlib.crc32(b[pos+4:end-4])==int.from_bytes(b[end-4:end],'big'),path
        if b[pos+4:pos+8]==b'IEND' and n==0 and end==len(b):
            return size,hashlib.sha256(b).hexdigest()
        pos=end
    raise ValueError(path)

for id in sys.argv[2:]:
    data=json.loads((root/'candidates'/f'{id}.json').read_text())
    src=Path(data['path'])
    original_size,sha=inspect(src)
    if sys.argv[1]=='thumb':
        subprocess.run(['sips','-Z','620',str(src),'--out',str(root/'review'/f'{id}.png')],check=True,stdout=subprocess.DEVNULL)
        print(id,original_size)
        continue
    assert sys.argv[1]=='install'
    selected=src
    if original_size!=(1672,941):
        assert abs(original_size[0]-1672)<=1 and abs(original_size[1]-941)<=1,(id,original_size)
        selected=root/'review'/f'{id}-normalized.png'
        subprocess.run(['sips','-z','941','1672',str(src),'--out',str(selected)],check=True,stdout=subprocess.DEVNULL)
    size,sha=inspect(selected)
    assert size==(1672,941)
    dest=Path('Art/places',f'wd_{id}.png')
    if dest.exists():
        assert inspect(dest)==(size,sha),f'Other valid asset already exists: {dest}'
    else:
        with selected.open('rb') as incoming,dest.open('xb') as out:
            shutil.copyfileobj(incoming,out)
    assert inspect(dest)==(size,sha)
    data.update(status='done',file=str(dest),dimensions=size,original_dimensions=original_size,sha256=sha)
    (root/f'{id}.json').write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')
    print(dest,sha)
