from audit import *
from concurrent.futures import ThreadPoolExecutor
import shutil, tempfile
ROOT=Path('Art/provenance')
R=ROOT/'records/temp/roampass-badge-export-20261221'
FIELD='Art/badges/fieldpatch/collectionBase.png'
assets={a['path']:a for a in map(json.loads,(ROOT/'assets.jsonl').open())}
records={r['record_index']:r for r in map(json.loads,(ROOT/'generation-records.jsonl').open())}

def prior_links(d):
    a=assets[d['path']]
    prompts=[]
    for i in a['hash_linked_prompt_record_indexes']:
        r=records[i]
        if r['recorded_hashes'].get('master_sha256')==d['sha256']:
            prompts.append({k:r[k] for k in ['prompts','record','record_index','recorded_hashes','source_hashes','source_paths']})
    assert prompts,d['path']
    return prompts

def preserve(d):
    p=Path(d['path']); old=T/'old'/p.parent.name/p.name; old.parent.mkdir(parents=True,exist_ok=True)
    if not old.exists(): shutil.copy2(p,old)
    assert hashlib.sha256(old.read_bytes()).hexdigest()==d['sha256']
    archived=ROOT/'originals'/f"{d['sha256']}.png"
    if not archived.exists(): shutil.copy2(old,archived)
    assert hashlib.sha256(archived.read_bytes()).hexdigest()==d['sha256']
    return old

def translated(pix,dx,dy):
    blank=bytearray(N*N*4); x0=max(0,-dx); x1=min(N,N-dx); y0=max(0,-dy); y1=min(N,N-dy)
    for y in range(y0,y1):
        source=(y*N+x0)*4; target=((y+dy)*N+x0+dx)*4; count=(x1-x0)*4
        blank[target:target+count]=pix[source:source+count]
    return bytes(blank)

def encode(p,raw):
    data=subprocess.check_output(['ffmpeg','-v','error','-f','rawvideo','-pixel_format','rgba','-video_size','540x540','-i','pipe:0','-frames:v','1','-threads','1','-c:v','png','-pred','mixed','-f','image2pipe','pipe:1'],input=raw)
    # Preserve the original sRGB intent, replacing any encoder colour metadata.
    source=p.read_bytes(); i=8; colour=None
    while i<len(source):
        n,=struct.unpack_from('>I',source,i)
        if source[i+4:i+8]==b'sRGB': colour=source[i:i+12+n]
        i+=12+n
    assert colour
    i=8; out=data[:8]
    while i<len(data):
        n,=struct.unpack_from('>I',data,i); tag=data[i+4:i+8]
        if tag not in (b'sRGB',b'gAMA',b'cHRM',b'iCCP'): out+=data[i:i+12+n]
        if tag==b'IHDR': out+=colour
        i+=12+n
    return out

def process(d):
    p=Path(d['path']); old=preserve(d); links=prior_links(d)
    assert d['clipped_alpha_max']<=2
    pix=decode(old); target=translated(pix,*d['shift']); output=encode(old,target)
    tmp=T/'centered'/p.parent.name/p.name; tmp.parent.mkdir(parents=True,exist_ok=True); tmp.write_bytes(output)
    assert decode(tmp)==target,(str(p),'pixel mismatch')
    after=measure(tmp)
    assert max(map(abs,after['center_offset']))<=1,(str(p),after)
    assert after['opaque_bbox']==[v+d['shift'][i%2] for i,v in enumerate(d['opaque_bbox'])]
    r=dict(master=str(p),master_sha256=after['sha256'],source=str(old),source_sha256=d['sha256'],prior_master_archive=f"Art/provenance/originals/{d['sha256']}.png",prompt=links[0]['prompts']['prompt'],prior_generation_records=links,technical_transform='Integer RGBA translation with no resampling, exact pixel verification. Removed only off-canvas low alpha edge noise (alpha <=2/255), retained old master bit-for-bit.',before=d,after={**after,'path':str(p)})
    shutil.copy2(tmp,p); assert hashlib.sha256(p.read_bytes()).hexdigest()==r['master_sha256']
    (R/f'{p.parent.name}-{p.stem}.json').write_text(json.dumps(r,indent=2,ensure_ascii=False)+'\n')
    return r

if __name__=='__main__':
    ds=json.loads((T/'prior-audit.json').read_text()); fs=next(d for d in ds if d['path']==FIELD); preserve(fs)
    (T/'field-prior-links.json').write_text(json.dumps(prior_links(fs),indent=2))
    with ThreadPoolExecutor(max_workers=6) as e:
        results=list(e.map(process,[d for d in ds if d['path']!=FIELD]))
    (T/'centered-records.json').write_text(json.dumps(results,indent=2,ensure_ascii=False)+'\n')
    print('Centered',len(results),'max offset',max(max(map(abs,r['after']['center_offset'])) for r in results),'clipped edge noise files',sum(r['before']['clipped_alpha_count']>0 for r in results),'max noise alpha',max(r['before']['clipped_alpha_max'] for r in results))
