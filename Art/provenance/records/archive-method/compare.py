from pathlib import Path
import subprocess,concurrent.futures,json,math
work=Path('/tmp/roampass-provenance-work'); rows=[l.split('\t') for l in (work/'recover-input.tsv').read_text().splitlines()]
def thumbnail(row):
 kind,p=row; r=subprocess.run(['ffmpeg','-v','error','-threads','1','-i',p,'-vf','scale=32:18:flags=area','-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','pipe:1'],capture_output=True,check=True);assert len(r.stdout)==32*18*3;return kind,p,r.stdout
with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:result=list(ex.map(thumbnail,rows))
masters=[x for x in result if x[0]=='master'];sources=[x for x in result if x[0]=='source'];out=[]
for _,p,b in masters:
 ranked=sorted((sum(abs(a-c) for a,c in zip(b,src))/len(b),name) for _,name,src in sources)
 out.append({'master':p,'candidates':[{'mae_rgb':round(score,5),'source':name} for score,name in ranked[:3]]});print(p,ranked[:2],flush=True)
(work/'similarity-candidates.json').write_text(json.dumps(out,indent=2))
