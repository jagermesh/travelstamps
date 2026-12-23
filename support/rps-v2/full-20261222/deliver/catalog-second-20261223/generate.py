"""Offline developer brief for the second catalog pass. Python 3.10+."""
import csv
import hashlib
import io
import json
import re
import zipfile
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
PREV = HERE.with_name("catalog-final-20261223")
SRC = HERE.parents[1]/"results/01R-local/review1160/scope68/report"
CAT = ROOT/"Roampass/Resources/catalog.json"
EXPECTED = "98b29da6f8d30fffadef7ab284c7732a6d38918182b35935d0728e19141ea57c"
FIELDS = ("id", "name", "countryCodes", "city", "region", "regions", "regionCountries",
          "latitude", "longitude", "kind", "subtype", "biome", "interests", "interest",
          "countryOnly", "umbrella", "retired", "feat", "ai_featured")
TULE = "wd:Q5944942"
POINT = "wd:Q1621383"
BRIDGE = "wd:Q12367079"
TASKS = {
 "wd:Q155246": ({"subtype":"landmark","interests":None},
  "Травертиновые уступы. Убрать waterfalls, оставить landmarks. Биом canyon сохранить.",
  "Оба пути waterfalls исключены. С включённым и выключенным интересом видна базовая группа. Не возвращать тег на следующей сборке."),
 "wd:Q700606": ({"name":"Museum of Sarajevo"},
  "Карточка объединения. P527 включает филиал Q123518070, у которого встречная связь P361 и отдельная точка.",
  "Проверить локализации, поиск, ссылки, описание, иллюстрацию и подпись. Не подменять объединение филиалом 1878–1918. Координаты не переносить."),
 "wd:Q804144": ({"subtype":"city","interests":["regionalCities"],"biome":"city"},
  "P31 и редакционная проверка подтверждают населённое место. Перевести в региональные города.",
  "Только regionalCities, без cities и landmarks. При выключенном интересе исчезает из соответствующих подборок даже при Featured. Сверить городской радиус CheckIn."),
 "wd:Q1360456": ({"subtype":"archaeological_site"},
  "P31 Q839954 и P1435. Археологический памятник. Биом уже historic.",
  "Получить только historicSites. Не добавлять интересов, не классифицировать как спа."),
 POINT: ({"latitude":64.1160,"longitude":-19.8497},
  "В P625 две точки с рангом normal. Предложена вторая с округлением до четырёх знаков.",
  "Сначала проверить пин в приложении, карту, расстояния и CheckIn на старой и новой точках. Пока проверка не пройдена, оставить обе исходные координаты. Не указывать парковку или вход."),
 TULE: ({"kind":"landmark","subtype":"historical_monument","biome":"historic"},
  "RPS1-33. Историческая тема подтверждается P1435 и компонентом P527 Q102977711. Точка совпала с Q2593865. Проверка пройдена. Разные объекты. Требуется поддержка historical_monument из первого задания.",
  "Проверить только historicSites и риск двойного счёта с бывшим объектом. Сохранить имя и официальный статус National Monument отдельно от темы. Без объединения, переноса визитов или изменения Q2593865."),
 "wd:Q225060": ({"subtype":"landmark"},
  "RPS1-32. Alter do Chão представляет населённое место. Привязка P31 неоднозначна.",
  "Оставить BR, coast и landmarks. Убрать трактовку как отдельного пляжа. Без beaches, city и regionalCities. Проверить подписи и привязку точки к поселению."),
 "wd:Q393878": ({},
  "RPS1-32. Сохранить административный центр и станцию в regionalCities.",
  "Только GB и regionalCities. Не включать в capitals и не объединять с Grytviken Q185672 из первого задания. Проверить при отключённом интересе."),
 "wd:Q2895643": ({"subtype":"landmark"},
  "RPS1-32. Benagil представляет поселение. Не объединять с пляжем Praia de Benagil или пещерой.",
  "Оставить PT, coast и landmarks. Не добавлять beaches или regionalCities. Проверить подписи и привязку точки к поселению. Для пляжа нужен собственный подтверждённый ID."),
 "wd:Q7021532": ({},
  "RPS1-32. Оставить именуемую территорию отдельно от Clearwater Q5130951. P582 у типа относится к 2012 году. P361 связывает с Q124389907.",
  "Сохранить US, national_forest и natureReserves, без новой объединённой карточки, слияния или двойного счёта общей территории. Не утверждать самостоятельный современный административный статус."),
 BRIDGE: ({"retired":True},
  "RPS1-32. Историческая запись о разрушенном в 1941 году мосте Тарту. Предлагаемый механизм — retired=true.",
  "Старый ID продолжает открываться из визитов. Нет в активных списках, поиске новых мест и CheckIn. Не подставлять Kaarsild, не создавать alias. Обязательно проверить архивный доступ и историю."),
}
HOLD = {"wd:Q573852","wd:Q631356","wd:Q31584705"}
CONTROLS = {
 "wd:Q2593865":"Точное совпадение координат с Tule Lake. Не менять группу, не объединять.",
 "wd:Q3423298":"Отдельный заповедник. Не подменять историческим памятником.",
 "wd:Q5130951":"Clearwater остаётся отдельной карточкой.",
 "wd:Q185672":"Проверять относительно первого задания. Только оно меняет Grytviken, без влияния на King Edward Point.",
 "wd:Q908287":"Domica не получает изменений из-за отложенной Baradla.",
 "wd:Q5617523":"Gulf State Park сохраняет свою точку независимо от Fort Morgan.",
}


