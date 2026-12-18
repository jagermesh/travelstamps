import hashlib
import json
import pathlib
import struct
import sys
import zlib

job_dir = pathlib.Path('/tmp/roampass-generic-final-section/p5')
art_dir = pathlib.Path('/Users/jagermesh/projects/iphone-apps/trailstamp/Art/generic')
id = sys.argv[1]
png_record = job_dir / f'{id}.json'
record = json.loads(png_record.read_text())
source = pathlib.Path(record['path'])
png = source.read_bytes()
assert png[:8] == b'\x89PNG\r\n\x1a\n'
assert png[12:16] == b'IHDR'
assert struct.unpack('!II', png[16:24]) == (1672, 941)
offset = 8
while offset < len(png):
    length = struct.unpack_from('!I', png, offset)[0]
    end = offset + 8 + length
    assert zlib.crc32(png[offset + 4:end]) == struct.unpack_from('!I', png, end)[0]
    offset = end + 4
assert offset == len(png) and png[-8:-4] == b'IEND'
destination = art_dir / f'{id}.png'
with destination.open('xb') as handle:
    handle.write(png)
assert destination.read_bytes() == png
record['sha256'] = hashlib.sha256(png).hexdigest()
record['width'] = 1672
record['height'] = 941
record['visual_review'] = sys.argv[2]
png_record.write_text(json.dumps(record, ensure_ascii=False, indent=2) + '\n')
print(destination)
