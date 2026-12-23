"""Rebuild the offline conflict review. Python 3.10+. --check does not publish."""
import argparse
import csv
import hashlib
import io
import json
import re
import zipfile
from collections import Counter, defaultdict
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PROJECT = ROOT.parents[7]
SRC = ROOT.parent/"report"
BASE = ROOT.parents[1]/"report"
CAT = PROJECT/"Roampass/Resources/catalog.json"
EXPECTED = "98b29da6f8d30fffadef7ab284c7732a6d38918182b35935d0728e19141ea57c"
ACTIONS = ("fix","retire","policy","hold","keep")
FIELDS = ("id","name","countryCodes","kind","subtype","latitude","longitude","interests","interest",
          "biome","city","region","regions","regionCountries","retired","umbrella","countryOnly")
LINK = re.compile(r"https://([a-z]{2,3}(?:-[a-z]+)?)\.wikipedia\.org/w/index\.php\?oldid=([1-9]\d*)")
HASHES = {}


def check(ok, reason):
    if not ok:
        raise ValueError(str(reason))


def unique(items):
    result={}
    for key,value in items:
        check(key not in result,("duplicate",key))
        result[key]=value
    return result


def sha(data):
    return hashlib.sha256(data).hexdigest()


def raw(file):
    data=file.read_bytes()
    check(HASHES.setdefault(file.relative_to(PROJECT).as_posix(),sha(data))==sha(data),file)
    return data


def parse(data):
    return json.loads(data,object_pairs_hook=unique)


def js(data):
    return json.dumps(data,ensure_ascii=False,allow_nan=False,separators=(",",":"))


def encode(data):
    return (js(data)+"\n").encode()


def rows(data,delimiter=","):
    return list(csv.DictReader(io.StringIO(data.decode("utf-8-sig")),delimiter=delimiter,
                               quoting=csv.QUOTE_NONE if delimiter=="\t" else csv.QUOTE_MINIMAL))


def table(data,keys=None):
    buf=io.StringIO(newline="")
    writer=csv.DictWriter(buf,fieldnames=keys or list(data[0]))
    writer.writeheader()
    writer.writerows(data)
    return buf.getvalue().encode("utf-8-sig")


def verified(folder):
    manifest=unique((k,v) for v,k in (s.split("  ",1) for s in raw(folder/"SHA256SUMS").decode().splitlines()))
    def get(file):
        data=raw(folder/file)
        check(sha(data)==manifest[file],file)
        return data
    return get


def pair(row):
    return row["id"],row["path"]


def selection(get):
    conflicts=unique((pair(r),r) for r in rows(get("conflicts.csv")))
    ids={k[0] for k in conflicts}
    check(len(conflicts)==46 and len(ids)==25,"conflict totals")
    reviewed=unique((pair(r),r) for r in rows(get("paths.csv")) if r["id"] in ids)
    check({k:v for k,v in reviewed.items() if v["action"]=="conflict"}==conflicts,"conflict rows")
    eligible=unique((pair(r),r) for r in rows(get("eligible.csv")) if r["id"] in ids)
    check({k:{f:r[f] for f in ("id","name","path","fact")} for k,r in reviewed.items()
           if r["action"]=="ready"}==eligible,"eligible rows")
    controls=unique((pair(r),r) for r in rows(get("controls.csv")) if r["id"] in ids)
    check(not controls.keys()&reviewed.keys() and all(r["action"]=="control" for r in controls.values()),"controls")
    check(len(eligible)==7 and len({p[0] for p in eligible})==3 and len(controls)==15 and len(reviewed)==53,"other paths")
    cards=unique((r["id"],r) for r in rows(get("places.csv")) if r["id"] in ids)
    check(cards.keys()==ids,"place IDs")
    for uid,item in cards.items():
        check(parse(item["paths"])=={k[1]:r["action"] for k,r in reviewed.items() if k[0]==uid},uid)
        check(int(item["controls"])==sum(k[0]==uid for k in controls),uid)
    return conflicts,cards,reviewed,controls


def catalog(cards):
    get=verified(BASE)
    data=raw(CAT)
    check(sha(data)==EXPECTED,"Catalog version changed. Reconcile before publication.")
    catalog=unique((p["id"],{k:p[k] for k in FIELDS if k in p}) for p in parse(data)["places"] if p["id"] in cards)
    check(catalog.keys()==cards.keys(),"catalog coverage")
    baseline={}
    for uid,current in catalog.items():
        doc=parse(get(f"sources/{uid[3:]}.json"))
        ev=doc["evidence"]
        check(ev["name"]==cards[uid]["name"]==current["name"] and current["countryCodes"]==ev["countries"]
              and [current["latitude"],current["longitude"]]==ev["coordinates"]
              and all(current[k]==ev[k] for k in ("kind","subtype")),uid)
        current["groups"]=ev["groups"]
        baseline[uid]=doc["wikidata"]
        check(baseline[uid]["qid"]==uid[3:],uid)
    return catalog,baseline


