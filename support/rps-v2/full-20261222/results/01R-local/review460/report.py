"""Build the offline 01R fact review. Run with Python 3.10+ after all V packets finish.

Optional overrides.json is an array of {id, path, action, explanation, reason}.
It changes only that path in the report. Original decisions and reasons are retained.
"""
import csv
import hashlib
import io
import json
import re
import zipfile
from collections import Counter
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent
LOCAL = ROOT.parent
ACTIONS = ("catalog", "hold", "narrow", "clear")
PRIOR = ("conflict", "scope", "insufficient", "consistent")
KEYS = ("P31", "P17", "P361")
DONETSK = "wd:Q43070"
KAZBEK = "wd:Q207680"
OWNER_RULES = {
    DONETSK: "Только UA. Не менять страну.",
    KAZBEK: "Решение владельца от 23.12.2026 для RPS — только Грузия (GE). RU относится к исходному снимку.",
}
GE_KEYS = ("/rps_country/GE", "/rps_country_interest/GE/landmarks", "/rps_country_interest/GE/mountains")
RU_KEYS = tuple(key.replace("/GE", "/RU") for key in GE_KEYS)
GE_REGION = "Mtskheta-Mtianeti"
INPUT_HASHES = {}
WATCH = {
    "wd:Q910370": ("subtype", "Проверить archaeological_site. P31 указывает на стадион и историческое место. Археологический статус требует отдельного подтверждения."),
    "wd:Q7590832": ("subtype", "Проверить historic_town. P31 указывает на крепость. Отделить её от города и комплекса."),
}

EXCLUDED_TYPES = {
    "wd:Q1850670": ("Q14625056", "Хоккейный клуб. Исключён из оснований для Semuc Champey."),
    "wd:Q606069": ("Q124714", "Родник. Исключён из оснований для Кымсусанского дворца."),
}
ISLANDS = {"wd:Q216993", "wd:Q527809", "wd:Q658437"}


def type_note(uid):
    if uid in EXCLUDED_TYPES:
        key, reason = EXCLUDED_TYPES[uid]
        return f"P31 {key}. {reason}"
    if uid in ISLANDS:
        return "P31 Q148837 обозначает древнегреческий полис. Современный город не подтверждён."
    return ""

FIELDS = {
    "P31": ("kind", "subtype", "groups"), "P17": ("countries",),
    "P625": ("coordinates",), "P361": ("id", "name", "groups"),
    "P131": ("countries", "coordinates"), "P527": ("id", "name"),
    "P571": ("facts.inceptionYear",), "P1619": ("facts.openedYear",),
    "P2048": ("facts.heightMeters",), "P2046": ("facts.areaSquareKm",),
    "P2044": ("facts.elevationMeters",), "P2043": ("facts.lengthMeters",),
    "label": ("name",), "description": ("facts.shortDescription",),
}


def check(condition, context):
    if not condition:
        raise ValueError(str(context))


def unique(pairs):
    result = {}
    for key, value in pairs:
        check(key not in result, f"Duplicate JSON key: {key}")
        result[key] = value
    return result


def digest(data):
    return hashlib.sha256(data).hexdigest()


def content(path):
    data = path.read_bytes()
    name = str(path.relative_to(LOCAL))
    check(INPUT_HASHES.setdefault(name, digest(data)) == digest(data), f"Changed while reading: {name}")
    return data


def read(path):
    return json.loads(content(path), object_pairs_hook=unique)


