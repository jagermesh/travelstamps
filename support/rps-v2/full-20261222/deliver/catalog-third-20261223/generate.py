"""Offline third catalog assignment. Reads only local snapshots and approved sources."""
import csv
import hashlib
import io
import json
import sqlite3
import zipfile
from collections import Counter
from pathlib import Path

HERE=Path(__file__).resolve().parent
PROJECT=HERE.parents[4]
SCOPE=HERE.parents[1]/"results/01R-local/review1160/review885/scope25/report"
RES=PROJECT/"Roampass/Resources"
CAT=RES/"catalog.json"
DB=RES/"roampass.sqlite"
DETAILS=RES/"details.sqlite"
FIXES=PROJECT/"Scripts/catalog_fixes_20261223.json"
EXPECTED="efa421de7dc2468d9720de482cddfeb28b5b41312c4ebf05bff9c0f349eed4f2"
PREVIOUS=["catalog-final-20261223","catalog-second-20261223"]
FIX={
 "wd:Q492185":("details","areaSquareKm",585.0,None,"Поле отсутствует. Не заменять площадью островов. Проверить радиус CheckIn и отсутствие старого значения при повторной сборке."),
 "wd:Q116155241":("details","areaSquareKm",0.36,None,"Поле отсутствует. Не ставить 1,31 км² без подтверждённых границ. Не обещать доступ."),
 "wd:Q2044535":("details","architect","Francesco Laparelli, Tumas Dingli","Renzo Piano","Автор указан только для нынешних ворот 2014 года. Проверить P84, Q190148, подпись, источник и порядок после apply_facts."),
 "wd:Q3312744":("details","inceptionYear",2026,None,"Нет inceptionYear, inceptionPrecision и подстановки 1997 в openedYear. Проверить скрытие строки основания."),
 "wd:Q692174":("catalog","interests",["unesco"],None,"Остаются historic_town и historicSites. Отсутствуют оба пути unesco. Старый тег не возвращается при повторной сборке."),
 "wd:Q5661721":("catalog","name","John Tanner State Park","John Tanner Park","Найти по обеим формам имени и прежнему ID. Не менять state_park до подтверждения уровня управления. Сохранить stateAndRegionalParks."),
}
RETIRE={
 "wd:Q63751":"Подтвердить прекращение работы постоянной площадки в Нью-Йорке и идентичность прежней точки. Передвижные выставки не заменяют адрес.",
 "wd:Q1625335":"Подтвердить окончательное закрытие и снос Holy Land Experience. Новый объект на участке не наследует ID.",
 "wd:Q1898465":"Подтвердить окончательное закрытие и отдельно решить судьбу filmLocations. До решения не выводить карточку и не снимать интерес.",
 "wd:Q8031892":"Подтвердить демонтаж недостроенного парка и отсутствие прежнего объекта. Не подменять его новым использованием территории.",
}
ACCESS={"wd:Q387771","wd:Q4953665","wd:Q5296018","wd:Q5444446","wd:Q6914568"}
SPLIT={"wd:Q5872855","wd:Q20898533","wd:Q35778579"}
JUNG="wd:Q181016"
DEFER="wd:Q1621383"
FIELDS=("id","name","kind","subtype","countryCodes","interests","interest","region","regions","regionCountries",
        "city","latitude","longitude","biome","umbrella","countryOnly","retired","feat","ai_featured")
HASH={}


def check(ok,msg):
    if not ok:
        raise ValueError(msg)


def digest(b):
    return hashlib.sha256(b).hexdigest()


def raw(p):
    data=p.read_bytes()
    HASH[str(p.relative_to(PROJECT))]=digest(data)
    return data


def encoded(obj):
    return (json.dumps(obj,ensure_ascii=False,allow_nan=False,indent=2)+"\n").encode()


def js(obj):
    return json.dumps(obj,ensure_ascii=False,allow_nan=False,separators=(",",":"))


def table(items):
    stream=io.StringIO(newline="")
    writer=csv.DictWriter(stream,fieldnames=list(items[0]))
    writer.writeheader()
    writer.writerows(items)
    return stream.getvalue().encode("utf-8-sig")


def rows(p):
    return list(csv.DictReader(io.StringIO(raw(p).decode("utf-8-sig"))))


def verify(folder):
    for line in raw(folder/"SHA256SUMS").decode().splitlines():
        sha,name=line.split("  ",1)
        check(digest((folder/name).read_bytes())==sha,folder/name)


