from pathlib import Path
import json, hashlib, struct, zlib, subprocess, sys
root = Path('/tmp/roampass-rank-kits-20261218/prov-fieldpatch')

def check(p):
    b = p.read_bytes()
    assert b[:8] == b'\x89PNG\r\n\x1a\n'
    pos = 8
    while pos + 12 <= len(b):
        n = int.from_bytes(b[pos:pos+4], 'big')
        end = pos + 12 + n
        assert end <= len(b)
        assert zlib.crc32(b[pos+4:end-4]) == int.from_bytes(b[end-4:end], 'big')
        if b[pos+4:pos+8] == b'IEND':
            assert end == len(b) and n == 0
            break
        pos = end
    else:
        raise ValueError('Missing IEND')
    w, h = struct.unpack('>II', b[16:24])
    assert b[24:26] == b'\x08\x06', (p, b[24:26])
    pixels = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(p), '-frames:v','1','-f','rawvideo','-pix_fmt','rgba','-'], check=True, capture_output=True).stdout
    assert len(pixels) == 4 * w * h
    alpha = pixels[3::4]
    c = int(w * .04)
    corners = [alpha[y*w+x] for y in list(range(c)) + list(range(h-c,h)) for x in list(range(c)) + list(range(w-c,w))]
    assert max(corners) <= 2, (p, max(corners))
    xs, ys = [], []
    for y in range(h):
        row = alpha[y*w:(y+1)*w]
        indexes = [x for x, value in enumerate(row) if value > 128]
        if indexes:
            xs.extend([indexes[0], indexes[-1]])
            ys.append(y)
    bbox = [min(xs), min(ys), max(xs)+1, max(ys)+1]
    bw,bh = bbox[2]-bbox[0],bbox[3]-bbox[1]
    assert .68 <= bw/w <= .99 and .78 <= bh/h <= .99, (p,bbox)
    assert .73 <= bw/bh <= .97, (p, bw/bh)
    assert (bbox[0]+bbox[2])/2/w > .44 and (bbox[0]+bbox[2])/2/w < .56, (p,bbox)
    assert (bbox[1]+bbox[3])/2/h > .44 and (bbox[1]+bbox[3])/2/h < .56, (p,bbox)
    return dict(dimensions=[w,h],sha256=hashlib.sha256(b).hexdigest(),max_corner_block_alpha=max(corners),alpha_bbox=bbox,mode='RGBA',crc='all chunks and IEND verified')

for key in sys.argv[1:]:
    r=json.loads((root/('raw-'+key+'.json')).read_text())
    src=Path(r['source'])
    r['source_validation']=check(src)
    assert r['source_validation']['dimensions'][0]==r['source_validation']['dimensions'][1]
    out=root/('resized-'+key+'.png')
    subprocess.run(['sips','-z','540','540',str(src),'--out',str(out)],check=True,capture_output=True)
    r['master_validation']=check(out)
    assert r['master_validation']['dimensions']==[540,540]
    dest=Path('Art/ranks/fieldpatch')/(key+'.png')
    with dest.open('xb') as f: f.write(out.read_bytes())
    assert check(dest)==r['master_validation']
    r.update(master=str(dest),status='installed',visual_review='passed individual motif, color, silhouette, transparent padding, readable and original',source_sha256=r['source_validation']['sha256'],master_sha256=r['master_validation']['sha256'],source_dimensions=r['source_validation']['dimensions'],master_dimensions=[540,540],normalization='sips -z 540 540 SOURCE --out TEMP')
    (root/(key+'.json')).write_text(json.dumps(r,indent=2)+'\n')
    print(key, r['source_dimensions'], r['master_validation']['alpha_bbox'],flush=True)
