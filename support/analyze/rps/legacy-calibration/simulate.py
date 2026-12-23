"""Read-only counterfactual legacy ai_featured calibration analysis.

Run from repository root. Writes analysis under this script's directory only.
Original opinion files, overrides and catalog are never modified.
"""
import bisect
import collections
import copy
import csv
import hashlib
import json
import math
import statistics
import sys
from pathlib import Path

ROOT = Path.cwd()
OUT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / 'Scripts/opinions'))
import ai_featured as af

C = json.load(open(ROOT / 'Scripts/opinions/ai_featured.config.json'))
cfg = af.deep_merge(C['defaults'], C['presets']['balanced-7500'])
world, overrides, art, models = af.load_world(str(ROOT), C)
cat_raw = (ROOT / 'Roampass/Resources/catalog.json').read_bytes()
cat = json.loads(cat_raw)
active = {p['id']: p for p in cat['places'] if not p.get('retired')}
claude, gpt = 'claude-sonnet', 'gpt-6.2'
keys = af.KEYS
pairs = sorted(i for i in active if af.known(models, cfg, i))
train = [i for i in pairs if int(hashlib.sha256(i.encode()).hexdigest(),16)%5!=0]
test = [i for i in pairs if int(hashlib.sha256(i.encode()).hexdigest(),16)%5==0]
assert len(pairs)>1000


def clamp(v): return min(10.0,max(0.0,v))


def known(model, row):
    sentinel = cfg['sentinel']
    return row['conf'] > cfg['unknown']['maxConf'] and not (model in sentinel['models'] and row['rg']==sentinel['rg'] and row['rgc']==sentinel['rgc'])


def mean_offset(ids, source, target, k):
    return statistics.mean(models[target][i][k]-models[source][i][k] for i in ids)


def isotonic_fit(ids, source, target, k):
    by = collections.defaultdict(list)
    for i in ids:
        by[models[source][i][k]].append(models[target][i][k])
    xs=sorted(by)
    blocks=[]
    for j,x in enumerate(xs):
        block=[j,j,len(by[x]),sum(by[x])]
        blocks.append(block)
        while len(blocks)>=2 and blocks[-2][3]/blocks[-2][2] > blocks[-1][3]/blocks[-1][2]:
            a,b=blocks[-2],blocks[-1]
            blocks[-2:]=[[a[0],b[1],a[2]+b[2],a[3]+b[3]]]
    ys=[0.0]*len(xs)
    for lo,hi,n,total in blocks:
        for i in range(lo,hi+1):ys[i]=total/n
    return xs,ys


def interpolate(x,xs,ys):
    j=bisect.bisect_left(xs,x)
    if j==0:return ys[0]
    if j==len(xs):return ys[-1]
    if x==xs[j]:return ys[j]
    return ys[j-1]+(ys[j]-ys[j-1])*(x-xs[j-1])/(xs[j]-xs[j-1])


def transforms(source,target,mode,ids):
    if mode=='offset':
        off={k:mean_offset(ids,source,target,k) for k in keys}
        return {k:(lambda v,k=k:clamp(v+off[k])) for k in keys},off
    fit={k:isotonic_fit(ids,source,target,k) for k in keys}
    return {k:(lambda v,k=k:interpolate(v,*fit[k])) for k in keys},fit


def map_models(direction,mode):
    changed=copy.deepcopy(models)
    for source,target in direction:
        func,_=transforms(source,target,mode,pairs)
        for i,v in changed[source].items():
            if not known(source,v):continue
            for k in keys:v[k]=func[k](v[k])
    return changed


def symmetric_quantile():
    # Each axis maps both distributions to their average quantiles, fitted on common known old opinions only.
    # Preserves ordinal position within a model without treating one model's scale as ground truth.
    changed=copy.deepcopy(models)
    for k in keys:
        sv={m:sorted(models[m][i][k] for i in pairs) for m in (claude,gpt)}
        for m in (claude,gpt):
            own=sv[m]
            for i,v in changed[m].items():
                if not known(m,models[m][i]):continue
                x=models[m][i][k]
                l=bisect.bisect_left(own,x);r=bisect.bisect_right(own,x)
                rank=(l+r-1)/2 if l<r else min(max(0,l),len(own)-1)
                quantile=min(1,max(0,rank/max(1,len(own)-1)))
                v[k]=sum(af.pctl(values,quantile) for values in sv.values())/2
    return changed


def active_featured(result):
    # Existing denylist rules, if any, match the real apply_opinions pass; retired excluded.
    ex=json.load(open(ROOT/'Scripts/ai_featured_exclusions.json'))
    rules=[r for r in ex.get('rules',[]) if r.get('ai_featured') is False]
    def excluded(p):
        for r in rules:
            if 'countryCodesContain' in r:
                if not set(r['countryCodesContain'])<=set(p.get('countryCodes',[])):continue
            elif p.get('countryCodes')!=r.get('countryCodes'):continue
            if 'subtypes' not in r and 'interests' not in r:return True
            if p.get('subtype') in r.get('subtypes',[]) or (set(p.get('interests',[]))&set(r.get('interests',[]))):return True
        return False
    return {i for i in result['featured'] if i in active and (overrides.get(i) is True or not excluded(active[i]))}


results={}
results['baseline']=af.run_preset('baseline',cfg,world,overrides,art,models)
for label,direction,mode in [('gpt_to_claude_offset',[(gpt,claude)],'offset'),('gpt_to_claude_isotonic',[(gpt,claude)],'isotonic'),('claude_to_gpt_offset',[(claude,gpt)],'offset'),('claude_to_gpt_isotonic',[(claude,gpt)],'isotonic')]:
    results[label]=af.run_preset(label,cfg,world,overrides,art,map_models(direction,mode))
