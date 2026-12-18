import hashlib
import json
import struct
import subprocess
import sys
import tempfile
from pathlib import Path
base = Path('/tmp/roampass-film-final17/p1')
for id in sys.argv[1:]:
    work = json.loads((base / 'candidates' / f'{id}.json').read_text())
    source = Path(work['path'].rsplit(' as ', 1)[-1]); work['path'] = str(source)
    destination = Path('Art/places') / f'wd_{id}.png'
    with tempfile.TemporaryDirectory(dir=base) as store:
        candidate = Path(store) / destination.name
        data = source.read_bytes()
        assert data.startswith(b'\x89PNG\r\n\x1a\n'), source
        size = struct.unpack('>II', data[16:24])
        if size != (1672, 941):
            assert size in ((1672,940), (1672,942)), (id, size)
            subprocess.run(['sips','-z','941','1672',str(source),'--out',str(candidate)],check=True)
            data = candidate.read_bytes()
        assert struct.unpack('>II', data[16:24]) == (1672,941)
        if destination.exists():
            print(f'Already present: {destination}')
            continue
        with destination.open('xb') as output:
            output.write(data)
        work.update(file=str(destination), size=[1672,941], original_size=list(size), sha256=hashlib.sha256(data).hexdigest())
        (base / f'{id}.json').write_text(json.dumps(work,ensure_ascii=False,indent=2)+'\n')
        print(f'Installed {destination}')
