from pathlib import Path
import hashlib
import json
import shutil
import struct
import subprocess
import sys

base = Path('/tmp/roampass-heritage-art')
outputs = Path('Art/generic')
expected = (1672, 941)

def dimensions(data):
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    return struct.unpack('>II', data[16:24])

def write(row):
    source = Path(row['path'])
    target = outputs / f"{row['id']}.png"
    original = source.read_bytes()
    dims = dimensions(original)
    working = source
    if dims != expected:
        assert dims in [(1672, 940), (1672, 942)], (source, dims)
        working = base / f"{row['id']}.normalized.png"
        subprocess.run(['sips', '-z', '941', '1672', str(source), '--out', str(working)], check=True, capture_output=True)
    data = working.read_bytes()
    assert dimensions(data) == expected
    if target.exists():
        if target.read_bytes() != data:
            previous = row.get('previous_sha256')
            assert previous and hashlib.sha256(target.read_bytes()).hexdigest() == previous, f'Existing master differs: {target}'
            temp = target.with_suffix('.art-tmp')
            shutil.copyfile(working, temp)
            temp.replace(target)
    else:
        shutil.copyfile(working, target)
    row.update(file=str(target), dimensions=list(expected), original_dimensions=list(dims), sha256=hashlib.sha256(data).hexdigest())
    (base/f"{row['id']}.json").write_text(json.dumps(row, ensure_ascii=False, indent=2)+'\n')
    print(target, dims, '->', expected)
    return row

def contact(rows, name):
    cols = min(3, len(rows))
    x, y = 340, 191
    args = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y']
    layout = '|'.join(f'{i%cols*x}_{i//cols*y}' for i in range(len(rows)))
    for row in rows:
        args.extend(['-i',row['path']])
    filters = [f'[{i}:v]scale={x}:{y},setsar=1[v{i}]' for i in range(len(rows))]
    filters.append(''.join(f'[v{i}]' for i in range(len(rows)))+ f'xstack=inputs={len(rows)}:layout={layout}:fill=0xEEF2F6[vout]')
    target = base / f'{name}.jpg'
    args.extend(['-filter_complex_threads','1','-filter_complex',';'.join(filters),'-map','[vout]','-frames:v','1','-q:v','2',str(target)])
    subprocess.run(args,check=True)
    print(target,*(o['id'] for o in rows))
    return target

if __name__=='__main__':
    action,*categories=sys.argv[1:]
    accepted = []
    for category in categories:
        rows = [json.loads(x.read_text()) for x in sorted(base.glob(f'{category}_*_*.json'))]
        if action=='contact':
            if len(rows)>1: contact(rows, category)
        elif action=='write':
            accepted.extend(write(row) for row in rows)
        elif action=='validate':
            assert len(rows)==9,(category,len(rows))
            for row in rows:
                dest = outputs / f"{row['id']}.png"
                assert dimensions(dest.read_bytes())==expected
                assert hashlib.sha256(dest.read_bytes()).hexdigest()==row['sha256']
            accepted.extend(rows)
    if action=='validate':
        assert len({r['sha256'] for r in accepted})==len(accepted)
        (base/'manifest.json').write_text(json.dumps(accepted,ensure_ascii=False,indent=2)+'\n')
        print(len(accepted),'validated PNGs')
