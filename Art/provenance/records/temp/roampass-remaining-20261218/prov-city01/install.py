import sys,json,struct,zlib,hashlib,os,subprocess,shutil,tempfile
from pathlib import Path
data=json.loads(sys.argv[1]); root=Path(sys.argv[2])
src=Path(data["source"]); dest=Path("Art/places")/data["id"].replace(":","_").join(["",".png"])
if dest.exists():
    raise RuntimeError(f"Will not replace {dest}")
def verify(path,exact=True):
    content=path.read_bytes(); assert content[:8]==b"\x89PNG\r\n\x1a\n"
    offset=8; size=None; last=None
    while offset < len(content):
        n,=struct.unpack(">I",content[offset:offset+4]); t=content[offset+4:offset+8]; raw=content[offset+8:offset+8+n]
        assert len(raw)==n
        expected,=struct.unpack(">I",content[offset+8+n:offset+12+n]); assert zlib.crc32(t+raw)==expected
        if t==b"IHDR": size=struct.unpack(">II",raw[:8])
        offset+=n+12; last=t
    assert last==b"IEND" and offset==len(content) and size is not None
    if exact: assert size==(1672,941),size
    return size,hashlib.sha256(content).hexdigest()
size,source_hash=verify(src,False)
if size==(1672,941):
    with dest.open("xb") as f:f.write(src.read_bytes())
else:
    assert abs(size[0]-1672)<=2 and abs(size[1]-941)<=2,size
    tmp=Path(tempfile.mkdtemp(dir=root))/src.name
    subprocess.run(["sips","--resampleHeightWidth","941","1672",str(src),"--out",str(tmp)],check=True,capture_output=True)
    verify(tmp)
    with dest.open("xb") as f:f.write(tmp.read_bytes())
    tmp.unlink();tmp.parent.rmdir()
size,master_hash=verify(dest)
data.update({"source_sha256":source_hash,"master":str(dest),"master_sha256":master_hash,"dimensions":list(size),"visual_review":"accepted"})
(root/(dest.stem+".json")).write_text(json.dumps(data,indent=2,ensure_ascii=False)+"\n")
print(dest,master_hash,size)