# Existing supported symmetric score offsets are a separate sensitivity case, not the direct axis calibration above.
offset_cfg=copy.deepcopy(cfg);offset_cfg['calibration']['mode']='offset'
results['symmetric_category_offset']=af.run_preset('symmetric_category_offset',offset_cfg,world,overrides,art,models)
results['symmetric_quantile']=af.run_preset('symmetric_quantile',cfg,world,overrides,art,symmetric_quantile())
for label,m in [('claude_only',claude),('gpt_only',gpt)]:
    results[label]=af.run_preset(label,cfg,world,overrides,art,{m:models[m]})
base=active_featured(results['baseline']); actual={i for i,p in active.items() if p.get('ai_featured')}
art_exceptions=set(json.load(open(ROOT/'Scripts/art_not_featured.json'))['ids'])
named={i for i in active if i not in art_exceptions and (ROOT/'Art/places'/(i.replace(':','_')+'.png')).is_file()}
by_scenario={}
rows=[]
for scenario,res in results.items():
    featured=active_featured(res); drop=base-featured; add=featured-base
    by_scenario[scenario]={'featured':len(featured),'dropped':len(drop),'added':len(add),'net':len(featured)-len(base),'forced_in':res['forcedIn'],'forced_out':res['forcedOut'],'dropped_categories':dict(collections.Counter(world[i]['category'] for i in drop)),'dropped_countries':dict(collections.Counter(world[i]['country'] for i in drop)), 'named_art_rule_restored':len(drop & named), 'featured_after_named_art_rule_for_previous_featured':len(featured)+len(drop & named), 'drop_after_named_art_rule':len(drop-named)}
    for i in sorted(drop|add,key=lambda i:(i in add,-results['baseline']['rating'][i],i)):
        p=active[i]
        rows.append({'scenario':scenario,'change':'dropped' if i in drop else 'added','id':i,'name':p['name'],'country_codes':'/'.join(p['countryCodes']),'country':world[i]['country'],'region':p.get('region',''),'category':world[i]['category'],'subtype':p['subtype'],'baseline_rating':round(results['baseline']['rating'][i],2),'new_rating':round(res['rating'][i],2),'baseline_claude_model_score':round(results['baseline']['score'][claude].get(i,0),2),'baseline_gpt_model_score':round(results['baseline']['score'][gpt].get(i,0),2),'claude_conf':models[claude].get(i,{}).get('conf',''),'gpt_conf':models[gpt].get(i,{}).get('conf',''),'manual_override':overrides.get(i,''),'named_master':(ROOT/'Art/places'/(i.replace(':','_')+'.png')).is_file()})

def write_csv(path,rows,fields=None):
    with path.open('w',encoding='utf-8-sig',newline='') as out:
        if not rows and not fields:return
        w=csv.DictWriter(out,fieldnames=fields or list(rows[0]));w.writeheader();w.writerows(rows)
write_csv(OUT/'changes.csv',rows)
write_csv(OUT/'dropped-gpt-to-claude-isotonic.csv',[r for r in rows if r['scenario']=='gpt_to_claude_isotonic' and r['change']=='dropped'],list(rows[0]))
write_csv(OUT/'dropped-after-named-art-rule.csv',[r for r in rows if r['scenario']=='gpt_to_claude_isotonic' and r['change']=='dropped' and r['id'] not in named],list(rows[0]))
write_csv(OUT/'dropped-gpt-to-claude-offset.csv',[r for r in rows if r['scenario']=='gpt_to_claude_offset' and r['change']=='dropped'],list(rows[0]))
write_csv(OUT/'changes-symmetric-quantile.csv',[r for r in rows if r['scenario']=='symmetric_quantile'],list(rows[0]))
metrics={}
for k in keys:
    c=[models[claude][i][k] for i in pairs];g=[models[gpt][i][k] for i in pairs]
    metrics[k]={'claude_mean':statistics.mean(c),'gpt_mean':statistics.mean(g),'gpt_minus_claude':statistics.mean(b-a for a,b in zip(c,g)),'mae':statistics.mean(abs(b-a) for a,b in zip(c,g))}
    for source,target,prefix in [(gpt,claude,'gpt_to_claude'),(claude,gpt,'claude_to_gpt')]:
        metrics[k][prefix]={}
        for mode in ('offset','isotonic'):
            f,params=transforms(source,target,mode,train)
            metrics[k][prefix][mode]={'heldout_mae':statistics.mean(abs(f[k](models[source][i][k])-models[target][i][k]) for i in test),'heldout_uncalibrated_mae':statistics.mean(abs(models[source][i][k]-models[target][i][k]) for i in test),'map_examples':{str(x):round(f[k](x),2) for x in (0,2,4,6,8,9,10)}}
summary={'catalog_sha256':hashlib.sha256(cat_raw).hexdigest(),'active_places':len(active),'actual_featured':len(actual),'recomputed_featured':len(base),'baseline_differences':len(actual^base),'threshold':cfg['selection']['threshold'],'paired_known_old':len(pairs),'train':len(train),'test':len(test),'axis_metrics':metrics,'scenarios':by_scenario}
(OUT/'summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2)+'\n')
print('catalog',len(active),'featured actual/recomputed',len(actual),len(base),'different',len(actual^base),'paired',len(pairs));
for k,v in metrics.items():print(k,round(v['claude_mean'],2),round(v['gpt_mean'],2),'diff',round(v['gpt_minus_claude'],2),'test MAE raw/isotonic',round(v['gpt_to_claude']['isotonic']['heldout_uncalibrated_mae'],2),round(v['gpt_to_claude']['isotonic']['heldout_mae'],2))
for k,v in by_scenario.items():print(k, v['featured'],v['dropped'],v['added'],v['net'])
