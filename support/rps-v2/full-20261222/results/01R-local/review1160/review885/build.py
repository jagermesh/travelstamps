"""Offline review of 885 places. Python 3.10+. --check never writes output."""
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
BASE = ROOT.parent
SRC = BASE/"report"
MISSING = "wd:Q122896545"
ACTIONS = ("ready", "weak", "repeat", "conflict")
DATE = "2026-12-23"
LIMITS = "Доступ, сезон, срок действия факта и альтернативы не установлены."
LINK = re.compile(r"https://([a-z]{2,3}(?:-[a-z]+)?)\.wikipedia\.org/w/index\.php\?oldid=([1-9]\d*)")
SHA = re.compile(r"[0-9a-f]{64}")
HASHES = {}
BARN = "https://en.wikipedia.org/w/index.php?oldid=1391628859"
REJECTION = ("Прямой статьи об участке нет. Ссылка на амбар Q7171969 отклонена. "
             "Близость координат по Wikidata, ревизия 2541849247, не доказывает тождества с участком.")


def check(ok, msg):
    if not ok:
        raise ValueError(str(msg))


def unique(pairs):
    values={}
    for k,v in pairs:
        check(k not in values, ("duplicate",k))
        values[k]=v
    return values


def sha(data):
    return hashlib.sha256(data).hexdigest()


def raw(path):
    data=path.read_bytes()
    check(HASHES.setdefault(path.relative_to(BASE).as_posix(),sha(data))==sha(data),path)
    return data


def read(path):
    return json.loads(raw(path),object_pairs_hook=unique)


def js(data):
    return json.dumps(data,ensure_ascii=False,allow_nan=False,separators=(",",":"))


