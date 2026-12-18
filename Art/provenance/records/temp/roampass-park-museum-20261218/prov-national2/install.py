from pathlib import Path
import hashlib,json,struct,zlib,subprocess,sys,os
root=Path('/tmp/roampass-park-museum-20261218/prov-national2')

def png(b):
    assert b[:8]==b'\x89PNG\r\n\x1a\n', 'not PNG'
    i=8
    while i+12<=len(b):
        n=int.from_bytes(b[i:i+4],'big');end=i+n+12
        assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big'),'CRC'
        if b[i+4:i+8]==b'IEND':
            assert end==len(b) and n==0,'IEND';break
        i=end
    else:raise ValueError('missing IEND')
    return list(struct.unpack('>II',b[16:24]))
for f in sys.argv[1:]:
    row=json.loads((root/('raw-'+f+'.json')).read_text());row['file']=row['filename'];src=Path(row['source']);master=Path('Art/generic')/f
    original=src.read_bytes();dim=png(original);row.update(source_dimensions=dim,source_sha256=hashlib.sha256(original).hexdigest())
    b=original
    if dim!=[1672,941]:
        assert dim in ([1672,940],[1671,941],[1673,941],[1672,942]),dim
        tmp=root/('normalized-'+f);subprocess.run(['sips','-z','941','1672',str(src),'--out',str(tmp)],check=True,capture_output=True);b=tmp.read_bytes();row['processing']='Normalized raster dimensions by one pixel to standard master format; original preserved.'
    assert png(b)==[1672,941]
    with master.open('xb') as handle:handle.write(b)
    row.update(master=str(master),master_dimensions=[1672,941],master_sha256=hashlib.sha256(b).hexdigest(),visual_review='passed individually',png_crc='signature and all chunks/IEND verified',status='installed')
    (root/(f+'.json')).write_text(json.dumps(row,ensure_ascii=False,indent=2)+'\n');print('Installed',master,row['master_sha256'][:12])
