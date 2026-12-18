import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

root = Path(__file__).parent
project = Path.cwd()
action, qid = sys.argv[1:]
assert qid in {'Q78', 'Q807', 'Q4191', 'Q25607', 'Q64044', 'Q209270', 'Q68155'}
metadata = json.loads((root / 'candidates' / f'{qid}.json').read_text())
source = Path(metadata['path'])

def png_size(path):
    data = path.read_bytes()
    assert data.startswith(b'\x89PNG\r\n\x1a\n'), path
    pos = 8
    dims = None
    while pos < len(data):
        n = int.from_bytes(data[pos:pos+4], 'big')
        end = pos + 12 + n
        kind = data[pos+4:pos+8]
        assert end <= len(data), path
        assert zlib.crc32(data[pos+4:end-4]) == int.from_bytes(data[end-4:end], 'big'), path
        if kind == b'IHDR':
            dims = struct.unpack('>II', data[pos+8:pos+16])
        if kind == b'IEND':
            assert end == len(data) and dims, path
            return dims
        pos = end
    raise ValueError(f'Missing IEND: {path}')

size = png_size(source)
if action == 'thumb':
    thumb = root / f'{qid}.thumb.png'
    subprocess.run(['sips', '-Z', '550', str(source), '--out', str(thumb)], check=True, capture_output=True)
    print(f'{qid} {size} {thumb}')
else:
    assert action == 'install'
    target = project / 'Art' / 'places' / f'wd_{qid}.png'
    if target.exists():
        raise FileExistsError(target)
    with tempfile.NamedTemporaryFile(dir=target.parent, prefix=f'.{target.stem}-', suffix='.png') as fp:
        staged = Path(fp.name)
        if size == (1672, 941):
            shutil.copyfile(source, staged)
        else:
            assert abs(size[0]-1672) <= 1 and abs(size[1]-941) <= 1, (qid, size)
            subprocess.run(['sips', '-z', '941', '1672', str(source), '--out', str(staged)], check=True, capture_output=True)
        assert png_size(staged) == (1672, 941)
        os.chmod(staged, 0o644)
        os.link(staged, target)
    metadata.update(destination=str(target.relative_to(project)), source_size=size, size=[1672,941], sha256=hashlib.sha256(target.read_bytes()).hexdigest())
    (root / f'{qid}.json').write_text(json.dumps(metadata, ensure_ascii=False, indent=2)+'\n')
    print(f'{target.name} sha256={metadata["sha256"]}')
