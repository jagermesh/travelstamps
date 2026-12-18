import pathlib,json,subprocess
p=pathlib.Path('/tmp/roampass-mountain-ski/eu6')
for f in sorted((p/'candidates').glob('Q*.json')):
 if (p/f.name).exists():continue
 d=json.loads(f.read_text()); print(d['id']); subprocess.run(['sips','-Z','600',d['path'],'--out','/tmp/roampass-eu6-'+d['id']+'.png'],stdout=subprocess.DEVNULL,check=True)
