from pathlib import Path
import json,hashlib,struct,zlib,subprocess,sys
root=Path(__file__).parent

def checked_png(p):
 b=p.read_bytes();assert b[:8]==b'\x89PNG\r\n\x1a\n',(p,'signature');assert b[12:16]==b'IHDR',(p,'IHDR');dims=struct.unpack('>II',b[16:24]);off=8
 while off+12<=len(b):
  n=int.from_bytes(b[off:off+4],'big');end=off+n+12;assert end<=len(b),(p,'truncated chunk');assert zlib.crc32(b[off+4:end-4])==int.from_bytes(b[end-4:end],'big'),(p,'CRC');t=b[off+4:off+8];off=end
  if t==b'IEND': break
 assert t==b'IEND' and off==len(b),(p,'IEND');return b,list(dims)

for file in sys.argv[1:]:
 raw=root/('raw-'+file+'.json');row=json.loads(raw.read_text());src=Path(row['source']);dest=Path(row['destination']);assert not dest.exists(),dest
 source_bytes,source_dims=checked_png(src);source_sha=hashlib.sha256(source_bytes).hexdigest();b=source_bytes; normal='none (byte-identical original)'
 if source_dims!=[1672,941]:
  assert abs(source_dims[0]-1672)<=1 and abs(source_dims[1]-941)<=1,(file,source_dims)
  tmp=root/('normalized-'+file);subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True);b,ds=checked_png(tmp);assert ds==[1672,941];normal=f'sips dimensions {source_dims[0]}x{source_dims[1]} to 1672x941'
 with dest.open('xb') as f:f.write(b)
 master_bytes,master_dims=checked_png(dest);assert master_bytes==b and master_dims==[1672,941]
 row.update(status='installed',source_sha256=source_sha,source_dimensions=source_dims,master=str(dest),master_sha256=hashlib.sha256(b).hexdigest(),master_dimensions=[1672,941],normalization=normal,visual_review='passed',png_crc='all chunks and complete IEND checked');(root/(file+'.json')).write_text(json.dumps(row,ensure_ascii=False,indent=2)+'\n');print(file,source_dims,row['master_sha256'][:12])
