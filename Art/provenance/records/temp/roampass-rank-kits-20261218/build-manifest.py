from pathlib import Path
import hashlib, json, struct, zlib
root = Path('Art/ranks')
levels = json.loads(Path('/tmp/roampass-rank-kits-20261218/levels.json').read_text())
styles = [{'id':'classic','label':'Classic','renderer':'native','component':'RankEmblem'}]
for key, label in [('enamel','Enamel'), ('postcard','Postcard'), ('fieldpatch','Field Patch')]:
    directory = root/key
    entries = []
    assert {p.stem for p in directory.glob('*.png')} == {row['key'] for row in levels}, key
    for row in levels:
        asset = directory/(row['key']+'.png')
        data = asset.read_bytes()
        assert data[:8] == b'\x89PNG\r\n\x1a\n'
        assert struct.unpack('>II',data[16:24]) == (540,540)
        assert data[24:26] == bytes([8,6]), asset
        offset = 8
        while offset < len(data):
            size = int.from_bytes(data[offset:offset+4],'big')
            end = offset+12+size
            assert end <= len(data)
            assert zlib.crc32(data[offset+4:end-4]) == int.from_bytes(data[end-4:end],'big'), asset
            if data[offset+4:offset+8] == b'IEND':
                assert end == len(data)
                break
            offset = end
        else:
            raise ValueError(f'Missing IEND {asset}')
        entries.append({'level':row['level'],'name':row['name'],'key':row['key'],'file':str(asset.relative_to(root)),'sha256':hashlib.sha256(data).hexdigest(),'bytes':len(data)})
    styles.append({'id':key,'label':label,'renderer':'illustrated','assets':entries})
manifest = {'schemaVersion':1,'defaultStyle':'classic','assetDimensions':[540,540],'assetFormat':'PNG RGBA','styles':styles,'goldLevel':7}
(root/'styles.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Manifest:',sum(len(s.get('assets',[])) for s in styles),'files,',round(sum(a['bytes'] for s in styles for a in s.get('assets',[]))/1024**2,2),'MiB')
