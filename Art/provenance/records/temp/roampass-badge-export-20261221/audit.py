from pathlib import Path
import subprocess, json, struct, zlib, hashlib
from concurrent.futures import ThreadPoolExecutor
N=540
T=Path('/tmp/roampass-badge-export-20261221')
def decode(p):
    r=subprocess.check_output(['ffmpeg','-v','error','-threads','1','-i',str(p),'-frames:v','1','-f','rawvideo','-pix_fmt','rgba','-threads','1','pipe:1'])
    assert len(r)==N*N*4,(str(p),len(r))
    return r

def bbox(a,threshold):
    rows=[a[i:i+N] for i in range(0,len(a),N)]
    x0,y0,x1,y1=N,N,-1,-1
    for y,row in enumerate(rows):
        if max(row)<=threshold: continue
        xs=[i for i,v in enumerate(row) if v>threshold]
        x0=min(x0,xs[0]);x1=max(x1,xs[-1]);y0=min(y0,y);y1=max(y1,y)
    return [x0,y0,x1,y1]

def measure(p):
    b=p.read_bytes(); assert b[:8]==b'\x89PNG\r\n\x1a\n'; i=8
    while i<len(b):
        n,=struct.unpack_from('>I',b,i); tag=b[i+4:i+8]; d=b[i+8:i+8+n]; crc,=struct.unpack_from('>I',b,i+8+n)
        assert zlib.crc32(tag+d)==crc, (str(p),tag)
        if tag==b'IHDR': assert struct.unpack('>IIBBBBB',d)==(N,N,8,6,0,0,0),(str(p),d)
        i+=12+n
    assert tag==b'IEND' and i==len(b),(str(p),i)
    pix=decode(p); a=pix[3::4]; opaque=bbox(a,128); full=bbox(a,0)
    offset=[(opaque[0]+opaque[2]-(N-1))/2,(opaque[1]+opaque[3]-(N-1))/2]
    shift=[int(round(-x)) if abs(x)>1 else 0 for x in offset]
    for axis in range(2):
        options=[s for s in range(-N,N) if abs(offset[axis]+s)<=1 and 0<=full[axis]+s and full[axis+2]+s<N]
        if options: shift[axis]=min(options,key=lambda s:(abs(s+offset[axis]),abs(s))) if abs(offset[axis])>1 else 0
    clipped=[v for i,v in enumerate(a) if v and not (0<=i%N+shift[0]<N and 0<=i//N+shift[1]<N)]
    return {'path':str(p),'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b),'opaque_bbox':opaque,'nonzero_alpha_bbox':full,'center_offset':offset,'shift':shift,'clipped_alpha_count':len(clipped),'clipped_alpha_max':max(clipped,default=0)}

if __name__=='__main__':
    with ThreadPoolExecutor(max_workers=8) as e: data=list(e.map(measure,sorted(Path('Art/badges').glob('*/*.png'))))
    (T/'prior-audit.json').write_text(json.dumps(data,indent=2)+'\n')
    print('faces',len(data),'offcenter',sum(any(abs(x)>1 for x in d['center_offset']) for d in data),'maximum offset',max(abs(x) for d in data for x in d['center_offset']))
    print('clipping issues:')
    for d in data:
        if d['clipped_alpha_count']: print(d)
