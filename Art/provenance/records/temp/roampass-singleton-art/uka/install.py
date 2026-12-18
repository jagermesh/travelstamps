from pathlib import Path
import hashlib, json, shutil, struct, subprocess, sys, tempfile, zlib

work = Path("/tmp/roampass-singleton-art/uka")
def inspect(path):
    data = path.read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', path
    pos = 8
    while pos < len(data):
        count = int.from_bytes(data[pos:pos+4], "big")
        end = pos + 12 + count
        assert end <= len(data) and zlib.crc32(data[pos+4:end-4]) == int.from_bytes(data[end-4:end], "big"), path
        if data[pos+4:pos+8] == b'IEND':
            assert end == len(data) and not count, path
            break
        pos = end
    else:
        raise ValueError(f"{path}: missing IEND")
    return struct.unpack(">II", data[16:24]), hashlib.sha256(data).hexdigest()

for identifier in sys.argv[1:]:
    info = json.loads((work/"candidates"/f"{identifier}.json").read_text())
    source = Path(info["path"])
    (w,h), src_hash = inspect(source)
    with tempfile.TemporaryDirectory(dir=work) as d:
        normalized = Path(d)/"image.png"
        if (w,h) != (1672,941):
            assert abs(w-1672) <= 2 and abs(h-941) <= 2, (w,h)
            subprocess.run(["sips","--resampleHeightWidth","941","1672",str(source),"--out",str(normalized)],check=True,capture_output=True)
        else:
            shutil.copyfile(source, normalized)
        size,digest = inspect(normalized)
        assert size == (1672,941)
        out = Path("Art/places")/f"wd_{identifier}.png"
        with out.open("xb") as f:
            f.write(normalized.read_bytes())
        assert inspect(out) == (size,digest)
    info.update({"source_sha256":src_hash,"source_dims":[w,h],"file":str(out),"sha256":digest,"dims":list(size),"method":"OpenAI built-in ImageGen"})
    (work/f"{identifier}.json").write_text(json.dumps(info,ensure_ascii=False,indent=2)+"\n")
    print(f"{out} {size} {digest}")