def table(rows,keys=None):
    stream=io.StringIO(newline="")
    writer=csv.DictWriter(stream,fieldnames=keys or list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue().encode("utf-8-sig")


def rejected_sources(cards):
    data=read(ROOT/"missing.json") if (ROOT/"missing.json").exists() else {}
    check(isinstance(data,dict) and MISSING not in data and data.keys()<=cards.keys(),"missing IDs")
    for uid,item in data.items():
        check(isinstance(item,dict) and set(item)=={"reason","url"},("missing fields",uid))
        check(isinstance(item["reason"],str) and item["reason"].strip()
              and not re.search("https?://",item["reason"]),("missing reason",uid))
        check(item["url"]=="" or LINK.fullmatch(item["url"]),("rejected URL",uid))
    return {MISSING:dict(reason=REJECTION,url=BARN),**data}


def same_sources(w,xkeys):
    data=read(ROOT/"same.json") if (ROOT/"same.json").exists() else {}
    check(isinstance(data,dict),"same.json")
    refined={uid for uid,path in xkeys}
    eligible=defaultdict(set)
    for (uid,path),row in w.items():
        if row["action"]!="ready":
            eligible[uid].add(row["url"])
    for uid,url in data.items():
        check(uid not in refined and uid in eligible and LINK.fullmatch(url) and url in eligible[uid],
              ("same.json must reference an unresolved W version without X",uid))
    return data


def selected():
    manifest=unique((k,v) for v,k in (s.split("  ",1) for s in raw(SRC/"SHA256SUMS").decode().splitlines()))

    def records(name):
        data=raw(SRC/name)
        check(sha(data)==manifest[name],name)
        return list(csv.DictReader(io.StringIO(data.decode("utf-8-sig"))))

    cards=unique((r["id"],r) for r in records("places.csv") if int(r["hold"])>0
                 and int(r["candidate"])==int(r["scope"])==0)
    check(len(cards)==885 and MISSING in cards,"885 IDs")
    hold=unique(((r["id"],r["path"]),r) for r in records("hold.csv") if r["id"] in cards)
    control=unique(((r["id"],r["path"]),r) for r in records("controls.csv") if r["id"] in cards)
    check(len(hold)==1315 and len(control)==258 and not hold.keys() & control.keys(),"paths")
    actual={}
    for uid,c in cards.items():
        f=f"sources/{uid[3:]}.json"
        check(sha(raw(SRC/f))==manifest[f]==c["source_sha256"] and c["source_file"]==f,uid)
        source=read(SRC/f)
        check(source["wikidata"]["qid"]==uid[3:],uid)
        actual[uid]=source["evidence"]
        actions=json.loads(c["paths"],object_pairs_hook=unique)
        check(Counter(actions.values())==Counter(hold=int(c["hold"]),control=int(c["control"])),uid)
        for path,action in actions.items():
            r=(hold if action=="hold" else control)[uid,path]
            check(r["action"]==action and r["source_sha256"]==manifest[f]
                  and r["name"]==actual[uid]["name"]==c["name"],(uid,path))
    check(sum(int(c["hold"]) for c in cards.values())==1315 and int(cards[MISSING]["hold"])==1,"hold counts")
    check(sum(int(c["control"]) for c in cards.values())==258,"control counts")
    titles=read(ROOT/"titles.json")
    rejected=rejected_sources(cards)
    check(cards.keys()-rejected.keys()<=titles.keys()<=cards.keys()-{MISSING},"titles")
    return cards,hold,control,actual,titles,rejected


def check_input(card,pass_id,actual,titles,hold):
    uid=card["id"]
    check(set(card)=={"id","url","metadata","known","old","paths"} and uid in titles,uid)
    ev=actual[uid]
    old={k:ev[k] for k in ("name","countries","groups","kind","subtype","coordinates")}
    old["facts"]={k[6:]:v for k,v in ev.items() if k.startswith("facts.")}
    known={k:v for k,v in ev.items() if (k.startswith("P") and k not in ("P17","P131","P625","P1082"))
           or k in ("wd.description","cityLinks")}
    check(card["old"]==old and card["known"]==known,("original",uid))
    m=card["metadata"]
    check(set(m)=={"qid","title","pageid","lang","revision","checked","hashes"},("metadata",uid))
    link=LINK.fullmatch(card["url"])
    check(link and link.groups()==(m["lang"],str(m["revision"])) and m["qid"]==uid[3:]
          and m["title"].strip() and type(m["pageid"]) is int and m["pageid"]>0
          and type(m["revision"]) is int and datetime.fromisoformat(m["checked"]).tzinfo,("version",uid))
    check(card["url"]!=BARN and (pass_id!="W" or [m["lang"],m["title"]]==titles[uid]),("title",uid))
    check(isinstance(m["hashes"],list) and m["hashes"] and all(SHA.fullmatch(h) for h in m["hashes"]),("hashes",uid))
    check(card["paths"] and isinstance(card["paths"],list),uid)
    keys=[]
    for path,question,gap in card["paths"]:
        pair=(uid,path)
        check(pair in hold and hold[pair]["prior_question"]==question and hold[pair]["reason"]==gap,("question",pair))
        keys.append(pair)
    return keys


def decision(action,fact,reason,pair):
    check(action in ACTIONS and isinstance(reason,str) and reason.strip() and isinstance(fact,str),pair)
    check((bool(fact.strip()) if action=="ready" else fact=="") and len(fact.split())<=25,("fact",pair))
    check(not re.search(r"https?://",fact+reason),("unexpected URL",pair))


def packets(pass_id,hold,actual,titles,check_only):
    inputs={f.name for f in (ROOT/"input").glob(pass_id+"*.json")}
    outputs={f.name for f in (ROOT/"out").glob(pass_id+"*.json")}
    check(outputs<=inputs and (check_only or inputs==outputs),(pass_id,"unpaired files",inputs^outputs))
    rows={}
    covered=set()
    seen_versions={}
    for file in sorted(inputs):
        batch=read(ROOT/"input"/file)
        check(isinstance(batch,list) and batch,file)
        answers=read(ROOT/"out"/file) if file in outputs else [None]*len(batch)
        check(isinstance(answers,list) and len(batch)==len(answers),file)
        for card,result in zip(batch,answers,strict=True):
            uid=card["id"]
            keys=check_input(card,pass_id,actual,titles,hold)
            check(seen_versions.setdefault(card["url"],uid)==uid,(file,"shared revision",uid))
            for key in keys:
                check(key not in covered,("duplicate input",pass_id,key))
                covered.add(key)
            if file not in outputs:
                continue
            check(set(result)=={"id","decisions"} and result["id"]==uid and len(result["decisions"])==len(keys),(file,uid))
            for pair,item in zip(keys,result["decisions"],strict=True):
                check(isinstance(item,list) and len(item)==4,(file,pair))
                action,fact,reason,refs=item
                decision(action,fact,reason,pair)
                m=card["metadata"]
                check(isinstance(refs,list) and 1<=len(refs)==len(set(refs))<=4
                      and all(type(i) is int and 1<=i<=len(m["hashes"]) for i in refs),("indices",file,pair,refs))
                rows[pair]=dict(action=action,fact=fact,reason=reason,indices=js(refs),packet=file[:-5],
                                url=card["url"],language=m["lang"],revision=m["revision"],checked=m["checked"],
                                pageid=m["pageid"],hashes=js([m["hashes"][i-1] for i in refs]))
    print(pass_id,len(inputs),"inputs",len(outputs),"outputs",len(rows),"paths",Counter(r["action"] for r in rows.values()))
    return rows,covered


def editorial(hold,rejected):
    file=ROOT/"overrides.json"
    if not file.exists():
        return {}
    data=read(file)
    check(isinstance(data,list),"overrides")
    result={}
    for item in data:
        check(set(item)=={"id","path","action","fact","reason","url"},item)
        uid,path=item["id"],item["path"]
        key=(uid,path)
        check(uid not in rejected and key not in result and (key in hold or (path=="*" and any(k[0]==uid for k in hold))),key)
        decision(item["action"],item["fact"],item["reason"],key)
        check(item["url"]!=BARN and (item["url"]=="" or LINK.fullmatch(item["url"])),("editor URL",key))
        result[key]=item
    return result


def select(w,x):
    if w["action"]=="conflict":
        return "W",w
    if x is None or (w["action"]=="ready" and x["action"] in ("weak","repeat")):
        return "W",w
    return "X",x


def resolve(cards,hold,rejected,w,x,overrides,check_only):
    paths=[]
    history=[]
    evidence=[]
    references={}
    used=set()
    by_place=defaultdict(list)
    for key,initial in hold.items():
        uid,path=key
        fixed=dict(id=uid,name=cards[uid]["name"],path=path)
        if uid not in rejected and key not in w:
            check(check_only,("no W answer",key))
            continue
        for stage,source in (("W",w),("X",x)):
            if key not in source:
                continue
            row=source[key]
            check(references.setdefault(row["url"],uid)==uid,("URL for multiple IDs",uid))
            history.append(dict(**fixed,stage=stage,action=row["action"],fact=row["fact"],reason=row["reason"],
                                packet=row["packet"],url=row["url"],indices=row["indices"]))
            evidence.append(dict(**fixed,stage=stage,action=row["action"],fact=row["fact"],packet=row["packet"],
                                 url=row["url"],revision=row["revision"],language=row["language"],pageid=row["pageid"],
                                 checked=row["checked"],indices=row["indices"],fragment_sha256=row["hashes"]))
        if uid in rejected:
            choice="missing"
            final=dict(action="missing",reason=rejected[uid]["reason"],fact="",url="")
        else:
            choice,final=select(w[key],x.get(key))
        editor=overrides.get(key,overrides.get((uid,"*")))
        if editor:
            used.add((uid,editor["path"]))
            link=LINK.fullmatch(editor["url"])
            if link:
                check(references.setdefault(editor["url"],uid)==uid,("editor URL assigned to another ID",uid))
            choice,final="editor",editor
            evidence.append(dict(**fixed,stage="editor",action=editor["action"],fact=editor["fact"],packet="",
                                 url=editor["url"],revision=link[2] if link else "",language=link[1] if link else "",
                                 pageid="",checked=DATE,indices="",fragment_sha256=""))
        data=dict(**fixed,action=final["action"],fact=final["fact"],reason=final["reason"],source=choice,
                  url=final["url"],question=initial["prior_question"],gap=initial["reason"],
                  w_action=w[key]["action"] if key in w else "",x_action=x[key]["action"] if key in x else "")
        paths.append(data)
        by_place[uid].append(data)
    if not check_only:
        check(used==overrides.keys() and len(by_place)==885 and len(paths)==1315,"coverage or unused overrides")
    by_path=unique(((p["id"],p["path"]),p) for p in paths)
    for row in evidence:
        pair=(row["id"],row["path"])
        entry=by_path[pair]
        row.update(selected=entry["source"]==row["stage"],
                   publisher="Wikipedia · Wikimedia Foundation" if row["url"] else "Roampass",
                   license="CC BY-SA 4.0 · только ссылка на версию" if row["url"] else "Внутреннее уточнение",
                   confirmation="Ссылка редактора" if row["stage"]=="editor" and row["url"] else
                                "Редакционная правка без новой ссылки" if row["stage"]=="editor" else "Индексы и хеши по метаданным пакета",
                   independence="Независимость подтверждений не установлена.",limits=LIMITS,
                   prior_wikidata=hold[pair]["version"])
        check(row["name"]==hold[pair]["name"] and row["prior_wikidata"]==cards[row["id"]]["version"]
              and re.fullmatch(r"https://www\.wikidata\.org/w/index\.php\?title="+row["id"][3:]+r"&oldid=[1-9]\d*",
                               row["prior_wikidata"]),("prior source",pair))
    places=[]
    for uid,items in by_place.items():
        counts=Counter(p["action"] for p in items)
        coverage="all" if counts["ready"]==len(items) else "some" if counts["ready"] else "none"
        places.append(dict(id=uid,name=cards[uid]["name"],contexts=len(items),controls=cards[uid]["control"],coverage=coverage,
                           **{a:counts[a] for a in (*ACTIONS,"missing")},paths=js({r["path"]:r["action"] for r in items})))
    return places,paths,evidence,history


def publish(places,paths,evidence,history,controls,keys_x,missing,same):
    eligible=[{k:v[k] for k in ("id","name","path","fact")} for v in paths if v["action"]=="ready"]
    unresolved=[r for r in paths if r["action"]!="ready"]
    conflicts=[r for r in paths if r["action"]=="conflict"]
    rejected=[dict(id=r["id"],name=r["name"],paths=r["contexts"],reason=missing[r["id"]]["reason"],
                   rejected_url=missing[r["id"]]["url"],related_record=(
                       "https://www.wikidata.org/w/index.php?title=Q7171969&oldid=2541849247" if r["id"]==MISSING else ""))
              for r in places if r["id"] in missing]
    control_rows=[dict(id=uid,name=r["name"],path=path,action="control") for (uid,path),r in controls.items()]
    files={"eligible.csv":table(eligible,["id","name","path","fact"]),"paths.csv":table(paths),"places.csv":table(places),
           "unresolved.csv":table(unresolved,list(paths[0])),"conflicts.csv":table(conflicts,list(paths[0])),
           "evidence.csv":table(evidence),"history.csv":table(history),"controls.csv":table(control_rows),
           "rejected.csv":table(rejected)}
    counts=Counter(r["action"] for r in paths)
    w_count=len(paths)-counts["missing"]
    check(len(rejected)==len(missing) and counts["missing"]==sum(r["paths"] for r in rejected)
          and len(history)==w_count+len(keys_x), "history counts")
    coverage=Counter(r["coverage"] for r in places)
    check(sum(coverage.values())==885,"place coverage")
    same_note=(f"По [реестру повторов](same.json) число мест с теми же фрагментами, что в W, — {len(same)}. "
               "Для них повторный ответ не запрашивался." if (ROOT/"same.json").exists()
               else "Отдельный реестр совпадающих фрагментов не предоставлен.")
    if (ROOT/"same.json").exists():
        files["same.json"]=(js(same)+"\n").encode()
    labels={"ready":"Факт для отдельной проверки","weak":"Недостаточно данных","repeat":"Повтор прежних полей",
            "conflict":"Противоречие или смешение объектов","missing":"Нет подтверждённой статьи по ID"}
    summary="\n".join(f'| {k} | {v} | {counts[k]} | {sum(bool(r[k]) for r in places)} |' for k,v in labels.items())
    edits=sum(p["source"]=="editor" for p in paths)
    files["README.md"]=f"""# 01R · Проверка 885 мест и 1 315 контекстов

**Внутренний отчёт. Без баллов. Импорт запрещён.** В выборку включены только карточки с hold и без candidate и scope на этапе review1160. [258 контрольных путей](controls.csv) вынесены отдельно, повторно не оценивались и не входят в 1 315.

| Действие | Значение | Пути | Уникальные места |
|---|---|---:|---:|
{summary}

| Охват исходных путей hold фактами | Уникальные места |
|---|---:|
| По всем путям | {coverage["all"]} |
| По части путей | {coverage["some"]} |
| Ни по одному пути | {coverage["none"]} |
| Всего | 885 |

В [списке мест](places.csv) один ID встречается один раз. Поле coverage принимает значения all, some или none соответственно. Контрольные пути не влияют на охват. У одного места возможны разные решения по путям. В [полном списке](paths.csv) уникален ключ id и path. В [отдельную выборку фактов](eligible.csv) включены только ID, имя, путь и редакционная формулировка. Число строк — {len(eligible)}. Статус ready не означает готовности рейтинга. Число [незакрытых вопросов](unresolved.csv) — {len(unresolved)}, в том числе [конфликтов](conflicts.csv) — {len(conflicts)}.

## Как получен вывод

В первом проходе W проверено путей — {w_count}. За пределами W остались [отклонённые привязки](rejected.csv). Число таких мест — {len(missing)}, число путей — {counts["missing"]}. Они остаются в отчёте как missing. Отклонённые ссылки не служат доказательствами. Для Pete French Round Barn State Heritage Site, wd:Q122896545, близость к амбару не доказывает тождества объектов.

В пакете W046a после трёх невалидных ответов основной редактор вручную проверил Ordino (wd:Q3885480) по [польской версии 79286157](https://pl.wikipedia.org/w/index.php?oldid=79286157). Все четыре пути получили статус weak. В W900–W902 уточнили привязки для 13 мест (27 путей). Прежние ссылки перенаправляли на объекты с другим QID или не давали текста. Эти места уже учтены в итогах W.

Проверялись только выбранные абзацы, поэтому отсутствие сведений во фрагментах ничего не говорит об их наличии в статье целиком. В проходе X искали дополнительные сведения только по оставшимся пробелам и спорным вопросам. Дополнительную модель для выставления оценок не привлекали. {same_note}

Число повторно рассмотренных путей — {len(keys_x)}. Уточнение X приоритетно, кроме двух случаев. Противоречие W нельзя снять автоматически. Если W дал факт, а X дал weak или repeat, сохраняется факт W. Противоречие X блокирует использование факта. Явная редакционная правка пути выше правки всего ID, обе имеют приоритет перед выводами W и X. Число путей с такими правками — {edits}.

[История](history.csv) сохраняет решения W и X. В [доказательствах](evidence.csv) указаны версии, языки, даты, номера фрагментов от единицы и соответствующие SHA-256. selected показывает выбранное решение. Если редактор не добавил ссылку, проверять исходные строки того же ID и пути. Предыдущая версия Wikidata служит для сверки идентичности. Наличие нескольких версий или переводов само по себе не подтверждает независимость источников.

## Ограничения

{LIMITS} Для спорных свойств, рекордов и доступа требуется независимое подтверждение на дату следующего снимка. Не переносить сведения с соседнего объекта, другой страны или всей серии. При разрешённой повторной проверке давать одинаковые обновлённые карточки обеим моделям без предыдущих выводов, доводов отбора и оценок. Неподтверждённые сведения не считать нулевой оценкой.

Проверены соответствие ID и прежних полей, пути, формат адресов версий, ссылки на фрагменты, покрытие и контрольные суммы локальных входов. Хеши фрагментов взяты из метаданных. Без текста статей их нельзя вычислить повторно. В поставку входят собственные редакционные формулировки и ссылки на версии. Тексты статей, журналы и баллы исключены. [Входы](provenance.json) указаны относительно review1160. [Манифест](SHA256SUMS) охватывает файлы ZIP, кроме самого списка сумм.
""".encode()
    for name,digest in HASHES.items():
        check(sha((BASE/name).read_bytes())==digest,("changed",name))
    files["provenance.json"]=(js(dict(date=DATE,inputs_sha256=HASHES,method="01R · review only",
        scope="Selected paragraphs only. X revisits remaining gaps and disputed questions only.",
        w_paths=w_count,x_paths=len(keys_x),missing_ids=len(missing),missing_paths=counts["missing"],
        same_passages_without_new_answer=same if (ROOT/"same.json").exists() else None,
        coverage_by_id={k:coverage[k] for k in ("all","some","none")}))+"\n").encode()
    files["SHA256SUMS"]="".join(f"{sha(v)}  {k}\n" for k,v in sorted(files.items())).encode()
    stream=io.BytesIO()
    with zipfile.ZipFile(stream,"w") as z:
        for name,data in sorted(files.items()):
            z.writestr(zipfile.ZipInfo(name),data,compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(stream) as z:
        check(z.testzip() is None and all(z.read(k)==v for k,v in files.items()),"archive")
    for name,data in {**files,"review885.zip":stream.getvalue()}.items():
        dest=ROOT/"report"/name
        dest.parent.mkdir(exist_ok=True)
        tmp=dest.with_suffix(dest.suffix+".tmp")
        tmp.write_bytes(data)
        tmp.replace(dest)
        check(dest.read_bytes()==data,dest)
    print(counts,"editor",edits,"ZIP SHA256",sha(stream.getvalue()))


def build(check_only):
    HASHES.clear()
    raw(ROOT/"build.py")
    raw(ROOT/"TASK.md")
    cards,hold,controls,actual,titles,rejected=selected()
    w,wkeys=packets("W",hold,actual,titles,check_only)
    x,xkeys=packets("X",hold,actual,titles,check_only)
    check(xkeys<=wkeys,"X must refine W")
    check(not ({uid for uid,path in wkeys}&rejected.keys()),"W contains a rejected ID")
    same=same_sources(w,xkeys)
    expected={pair for pair in hold if pair[0] not in rejected}
    check(wkeys<=expected and (check_only or wkeys==expected),("incomplete W",len(expected-wkeys),sorted(expected-wkeys)[:5]))
    edits=editorial(hold,rejected)
    places,paths,evidence,history=resolve(cards,hold,rejected,w,x,edits,check_only)
    print(len(rejected),"rejected IDs",len(hold)-len(expected),"missing paths",len(same),"unchanged fragment sets")
    print(len(w),"of",len(expected),"W paths checked. Missing input IDs:",len({p[0] for p in expected-wkeys}))
    if not check_only:
        publish(places,paths,evidence,history,controls,xkeys,rejected,same)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true",help="Check available packets without writing files")
    build(parser.parse_args().check)
