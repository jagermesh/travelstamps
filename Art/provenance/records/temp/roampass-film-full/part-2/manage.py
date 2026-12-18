import csv
import hashlib
import json
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile

BASE = Path('/tmp/roampass-film-full/part-2')
ROWS = {Path(row['file_name']).stem: row for row in csv.DictReader(Path(str(BASE)+'.csv').open())}
TARGET = Path('Art/places')
def size(file):
    with file.open('rb') as fh:
        header = fh.read(24)
    assert header[:8] == b'\x89PNG\r\n\x1a\n', file
    return struct.unpack('>II', header[16:24])
def install(key, reused=None):
    assert key in ROWS, key
    dst = TARGET / ROWS[key]['file_name']
    if dst.is_file():
        print(key, 'present', size(dst))
        return
    record = BASE / (key + '.json')
    if reused:
        src = TARGET / (reused+'.png')
        data = {'id':key,'place':ROWS[key]['place'],'path':str(src),'mode':'reuse'}
        if record.exists():
            old = json.loads(record.read_text())
            if old['path'] != str(src):
                data['unused_generation'] = old
    else:
        data = json.loads(record.read_text())
        src = Path(data['path'])
    data['source_dimensions'] = size(src)
    tmp = dst.with_suffix('.part2.tmp.png')
    try:
        if size(src) == (1672,941):
            shutil.copyfile(src,tmp)
        elif reused is None and size(src) == (1672,940):
            subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True)
        else:
            raise ValueError((key,size(src)))
        assert size(tmp) == (1672,941)
        try:
            tmp.link if False else None
            import os
            os.link(tmp,dst)
        except FileExistsError:
            print(key, 'existing master won race')
            return
    finally:
        tmp.unlink(missing_ok=True)
    data.update(file=str(dst),dimensions=size(dst),sha256=hashlib.sha256(dst.read_bytes()).hexdigest())
    record.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
    print(key,size(dst))
def pending():
    return [key for key in ROWS if (BASE/(key+'.json')).is_file() and not (TARGET/(key+'.png')).is_file()]
def contact(ids):
    with tempfile.TemporaryDirectory() as td:
        p=Path(td)
        for i,key in enumerate(ids):
            rec=json.loads((BASE/(key+'.json')).read_text())
            subprocess.run(['sips','-Z','505',rec['path'],'--out',str(p/f'thumb-{i:02}.png')],check=True,capture_output=True)
        line = f"scale=505:284:force_original_aspect_ratio=decrease,pad=505:284:(ow-iw)/2:(oh-ih)/2,tile=2x{(len(ids)+1)//2}"
        subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-i',str(p/'thumb-%02d.png'),'-vf',line,'-frames:v','1',str(BASE/'contact.png')],check=True)
    print(*enumerate(ids,1))
if sys.argv[1]=='pending':print(*pending())
elif sys.argv[1]=='reuse':install(sys.argv[2],sys.argv[3])
elif sys.argv[1]=='install':
    for key in sys.argv[2:]:install(key)
elif sys.argv[1]=='contact':contact(sys.argv[2:] or pending()[:8])
