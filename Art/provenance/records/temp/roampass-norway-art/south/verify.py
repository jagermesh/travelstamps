import hashlib,json,pathlib,shutil,struct,subprocess,sys,zlib
root=pathlib.Path('/tmp/roampass-norway-art/south')
for key in sys.argv[1:]:
    row=json.loads((root/'candidates'/f'Q{key}.json').read_text())
    src=pathlib.Path(row['path'])
    original=src.read_bytes()
    fmt='>II'
    source_size=struct.unpack(fmt,original[16:24])
    if source_size!=(1672,941):
        assert all(abs(a-b)<=2 for a,b in zip(source_size,(1672,941))),source_size
        out=root/f'Q{key}.normalized.png'
        subprocess.run(['sips','-z','941','1672',str(src),'--out',str(out)],check=True,capture_output=True)
        src=out
    b=src.read_bytes()
    assert b[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack(fmt,b[16:24])==(1672,941)
    offset=8
    while True:
        n=int.from_bytes(b[offset:offset+4],'big')
        end=offset+n+12
        assert end<=len(b) and zlib.crc32(b[offset+4:end-4])==int.from_bytes(b[end-4:end],'big')
        if b[offset+4:offset+8]==b'IEND':
            assert end==len(b)
            break
        offset=end
    target=pathlib.Path('Art/places')/f'wd_Q{key}.png'
    if target.exists(): assert target.read_bytes()==b,target
    else:
        temp=root/f'Q{key}.to-install.png'
        shutil.copyfile(src,temp)
        temp.replace(target)
    row.update(file=str(target),size=[1672,941],original_size=source_size,sha256=hashlib.sha256(b).hexdigest())
    (root/f'Q{key}.json').write_text(json.dumps(row,ensure_ascii=False,indent=2)+'\n')
    print(target,row['sha256'])
