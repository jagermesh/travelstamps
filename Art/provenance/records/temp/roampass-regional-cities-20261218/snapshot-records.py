from pathlib import Path
import hashlib,shutil,tempfile
source=Path('/tmp/roampass-regional-cities-20261218'); target=Path('Art/provenance/records/temp')/source.name
for p in sorted(source.rglob('*')):
 if not p.is_file() or p.suffix.lower() not in {'.json','.jsonl','.tsv','.csv','.txt','.md','.py','.log'} or p.stat().st_size>5_000_000:continue
 b=p.read_bytes();dest=target/p.relative_to(source)
 if dest.exists():
  if dest.read_bytes()==b:continue
  dest=dest.with_name(dest.stem+'.'+hashlib.sha256(b).hexdigest()[:12]+dest.suffix)
 if dest.exists():continue
 dest.parent.mkdir(parents=True,exist_ok=True)
 with tempfile.NamedTemporaryFile(dir=dest.parent,prefix='.record-',delete=False) as f:f.write(b);tmp=Path(f.name)
 tmp.chmod(0o644);tmp.replace(dest)