def previous(catalog):
    result=[]
    fixes=json.loads(raw(FIXES))
    for name in PREVIOUS:
        folder=HERE.with_name(name)
        verify(folder)
        for entry in json.loads(raw(folder/"impact.json")):
            uid=entry["id"]
            before,after=entry["current"],entry["proposed"]
            current=catalog[uid]
            keys=set(before)|set(after)|set(FIELDS)
            mismatch={k:{"live":current.get(k),"target":after.get(k)} for k in sorted(keys) if current.get(k)!=after.get(k)}
            if uid in fixes["deferred"]:
                check(uid==DEFER and set(mismatch)=={"latitude","longitude"} and current==before,uid)
                state="deferred"
            elif uid in fixes["keep"]:
                check(not mismatch and before==after,uid)
                state="preserved"
            else:
                check(uid in fixes["places"] and not mismatch and before!=after,(uid,mismatch))
                state="matches_target"
            result.append(dict(package=name,id=uid,name=current["name"],status=state,
                               fields=js(sorted(k for k in keys if before.get(k)!=after.get(k))),differences=js(mismatch)))
    check(Counter(r["status"] for r in result)==Counter(matches_target=26,preserved=3,deferred=1),"prior counts")
    return result


def read_db(file):
    raw(file)
    return sqlite3.connect(file.as_uri()+"?mode=ro&immutable=1",uri=True)


def dbcheck(app,card):
    uid=card["id"]
    row=app.execute("SELECT name,kind,subtype,biome,lat,lon,city_region,city,retired,umbrella,country_only,feat,ai_featured FROM places WHERE id=?",(uid,)).fetchone()
    fields=("name","kind","subtype","biome","latitude","longitude","region","city","retired","umbrella","countryOnly","feat","ai_featured")
    check(row==tuple(card.get(k) for k in fields),(uid,row))
    for table_name,key in (("country","countryCodes"),("interest","interests")):
        values=[r[0] for r in app.execute(f"SELECT {table_name} FROM place_{table_name} WHERE place_id=? ORDER BY ord",(uid,))]
        check(values==card.get(key,[]),(uid,key))


def details(db,key,uid):
    # Read only the fields being corrected or explicitly guarded.
    fields=("areaSquareKm","architect","inceptionYear","openedYear","inceptionPrecision")
    cols=",".join("json_extract(json,'$."+k+"')" for k in fields)
    row=db.execute(f"SELECT {cols} FROM details WHERE {key}=?",(uid,)).fetchone()
    check(row is not None,uid)
    return dict(zip(fields,row,strict=True))


def state(card):
    check(not any(card.get(k) for k in ("countryOnly","umbrella","interest")) and len(card["countryCodes"])==1,card["id"])
    code=card["countryCodes"][0]
    check(code!="RU",code)
    active=not card.get("retired",False)
    base={"national":"nationalParks","regional":"stateAndRegionalParks","protected":"natureReserves",
          "landmark":"historicSites" if card["subtype"] in ("historic_town","gate") else "landmarks"}[card["kind"]]
    tags=card.get("interests",[]) if active else []
    featured=card.get("ai_featured",card.get("feat",True))
    full=[base] if active else []
    groups=full+tags
    paths=["/rps",f"/rps_country/{code}"] if active else []
    for g in groups:
        paths.extend([f"/rps_interest/{g}",f"/rps_country_interest/{code}/{g}"])
    check(len(set(paths))==len(paths)==int(active)*2*(1+len(groups)),card["id"])
    return dict(active=active,home=code,isFeatured=featured,full_all=groups,full_no_interests=full,
                selection_all=(full if featured else [])+tags,selection_no_interests=full if featured else [],paths=paths)