def check(ok, msg):
    if not ok:
        raise ValueError(msg)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def compact(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def encoded(value):
    return (json.dumps(value, ensure_ascii=False, indent=2, allow_nan=False)+"\n").encode()


def table(rows):
    stream = io.StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue().encode("utf-8-sig")


def rows(file):
    return list(csv.DictReader(io.StringIO(file.read_text(encoding="utf-8-sig"))))


def state(card):
    # Model only the relevant slice of Place, Catalog and the RPS importer.
    check(not any(card.get(k) for k in ("umbrella", "countryOnly", "interest")), card["id"])
    codes = card["countryCodes"]
    check("RU" not in codes and len(codes) == 1, codes)
    kind, subtype = card["kind"], card["subtype"]
    check(kind in ("protected","landmark"), kind)
    base = "natureReserves" if kind == "protected" else "landmarks"
    if subtype in {"archaeological_site","historical_monument"}:
        base = "historicSites"
    if subtype == "city":
        base = None
    tags = card.get("interests", [])
    active = not card.get("retired", False)
    featured = card.get("ai_featured", card.get("feat", True))
    direct = [base] if active and base else []
    groups = direct + tags if active else []
    paths = (["/rps"] + ["/rps_country/"+cc for cc in codes]
             + ["/rps_interest/"+g for g in groups]
             + [f"/rps_country_interest/{cc}/{g}" for cc in codes for g in groups]) if active else []
    check(len(set(paths)) == len(paths) == (1+len(codes))*(1+len(groups))*int(active), card["id"])
    return dict(active=active, isFeatured=featured, base=base, active_groups=groups,
                full_all=groups, full_no_interests=direct, selection_all=(direct if featured else [])+(tags if active else []),
                selection_no_interests=direct if featured else [], paths=paths)


def build():
    for folder in (SRC, PREV):
        for line in (folder/"SHA256SUMS").read_text().splitlines():
            digest, path = line.split("  ",1)
            check(sha((folder/path).read_bytes()) == digest, path)
    source = rows(SRC/"places.csv")
    questions = rows(SRC/"paths.csv")
    first = {v["id"] for v in rows(PREV/"decisions19.csv")}
    check(len(first)==19 and first.isdisjoint(TASKS) and "wd:Q185672" in first, "first assignment")
    check(len(source)==len({v["id"] for v in source})==68 and len(questions)==114, "scope68")
    check({v["id"] for v in source if v["action"] in ("change","policy")} == TASKS.keys(), "task IDs")
    check({v["id"] for v in source if v["action"]=="hold"} == HOLD, "hold IDs")
    check(Counter(v["action"] for v in source)==Counter(keep=54,hold=3,change=6,policy=5),"scope68 totals")
    raw=CAT.read_bytes()
    check(sha(raw)==EXPECTED, "Catalog changed. Reconcile before rebuilding.")
    snapshot=json.loads(raw)
    wanted=TASKS.keys() | CONTROLS.keys() | HOLD
    cards={p["id"]:{k:p[k] for k in FIELDS if k in p} for p in snapshot["places"] if p["id"] in wanted}
    check(cards.keys()==wanted and wanted.isdisjoint(snapshot["aliases"]) and wanted.isdisjoint(snapshot["aliases"].values()), "ID guard")
    same=[p["id"] for p in snapshot["places"] if (p["latitude"],p["longitude"])==(41.8894,-121.3747)]
    check(set(same)=={TULE,"wd:Q2593865"},same)
    main=json.loads((SRC/"sources/main.json").read_bytes())
    extra=json.loads((SRC/"sources/cc0.json").read_bytes())
    check("Q2593865" not in main.keys() | extra.keys(), "Recheck overlap")
    evidence={k:v for k,v in main.items() if "wd:"+k in TASKS.keys() | HOLD}
    refs=set(re.findall(r"\bQ\d+\b",compact(evidence)))
    evidence.update({k:v for k,v in extra.items() if k in refs})
    check({"Q102977711","Q123518070"} <= evidence.keys(), "linked evidence")
    check([round(v,4) for v in main[POINT[3:]]["claims"]["P625"][1][0]]==[64.116,-19.8497],POINT)
    report, impacts, deltas, paths, visibility, controls, holds, reconciliation = [], [], [], [], [], [], [], []
    for item in source:
        uid=item["id"]
        reconciliation.append(dict(id=uid,name=item["name"],scope_action=item["action"],scope_paths=item["scope_paths"],
                                   assignment="task" if uid in TASKS else "excluded" if uid in HOLD else "unchanged"))
        if uid in HOLD:
            holds.append(dict(id=uid,name=item["name"],reason=item["rationale"],version=item["version"],wiki_links=item["wiki_links"]))
        if uid not in TASKS:
            continue
        current=cards[uid]
        delta, purpose, acceptance=TASKS[uid]
        proposed=current.copy()
        for k,v in delta.items():
            if v is None:
                proposed.pop(k)
            else:
                proposed[k]=v
        old, new=state(current),state(proposed)
        check(current["name"]==item["name"] and current["countryCodes"]==json.loads(item["countries"]), uid)
        check(set(old["active_groups"])==set(json.loads(item["groups"])) and old["isFeatured"]==new["isFeatured"],uid)
        disputed={q["path"] for q in questions if q["id"]==uid}
        check(disputed <= set(old["paths"]) and len(disputed)==int(item["scope_paths"]),uid)
        gate={POINT:"map_check",TULE:"first_package"}.get(uid,"apply" if delta else "preserve")
        patch={k:dict(before_present=k in current,before=current.get(k),proposed_present=k in proposed,proposed=proposed.get(k)) for k in delta}
        check(all(current.get(k)!=proposed.get(k) for k in delta),uid)
        deltas.append(dict(id=uid,gate=gate,delta=patch))
        impacts.append(dict(id=uid,gate=gate,current=current,proposed=proposed,before=old,after_if_accepted=new))
        report.append(dict(id=uid,name=item["name"],source_action=item["action"],gate=gate,reason=purpose,
                           before=compact({k:current[k] for k in delta if k in current}),after=compact({k:proposed[k] for k in delta if k in proposed}),
                           groups_before=compact(old["active_groups"]),groups_after=compact(new["active_groups"]),
                           acceptance=acceptance,version=item["version"],wiki_links=item["wiki_links"]))
        for mode, data in (("before",old),("after_if_accepted",new)):
            visibility.append(dict(id=uid,gate=gate,stage=mode,home=current["countryCodes"][0],
                                   **{k:compact(v) for k,v in data.items() if k!="paths"}))
        for path in sorted(set(old["paths"]) | set(new["paths"])):
            action="new" if path not in old["paths"] else "retire" if path not in new["paths"] else "recheck" if delta else "preserve"
            paths.append(dict(id=uid,gate=gate,path=path,scope=path in disputed,before=path in old["paths"],
                              after_if_accepted=path in new["paths"],action_if_accepted=action))
    for uid, purpose in CONTROLS.items():
        controls.append(dict(id=uid,name=cards[uid]["name"],check=purpose,snapshot=compact(cards[uid])))
    check(sum(p["scope"] for p in paths)==22 and len(visibility)==22, "disputed paths")
    print(Counter(r["gate"] for r in report),Counter(r["action_if_accepted"] for r in paths))
    print(sum(r["before"] for r in paths),sum(r["after_if_accepted"] for r in paths))
    supplement = SRC.parents[1]/"tulecheck"
    tule = json.loads((supplement/"part000.json").read_bytes())
    wiki = json.loads((supplement/"wiki.json").read_bytes())
    check(set(tule)=={"Q2593865","Q5944942","Q102977711"}, "Tule sources")
    check(tule["Q2593865"]["revision"]==2540352885 and len(tule["Q2593865"]["claims"]["P131"])==3, "former monument")
    check(wiki=={"wd:Q2593865":["https://en.wikipedia.org/w/index.php?oldid=1340338291"]}, "Tule link")
    check(tule["Q5944942"]["revision"]==main["Q5944942"]["revision"], "Tule revision")
    check(Counter(r["action_if_accepted"] for r in paths)==Counter(recheck=30,preserve=8,retire=12,new=6), "path coverage")
    check(len({(r["id"],r["path"]) for r in paths})==56, "path uniqueness")
    check(len(report)==11 and len(holds)==3 and sum(bool(d["delta"]) for d in deltas)==9, "decision coverage")
    check(all(re.fullmatch(r"https://en\.wikipedia\.org/w/index\.php\?oldid=\d+", link)
              for r in report+holds for link in json.loads(r["wiki_links"])), "version links")
    tasks = [r for r in questions if r["id"] in TASKS]
    files = {
        "README.md":(HERE/"README.md").read_bytes(),
        "implementation.md":(HERE/"implementation.md").read_bytes(),
        "tule.md":(HERE/"tule.md").read_bytes(),
        "assignment11.csv":table(report), "deltas.json":encoded(deltas), "impact.json":encoded(impacts),
        "visibility.csv":table(visibility), "rating-paths.csv":table(paths), "controls.csv":table(controls),
        "hold3.csv":table(holds), "reconciliation68.csv":table(reconciliation),
        "scope22.csv":table([{k:r[k] for k in ("id","name","path","prior_status","review_reason","version")} for r in tasks]),
        "sources/cc0.json":encoded(evidence), "sources/tulecheck.json":encoded(tule),
        "sources/tule-links.json":encoded(wiki),
    }
    index=[]
    for name,data in (("sources/cc0.json",evidence),("sources/tulecheck.json",tule)):
        for q,v in data.items():
            index.append(dict(qid=q,label=v["label"],revision=v["revision"],retrieved=v["retrieved"],
                              url=f'https://www.wikidata.org/w/index.php?title={q}&oldid={v["revision"]}',source=name+"#/"+q))
    files["sources/index.csv"]=table(index)
    inputs=[CAT,SRC/"SHA256SUMS",PREV/"SHA256SUMS",supplement/"wiki.json",supplement/"part000.json",HERE/"generate.py"]
    files["provenance.json"]=encoded(dict(date="2026-12-23",decisions=["RPS1-31","RPS1-32","RPS1-33"],
        fields=FIELDS,sha256={p.relative_to(ROOT).as_posix():sha(p.read_bytes()) for p in inputs},
        sources="Local catalog snapshot, structured Wikidata CC0, editorial decisions, revision links only. No scores."))
    files["SHA256SUMS"]="".join(f"{sha(v)}  {k}\n" for k,v in sorted(files.items())).encode()
    for name,data in files.items():
        dest=HERE/name
        dest.parent.mkdir(parents=True,exist_ok=True)
        if dest.suffix!=".md":
            dest.write_bytes(data)
        check(dest.read_bytes()==data,name)
    archive=HERE/"catalog-second-20261223.zip"
    with zipfile.ZipFile(archive,"w") as z:
        for name,data in sorted(files.items()):
            z.writestr(zipfile.ZipInfo(name),data,compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(archive) as z:
        check(z.testzip() is None and len(z.namelist())==len(files) and all(z.read(k)==v for k,v in files.items()), "zip")
    print(len(files),"files", sha(archive.read_bytes()))


if __name__=="__main__":
    build()
