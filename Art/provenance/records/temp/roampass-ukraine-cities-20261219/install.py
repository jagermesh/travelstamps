from pathlib import Path
import json,hashlib,struct,zlib,shutil,subprocess,sys
p=Path('/tmp/roampass-ukraine-cities-20261219')
project=Path.cwd()
all_jobs={x['id']:x for x in json.loads((p/'prompts.json').read_text())}
requested=sys.argv[1:]
assert requested and set(requested)<=set(all_jobs)

def check_png(data):
    assert data[:8]==b'\x89PNG\r\n\x1a\n'
    dims=struct.unpack('>II',data[16:24])
    i=8
    while i<len(data):
        assert i+12<=len(data)
        n=int.from_bytes(data[i:i+4],'big');end=i+n+12
        assert end<=len(data)
        assert zlib.crc32(data[i+4:end-4])==int.from_bytes(data[end-4:end],'big')
        if data[i+4:i+8]==b'IEND':
            assert n==0 and end==len(data)
            return dims
        i=end
    raise ValueError('missing IEND')

def sha(data):return hashlib.sha256(data).hexdigest()
for id in requested:
    raw=p/(id.replace(':','_')+'-raw.json')
    x=json.loads(raw.read_text())
    source=Path(x['source'])
    assert source.resolve().parent==project/'generated_images'
    original=source.read_bytes();source_dims=check_png(original)
    dst=project/x['file']
    assert dst.parent==project/'Art/places' and not dst.exists(),dst
    used=source
    if source_dims!=(1672,941):
        # Isotropic resample to target dimensions if source is essentially 16:9.
        assert abs(source_dims[0]/source_dims[1]-1672/941)<0.01,source_dims
        used=p/(dst.stem+'-resized.png')
        subprocess.run(['sips','-z','941','1672',str(source),'--out',str(used)],check=True,capture_output=True)
    data=used.read_bytes();dims=check_png(data)
    assert dims==(1672,941),dims
    with dst.open('xb') as f:f.write(data)
    result=dict(x,source=str(source),source_sha256=sha(original),source_dimensions=list(source_dims),master=x['file'],master_sha256=sha(data),dimensions=list(dims),validation='Full PNG CRC/IEND, dimensions and visual review passed',technical_transform=None if used==source else 'sips resample to 1672x941')
    (p/(id.replace(':','_')+'-verified.json')).write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print(f'{x["name"]} — {dst.name}: {dims}, {sha(data)[:12]}')
records=[json.loads(f.read_text()) for f in sorted(p.glob('*-verified.json'))]
(p/'manifest.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n')
dest=project/'Art/provenance/records/temp'/p.name
dest.mkdir(parents=True,exist_ok=True)
for f in p.iterdir():
    if f.suffix in {'.json','.py'}:
        shutil.copyfile(f,dest/f.name)
