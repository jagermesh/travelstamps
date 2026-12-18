import hashlib
import json
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile

metadata = Path('/tmp/roampass-lakes-batch')
catalog = {p['id']:p for p in json.loads(Path('Roampass/Resources/catalog.json').read_text())['places']}
ids = ('Q192215', 'Q212051', 'Q932408', 'Q199938', 'Q156258', 'Q325391', 'Q1194022')
references = {
    'Q192215':'https://www.unesco.org/en/mab/khuvsgul-lake',
    'Q212051':'https://whc.unesco.org/en/tentativelists/5586/',
    'Q932408':'https://visitfaroeislands.fo/en/whatson/places/place/tralanipan1',
    'Q199938':'https://www.unesco.org/en/articles/earth-network-mission-tonle-sap-biosphere-reserve-cambodia',
    'Q156258':'https://www.smartohrid.mk/en/place/sveti-jovan-kaneo',
    'Q325391':'https://srinagar.nic.in/tourist-place/dal-lake/',
}
def dimensions(data):
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    return struct.unpack('>II', data[16:24])

def record(id):
    row = json.loads((metadata / f'{id}.json').read_text())
    source = Path(row['path'])
    dst = Path(f'Art/places/wd_{id}.png')
    size = dimensions(source.read_bytes())
    with tempfile.TemporaryDirectory() as tmp:
        working = source
        if size == (1672,940):
            working = Path(tmp) / 'normalized.png'
            subprocess.run(['sips','-z','941','1672',str(source),'--out',str(working)], check=True, capture_output=True)
        data = working.read_bytes()
        assert dimensions(data) == (1672,941), (id, dimensions(data))
        if dst.exists():
            assert dst.read_bytes() == data, f'Existing asset differs: {dst}'
        else:
            shutil.copyfile(working, dst)
    place = catalog[f'wd:{id}']
    result = dict(id=place['id'],name=place['name'],status='done',file=str(dst),sha256=hashlib.sha256(data).hexdigest(),source=str(source.relative_to(Path.cwd())),source_dimensions=list(size),prompt=row['prompt'])
    if id in references:
        result['reference']=references[id]
    print(dst, size, '->', dimensions(data))
    return result

if sys.argv[1:] == ['--finish']:
    records = json.loads(Path('/tmp/roampass-tahoe-records.json').read_text())
    records += [record(id) for id in ids]
    records.append(dict(id='wd:Q329266',name='Crater Lake',status='reuse_ready',source_id='wd:Q239304',file='Art/places/wd_Q239304.png',note='Existing national park art depicts the lake and Wizard Island. App mapping pending.'))
    for entry in records:
        file = Path(entry['file'])
        assert file.is_file()
        if entry['status']=='done':
            assert dimensions(file.read_bytes()) == (1672,941)
            assert hashlib.sha256(file.read_bytes()).hexdigest()==entry['sha256']
    plan=Path('Art/art-lake-seasonal-pilot-plan.json')
    content=json.dumps(records,ensure_ascii=False,indent=2)+'\n'
    if plan.exists():
        assert plan.read_text()==content
    else:
        plan.write_text(content)
    print(f'{sum(r["status"]=="done" for r in records)} masters verified, one reuse mapping')
else:
    for id in sys.argv[1:]:
        assert id in ids
        record(id)
