from pathlib import Path
import hashlib
import json
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib

root = Path('/tmp/roampass-norway-art/north')
places = Path('Art/places')

def size_and_integrity(file):
    data = file.read_bytes()
    assert data.startswith(b'\x89PNG\r\n\x1a\n'), str(file)
    w, h = struct.unpack('>II', data[16:24])
    i = 8
    while i + 12 <= len(data):
        n = struct.unpack('>I', data[i:i+4])[0]
        end = i + 12 + n
        assert end <= len(data), str(file)
        assert zlib.crc32(data[i+4:end-4]) == struct.unpack('>I', data[end-4:end])[0], str(file)
        if data[i+4:i+8] == b'IEND':
            assert end == len(data), str(file)
            return w, h
        i = end
    raise ValueError(f'Missing PNG end chunk: {file}')

def install(id):
    origin = json.loads((root/'candidates'/f'{id}.json').read_text())
    source = Path(origin['path'])
    original_size = size_and_integrity(source)
    with tempfile.TemporaryDirectory() as temp:
        validated = source
        if original_size != (1672, 941):
            assert abs(original_size[0]/original_size[1] - 1672/941) <= .016, original_size
            validated = Path(temp)/source.name
            subprocess.run(['sips', '-z', '941', '1672', str(source), '--out', str(validated)],check=True,capture_output=True)
        assert size_and_integrity(validated) == (1672, 941)
        expected_hash = hashlib.sha256(validated.read_bytes()).hexdigest()
        targets = [id] + (['Q26087'] if id == 'Q42328401' else [])
        for tid in targets:
            out = places/f'wd_{tid}.png'
            if out.exists():
                assert hashlib.sha256(out.read_bytes()).hexdigest() == expected_hash, f'{out} already exists and differs'
            else:
                with validated.open('rb') as inp, out.open('xb') as dst:
                    shutil.copyfileobj(inp, dst)
            assert hashlib.sha256(out.read_bytes()).hexdigest() == expected_hash
            manifest = dict(origin, id=f'wd:{tid}', file=str(out), dimensions=(1672,941), original_dimensions=original_size, sha256=expected_hash)
            if tid != id:
                manifest.update(name='Tromsø Municipality', reused_from=f'wd:{id}')
            (root/f'{tid}.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+'\n')
            print(tid, expected_hash, original_size, out)

if __name__ == '__main__':
    for id in sys.argv[1:]:
        install(id)
