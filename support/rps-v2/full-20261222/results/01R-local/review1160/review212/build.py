"""Rebuild the internal fact review from 36 matched C packets. Python 3.10+."""
import csv
import hashlib
import io
import json
import re
import zipfile
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BASE = ROOT.parent
SRC = BASE/"report"
SCOPE = BASE/"scope68/report"
ACTIONS = ("ready","weak","repeat","conflict")
DATE = "2026-12-23"
HASHES = {}
LIMIT = "Доступ, срок действия и сезон не проверены. Альтернативы не установлены."
LINK = re.compile(r"https://en\.wikipedia\.org/w/index\.php\?oldid=[1-9]\d*")


def check(condition, msg):
    if not condition:
        raise ValueError(msg)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def unique(pairs):
    result = {}
    for key,value in pairs:
        check(key not in result, ("duplicate",key))
        result[key]=value
    return result


def js(data):
    return json.dumps(data, ensure_ascii=False, separators=(",",":"), allow_nan=False)


def encoded(data):
    return (js(data)+"\n").encode()


def raw(file):
    data=file.read_bytes()
    check(HASHES.setdefault(file.relative_to(BASE).as_posix(),sha(data))==sha(data), file)
    return data


def read(data):
    return json.loads(data,object_pairs_hook=unique)


def records(data):
    return list(csv.DictReader(io.StringIO(data.decode("utf-8-sig"))))


