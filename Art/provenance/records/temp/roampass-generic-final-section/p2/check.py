import hashlib, json, struct, subprocess, sys, tempfile, zlib
from pathlib import Path

p = Path('/tmp/roampass-generic-final-section/p2')
ids = [line.split('\t')[0][:-4] for line in p.parent.joinpath('2.tsv').read_text().splitlines() if line]
def verify(data):
 assert data[:8] == b'\x89PNG\r\n\x1a\n'
 size = struct.unpack('>II',data[16:24])
 i = 8
 while i < len(data):
  n = int.from_bytes(data[i:i+4], 'big')
  end = i+12+n
  assert end<=len(data) and zlib.crc32(data[i+4:end-4])==int.from_bytes(data[end-4:end],'big')
  i=end
 assert i==len(data) and data[-8:-4] == b'IEND'
 return size

for id in (sys.argv[2:] or ids):
 assert id in ids
 f = p/'candidates'/f'{id}.json'
 if not f.exists():
  continue
 row = json.loads(f.read_text())
 candidate = Path(row['path'])
 assert candidate.is_file()
 if sys.argv[1] == 'preview':
  preview = p/'review'/f'{id}.png'
  if not preview.exists():
   subprocess.run(['sips','-Z','550',str(candidate),'--out',str(preview)],check=True,stdout=subprocess.DEVNULL)
  print(id,preview)
 else:
  data = candidate.read_bytes()
  old = verify(data)
  with tempfile.TemporaryDirectory() as t:
   if old != (1672,941):
    assert abs(old[0]-1672)<=2 and abs(old[1]-941)<=2,old
    out=Path(t)/'master.png'
    subprocess.run(['sips','-z','941','1672',str(candidate),'--out',str(out)],check=True,stdout=subprocess.DEVNULL)
    data=out.read_bytes()
   assert verify(data)==(1672,941)
   dest = Path('Art/generic-drafts')/f'{id}.png'
   if dest.exists():
    assert dest.read_bytes()==data
   else:
    with dest.open('xb') as h:
     h.write(data)
    row.update(file=str(dest),sha256=hashlib.sha256(data).hexdigest(),dimensions=[1672,941],original_dimensions=list(old))
    (p/f'{id}.json').write_text(json.dumps(row,ensure_ascii=False,indent=2)+'\n')
   print(dest,old,verify(data))
