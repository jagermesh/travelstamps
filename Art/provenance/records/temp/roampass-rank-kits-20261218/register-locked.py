from pathlib import Path
import hashlib,json,struct,zlib
root=Path('Art/badges')
path=root/'styles.json'
manifest=json.loads(path.read_text())
for style in manifest['styles']:
    if style['id']=='classic':
        continue
    assets=style['assets']
    asset=root/style['id']/'collectionBaseLocked.png'
    b=asset.read_bytes()
    assert b[:8]==b'\x89PNG\r\n\x1a\n'
    assert struct.unpack('>II',b[16:24])==(540,540) and b[24:26]==bytes([8,6]),asset
    i=8
    while i<len(b):
        n=int.from_bytes(b[i:i+4],'big');end=i+12+n
        assert end<=len(b) and zlib.crc32(b[i+4:end-4])==int.from_bytes(b[end-4:end],'big'),asset
        if b[i+4:i+8]==b'IEND':
            assert end==len(b)
            break
        i=end
    else:
        raise ValueError(asset)
    entry={'key':'collectionBaseLocked','file':str(asset.relative_to(root)),'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b)}
    existing=[item for item in assets if item['key']==entry['key']]
    if existing:
        assert existing==[entry],asset
    else:
        assets.append(entry)
    assert len(assets)==32
    assert {item['file'] for item in assets}=={str(p.relative_to(root)) for p in asset.parent.glob('*.png')}
manifest['faceSelection']['collectionLocked']='collectionBaseLocked'
path.write_text(json.dumps(manifest,indent=2)+'\n')
print('Badge sets:',sum(len(s.get('assets',[])) for s in manifest['styles']),'files')
