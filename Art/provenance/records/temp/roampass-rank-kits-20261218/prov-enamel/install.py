from pathlib import Path
import json, hashlib, struct, zlib, subprocess, sys
root = Path('/tmp/roampass-rank-kits-20261218/prov-enamel')
def check_png(b):
    assert b[:8] == b'\x89PNG\r\n\x1a\n'
    at = 8
    ihdr = None
    while at + 12 <= len(b):
        n = int.from_bytes(b[at:at+4], 'big')
        end = at+12+n
        kind = b[at+4:at+8]
        assert end <= len(b) and zlib.crc32(b[at+4:end-4]) == int.from_bytes(b[end-4:end], 'big')
        if kind == b'IHDR':
            ihdr = struct.unpack('>IIBBBBB',b[at+8:end-4])
            assert n == 13
        if kind == b'IEND':
            assert end == len(b) and n == 0 and ihdr is not None
            return list(ihdr)
        at = end
    raise ValueError('Missing IEND')
def alpha_info(path, w, h):
    decoded = subprocess.run(['ffmpeg','-v','error','-threads','1','-i',str(path),'-frames:v','1','-f','rawvideo','-pix_fmt','rgba','pipe:1'], capture_output=True, check=True).stdout
    assert len(decoded) == w*h*4
    alpha = decoded[3::4]
    corners = [alpha[y*w+x] for y in list(range(24))+list(range(h-24,h)) for x in list(range(24))+list(range(w-24,w))]
    points = [i for i,a in enumerate(alpha) if a >= 128]
    assert points
    box = [min(i%w for i in points),min(i//w for i in points),max(i%w for i in points),max(i//w for i in points)]
    wh = [box[2]-box[0]+1,box[3]-box[1]+1]
    center = [(box[2]+box[0])/2,(box[3]+box[1])/2]
    info = {'rgba_decoded':True,'corner_alpha_max':max(corners),'transparent_pixels':sum(a==0 for a in alpha),'opaque_fraction':round(sum(a>=128 for a in alpha)/(w*h),5),'silhouette_bbox':box,'silhouette_width_fraction':round(wh[0]/w,4),'silhouette_height_fraction':round(wh[1]/h,4),'center_offset_pixels':[round(center[0]-(w-1)/2,2),round(center[1]-(h-1)/2,2)]}
    assert max(corners) <= 2, info
    assert .3 < info['opaque_fraction'] < .72 and info['transparent_pixels'] > 0, info
    assert .68 <= wh[0]/w <= .91 and .79 <= wh[1]/h <= .99, info
    assert abs(info['center_offset_pixels'][0]) <= w*.06 and abs(info['center_offset_pixels'][1]) <= h*.06,info
    return info
for key in sys.argv[1:]:
    raw = root/('raw-'+key+'.json')
    r = json.loads(raw.read_text())
    p = Path(r['source'])
    b = p.read_bytes()
    dims = check_png(b)
    assert dims[0] == dims[1], (key,dims)
    sha = hashlib.sha256(b).hexdigest()
    r.update(kit='enamel',source_dimensions=dims[:2],source_png_color_type=dims[3],source_sha256=sha)
    temp = root/('normalized-'+key+'.png')
    subprocess.run(['sips','-s','format','png','-z','540','540',str(p),'--out',str(temp)],check=True,capture_output=True)
    b = temp.read_bytes()
    out = check_png(b)
    assert out[:2] == [540,540] and out[3] == 6,(key,out)
    info = alpha_info(temp,*out[:2])
    d = Path('Art/ranks/enamel')/(key+'.png')
    assert not d.exists(),d
    with d.open('xb') as f: f.write(b)
    r.update(normalization='sips -s format png -z 540 540 SOURCE --out TEMP',master=str(d),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=out[:2],master_png_color_type=out[3],transparency=info,visual_review='passed individual and 28/56px rank review for isolated original enamel pointy-top hexagon, correct motif, rim and color, without text or logos',png_crc='validated signature, IHDR, every chunk CRC and exact IEND',status='installed')
    assert hashlib.sha256(d.read_bytes()).hexdigest() == r['master_sha256']
    (root/(key+'.json')).write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n')
    print(key,out[:2],info,flush=True)
