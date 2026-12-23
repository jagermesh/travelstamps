"""Rebuild the final developer package in the original workspace from the read-only catalog40 snapshot."""
import csv
import hashlib
import io
import json
import re
import runpy
import sqlite3
import zipfile
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
OLD = HERE.parents[1] / "results/01R-local/review460/catalog40/report"
CAT = ROOT / "Roampass/Resources/catalog.json"
DB = CAT.with_name("roampass.sqlite")
EXPECTED = "98b29da6f8d30fffadef7ab284c7732a6d38918182b35935d0728e19141ea57c"
US = {
    "wd:Q1626072": ("historical_park", "National Historical Park", "Q15836337"),
    "wd:Q5027451": ("historical_monument", "National Monument", "Q893775"),
    "wd:Q73122275": ("historical_monument", "National Monument and Historic Shrine", "Q893775"),
    "wd:Q7458146": ("historical_monument", "National Monument", "Q893775"),
    "wd:Q29641897": ("historical_monument", "National Monument", "Q893775"),
}
GRY = "wd:Q185672"
MUSEUM = "wd:Q1430185"
KAZ = "wd:Q207680"
OWNER = set(US) | {GRY, MUSEUM}
RULE = runpy.run_path(str(ROOT / "Scripts/rps_import.py"), run_name="read_rules")
FIELDS = ("id", "name", "countryCodes", "region", "regions", "regionCountries", "city", "latitude",
          "longitude", "kind", "subtype", "biome", "interests", "interest", "countryOnly",
          "umbrella", "retired", "feat", "ai_featured")


def check(ok, context):
    if not ok:
        raise ValueError(str(context))


def sha(data):
    return hashlib.sha256(data).hexdigest()


