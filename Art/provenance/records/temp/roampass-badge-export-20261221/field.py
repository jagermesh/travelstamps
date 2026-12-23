from center import *
source=Path('generated_images/exec-8831d5cf-0542-4685-832f-d4fca40086d1.png')
p=Path(FIELD); old_audit=next(d for d in json.loads((T/'prior-audit.json').read_text()) if d['path']==FIELD)
old=preserve(old_audit); links=json.loads((T/'field-prior-links.json').read_text())
resized=T/'field-resized.png'; a=measure(resized); assert a['clipped_alpha_count']==0
raw=decode(resized); shift=a['shift']; target=translated(raw,*shift); content=encode(resized,target)
new=T/'field-final.png'; new.write_bytes(content); assert decode(new)==target
after=measure(new); assert max(map(abs,after['center_offset']))<=1

def luminance(p):
    pix=decode(p); rgb=[pix[(y*N+x)*4:(y*N+x)*4+3] for y in range(170,370) for x in range(170,370)]; mean=[sum(r[i] for r in rgb)/len(rgb) for i in range(3)]; linear=[v/255 for v in mean]; linear=[v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in linear]; return {'mean_srgb':mean,'relative_luminance':sum(x*y for x,y in zip(linear,[.2126,.7152,.0722]))}
old_lum=luminance(old); new_lum=luminance(new); assert new_lum['relative_luminance']>old_lum['relative_luminance']*1.5
raw_source=source.read_bytes(); raw_sha=hashlib.sha256(raw_source).hexdigest(); original=ROOT/'originals'/f'{raw_sha}.png'
if not original.exists(): shutil.copy2(source,original)
r=dict(master=str(p),master_sha256=after['sha256'],source=str(source),source_sha256=raw_sha,reference=str(old),reference_sha256=old_audit['sha256'],prior_master_archive=f"Art/provenance/originals/{old_audit['sha256']}.png",prior_generation_records=links,prompt=(R/'fieldpatch-collectionBase-prompt.txt').read_text().strip(),technical_transform='OpenAI imagegen reference-based material edit. sips resize to 540 square, exact integer RGBA centered translation (no clipping). Verified centered master decode equals translated bytes, archived old master and original generated image.',resized_audit=a,before=old_audit,after={**after,'path':str(p)},old_center_color=old_lum,new_center_color=new_lum)
(R/'fieldpatch-collectionBase.json').write_text(json.dumps(r,indent=2,ensure_ascii=False)+'\n')
shutil.copy2(new,p); assert hashlib.sha256(p.read_bytes()).hexdigest()==r['master_sha256']; print(json.dumps({k:r[k] for k in ['master','master_sha256','source_sha256','old_center_color','new_center_color','after']},indent=2))
