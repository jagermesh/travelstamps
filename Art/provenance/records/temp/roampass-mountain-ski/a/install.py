import pathlib, struct, hashlib, zlib, shutil, json, sys, subprocess, os
ROOT=pathlib.Path('/tmp/roampass-mountain-ski/a')
def verify_png(p):
    b=p.read_bytes()
    assert b[:8]==b'\x89PNG\r\n\x1a\n', f'Not PNG {p}'
    w,h=struct.unpack('>II',b[16:24])
    pos=8
    while pos<len(b):
        n=struct.unpack('>I',b[pos:pos+4])[0]
        end=pos+8+n
        assert zlib.crc32(b[pos+4:end]) == struct.unpack('>I',b[end:end+4])[0], f'Corrupt chunk {p}'
        if b[pos+4:pos+8]==b'IEND':
            assert end+4==len(b)
            break
        pos=end+4
    else:
        raise AssertionError(f'Missing PNG end {p}')
    return w,h,hashlib.sha256(b).hexdigest()
for i in sys.argv[1:]:
    f=ROOT/'candidates'/f'Q{i}.json'
    d=json.loads(f.read_text())
    p=pathlib.Path(d['path'])
    assert p.is_file(), str(p)
    w,h,source_hash=verify_png(p)
    dst=pathlib.Path('Art/places')/f'wd_Q{i}.png'
    assert not dst.exists(), f'Will not overwrite existing image: {dst}'
    temp=ROOT/f'Q{i}-checked.png'
    if (w,h)==(1672,941):
        shutil.copyfile(p,temp)
    elif abs(w/h-1672/941)<0.02:
        subprocess.run(['sips','-z','941','1672',str(p),'--out',str(temp)],check=True,stdout=subprocess.DEVNULL)
    else:
        raise AssertionError(f'Aspect ratio incompatible: {w}×{h}')
    destw,desth,dest_hash=verify_png(temp)
    assert (destw,desth)==(1672,941)
    os.link(temp,dst)
    d.update({'mode':'OpenAI built-in image generation','generated_dimensions':[w,h],'generated_sha256':source_hash,'final_dimensions':[destw,desth],'sha256':dest_hash,'destination':str(dst)})
    (ROOT/f'Q{i}.json').write_text(json.dumps(d,indent=2))
    print(f'Installed {dst} {dest_hash}',flush=True)