def build():
    verify(SCOPE)
    raw(HERE/"generate.py")
    data=raw(CAT)
    check(digest(data)==EXPECTED,"catalog changed")
    snapshot=json.loads(data)
    catalog={r["id"]:{k:r[k] for k in FIELDS if k in r} for r in snapshot["places"]}
    check(len(catalog)==len(snapshot["places"]),"duplicate catalog ID")
    earlier=previous(catalog)
    source=rows(SCOPE/"places.csv")
    disputed=rows(SCOPE/"paths.csv")
    adjacent=rows(SCOPE/"adjacent.csv")
    contexts={(r["id"],r["path"]):"conflict" for r in disputed}
    contexts.update({(r["id"],r["path"]):r["prior"] for r in adjacent})
    check(Counter(contexts.values())==Counter(conflict=46,ready=7,control=15),"scope coverage")
    ids={r["id"] for r in source}
    check(len(ids)==len(source)==25 and ids.isdisjoint(snapshot["aliases"]) and ids.isdisjoint(r["id"] for r in earlier),"IDs")
    check(Counter(r["action"] for r in source)==Counter(fix=6,retire=4,policy=9,hold=4,keep=2),"decisions")
    check({r["id"] for r in source if r["action"]=="policy"}==ACCESS|SPLIT|{JUNG},"policy")
    app,db=read_db(DB),read_db(DETAILS)
    for r in earlier:
        dbcheck(app,catalog[r["id"]])
    assignment,changes,impact,paths,visibility=[],[],[],[],[]
    for row in source:
        uid=row["id"]
        current=catalog[uid]
        original=json.loads(row["catalog"])
        check({k:v for k,v in current.items() if k not in ("feat","ai_featured")}=={k:v for k,v in original.items() if k!="groups"},uid)
        dbcheck(app,current)
        facts=details(db,"id",uid)
        check(facts==details(app,"place_id",uid),uid)
        target=current.copy()
        mode=row["action"]
        gate={"hold":"no_change","keep":"preserve","policy":"access" if uid in ACCESS else "split" if uid in SPLIT else "format",
              "retire":"conditional","fix":"field"}[mode]
        acceptance=row["recommendation"]
        patch={}
        if mode=="fix":
            store,key,before,after,acceptance=FIX[uid]
            check((facts if store=="details" else current)[key]==before,uid)
            if key=="inceptionYear":
                check(facts["openedYear"] is None and facts["inceptionPrecision"] is None,uid)
        elif mode=="retire":
            store,key,before,after="catalog","retired",None,True
            check(key not in current,uid)
            acceptance=RETIRE[uid]
        if mode in ("fix","retire"):
            patch=dict(store=store,field=key,before_present=before is not None,before=before,
                       target_present=after is not None,target=after)
            changes.append(dict(id=uid,name=current["name"],gate=gate,**{k:js(v) if k in ("before","target") else v for k,v in patch.items()},
                                acceptance=acceptance))
            if store=="catalog":
                if after is None:
                    target.pop(key)
                else:
                    target[key]=after
        old,new=state(current),state(target)
        check(set(old["full_all"])==set(original["groups"]),uid)
        impact.append(dict(id=uid,gate=gate,current=current,delta=patch,scenario=target,before=old,if_accepted=new))
        for stage,values in (("current",old),("if_accepted",new)):
            visibility.append(dict(id=uid,stage=stage,**{k:js(v) if isinstance(v,list) else v for k,v in values.items() if k!="paths"}))
        for path in old["paths"]:
            prior=contexts.get((uid,path),"outside")
            removal=path not in new["paths"]
            instruction="conditional_retire" if removal and mode=="retire" else "remove_tag_path" if removal else (
                         "unchanged_control" if prior=="control" else "outside_review" if prior=="outside" else
                         "separate_fact" if prior=="ready" else "hold_comparison")
            paths.append(dict(id=uid,path=path,scope=prior,action=mode,gate=gate,active_if_accepted=not removal,
                              instruction=instruction,context=row["rps"]))
        assignment.append(dict(id=uid,name=row["name"],action=mode,gate=gate,issue=row["issue"],rationale=row["rationale"],
                               recommendation=row["recommendation"],acceptance=acceptance,rps=row["rps"],
                               disputed=row["conflicts"],before=len(old["paths"]),if_accepted=len(new["paths"]),version=row["wikidata"]))
    app.close()
    db.close()
    check(contexts.keys()<={(r["id"],r["path"]) for r in paths},"inactive keys")
    check(len(changes)==10 and len(visibility)==50 and len({(r["id"],r["path"]) for r in paths})==len(paths),"coverage")
    print(len(paths),sum(r["active_if_accepted"] for r in paths),Counter(r["instruction"] for r in paths))
    check(len(paths)==110 and sum(r["active_if_accepted"] for r in paths)==88,"scenario counts")
    files={name:raw(HERE/name) for name in ("README.md","implementation.md")}
    files.update({"assignment25.csv":table(assignment),"fields10.csv":table(changes),"impact.json":encoded(impact),
                  "previous30.csv":table(earlier),"rating-paths.csv":table(paths),"visibility.csv":table(visibility),
                  "scope46.csv":table([{k:r[k] for k in ("id","name","path","original_reason","original_url","wikidata")} for r in disputed]),
                  "sources.csv":raw(SCOPE/"sources.csv"),"wikidata.json":raw(SCOPE/"wikidata.json")})
    for a in ("fix","retire","policy","hold","keep"):
        files[a+".csv"]=table([r for r in assignment if r["action"]==a])
    files["provenance.json"]=encoded(dict(date="2026-12-23",decision="RPS1-38",sha256=HASH,
                                          catalog_fields=FIELDS,usage="Internal specification only. No import."))
    files["SHA256SUMS"]="".join(f"{digest(data)}  {name}\n" for name,data in sorted(files.items())).encode()
    for name,data in files.items():
        if not name.endswith(".md"):
            (HERE/name).write_bytes(data)
        check((HERE/name).read_bytes()==data,name)
    archive=HERE/"catalog-third-20261223.zip"
    with zipfile.ZipFile(archive,"w") as z:
        for name,data in sorted(files.items()):
            z.writestr(zipfile.ZipInfo(name),data,compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(archive) as z:
        check(not z.testzip() and len(z.namelist())==len(files) and all(z.read(k)==v for k,v in files.items()),"zip")
    print(len(files),digest(archive.read_bytes()))


if __name__=="__main__":
    build()
