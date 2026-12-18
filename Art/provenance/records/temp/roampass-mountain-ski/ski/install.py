import hashlib,pathlib,struct,zlib,json,subprocess,sys
for ident in sys.argv[1:]:
    temp=pathlib.Path('/tmp/roampass-mountain-ski/ski')
    record=json.loads((temp/(ident+'.json')).read_text())
    source=pathlib.Path(record['path'])
    target=pathlib.Path('Art/places')/('wd_'+ident+'.png')
    data=source.read_bytes()
    assert data[:8]==b'\x89PNG\r\n\x1a\n'
    w,h=struct.unpack('>II',data[16:24])
    record['source_dimensions']=[w,h]
    record['source']=str(source)
    if (w,h)==(1672,940):
        normalized=temp/(ident+'-normalized.png')
        subprocess.run(['sips','-z','941','1672',str(source),'--out',str(normalized)],check=True)
        data=normalized.read_bytes()
        w,h=struct.unpack('>II',data[16:24])
    assert (w,h)==(1672,941),(w,h)
    i=8
    while i<len(data):
        size=struct.unpack_from('>I',data,i)[0]
        chunk=data[i+4:i+8+size]
        assert zlib.crc32(chunk)==struct.unpack_from('>I',data,i+8+size)[0]
        i+=12+size
    assert i==len(data) and chunk==b'IEND'
    with target.open('xb') as f:f.write(data)
    record.update(path=str(target.absolute()),method='built-in OpenAI image generation',dimensions=[w,h],size=len(data),sha256=hashlib.sha256(data).hexdigest())
    (temp/(ident+'-final.json')).write_text(json.dumps(record,indent=2))
    print(ident,record['size'],record['sha256'])