def wd_url(qid,revision):
    return f"https://www.wikidata.org/w/index.php?title={qid}&oldid={revision}"


def sources(get,cards,baseline,reviewed):
    index=[]
    links=defaultdict(set)
    main={uid[3:] for uid in cards}
    def add(qid,origin,url,revision,checked,path=""):
        check(re.fullmatch(r"Q[1-9]\d*",qid) and int(revision)>0 and datetime.fromisoformat(checked).tzinfo,(qid,url))
        wd=url==wd_url(qid,revision)
        if not wd:
            link=LINK.fullmatch(url)
            check(link and link[2]==str(revision),(qid,origin,url))
            links[qid].add(url)
        index.append(dict(id="wd:"+qid,role="review" if qid in main else "reference_only",origin=origin,
                          path=path,revision=revision,checked=checked,url=url,
                          publisher="Wikidata" if wd else "Wikipedia",
                          license="CC0 1.0" if wd else "CC BY-SA 4.0 · только ссылка на версию"))
    cc0=parse(raw(ROOT/"cc0.json"))
    check(main<=cc0.keys(),"CC0 coverage")
    snapshot={}
    for qid,doc in cc0.items():
        check(doc["qid"]==qid and isinstance(doc["claims"],dict),qid)
        snapshot[qid]={k:doc[k] for k in ("qid","revision","checked","label","description","claims")}
        add(qid,"scope25",wd_url(qid,doc["revision"]),doc["revision"],doc["checked"])
    for uid,doc in baseline.items():
        add(uid[3:],"review1160",wd_url(uid[3:],doc["revision"]),doc["revision"],doc["retrieved"])
    for file in ("revisions.json","supplementary.json"):
        for qid,doc in parse(raw(ROOT/file)).items():
            check(qid==doc["qid"] and doc["title"].strip(),(qid,file))
            add(qid,file,doc["url"],doc["revision"],doc["checked"])
    matched=set()
    for item in rows(get("evidence.csv")):
        uid=item["id"]
        if uid not in cards:
            continue
        key=pair(item)
        check(key in reviewed and item["prior_wikidata"]==wd_url(uid[3:],baseline[uid]["revision"]),key)
        if item["selected"]=="True":
            check(key not in matched and all(item[k]==reviewed[key][k] for k in ("action","name","url")),key)
            matched.add(key)
        if item["url"]:
            add(uid[3:],"review885/"+item["stage"],item["url"],item["revision"],item["checked"],item["path"])
    check(matched==reviewed.keys(),"evidence coverage")
    return index,links,snapshot


def decisions(cards):
    data=rows(raw(ROOT/"decisions.tsv"),"\t")
    result={}
    for item in data:
        check(list(item)==["id","action","issue","rationale","recommendation","rps"],"TSV header or extra fields")
        check(all(isinstance(v,str) and v.strip() and not re.search(r"https?://",v) for v in item.values()),item["id"])
        uid=item["id"]
        check(uid not in result and item["action"] in ACTIONS,uid)
        result[uid]=item
    check(result.keys()==cards.keys(),("decision IDs",result.keys()^cards.keys()))
    return result