def compact(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def encoded(value):
    return (json.dumps(value, ensure_ascii=False, indent=2, allow_nan=False) + "\n").encode()


def table(rows):
    s = io.StringIO(newline="")
    writer = csv.DictWriter(s, fieldnames=list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)
    return s.getvalue().encode("utf-8-sig")


def source(qid):
    return json.loads((OLD / f"sources/{qid}.json").read_bytes())


def verify_db(cards):
    db = sqlite3.connect(DB.as_uri() + "?mode=ro&immutable=1", uri=True)
    for uid, card in cards.items():
        result = db.execute("SELECT name,kind,subtype,biome,city_region,ai_featured,feat,umbrella,country_only "
                            "FROM places WHERE id=?", (uid,)).fetchone()
        check(result and result[:5] == tuple(card.get(k) for k in ("name","kind","subtype","biome","region")), uid)
        check(bool(result[5] if result[5] is not None else result[6] if result[6] is not None else 1)
              == card.get("ai_featured", card.get("feat", True)), uid)
        check(bool(result[7]) == card.get("umbrella", False) and bool(result[8]) == card.get("countryOnly", False), uid)
        for field, key in (("country","countryCodes"), ("interest","interests")):
            query = f"SELECT {field} FROM place_{field} WHERE place_id=? ORDER BY ord"
            check([v for v, in db.execute(query, (uid,))] == card.get(key, []), (uid, key))
    db.close()


def resolve(d, current):
    uid = d["id"]
    proposal, acceptance = d["proposal"], d["acceptance"]
    proposal = proposal.replace("Предлагаю перевести", "Перевести").replace("Предлагаю интерес", "Добавить интерес").replace("Предлагаю ", "Назначить ")
    acceptance = acceptance.replace("Worldwide", "Global")
    action = d["action"]
    updates = dict(d["target"])
    legal = None
    if uid in US:
        subtype, title, qid = US[uid]
        action = "change"
        updates = {"kind": "landmark", "subtype": subtype}
        check(not current.get("interests"), uid)
        wd = source(uid[3:])
        check(any(v == qid and "P582" not in q for v, rank, q in wd["claims"]["P31"]), uid)
        legal = dict(id=uid, name=current["name"], designation=title, designation_type=qid,
                     source_revision=wd["revision"], P31=wd["claims"]["P31"])
        proposal = f"Оставить только historicSites. Предложение реализации — landmark / {subtype}. Сохранить {title} отдельно."
        acceptance = "Одна группа historicSites, без natureReserves и новых интересов. Имя, статус, Featured и ID сохранены."
        if uid == "wd:Q1626072":
            acceptance += " Статус National Monument закончился в 2021 году (P582), National Historical Park указан с 2021 года (P580)."
    elif uid == GRY:
        action = "change"
        updates = dict(kind="landmark", subtype="historic_town", interests=[])
        proposal = "Историческое поселение. Снять regionalCities, сохранить AR и GB и исходный ID."
        acceptance = "В обеих странах полная группа historicSites, без regionalCities и без добавления в Featured. Не подменять музеем."
    elif uid == MUSEUM:
        action = "keep"
        proposal = "Сохранить обе страны IL и PS и существующую музейную классификацию. Не менять регионы."
        acceptance = "Все поля и ключи остаются прежними. Проверить обе страны отдельно. Не переносить оценки между ними."
    check(action in ("change", "keep"), uid)
    after = current.copy()
    for key, value in updates.items():
        check(key in {"kind","subtype","biome","interests","countryCodes","region","regions"}, (uid, key))
        if value is None or (key == "interests" and value == []):
            after.pop(key, None)
        else:
            after[key] = value
    delta = {key: dict(before_present=key in current, before=current.get(key),
                       proposed_present=key in after, proposed=after.get(key))
             for key in updates if current.get(key) != after.get(key) or (key in current) != (key in after)}
    check(bool(delta) == (action == "change") and current["id"] == after["id"] == uid, uid)
    return action, proposal, acceptance, after, delta, legal


def state(card, proposed):
    base = RULE["base_group"](card["kind"], card["subtype"])
    if proposed and card["id"] in US:
        check(base == "landmarks" and card["subtype"] == US[card["id"]][0], card["id"])
        base = "historicSites"
    tags = card.get("interests", [])
    check(set(tags) <= RULE["INTEREST_GROUPS"] and len(tags) == len(set(tags)), card["id"])
    groups = ([base] if base else []) + tags
    codes = card["countryCodes"]
    paths = ["/rps"] + ["/rps_country/" + cc for cc in codes]
    paths += ["/rps_interest/" + g for g in groups]
    paths += [f"/rps_country_interest/{cc}/{g}" for cc in codes for g in groups]
    check(len(set(paths)) == (1 + len(codes)) * (1 + len(groups)), card["id"])
    featured = card.get("ai_featured", card.get("feat", True))
    hidden = card.get("countryOnly", False) or "RU" in codes
    umbrella = card.get("umbrella", False)

    def visible(use_base):
        direct = [base] if base and use_base and not umbrella else []
        enabled = direct + ([] if umbrella else tags)
        return dict(groups_all=enabled, groups_no_interests=direct,
                    global_all=bool(enabled) and not hidden, global_no_interests=bool(direct) and not hidden,
                    home_all=codes if enabled else [], home_no_interests=codes if direct else [])

    return dict(base=base, groups=groups, paths=paths, isFeatured=featured, isCountryOnly=hidden,
                umbrella=umbrella, full_category=visible(True), featured_or_interest=visible(featured))


def build():
    check(sha(CAT.read_bytes()) == EXPECTED, "Catalog changed. Reconcile the new snapshot before regeneration.")
    for line in (OLD / "SHA256SUMS").read_text().splitlines():
        h, name = line.split("  ", 1)
        check(sha((OLD / name).read_bytes()) == h, name)
    original = json.loads((OLD / "decisions.json").read_bytes())
    baseline = {x["id"]: x for x in json.loads((OLD / "impact.json").read_bytes())}
    check(len(original) == len(baseline) == len({x["id"] for x in original}) == 40, "40 unique decisions")
    catalog = json.loads(CAT.read_bytes())
    cards = {p["id"]: {k: p[k] for k in FIELDS if k in p} for p in catalog["places"] if p["id"] in baseline}
    check(len(cards) == 40 and set(cards).isdisjoint(catalog["aliases"]), "IDs and aliases")
    verify_db(cards)
    check({d["id"] for d in original if d["action"] == "policy"} == OWNER, "Seven owner decisions")
    rows, details, references, reconcile, vis, legal, path_rows = [], [], [], [], [], [], []
    evidence = set()
    for d in sorted(original, key=lambda x: int(x["id"][4:])):
        uid = d["id"]
        card = cards[uid]
        check(card == baseline[uid]["current"] and not card.get("retired"), uid)
        focused = uid in OWNER or d["action"] == "change"
        if not focused:
            check(d["action"] in ("keep", "hold"), uid)
            references.append(dict(id=uid, name=card["name"], action=d["action"], basis=d["reason"],
                                   followup=d["acceptance"], source_file=f"sources/{uid[3:]}.json", related=" | ".join(d["related"])))
            evidence.update([uid[3:], *d["related"]])
            reconcile.append(dict(id=uid, name=card["name"], scope="reference", action=d["action"]))
            continue
        action, proposal, acceptance, target, delta, designation = resolve(d, card)
        reconcile.append(dict(id=uid, name=card["name"], scope="final19", action=action))
        before, after = state(card, False), state(target, True)
        check(set(before["paths"]) == set(baseline[uid]["before"]["paths"]), uid)
        if designation:
            legal.append(designation)
            check(after["groups"] == ["historicSites"], uid)
        if uid == GRY:
            check(target["countryCodes"] == ["AR","GB"] and after["groups"] == ["historicSites"], uid)
        if uid == MUSEUM:
            check(card["countryCodes"] == ["IL","PS"] and before == after, uid)
        if uid == KAZ:
            check(target["countryCodes"] == ["GE"] and target["region"] == "Mtskheta-Mtianeti"
                  and target["regions"] == [target["region"]] and not after["isCountryOnly"], uid)
        retire = [x for x in before["paths"] if x not in after["paths"]]
        new = [x for x in after["paths"] if x not in before["paths"]]
        same = [x for x in after["paths"] if x in before["paths"]]
        check(len(before["paths"]) + len(new) - len(retire) == len(after["paths"]), uid)
        groups = {"retire":retire, "new":new, "recheck":same if delta else [], "unchanged":[] if delta else same}
        for role, paths in groups.items():
            path_rows.extend(dict(id=uid, name=card["name"], action=role, path=path) for path in paths)
        for stage, view in (("before", before), ("proposed", after)):
            for scenario in ("full_category", "featured_or_interest"):
                vis.append(dict(id=uid, name=card["name"], stage=stage, scenario=scenario,
                                isFeatured=view["isFeatured"], isCountryOnly=view["isCountryOnly"],
                                umbrella=view["umbrella"],
                                **{k:" | ".join(v) if isinstance(v,list) else v for k,v in view[scenario].items()}))
        evidence.update([uid[3:], *d["related"]])
        item = source(uid[3:])
        details.append(dict(id=uid, action=action, current=card, proposed=target, before=before, after=after, **groups))
        rows.append(dict(id=uid, name=card["name"], action=action, origin="2026-12-23" if uid in OWNER else "catalog40",
                         reason=d["reason"], proposal=proposal, acceptance=acceptance,
                         fields=compact(delta), designation=designation["designation"] if designation else "",
                         groups_before=" | ".join(before["groups"]), groups_after=" | ".join(after["groups"]),
                         **{k:" | ".join(v) for k,v in groups.items()},
                         revision=item["revision"], retrieved=item["retrieved"], source_file=f"sources/{uid[3:]}.json",
                         related=" | ".join(d["related"])))
    check(Counter(x["action"] for x in rows) == Counter(change=18,keep=1), "19 actions")
    check(Counter(x["action"] for x in references) == Counter(keep=9,hold=12), "21 references")
    check(len(vis) == 76 and len(legal) == 5 and len(reconcile) == 40, "coverage")
    return rows, details, references, reconcile, vis, legal, path_rows, evidence


def guide(paths):
    count = Counter(x["action"] for x in paths)
    return f"""# Каталог Roampass · задание разработчику от 23.12.2026

**Изменить 18 карточек и явно сохранить одну.** В [задании по 19 ID](decisions19.csv) объединены 12 ранее рассмотренных изменений и семь принятых решений. [Изменения полей](deltas.json) задают целевое состояние по каждому ID. Пакет не применяет правки и не содержит оценок. Каталог, приложение и посещения при подготовке пакета не менялись.

| Решение | Объём | Файл |
|---|---:|---|
| Изменить | 12 прежних + 6 новых | [18 карточек](change18.csv) |
| Сохранить обе страны и все поля Rockefeller Museum | 1 | [Контрольная карточка](keep1.csv) |
| Вне текущей реализации, оставить без изменений | 9 | [Справочный список](reference-keep9.csv) |
| Вне текущей реализации, нужны факты | 12 | [Отложенные карточки](reference-hold12.csv) |

[Сверка исходных 40 ID](reconciliation40.csv) исключает двойной учёт. В рабочем наборе ровно 19 ID. Оставшиеся 21 в правки не включать.

## Семь решений

- [Грютвикен](sources/Q185672.json) · wd:Q185672. Сохранить landmark, установить historic_town и убрать regionalCities. Сохранить AR и GB, имя, координаты и биом. В обеих странах проверить полный список historicSites. При текущем Featured=false в подборку Featured карточка не попадает.
- [Rockefeller Museum](sources/Q1430185.json) · wd:Q1430185. Оставить IL и PS, региональные поля и группу museums. Сохранить девять применимых ключей. Не подменять одну страновую оценку другой.
- **Пять мест США перевести только в historicSites.** Названия подтипов ниже предложены для реализации. Сейчас эти подтипы ещё не поддерживаются как исторические. Применять исключение в сборщике строго по пяти ID. Для остальных national_monument правило остаётся прежним.

| ID | Место | Предлагаемый subtype для kind=landmark |
|---|---|---|
| [wd:Q1626072](sources/Q1626072.json) | Homestead | historical_park |
| [wd:Q5027451](sources/Q5027451.json) | Camp Nelson | historical_monument |
| [wd:Q73122275](sources/Q73122275.json) | Fort McHenry | historical_monument |
| [wd:Q7458146](sources/Q7458146.json) | Belmont–Paul | historical_monument |
| [wd:Q29641897](sources/Q29641897.json) | Medgar and Myrlie Evers Home | historical_monument |

Сохранить [официальные названия и статусы](designations.json) в отдельном справочнике сборщика по ID, вместе с источником и датами. У Homestead окончание статуса National Monument и начало National Historical Park указаны с точностью до 2021 года. Не выводить юридический статус из группы. Для этих пяти не назначать archaeological_site, дополнительные интересы или вторую базовую группу.

## Порядок реализации

1. Сверить SHA-256 файла Roampass/Resources/catalog.json с [контрольным снимком](provenance.json) и текущие значения с [карточками до и после](impact.json). Ожидаемый хеш `{EXPECTED}`. При расхождении заново сопоставить все 19 ID и пересчитать последствия до применения. Не заменять ID, не создавать алиасы и не переносить посещения.
2. До изменения Core отдельный test-writer добавляет Swift Testing в Tests/RoampassCoreTests и подтверждает падение на ожидаемых проверках. Ориентиры — PlaceGroupTests.swift и CatalogRetypeRegressionTests.swift. Затем синхронизировать таблицы из [плана реализации](implementation.md). Без поддержки новых подтипов в Place.baseGroup и rps_import.base_group пять американских мест попали бы в landmarks.
3. Зафиксировать изменения в источниках сборщика. Однократно обновить уже закреплённые строки текущего снимка тем же преобразованием. Дважды проверить результат пересборки с pin_from_previous. Из пустого списка интересов не должен восстановиться прежний тег. Сверить name, kind, subtype, biome, countryCodes, region, regions и итоговые interests. Сохранить Featured и не менять пользовательские данные.
4. [Проверить применимые ключи](rating-paths.csv). У 19 карточек 91 путь до изменения, 97 после. Выбывают {count['retire']}, заново оценить {count['new']}, проверить смысл ещё {count['recheck']} совпадающих путей изменённых карточек. У музея остаются {count['unchanged']} неизменных путей. Для новых ключей не копировать оценки и не подставлять ноль. В этой задаче баллы не пересчитываются. До выпуска подготовить согласованный файл оценок отдельным этапом.
5. Проверить [сценарии видимости](visibility.csv), оба прогона проверки базы и тесты из плана. Приложение читает Roampass/Resources/roampass.sqlite. Одно изменение исходного JSON на устройстве не отобразится.

## Контрольные случаи

- **Казбек**. Владелец выбрал только GE. Регион Mtskheta-Mtianeti предложен на основании regions исходного каталога и [P131 Q203339](sources/Q203339.json). Установить его в region и единственным элементом regions. Убрать три страновых пути RU. Для GE заново оценить /rps_country/GE, /rps_country_interest/GE/landmarks и /rps_country_interest/GE/mountains. Проверить Global, Home GE и отсутствие в Home RU.
- **Калимнос и Имброс**. При выключенных интересах острова появляются в полном списке Landmarks. Они теряют regionalCities и не становятся Featured. USS Cairo остаётся в полном списке Landmarks и при включении Museums получает доступ через этот интерес.
- **Галлиполи**. Прежнее предложение для Q42171362 следует существующему правилу сборщика Q1081138. Внутренний подтип archaeological_site не подтверждает наличие раскопок. У прежнего статуса парка указан P582.

В [указателе доказательств](evidence.csv) указаны версии и даты получения структурированных записей Wikidata CC0. Материалы по связанным ID нужны для различения объектов. P580 задаёт начало периода, P582 — окончание. Отсутствие даты окончания не доказывает действующий статус. Для трёх островов античный полис не подтверждает современный город. [Контрольные суммы](SHA256SUMS) охватывают все файлы задания, кроме самого перечня.
""".encode()


PLAN = """# Реализация и приёмка

## Правила, которые нужно согласовать

| Участок | Что сделать |
|---|---|
| Roampass/Core/Place.swift · hasBaseGroup, baseGroup, groups, isShown | Для landmark добавить historical_park и historical_monument в historicSites. Проверить уже существующий historic_town. Не менять список базовых групп и правила Scope. |
| Scripts/rps_import.py · HISTORIC_SUBTYPES, base_group, load_db_facts | Обеспечить ту же классификацию. Проверить все четыре оси, включая сочетание страны с группой. |
| Scripts/apply_featured.py · HISTORIC, group_of | В диагностике групп учесть оба новых подтипа и historic_town, которого в этой таблице сейчас нет. Не менять сами флаги Featured. |
| Scripts/rating/lib.py · FAMILY, Scripts/rating/report.py · подборка Historic sites | При использовании этого генератора отнести оба подтипа и historic_town к семейству historic, обновить подпись в отчёте и проверить совпадение с целевыми группами. Не запускать перерасчёт баллов в рамках переноса. |
| Scripts/opinions/snapshot.py · таблица подтипов | Согласовать человекочитаемые подписи новых исторических подтипов. Сверить и другие генераторы входов RPS с Place.swift и формулой из METHOD.md. |
| Scripts/build_catalog.py · build, pin_from_previous | Реализовать детерминированные исключения по стабильным ID после восстановления старых полей, региональных и тематических преобразований. Проверить порядок apply_overrides, назначения umbrella, очистки тегов, правила UA и region_countries.apply. Итог не должен зависеть от того, выполнялось ли закрепление старого снимка. |
| Scripts/apply_overrides.py · apply | Существующая версия 1 умеет менять subtype, interests и region, но не покрывает kind, biome, countryCodes и точную замену regions. Предпочтительный вариант — отдельный проверяемый набор исправлений по ID на этапе сборки. Для снятия интересов пустой массив приводит к отсутствию ключа. Удалить также устаревший одиночный interest, если он обнаружится при переносе. |
| Scripts/interest_sets.py и Scripts/serial_parts.py | Сверить возвращаемые теги, не раздавать интересы по подтипу автоматически. Не менять состав серий или видимость сводных карточек. |

Пакет описывает конечные поля. В deltas.json включены только изменяемые поля, а для контрольного музея оставлен пустой объект. before_present и proposed_present отличают отсутствие свойства от пустого значения. Новые подтипы применимы только к указанным пяти ID на стороне данных. Сохранить прежние биомы и арт, если поле не изменяется явно. Проверить запасной выбор иллюстрации в Roampass/Core/Climate.swift и радиус в CheckIn.swift для новых подтипов.

## Обязательные проверки

- Параметризованные тесты для пяти американских ID должны подтвердить landmark, заданный подтип и ровно historicSites при расчёте RPS. Проверить отсутствие natureReserves и случайных интересов. Контрольный объект national_monument вне разрешённой пятёрки сохраняет исходную классификацию. Официальные статусы и имена остаются в справочнике, у Homestead сохраняется история 2021 года.
- Для всех 19 ID сравнить поля с impact.json. По каждому проверить видимость с интересами и без них, скрытой базовой группой, в Global и соответствующих Home. Сверить ряды Catalog.categoryPlaces и CatalogLookup.bucket с Place.groups и Place.isShown отдельно. Проверить загрузку из SQLite, поиск и сохранность старых посещений по ID.
- В visibility.csv приняты отсутствие визитов и разрешённые базовые группы. full_category включает весь доступный список категории, featured_or_interest учитывает базовую группу только при isFeatured и разрешённые интересы независимо от Featured. Суффикс all включает все интересы, no_interests их выключает. Значения home перечисляют страны. На число применимых путей RPS эти настройки не влияют.
- Дважды выполнить преобразование на одной и той же базе каталога. Получить одинаковые целевые поля, уникальные ID, допустимые страны, корректные координаты и отсутствие изменений вне 18 целевых записей. Проверить regionCountries, отсутствие устаревшего RU у Казбека, неизменность AR и GB у Грютвикена и IL и PS у музея. В прочих карточках не менять страновые правила.
- Правило числа путей — (1 + число стран) × (1 + число групп). Различать базовую группу, когда она есть, и все назначенные интересы. Проверить отсутствие старых сочетаний на этапе подготовки нового файла RPS. Не переносить баллы между странами или темами. Сопоставлять по ID и полному пути.
- После изменений выполнить ./Scripts/check.sh и перед сдачей ./Scripts/check.sh --build. Для проверки базы с согласованным файлом рейтингов явно указать --ratings и временный --out при запуске Scripts/build_app_db.py. Не использовать путь оценок по умолчанию. Сборщик вызывает Scripts/catalog_db.py build и verify, Scripts/rps_import.py import и verify. Результат до прохождения проверок не подменяет рабочую базу. Ни один файл задания не служит входом импорта оценок.
"""


def publish():
    rows, details, refs, reconcile, vis, legal, paths, evidence = build()
    files = {
        "README.md":guide(paths), "implementation.md":PLAN.encode(), "decisions19.csv":table(rows),
        "change18.csv":table([r for r in rows if r["action"]=="change"]),
        "keep1.csv":table([r for r in rows if r["action"]=="keep"]),
        "reference-keep9.csv":table([r for r in refs if r["action"]=="keep"]),
        "reference-hold12.csv":table([r for r in refs if r["action"]=="hold"]),
        "reconciliation40.csv":table(reconcile), "impact.json":encoded(details),
        "deltas.json":encoded([dict(id=r["id"], action=r["action"], delta=json.loads(r["fields"])) for r in rows]),
        "designations.json":encoded(legal), "rating-paths.csv":table(paths), "visibility.csv":table(vis),
    }
    index = []
    labels = json.loads((OLD / "labels.json").read_bytes())
    used = set()
    for qid in sorted(evidence,key=lambda x:int(x[1:])):
        item = source(qid)
        filename = "sources/" + qid + ".json"
        files[filename] = (OLD / filename).read_bytes()
        used.update(re.findall(r'"(Q[0-9]+)"', compact(item)))
        index.append(dict(qid=qid, label=item["label"], description=item["description"], revision=item["revision"],
                          retrieved=item["retrieved"], source_file=filename,
                          source=f"https://www.wikidata.org/w/index.php?title={qid}&oldid={item['revision']}",
                          P31=compact(item["claims"].get("P31",[])), P17=compact(item["claims"].get("P17",[]))))
    files["evidence.csv"] = table(index)
    files["labels.json"] = encoded({k:labels[k] for k in sorted(used) if labels.get(k)})
    code = ["Roampass/Core/" + f + ".swift" for f in ("Place","Catalog","CatalogLookup","Climate","CheckIn")]
    code += ["Scripts/" + f + ".py" for f in ("build_catalog","apply_overrides","serial_parts","interest_sets",
             "apply_featured","rating/lib","rating/report","opinions/snapshot","rps_import","catalog_db","build_app_db")]
    files["provenance.json"] = encoded(dict(
        date="2026-12-23", scope="Developer instructions only, no rating or app import.",
        source="Current project catalog and selected Wikidata CC0 records, local project rules and owner decisions.",
        license="https://creativecommons.org/publicdomain/zero/1.0/",
        source_catalog=str(CAT.relative_to(ROOT)), catalog_sha256=EXPECTED,
        guard="Before applying changes, require an exact source hash match or reconcile against a new catalog snapshot.",
        original_decisions_sha256=sha((OLD/"decisions.json").read_bytes()),
        classification="Proposed scenario adds historical_park and historical_monument to historicSites for the five listed IDs.",
        script_sha256=sha(Path(__file__).read_bytes()), rule_hashes={f:sha((ROOT/f).read_bytes()) for f in code}))
    for name in ("README.md","implementation.md"):
        for link in re.findall(r"\]\(([^)]+)\)",files[name].decode()):
            check(link in files or link=="SHA256SUMS",link)
    files["SHA256SUMS"]="".join(f"{sha(data)}  {name}\n" for name,data in sorted(files.items())).encode()
    for name,data in files.items():
        target=HERE/name
        target.parent.mkdir(parents=True,exist_ok=True)
        target.write_bytes(data)
    archive=HERE/"catalog-final-20261223.zip"
    with zipfile.ZipFile(archive,"w") as z:
        for name,data in sorted(files.items()):
            z.writestr(zipfile.ZipInfo(HERE.name+"/"+name),data,compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(archive) as z:
        check(z.testzip() is None and len(z.namelist())==len(files),archive)
        for name,data in files.items():
            check(z.read(HERE.name+"/"+name)==data==(HERE/name).read_bytes(),name)
    print(archive,len(files),sha(archive.read_bytes()))


if __name__ == "__main__":
    publish()
