import hashlib
import json
import pathlib
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib

root = pathlib.Path('/tmp/roampass-mountain-ski/eu7')
def validate(path):
    data = path.read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    offset = 8
    complete = False
    while offset + 12 <= len(data):
        size, kind = struct.unpack('>I4s', data[offset:offset+8])
        chunk = data[offset+4:offset+8+size]
        crc = struct.unpack('>I', data[offset+8+size:offset+12+size])[0]
        assert zlib.crc32(chunk) == crc
        if kind == b'IHDR':
            width, height = struct.unpack('>II', data[offset+8:offset+16])
        elif kind == b'IEND':
            complete = True
            break
        offset += 12 + size
    assert complete
    return width, height, hashlib.sha256(data).hexdigest()

for identifier in sys.argv[1:]:
    candidate = json.loads((root/'candidates'/f'{identifier}.json').read_text())
    source = pathlib.Path(candidate['source'])
    destination = pathlib.Path('Art/places')/f'wd_{identifier}.png'
    dimensions = validate(source)
    if destination.exists():
        print('Already exists', identifier)
        continue
    with tempfile.TemporaryDirectory(dir=root) as stage_dir:
        stage = pathlib.Path(stage_dir)/f'wd_{identifier}.png'
        actual_ratio = dimensions[0]/dimensions[1]
        target_ratio = 1672/941
        if dimensions[:2] == (1672, 941):
            shutil.copyfile(source, stage)
        elif abs(actual_ratio/target_ratio - 1) < 0.005:
            subprocess.run(['sips','-z','941','1672',str(source),'--out',str(stage)], check=True, capture_output=True)
        else:
            print('Aspect ratio mismatch', identifier, dimensions[:2])
            continue
        checked = validate(stage)
        assert checked[:2] == (1672, 941)
        candidate['source_sha256'] = dimensions[2]
        candidate['source_size'] = dimensions[:2]
        candidate['output_sha256'] = checked[2]
        candidate['output_size'] = checked[:2]
        candidate['output_path'] = str(destination)
        candidate['provenance'] = 'Original built-in OpenAI ImageGen; visual QA for subject, composition and no text/logos.'
        shutil.copyfile(stage, destination)
        verify = validate(destination)
        assert verify == checked
        (root/f'{identifier}.json').write_text(json.dumps(candidate, ensure_ascii=False, indent=2))
        print('Published', identifier, checked)