def table(rows, columns=None):
    stream=io.StringIO(newline="")
    writer=csv.DictWriter(stream,fieldnames=columns or list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue().encode("utf-8-sig")


def verified(folder):
    manifest=unique((name,h) for h,name in (line.split("  ",1) for line in raw(folder/"SHA256SUMS").decode().splitlines()))
    def get(name):
        data=raw(folder/name)
        check(sha(data)==manifest[name],name)
        return data
    return get


def fresh(field):
    return field=="cityLinks" or field.startswith("wd.") or bool(re.fullmatch(r"P\d+",field))


def valid(action,fact,reason,context):
    check(action in ACTIONS and isinstance(reason,str) and reason.strip(),context)
    check(isinstance(fact,str) and (bool(fact.strip()) if action=="ready" else fact=="") and len(fact.split())<=25,context)
    check(not re.search("https?://",fact+reason),context)


def editorial(candidates):
    file=ROOT/"overrides.json"
    if not file.exists():
        return {}
    data=read(raw(file))
    check(isinstance(data,list),file)
    corrections={}
    for item in data:
        check(set(item)=={"id","path","action","fact","reason","url"},item)
        uid,path=item["id"],item["path"]
        valid(item["action"],item["fact"],item["reason"],(uid,path))
        check(item["url"]=="" or LINK.fullmatch(item["url"]),item)
        check((uid,path) in candidates or (path=="*" and any(key[0]==uid for key in candidates)),item)
        check((uid,path) not in corrections,item)
        corrections[uid,path]=item
    return corrections


def collect():
    get=verified(SRC)
    scope=verified(SCOPE)
    overlaps=unique((r["id"],r) for r in records(scope("overlap.csv")))
    check(len(overlaps)==5 and all(r["action"]=="keep" for r in overlaps.values()),"scope decisions")
    candidates=unique(((r["id"],r["path"]),r) for r in records(get("candidate.csv")))
    check(len(candidates)==318 and len({uid for uid,p in candidates})==212,"selection")
    overlap={(uid,p) for uid,r in overlaps.items() for p in read(r["candidate_paths"])}
    check(len(overlap)==8 and overlap=={k for k in candidates if k[0] in overlaps},"overlap keys")
    edits=editorial(candidates)
    names={f"C{i:03}.json" for i in range(1,37)}
    for folder in ("input","out"):
        check({p.name for p in (ROOT/folder).glob("C*.json")}==names,folder)
    meta=read(get("provenance.json"))
    status=read(raw(ROOT/"status.json"))
    check(status["batches"]==status["expected"]==36 and status["contexts"]==318 and status["places"]==212,"status")
    files={"TASK.md":raw(ROOT/"TASK.md")}
    raw(ROOT/"build.py")
    model, paths, proof, restrictions=[],[],[],[]
    covered, seen, used=set(),set(),set()
    for packet in sorted(names):
        batch=read(raw(ROOT/"input"/packet))
        answers=read(raw(ROOT/"out"/packet))
        check(isinstance(answers,list) and len(batch["places"])==len(answers)==(6 if packet!="C036.json" else 2),packet)
        for card,answer in zip(batch["places"],answers,strict=True):
            uid=card["id"]
            check(set(answer)=={"id","decisions"} and answer["id"]==uid and uid not in seen,(packet,uid))
            seen.add(uid)
            note=overlaps.get(uid,{}).get("rationale","")
            check(note==card.get("scopeNote",""),uid)
            src=f"sources/{uid[3:]}.json"
            source=get(src)
            snapshot=read(source)
            wd,ev=snapshot["wikidata"],snapshot["evidence"]
            check(card["evidence"]==ev and wd["qid"]==uid[3:],uid)
            files[src]=source
            check(card["prior"] and len(card["prior"])==len(answer["decisions"]),uid)
            for (path,question,keys),decision in zip(card["prior"],answer["decisions"],strict=True):
                pair=(uid,path)
                check(pair not in covered,pair)
                covered.add(pair)
                orig=candidates[pair]
                check(orig["action"]=="candidate" and orig["prior_status"]=="insufficient" and
                      orig["name"]==ev["name"] and orig["prior_question"]==question and read(orig["refs"])==keys,pair)
                check(orig["source_sha256"]==sha(source) and orig["source_file"]==src and
                      orig["version"]==f'https://www.wikidata.org/w/index.php?title={uid[3:]}&oldid={wd["revision"]}',pair)
                check(len(decision)==4,pair)
                act,refs,fact,reason=decision
                valid(act,fact,reason,pair)
                check(isinstance(refs,list) and 1<=len(refs)==len(set(refs))<=5
                      and all(k in ev and ev[k] not in (None,"",[]) for k in keys+refs),pair)
                check(act!="ready" or any(map(fresh,refs)),pair)
                key=dict(id=uid,name=ev["name"],path=path)
                model.append(dict(**key,action=act,fact=fact,reason=reason,refs=js(refs),packet=packet[:-5]))
                editor=edits.get(pair,edits.get((uid,"*")))
                url=""
                if editor:
                    used.add((uid,editor["path"]))
                    act,fact,reason,url=(editor[k] for k in ("action","fact","reason","url"))
                check(act!="ready" or url or any(map(fresh,refs)),pair)
                mode="editor" if editor else "model"
                row=dict(**key,action=act,fact=fact,reason=reason,decision=mode,scope_note=note,
                         question=question,initial_refs=js(keys),model_refs=js(refs),editor_url=url,
                         source=src,packet=packet[:-5])
                paths.append(row)
                context=[LIMIT]
                if note:
                    context.append(note)
                if "cityLinks" in refs:
                    context.append("Связь по городу и близости не доказывает положения в центре, доступности или единого маршрута.")
                if any('"P582"' in js(ev[k]) for k in refs):
                    context.append("Сверить период конкретного утверждения с P582.")
                if act=="conflict":
                    context.append("Не использовать до независимого разрешения противоречия.")
                restrictions.append(dict(**key,limitations=" ".join(context)))
                for field in dict.fromkeys(keys+refs+(["editor_url"] if url else [])):
                    roles=[tag for tag,group in (("candidate",keys),("model",refs),("editor_link",["editor_url"])) if field in group]
                    catalog=field in {"name","kind","coordinates","countries","groups","subtype","cityLinks"}
                    islink=field=="editor_url"
                    local=field.startswith("facts.")
                    source_url=orig["version"]
                    publisher="Wikidata · Wikimedia Foundation"
                    license_name="CC0 1.0"
                    independence="Один источник Wikidata. Несколько свойств не дают независимого подтверждения."
                    asof=wd["retrieved"]
                    value=ev.get(field)
                    if catalog or local:
                        version=meta["catalog" if catalog else "details"]
                        source_url=f"{src}#/evidence/{field}"
                        publisher="Roampass" if catalog else "Wikidata · локальный снимок Roampass"
                        license_name="Собственные поля проекта, внутренняя проверка" if catalog else "CC0 1.0"
                        independence="Возможен общий источник с Wikidata."
                        asof="2026-12-22 · SHA256 "+version
                    if islink:
                        source_url=url
                        publisher="Wikipedia · Wikimedia Foundation"
                        license_name="CC BY-SA 4.0 · только ссылка на версию, внутреннее использование"
                        independence="Независимость от Wikidata не установлена."
                        asof=DATE
                    proof.append(dict(**key,action=act,field=field,role=js(roles),value="" if islink else js(value),
                                      publisher=publisher,license=license_name,checked=DATE,source_date=asof,
                                      url=source_url,independence=independence,source=src,source_sha256=sha(source)))
    check(covered==candidates.keys() and len(seen)==212 and edits.keys()==used,"coverage or unused override")
    check(Counter(r["action"] for r in model)==Counter(status["actions"]),"model counts")
    files["model.csv"]=table(model)
    files["paths.csv"]=table(paths)
    files["proof.csv"]=table(proof)
    files["limitations.csv"]=table(restrictions)
    files["overlap.csv"]=table([r for r in paths if r["scope_note"]])
    return paths, files, meta


def build():
    HASHES.clear()
    paths,files,meta=collect()
    by_id=defaultdict(list)
    for row in paths:
        by_id[row["id"]].append(row)
    places=[]
    eligible=[]
    for uid,group in by_id.items():
        decisions=Counter(r["action"] for r in group)
        places.append(dict(id=uid,name=group[0]["name"],contexts=len(group),
                           **{a:decisions[a] for a in ACTIONS},scope_note=group[0]["scope_note"],
                           actions=js({r["path"]:r["action"] for r in group})))
        for item in group:
            if item["action"]=="ready":
                eligible.append({k:item[k] for k in ("id","name","path","fact")})
    unresolved=[r for r in paths if r["action"]!="ready"]
    check(len(places)==212 and len(eligible)+len(unresolved)==318,"output coverage")
    files["places.csv"]=table(places)
    files["eligible.csv"]=table(eligible,["id","name","path","fact"])
    files["unresolved.csv"]=table(unresolved,list(paths[0]))
    n_ready=len({r["id"] for r in eligible})
    mixed=sum(0<p["ready"]<p["contexts"] for p in places)
    differing=sum(len(set(read(p["actions"]).values()))>1 for p in places)
    comparison=(f"Число мест с разными выводами по путям — {differing}." if differing
                else "У каждого места выводы по рассмотренным путям совпали.")
    changes=sum(r["decision"]=="editor" for r in paths)
    counts=Counter(r["action"] for r in paths)
    ids={a:len({r["id"] for r in paths if r["action"]==a}) for a in ACTIONS}
    labels={"ready":"отдельный факт для проверки","weak":"недостаточно для данного контекста",
            "repeat":"повтор прежнего сведения","conflict":"противоречие"}
    summary="\n".join(f'| {a} | {labels[a]} | {counts[a]} | {ids[a]} |' for a in ACTIONS)
    files["README.md"]=f"""# 01R · Проверка 318 оснований у 212 мест

**Внутренний отчёт. Не импортировать.** Баллов и рангов нет. Статус ready обозначает только отдельное фактическое дополнение. Он сам по себе не даёт разрешения на переоценку.

[Факты без подсказок о решении](eligible.csv) охватывают {len(eligible)} путей у {n_ready} мест. Число контекстов, где [вопрос остаётся открытым](unresolved.csv), — {len(unresolved)}. {comparison} Не переносить результат на другие страны, темы или оси того же ID.

| Действие | Значение | Пути | Уникальные места |
|---|---|---:|---:|
{summary}

[Места](places.csv) содержат по одной строке на ID. В таблице выше одно место может попадать в несколько строк. Для [всех путей](paths.csv) ключом служит пара id и path. [Пять пересечений](overlap.csv) дают восемь отдельных путей. Для всех пяти сохранена карточка по итогам scope68. Это решение о карточке, без автоматического допуска фактов.

## Как использовать

1. Сверить [доказательства](proof.csv) и [ограничения](limitations.csv) для пары id и path. Столбец role различает изначально предложенные поля candidate, ссылки независимого разбора model и ссылку редактора editor_link. Снимки sources содержат входные поля и полные утверждения Wikidata с рангом и уточнениями. Пустое значение у ссылки редактора намеренно. Тексты статей не копировались.
2. Окончательное решение в paths.csv имеет приоритет над [исходным ответом модели](model.csv). Редактор уточнил {changes} путей. Для общего уточнения по ID применяется один текст ко всем его путям, явная правка пути важнее общей. Исходные ссылки модели не служат автоматическим подтверждением новой формулировки. Сверять её отдельно. Уровень проверки указан в decision и action.
3. {LIMIT} Для cityLinks подтверждено только совпадение города и страны с близостью около 10 км по снимку каталога. Несколько свойств Wikidata, повторный ответ модели и ссылки с общим первоисточником не являются независимой проверкой. Спорные факты, доступ и рекорды требуют независимого подтверждения на дату следующего снимка.
4. После редакционной проверки составить одну обновлённую карточку на ID, привязать дополнения только к применимым путям. Передавать обеим моделям одинаковую версию без причин отбора, решений, ссылок на прошлые ответы и старых баллов. В eligible.csv вынесены только ID, имя, путь и факт. Не отправлять моделям весь архив. Если данных недостаточно, оставить пробел открытым, не назначать ноль.

## Контроль

Проверены все 36 пар пакетов, порядок ID, контексты, вопросы, исходные и повторные ссылки, содержание полей против снимков review1160, пересечение со scope68 и суммы источников. В [задании](TASK.md) записаны правила независимого разбора. [Происхождение](provenance.json) содержит хеши входов относительно review1160. Ссылки на каталог в proof.csv ведут к сохранённому полю внутри ZIP. Хеш исходной версии указан рядом. Данные Wikidata CC0 могут содержать ошибки. Редакционные ссылки на версии Wikipedia используются только внутри проверки. [SHA256SUMS](SHA256SUMS) охватывает все файлы поставки, кроме самого манифеста.
""".encode()
    for k,v in HASHES.items():
        check(sha((BASE/k).read_bytes())==v,k)
    files["provenance.json"]=encoded(dict(date=DATE,inputs_sha256=HASHES,catalog=meta["catalog"],details=meta["details"],
                                         use="Internal 01R only. No ratings or imports."))
    files["SHA256SUMS"]="".join(f"{sha(v)}  {k}\n" for k,v in sorted(files.items())).encode()
    stream=io.BytesIO()
    with zipfile.ZipFile(stream,"w") as z:
        for key,value in sorted(files.items()):
            z.writestr(zipfile.ZipInfo(key),value,compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(stream) as z:
        check(not z.testzip() and len(z.namelist())==len(files) and all(z.read(k)==v for k,v in files.items()),"zip")
    for name,data in {**files,"review212.zip":stream.getvalue()}.items():
        destination=ROOT/"report"/name
        destination.parent.mkdir(parents=True,exist_ok=True)
        tmp=destination.with_suffix(destination.suffix+".tmp")
        tmp.write_bytes(data)
        tmp.replace(destination)
        check(destination.read_bytes()==data,destination)
    print(counts,ids,"mixed",mixed,"edits",changes,"files",len(files),"SHA256",sha(stream.getvalue()))


if __name__=="__main__":
    build()
