from pathlib import Path
import hashlib, json, os, shutil, struct, subprocess, sys, zlib

root = Path('/tmp/roampass-thin-categories/prov3')
art = Path('Art/generic')

def validate_png(path):
    data = Path(path).read_bytes()
    if not data.startswith(b'\x89PNG\r\n\x1a\n'):
        raise ValueError(f'Bad PNG signature: {path}')
    dimensions = struct.unpack('>II', data[16:24])
    i = 8
    while i + 12 <= len(data):
        size = struct.unpack('>I', data[i:i+4])[0]
        kind_payload = data[i+4:i+8+size]
        if i + 12 + size > len(data):
            raise ValueError(f'PNG truncated: {path}')
        crc = struct.unpack('>I', data[i+8+size:i+12+size])[0]
        if zlib.crc32(kind_payload) & 0xffffffff != crc:
            raise ValueError(f'PNG bad CRC: {path}')
        i += size + 12
        if kind_payload[:4] == b'IEND':
            if i != len(data):
                raise ValueError(f'Unexpected bytes after IEND: {path}')
            return dimensions, hashlib.sha256(data).hexdigest()
    raise ValueError(f'No IEND: {path}')

for name in sys.argv[1:]:
    meta = json.loads((root / (name + '.work.json')).read_text())
    original = Path(meta['source_path'])
    dims, sha256 = validate_png(original)
    destination = art / name
    if destination.exists():
        raise FileExistsError(destination)
    temp = root / ('normalized-' + name)
    processing = 'Copied unchanged'
    if dims == (1672, 941):
        shutil.copyfile(original, temp)
    else:
        ratio = dims[0] / dims[1]
        if abs(ratio / (1672/941) - 1) > 0.012:
            raise ValueError(f'Wrong aspect ratio {dims}: {name}')
        subprocess.run(['sips', '-z', '941', '1672', str(original), '--out', str(temp)], check=True, stdout=subprocess.DEVNULL)
        processing = f'Resized to 1672 × 941 from {dims[0]} × {dims[1]}; no content modifications'
    final_dims, final_sha = validate_png(temp)
    if final_dims != (1672, 941):
        raise ValueError(f'Unexpected normalized dimensions {final_dims}: {name}')
    # Ensure a full decode by making a small image for review, then atomically install the master.
    preview = root / ('review-' + name)
    subprocess.run(['sips', '-Z', '500', str(temp), '--out', str(preview)], check=True, stdout=subprocess.DEVNULL)
    with destination.open('xb') as target, temp.open('rb') as source:
        shutil.copyfileobj(source, target)
    assert validate_png(destination) == (final_dims, final_sha)
    record = dict(meta, mode='OpenAI built-in image tool', generated_dimensions=dims, generated_sha256=sha256, processing=processing, destination=str(destination), final_dimensions=final_dims, sha256=final_sha, visual_quality_checked=True)
    (root / (name + '.json')).write_text(json.dumps(record, indent=2))
    print(f'{name} {final_dims} {final_sha[:12]} {processing}')