def compact(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def encode(obj):
    return (json.dumps(obj, ensure_ascii=False, indent=2, allow_nan=False) + "\n").encode()


def text(value):
    return isinstance(value, str) and bool(value.strip())


def table(rows, headers=None):
    stream = io.StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=headers or list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue().encode("utf-8-sig")


def load_local():
    rows = list(csv.DictReader(io.StringIO(content(LOCAL / "triage/priority.csv").decode("utf-8-sig"))))
    wanted = {r["id"]: r for r in rows}
    check(len(rows) == len(wanted) == 460, "Expected 460 distinct priority IDs")
    packets = read(LOCAL / "manifest.json")["packets"]
    results = read(LOCAL / "status.json")["results"]
    entries = {}
    for packet in sorted(packets):
        a, b = [LOCAL / sub / f"{packet}.json" for sub in ("input", "gpt")]
        check(digest(content(a)) == packets[packet]["sha256"], a)
        check(digest(content(b)) == results[packet]["sha256"], b)
        original, review = read(a), read(b)
        check(original["packet"] == review["packet"] == packet, packet)
        for card, result in zip(original["places"], review["places"], strict=True):
            uid = card["id"]
            check(result["id"] == uid, (packet, uid))
            if uid not in wanted:
                continue
            row = wanted[uid]
            check(uid not in entries and row["packet"] == packet and card["name"] == row["name"], uid)
            paths, findings = card["paths"], result["findings"]
            check(len(paths) == len(set(paths)) == int(row["contexts"]), uid)
            check(paths == [x["path"] for x in findings], uid)
            check(all(x["status"] in PRIOR and x["fields"] and text(x["reason"]) for x in findings), uid)
            for status in PRIOR:
                actual = [x["path"] for x in findings if x["status"] == status]
                check(int(row[status]) == len(actual) and row[status + "_paths"] == " | ".join(actual), uid)
            check(any(x["status"] in PRIOR[:2] for x in findings), uid)
            entries[uid] = card, findings
    check(entries.keys() == wanted.keys(), "Priority ID mismatch")
    check(entries[DONETSK][0]["countries"] == ["UA"], "Donetsk must remain UA only")
    return entries


def load_sources(entries):
    labels = read(ROOT / "labels.json")
    check(len(labels) == 910, f"Expected 910 labels, found {len(labels)}")
    expected = {ROOT / f"part{i:03}.json" for i in range(0, 460, 20)}
    check(set(ROOT.glob("part*.json")) == expected, "Expected exactly 23 source packets")
    sources = {}
    for path in sorted(expected):
        data = read(path)
        check(len(data) == 20, path)
        for qid, row in data.items():
            uid = "wd:" + qid
            check(uid not in sources and row["qid"] == qid and re.fullmatch(r"Q\d+", qid), qid)
            check(isinstance(row["revision"], int) and row["revision"] > 0, qid)
            check(datetime.fromisoformat(row["retrieved"]).tzinfo is not None, qid)
            check(text(row["label"]) and "description" in row, qid)
            claims = row["claims"]
            check(all(claims.get(k) for k in ("P31", "P17", "P625")), qid)
            for prop, values in claims.items():
                check(re.fullmatch(r"P\d+", prop) and values, (qid, prop))
                for value, rank, qualifiers in values:
                    check(value is not None and rank in ("normal", "preferred", "deprecated")
                          and isinstance(qualifiers, dict), (qid, prop))
            sources[uid] = row
    check(sources.keys() == entries.keys(), "Source IDs differ from priority IDs")
    admin = read(ROOT / "admin-check.json")
    check(datetime.fromisoformat(admin["retrieved"]).tzinfo is not None, "admin-check retrieval")
    check(set(admin["data"]) == {"Q100166", "Q203339", "Q5237", "Q58159", "Q956966"}, "P131 parents")
    for qid, parent in admin["data"].items():
        check(parent["revision"] and parent["label"] and parent["P17"], qid)
        check(any(qid == v for row in sources.values() for v, _, _ in row["claims"].get("P131", [])), qid)
    types = read(ROOT / "type-check.json")
    check(datetime.fromisoformat(types["retrieved"]).tzinfo is not None, "type-check retrieval")
    check(len(types["data"]) == 10 and all(
        obj["revision"] and obj["labels"] for obj in types["data"].values()), "type-check content")
    for uid in set(EXCLUDED_TYPES) | ISLANDS:
        key = EXCLUDED_TYPES[uid][0] if uid in EXCLUDED_TYPES else "Q148837"
        check(key in types["data"] and any(c[0] == key for c in sources[uid]["claims"]["P31"]), uid)
    return sources, labels


def load_overrides():
    file = ROOT / "overrides.json"
    result = {}
    if file.exists():
        for row in read(file):
            key = row["id"], row["path"]
            check(key not in result and row["action"] in ACTIONS, key)
            check(text(row["reason"]) and text(row["explanation"]), key)
            result[key] = row
    return result


def format_value(value, labels):
    if isinstance(value, list):
        return "[" + ", ".join(format_value(v, labels) for v in value) + "]"
    if isinstance(value, str) and labels.get(value):
        return f"{value} ({labels[value]})"
    return str(value)


def rendered(prop, claims, labels):
    values = []
    for value, rank, quals in claims.get(prop, []):
        detail = [rank]
        for key, items in quals.items():
            detail.append(f"{key}={format_value(items, labels)}")
            if key == "P582":
                detail.append("указан конец периода")
        values.append(format_value(value, labels) + " [" + ", ".join(detail) + "]")
    return " | ".join(values) or "нет в снимке"


def changes(card, row):
    a, b = card["facts"].get("shortDescription"), row["description"]
    if a == b:
        return None
    stripped_a = " ".join((a or "").split())
    stripped_b = " ".join((b or "").split())
    if a is None or b is None:
        kind = "missing"
    elif stripped_a == stripped_b:
        kind = "spacing"
    elif a.casefold() == b.casefold():
        kind = "case"
    elif stripped_a.casefold() == stripped_b.casefold():
        kind = "spacing_and_case"
    else:
        kind = "content"
    return dict(old_shortDescription=a, new_description=b, difference=kind,
                whitespace_only=kind == "spacing", case_only=kind == "case",
                formatting_only=kind in ("spacing", "case", "spacing_and_case"))


def evidence_values(keys, card, row, labels, gaps):
    result = {}
    claims = row["claims"].copy()
    if card["id"] in EXCLUDED_TYPES:
        blocked = EXCLUDED_TYPES[card["id"]][0]
        claims["P31"] = [entry for entry in claims["P31"] if entry[0] != blocked]
    for key in dict.fromkeys([*KEYS, *keys]):
        if key in gaps:
            result[key] = "Пробел в переданных полях. Не использовать как подтверждение."
            continue
        prop = key.removeprefix("wd.")
        field = key.removeprefix("catalog.")
        if re.fullmatch(r"P\d+", prop):
            parents = [p for p, triples in claims.items() if any(prop in t[2] for t in triples)]
            if prop not in claims and parents:
                result[key] = {p: rendered(p, {p: [t for t in claims[p] if prop in t[2]]}, labels)
                               for p in parents}
            else:
                result[key] = rendered(prop, claims, labels)
        elif prop in ("label", "description"):
            result[key] = row[prop]
        elif field.startswith("facts."):
            result[key] = card["facts"][field[6:]]
        else:
            result[key] = card[field]
    return result


def check_fields(card, prior, keys):
    fields = ["id", "name", *prior["fields"]]
    for key in keys:
        key = key.removeprefix("wd.").removeprefix("catalog.")
        if key in card or key.startswith("facts."):
            fields.append(key)
        else:
            fields.extend(FIELDS.get(key, ()))
    return list(dict.fromkeys(k for k in fields if k != "paths"))


def core_row(card, source):
    qid = source["qid"]
    uid = card["id"]
    return dict(id=uid, name=card["name"], countries=" | ".join(card["countries"]),
                owner_rule=OWNER_RULES.get(uid, ""), target_country={DONETSK: "UA", KAZBEK: "GE"}.get(uid, ""),
                revision=source["revision"], retrieved=source["retrieved"],
                source=f"https://www.wikidata.org/w/index.php?title={qid}&oldid={source['revision']}",
                source_file=f"sources/{qid}.json")


def screen_assertions(answer, src):
    body = " ".join([answer["finding"], *[why for _, why in answer["decisions"]]])
    check(not re.search(r"https?://", body), src["qid"])
    flags = []
    if re.search(r"доступен для|доступна для|открыт[ао]? для|можно посетить|допускаются посетители|гарантирован", body, re.I):
        flags.append("Проверить утверждение о доступе. Поля карточки не подтверждают допуск посетителей.")
    if re.search(r"единственн|уникальн|крупнейш|самый|самая", answer["finding"], re.I):
        flags.append("Для исключительности нужна отдельная сравнительная проверка.")
    if re.search(r"действующ(?:ий|его) .*аэропорт", answer["finding"], re.I) and not any(
            val == "Q55654238" and "P582" not in qual for val, _, qual in src["claims"].get("P5817", [])):
        flags.append("Проверить актуальность заявления о работе аэропорта.")
    return flags


def add_review(card, findings, src, labels, packet, answer, edits, gaps):
    uid = card["id"]
    keys = answer["evidence"]
    check(isinstance(keys, list) and keys and all(text(k) for k in keys), uid)
    check(len(keys) == len(set(keys)) and text(answer["finding"]), uid)
    evidence = evidence_values(keys, card, src, labels, gaps)
    flags = screen_assertions(answer, src)
    if gaps:
        flags.append("Проверить пропущенные поля: " + " | ".join(gaps))
    if uid == KAZBEK:
        check(card["countries"] == ["RU"] and card["paths"] == ["/rps_country/RU"], "Kazbek snapshot")
        check(any(v == "Q230" for v, _, _ in src["claims"]["P17"]), "Kazbek GE evidence")
        evidence["P131"] = rendered("P131", src["claims"], labels)
        flags.append("Владелец выбрал GE. Регион Mtskheta-Mtianeti предложен по regions и P131 Q203339. Проверить видимость после исключения RU. Три ключа GE требуют новых оценок без переноса баллов.")
    if uid in ("wd:Q470400", "wd:Q481485", "wd:Q1118811"):
        flags.append("Связь по P17 не определяет охват стран. Сопоставить P131 и admin-check.json.")
    if uid == "wd:Q1850670":
        flags.append("P814 не доказывает национальное наименование парка.")
    base = core_row(card, src)
    property_keys = {k.removeprefix("wd.") for k in evidence}
    ends = [p for p, records in src["claims"].items()
            if p in property_keys and any("P582" in quals for _, _, quals in records)]
    summary = dict(packet=packet, type_review=type_note(uid), missing_evidence=" | ".join(gaps),
                   caution=" | ".join(flags), watch=WATCH.get(uid, ("", ""))[1], finding=answer["finding"], evidence_keys=" | ".join(keys),
                   evidence_values=compact(evidence), end_qualifiers=" | ".join(ends))
    contexts = []
    for old, decision in zip(findings, answer["decisions"], strict=True):
        path = old["path"]
        check(isinstance(decision, list) and len(decision) == 2, (uid, path))
        action, explanation = decision
        check(action in ACTIONS and text(explanation), (uid, path))
        change = edits.pop((uid, path), {})
        chosen = change.get("action", action)
        fields = check_fields(card, old, keys)
        if uid == KAZBEK:
            check(chosen == "catalog" and change and "GE" in change["explanation"], "Kazbek owner override required")
            fields.extend(["region", "regions", "regionCountries", "countryOnly"])
        contexts.append(dict(**base, path=path, prior_status=old["status"],
                             flagged=old["status"] in PRIOR[:2], action=chosen,
                             explanation=change.get("explanation", explanation),
                             fields_to_check=" | ".join(fields),
                             prior_fields=" | ".join(old["fields"]), **summary,
                             original_action=action, original_explanation=explanation,
                             override_reason=change.get("reason", "")))
    counts = Counter(x["action"] for x in contexts)
    top = next(k for k in ACTIONS if counts[k])
    place = dict(**base, priority=top, contexts=len(contexts), flagged=sum(c["flagged"] for c in contexts),
                 **{k: counts[k] for k in ACTIONS},
                 **{k + "_paths": " | ".join(c["path"] for c in contexts if c["action"] == k)
                    for k in ACTIONS}, **summary)
    return place, contexts


def validate_packet_row(item, answer, card, findings, src, labels):
    uid = card["id"]
    check(set(answer) == {"id", "finding", "decisions", "evidence"}, uid)
    check(item["prior"] == [[x["path"], x["status"], x["reason"]] for x in findings], uid)
    check({k: v for k, v in card.items() if k != "paths"} == item["catalog"], ("catalog", uid))
    wd = item["wd"]
    for key in ("label", "description"):
        check(wd.get(key) == src[key], (uid, key))
    for prop, values in wd.items():
        if prop in ("description", "label"):
            continue
        expected = []
        for value, rank, qualifiers in src["claims"][prop][:12]:
            if isinstance(value, str) and labels.get(value):
                value += " " + labels[value]
            expected.append([value] + ([rank] if rank != "normal" else [])
                            + ([qualifiers] if qualifiers else []))
        check(values == expected, (uid, prop, "fresh input disagrees with source"))
    qualifiers = {q for k, values in wd.items() if k.startswith("P") for entry in values
                  for part in entry if isinstance(part, dict) for q in part}
    gaps = []
    for cited in answer["evidence"]:
        key = cited.removeprefix("wd.").removeprefix("catalog.")
        present = (key in wd or key in qualifiers or key in item["catalog"] or
                   (key.startswith("facts.") and key[6:] in card["facts"]))
        if not present or (key in wd and wd[key] is None):
            body = " ".join([answer["finding"], *[d[1] for d in answer["decisions"]]])
            check(re.fullmatch(r"P[0-9]+|description|label|facts\.\w+", key)
                  and re.search(r"нет |отсутств|не дан|не указан|не представ|не установлен|не подтвержд|недоста|не хват", body, re.I),
                  (uid, "unknown evidence", cited))
            gaps.append(cited)
    return gaps


def load_decisions(entries, sources, labels):
    packets = {f"V{i:03}.json" for i in range(1, 47)}
    for folder in ("input", "out"):
        present = {f.name for f in (ROOT / folder).glob("V*.json")}
        check(present == packets, f"{folder} packet mismatch: {sorted(present ^ packets)}")
    places, contexts, diff, seen = [], [], [], set()
    edits = load_overrides()
    for name in sorted(packets):
        inputs = read(ROOT / "input" / name)
        answers = read(ROOT / "out" / name)
        check(len(inputs) == len(answers) == 10, name)
        for item, answer in zip(inputs, answers, strict=True):
            uid = item["catalog"]["id"]
            check(uid in entries and uid == answer["id"] and uid not in seen, (name, uid))
            seen.add(uid)
            card, findings = entries[uid]
            src = sources[uid]
            gaps = validate_packet_row(item, answer, card, findings, src, labels)
            place, rows = add_review(card, findings, src, labels, name[:-5], answer, edits, gaps)
            places.append(place)
            contexts.extend(rows)
            changed = changes(card, src)
            if changed:
                diff.append(dict(**core_row(card, src), **changed))
    check(not edits, f"Unapplied overrides: {list(edits)}")
    check(seen == entries.keys(), "Missing reviewed ID")
    pairs = {(x["id"], x["path"]) for x in contexts}
    expected = {(uid, path) for uid, (card, _) in entries.items() for path in card["paths"]}
    check(len(contexts) == len(pairs) == 868 and pairs == expected, "Context coverage")
    check(sum(x["flagged"] for x in contexts) == 763, "Original flags")
    places.sort(key=lambda x: (ACTIONS.index(x["priority"]), int(x["id"][4:])))
    index = {r["id"]: i for i, r in enumerate(places)}
    contexts.sort(key=lambda x: index[x["id"]])
    return places, contexts, diff


def summarize(places, contexts):
    result = []
    for select, rows, field in [
        ("places", places, "priority"),
        ("contexts", contexts, "action"),
        ("flagged", [r for r in contexts if r["flagged"]], "action"),
        ("other", [r for r in contexts if not r["flagged"]], "action"),
        *((k, [r for r in contexts if r["prior_status"] == k], "action") for k in PRIOR),
    ]:
        counts = Counter(r[field] for r in rows)
        result.append(dict(subset=select, total=len(rows), **{k: counts[k] for k in ACTIONS}))
    return result


def documentation(stats, contexts, diff):
    rows = ["| Выборка | Всего | catalog | hold | narrow | clear |", "|---|---:|---:|---:|---:|---:|"]
    for heading, row in zip(("Места по старшему действию", "Все контексты",
                             "Исходные conflict и scope", "Остальные контексты"), stats):
        rows.append("| " + heading + " | " + " | ".join(str(x) for x in list(row.values())[1:]) + " |")
    counts = {k: len({x["id"] for x in contexts if x["action"] == k}) for k in ACTIONS}
    return f"""# 01R · Уточнение 460 мест

**Только для редакционной проверки. Импорт запрещён.** Новые баллы не рассчитывались. Сопоставлены исходный каталог и структурированные записи Wikidata CC0. Результаты GPT требуют проверки редактором.

{chr(10).join(rows)}

- [Возможные ошибки каталога](catalog.csv) охватывают {counts['catalog']} мест. Сначала сверьте идентичность и указанные поля. Список полей для проверки составлен из полей первого прохода и затронутых свойств. Автоматических исправлений нет.
- [Открытые вопросы по фактам](hold.csv) охватывают {counts['hold']} мест. Оставьте оценку без изменений, пока не появится подтверждение. Для одного места по разным путям возможны оба действия.
- В [списке мест](places.csv) порядок приоритета — catalog, hold, narrow, clear. [Все контексты](contexts.csv) сохраняют исходные статусы и отдельное решение по каждому пути. При narrow сузьте вывод до указанного объекта или интереса. При clear конкретное сомнение снято. Оба действия сами по себе не подтверждают доступность или готовность к оценке.
- [Сводка](rollups.csv) отдельно показывает 763 исходно спорных пути и 105 остальных. [Изменения описаний](changes.csv) включают {len(diff)} различий, из них {sum(x['formatting_only'] for x in diff)} затрагивают только пробелы или регистр. Старое описание хранится исключительно для сопоставления.
- Для Донецка (`wd:Q43070`) действует только UA. Страну не менять. Даты основания и открытия проверяйте раздельно.

## Казбек · страна и регион

По решению владельца от 23.12.2026 [Казбек](sources/Q207680.json) относится в RPS только к **Грузии (GE)**. В [задании разработчику](developer-corrections.csv) сохранены исходные RU и North Ossetia–Alania. Поля countries и path в отчёте описывают снимок. Цель указана отдельно в target_country. В Wikidata есть связь с Грузией через P17 Q230 и [P131 Q203339](admin-check.json). Предложение указать Mtskheta-Mtianeti в region и единственном элементе regions основано на поле regions исходного каталога и связи P131 Q203339. Владелец определил только страну.

Сохранить ID wd:Q207680, проверить видимость в Home и Global с учётом прежнего ограничения RU. В исходной проверке 01R у Казбека один спорный путь /rps_country/RU. План изменения каталога затрагивает все три страновых ключа. Исключить /rps_country/RU, /rps_country_interest/RU/landmarks и /rps_country_interest/RU/mountains. Заново оценить /rps_country/GE, /rps_country_interest/GE/landmarks и /rps_country_interest/GE/mountains без переноса прежних баллов. В 868 проверенных контекстов новые ключи не включены. Каталог и оценки не изменены.

## Что проверить в каталоге независимо от действия по пути

[Две карточки](watchlist.csv) требуют отдельной проверки даже при narrow или clear.

- [Mineirão](sources/Q910370.json) — сверить archaeological_site с типами стадиона и исторического места.
- [Крепость Святого Николая](sources/Q7590832.json) — проверить historic_town для отдельной крепости.

[Предостережения](cautions.csv) отмечают спорные обобщения, пробелы и уточнения редактора. Это выборочная проверка формулировок по правилам, без гарантии фактической полноты. При расхождении с исходным ответом учитывайте действие и пояснение из action и explanation. В original_action и original_explanation сохранён первый ответ.

## Проверка типов

Свежие значения Wikidata тоже могут содержать ошибки. [Многоязычная сверка десяти типов](type-check.json) и [пять замечаний](anomalies.csv) показывают, какие утверждения требуют осторожности. P31 Q14625056 (хоккейный клуб) у Semuc Champey и P31 Q124714 (родник) у Кымсусанского дворца исключены из evidence_values. В исходных записях они сохранены. Для Иоса, Калимноса и Имброса P31 Q148837 обозначает древнегреческий полис и не подтверждает современный город. Выводы GPT отражают исходный ответ. Ограничения из type_review имеют приоритет при чтении его пояснений.

В столбце evidence_values приведены значения из локального снимка по полям P31 (тип), P17 (страна), P361 (часть целого) и указанные в ответе поля. Ранги и уточнения сохранены. В задании GPT могло быть показано до 12 значений каждого выбранного свойства. Перечень в отчёте может быть шире. P582 обозначает границу периода действия утверждения. Исторические значения не следует переносить на настоящее. При отсутствии подписи оставлен QID. Пропуск в снимке не доказывает отсутствия свойства.

[Происхождение данных](provenance.json) · [Подписи](labels.json) · [Контрольные суммы](SHA256SUMS). Для каждой строки доступен локальный файл source_file и адрес версии Wikidata. Пояснения и контрольные сведения остаются вне приложения.
""".encode()


def publish(files):
    folder = ROOT / "report"
    folder.mkdir(exist_ok=True)
    files["SHA256SUMS"] = "".join(f"{digest(data)}  {name}\n" for name, data in sorted(files.items())).encode()
    for name, data in files.items():
        target = folder / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        check(digest(target.read_bytes()) == digest(data), target)
    archive = folder / "review460.zip"
    with zipfile.ZipFile(archive, "w") as z:
        for name, data in sorted(files.items()):
            z.writestr(zipfile.ZipInfo("report/" + name), data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(archive) as z:
        check(z.testzip() is None and len(z.namelist()) == len(files), archive)
        for name, data in files.items():
            check(z.read("report/" + name) == data, name)
    print(archive)


def main():
    content(ROOT / "TASK.md")
    entries = load_local()
    sources, labels = load_sources(entries)
    places, contexts, diff = load_decisions(entries, sources, labels)
    stats = summarize(places, contexts)
    output = {f"sources/{v['qid']}.json": encode(v) for v in sources.values()}
    output["labels.json"] = content(ROOT / "labels.json")
    output["type-check.json"] = content(ROOT / "type-check.json")
    output["admin-check.json"] = content(ROOT / "admin-check.json")
    kazbek, = [row for row in contexts if row["id"] == KAZBEK]
    output["developer-corrections.csv"] = table([dict(
        id=KAZBEK, name=kazbek["name"], current_country=kazbek["countries"],
        current_region="North Ossetia–Alania", current_region_source="Исходный каталог, поле region. Значение зафиксировано в overrides.json.",
        target_country=kazbek["target_country"], target_region=GE_REGION, target_regions=compact([GE_REGION]),
        target_region_source="Предложение по полю regions исходного каталога и Wikidata P131 Q203339.",
        owner_rule=kazbek["owner_rule"], fields="countries | region | regions | regionCountries | countryOnly",
        visibility="Проверить привязанные к RU ограничения видимости в Home и Global. Сохранить ID и визиты.",
        source_disputed_path=kazbek["path"], retire_paths=" | ".join(RU_KEYS),
        new_country_key=GE_KEYS[0], new_landmarks_key=GE_KEYS[1], new_mountains_key=GE_KEYS[2],
        rating_action="Заново оценить все три ключа независимо. Не переносить прежние баллы.",
        evidence="P17 Q230 и P131 Q203339 → P17 Q230. Страна для RPS задана владельцем.",
        source=kazbek["source_file"], admin_source="admin-check.json", status="К проверке разработчиком. Не для импорта.")])
    output["watchlist.csv"] = table([dict(**p, check_field=WATCH[p["id"]][0]) for p in places if p["id"] in WATCH])
    output["cautions.csv"] = table([c for c in contexts if c["caution"] or c["override_reason"] or c["type_review"]])
    output["anomalies.csv"] = table([r for r in places if r["type_review"]])
    output["places.csv"] = table(places)
    output["contexts.csv"] = table(contexts)
    for key in ("catalog", "hold"):
        output[key + ".csv"] = table([c for c in contexts if c["action"] == key], list(contexts[0]))
    output["changes.csv"] = table(diff)
    output["rollups.csv"] = table(stats)
    output["README.md"] = documentation(stats, contexts, diff)
    output["provenance.json"] = encode({
        "source": "Project catalog snapshot and Wikidata structured data, CC0 1.0",
        "scope": "Local editorial review only. No scores or app import.",
        "license": "https://creativecommons.org/publicdomain/zero/1.0/",
        "revision": "Each source file contains the Wikidata revision and UTC retrieval timestamp.",
        "labels": "Lookup labels for readability only. QIDs remain authoritative.",
        "review": "GPT path decisions with explicit local overrides where marked.",
        "editorial_overrides": sum(bool(c["override_reason"]) for c in contexts),
        "sha256_relative_to_01R_local": dict(sorted(INPUT_HASHES.items())),
        "utility_sha256": digest(Path(__file__).read_bytes()),
        "coverage": stats,
    })
    publish(output)
    print(*stats, sep="\n")


if __name__ == "__main__":
    main()
