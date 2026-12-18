import hashlib
import json
import shutil
import struct
import subprocess
import sys
from pathlib import Path
import tempfile
root = Path.cwd()
work = Path('/tmp/roampass-city-us-ca/ca')
def dimensions(data):
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    return struct.unpack('>II', data[16:24])
for key in sys.argv[1:]:
    row = json.loads((work / 'candidates' / (key+'.json')).read_text())
    source = Path(row['path'])
    dest = root / 'Art/places' / f'wd_{key}.png'
    size = dimensions(source.read_bytes())
    with tempfile.TemporaryDirectory(dir=work) as temp:
        f = source
        if size == (1672,940):
            f = Path(temp) / 'normalized.png'
            subprocess.run(['sips','-z','941','1672',str(source),'--out',str(f)],check=True,capture_output=True)
        data = f.read_bytes()
        assert dimensions(data) == (1672,941),(key,size)
        if dest.is_file():
            assert data == dest.read_bytes(),f'Unexpected existing {dest}'
        else:
            with dest.open('xb') as out:
                out.write(data)
        row.update(file=str(dest.relative_to(root)),dimensions=[1672,941],source_dimensions=list(size),sha256=hashlib.sha256(data).hexdigest())
        (work/(key+'.json')).write_text(json.dumps(row,ensure_ascii=False,indent=2)+'\n')
    print(key,row['name'],size)
