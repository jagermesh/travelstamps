import json, subprocess, struct, sys, zlib
from pathlib import Path
root=Path('/tmp/roampass-remaining-20261218/prov-other04')
rows=json.load(sys.stdin); W=1200; H=((len(rows)+1)//2)*344
rgb=bytearray(b'\x16\x1a\x20'*(W*H))
for i,r in enumerate(rows):
    out=root/(r['id']+'.bmp'); subprocess.run(['sips','-Z','592','-s','format','bmp',r['path'],'--out',str(out)],check=True,capture_output=True)
    b=out.read_bytes(); offset=struct.unpack_from('<I',b,10)[0]; _,w,h,planes,bpp,comp,_=struct.unpack_from('<IiiHHII',b,14); assert planes==1 and bpp==24 and comp==0
    stride=((3*w+3)//4)*4; hgt=abs(h); tx=(i%2)*600+4; ty=(i//2)*344+4
    for y in range(hgt):
        sy=y if h<0 else hgt-1-y; q=b[offset+sy*stride:offset+sy*stride+w*3]; p=bytearray(w*3);p[::3]=q[2::3];p[1::3]=q[1::3];p[2::3]=q[::3]
        start=(ty+y)*W*3+tx*3;rgb[start:start+w*3]=p

def chunk(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
data=b''.join(b'\x00'+rgb[i*W*3:(i+1)*W*3] for i in range(H)); png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(data,3))+chunk(b'IEND',b''); (root/(sys.argv[1]+'.png')).write_bytes(png)
print([(r['id'],r['city']) for r in rows])