def build(check_only):
    HASHES.clear()
    raw(ROOT/"build.py")
    get=verified(SRC)
    conflicts,cards,reviewed,controls=selection(get)
    catalog_data,baseline=catalog(cards)
    index,links,snapshot=sources(get,cards,baseline,reviewed)
    print("Verified",len(cards),"IDs",len(conflicts),"conflicts",len(reviewed)-len(conflicts),"other paths",
          len(controls),"controls",len(index),"source rows")
    if check_only and not (ROOT/"decisions.tsv").exists():
        print("Waiting for decisions.tsv. No output written.")
        return
    actions=decisions(cards)
    places=[]
    paths=[]
    adjacent=[]
    for uid in sorted(cards,key=lambda k:(ACTIONS.index(actions[k]["action"]),int(k[4:]))):
        qid=uid[3:]
        current=catalog_data[uid]
        decision=actions[uid]
        common=dict(id=uid,name=current["name"],**{k:v for k,v in decision.items() if k!="id"})
        disputed=[key[1] for key in conflicts if key[0]==uid]
        other=[r for k,r in reviewed.items() if k[0]==uid and k not in conflicts]
        ctrl=[k[1] for k in controls if k[0]==uid]
        version=wd_url(qid,snapshot[qid]["revision"])
        places.append(dict(**common,conflicts=len(disputed),conflict_paths=js(disputed),
                           eligible_paths=js([r["path"] for r in other if r["action"]=="ready"]),
                           control_paths=js(ctrl),catalog=js(current),wikidata=version,wiki_links=js(sorted(links[qid]))))
        for path in disputed:
            record=conflicts[uid,path]
            check(record["name"]==current["name"] and record["url"] in links[qid],(uid,path))
            paths.append(dict(**common,path=path,original_action=record["action"],original_reason=record["reason"],
                              question=record["question"],gap=record["gap"],original_url=record["url"],wikidata=version))
        for r in other:
            adjacent.append(dict(id=uid,name=current["name"],path=r["path"],prior=r["action"],file="eligible.csv"))
        for path in ctrl:
            adjacent.append(dict(id=uid,name=current["name"],path=path,prior="control",file="controls.csv"))
    check(len(paths)==46 and {pair(r) for r in paths}==conflicts.keys(),"path coverage")
    check(len(adjacent)==22 and not {pair(r) for r in adjacent}&conflicts.keys(),"adjacent paths")
    counts=Counter(r["action"] for r in places)
    proposals=[r for r in places if r["action"] in ("fix","retire")]
    pending=[r for r in places if r["action"] in ("hold","policy")]
    print(counts)
    if check_only:
        return
    files={"places.csv":table(places),"paths.csv":table(paths),"sources.csv":table(index),
           "proposals.csv":table(proposals,list(places[0])),"pending.csv":table(pending,list(places[0])),
           "adjacent.csv":table(adjacent),"wikidata.json":encode(snapshot)}
    labels=dict(fix="Предложить исправление",retire="Предложить вывод из активного каталога",
                policy="Запросить решение владельца",hold="Дособрать факты",keep="Сохранить карточку")
    summary="\n".join(f'| {a} | {labels[a]} | {counts[a]} | {sum(p["action"]==a for p in paths)} |' for a in ACTIONS)
    overlap=", ".join(r["name"] for r in places if r["eligible_paths"]!="[]")
    files["README.md"]=f"""# 01R · Сверка 25 карточек и 46 спорных путей

**Внутренние рекомендации. Решения владельца не получены.** Не импортировать. Каталог, визиты и баллы не менялись. В выборке только места с конфликтами в review885. Каждая карточка учтена один раз.

| Действие | Смысл | Места | Спорные пути |
|---|---|---:|---:|
{summary}
| Всего | | 25 | 46 |

[Карточки](places.csv) содержат проблему, обоснование, рекомендацию, последствия для RPS и исходные поля каталога. В [спорных путях](paths.csv) исходное замечание и вопрос сохранены отдельно. Действие относится ко всему ID. Поле rps содержит редакционную рекомендацию, а не оценку.

- [Предложения разработчику](proposals.csv) включают fix и retire. До согласования ничего не менять. Для retire сохранить ID, старые визиты и доступ к истории. Не объединять записи и не переносить оценки.
- [Вопросы владельцу и пробелы](pending.csv) включают policy и hold. Для keep сохранить карточку. Во всех случаях проверять применимость фактов к конкретному пути отдельно.
- [Соседние пути](adjacent.csv) исключены из 46 конфликтов. У трёх мест есть семь путей из eligible.csv предыдущей проверки ({overlap}). При смене сущности или охвата заново проверить зависимые пути. Ещё 15 контрольных путей у восьми мест оставлены без пересмотра.

## Происхождение и ограничения

Поля каталога сверены по ID со снимком Roampass от 22.12.2026, SHA-256 {EXPECTED}. Группы взяты из локальной выборки review1160. [Указатель источников](sources.csv) содержит QID, дату проверки и ссылку на ревизию. Строки review885 привязаны к пути. Другие строки относятся к объекту. Записи reference_only служат только для сверки. Изменения связанных ID в это задание не входят.

[Структурированные данные Wikidata](wikidata.json) распространяются под CC0. Ссылки Wikipedia ведут на конкретные версии, тексты статей не включены. Несколько языков и версий не гарантируют независимого подтверждения. Фактический доступ, сезонность и текущее состояние нельзя выводить из отсутствия сведений. Перед новой оценкой уточнить даты и применимость ограничения к конкретной части объекта. Сравнение с альтернативами здесь не проводилось.

[Хеши входов](provenance.json) указаны относительно корня проекта. [SHA256SUMS](SHA256SUMS) охватывает файлы ZIP, кроме самого манифеста.
""".encode()
    for path,digest in HASHES.items():
        check(sha((PROJECT/path).read_bytes())==digest,("source changed",path))
    files["provenance.json"]=encode(dict(inputs_sha256=HASHES,catalog_fields=FIELDS,review_only=True))
    files["SHA256SUMS"]="".join(f"{sha(v)}  {k}\n" for k,v in sorted(files.items())).encode()
    stream=io.BytesIO()
    with zipfile.ZipFile(stream,"w") as z:
        for k,v in sorted(files.items()):
            z.writestr(zipfile.ZipInfo(k),v,compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(stream) as z:
        check(z.testzip() is None and all(z.read(k)==v for k,v in files.items()),"archive verification")
    out=ROOT/"report"
    out.mkdir(exist_ok=True)
    for name,data in {**files,"scope25.zip":stream.getvalue()}.items():
        tmp=out/(name+".tmp")
        tmp.write_bytes(data)
        tmp.replace(out/name)
        check((out/name).read_bytes()==data,name)
    print("ZIP SHA256",sha(stream.getvalue()))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true",help="Verify inputs without publishing")
    build(parser.parse_args().check)
