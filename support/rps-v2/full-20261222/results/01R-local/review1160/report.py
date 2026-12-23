"""Offline report. Python 3.10+. --check validates available packets without publishing."""
import argparse
import csv
import hashlib
import io
import json
import re
import zipfile
from collections import Counter
from datetime import datetime
from pathlib import Path

R = Path(__file__).resolve().parent
D = R.parent
HASH = {}
ACTIONS = ("candidate", "hold", "scope", "control")
COUNTS = Counter(insufficient=1767, consistent=366)


def check(condition, info):
    if not condition:
        raise ValueError(str(info))


def unique(items):
    result = {}
    for k, v in items:
        check(k not in result, ("duplicate", k))
        result[k] = v
    return result


def sha(data):
    return hashlib.sha256(data).hexdigest()


def raw(file):
    data = file.read_bytes()
    key = file.relative_to(D).as_posix()
    check(HASH.setdefault(key, sha(data)) == sha(data), file)
    return data


def read(file):
    return json.loads(raw(file), object_pairs_hook=unique)


def records(file):
    return list(csv.DictReader(io.StringIO(raw(file).decode("utf-8-sig"))))


def js(data):
    return json.dumps(data, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def encode(data):
    return (js(data) + "\n").encode()


def table(rows, keys=None):
    stream = io.StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=keys or list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue().encode("utf-8-sig")


def text(s):
    return isinstance(s, str) and s.strip()


def originals():
    manifest, status = read(D/"manifest.json"), read(D/"status.json")
    check(sha(raw(D/"TASK.md")) == manifest["task"], "L task")
    selected = unique((r["id"], r) for r in records(R/"selection.csv"))
    priority = unique((r["id"], r) for r in records(D/"triage/priority.csv"))
    check(len(priority) == 460 and not priority.keys() & selected.keys(), "460 intersection")
    check(len(selected) == 1160, "selection")
    labels = {f"L{i:03}" for i in range(1,127)}
    check(labels == manifest["packets"].keys() == status["results"].keys(), "L coverage")
    local, seen, excluded = {}, set(), set()
    totals = Counter()
    for packet in sorted(labels):
        docs = []
        for folder, metadata in (("input", manifest["packets"]), ("gpt", status["results"])):
            path = D/folder/f"{packet}.json"
            check(sha(raw(path)) == metadata[packet]["sha256"], path)
            obj = read(path)
            check(obj["packet"] == packet and len(obj["places"]) == 20, path)
            docs.append(obj["places"])
        for card, response in zip(*docs, strict=True):
            uid = card["id"]
            check(uid == response["id"] and uid not in seen, uid)
            seen.add(uid)
            prior = [[r["path"], r["status"], r["reason"]] for r in response["findings"]]
            check(card["paths"] == [r[0] for r in prior] and len(set(card["paths"])) == len(prior), uid)
            counts = Counter(r[1] for r in prior)
            if counts["scope"] or counts["conflict"]:
                excluded.add(uid)
            elif counts["insufficient"]:
                row = selected[uid]
                check(row["packet"] == packet and row["name"] == card["name"], uid)
                check(int(row["contexts"]) == len(prior) and all(int(row[k]) == counts[k] for k in COUNTS), uid)
                totals.update(counts)
                local[uid] = (card, prior)
    check(excluded == priority.keys() and selected.keys() == local.keys() and totals == COUNTS, totals)
    return selected, local, {k: manifest[k] for k in ("catalog", "details")}


def sources(selected):
    parts = sorted(R.glob("part*.json"))
    check(len(parts) == 40, "40 parts")
    wd = unique((qid, value) for part in parts for qid, value in read(part).items())
    check({"wd:"+qid for qid in wd} == selected.keys(), "WD ID coverage")
    props = read(R/"properties.json")
    units = read(R/"units.json")
    rev = read(R/"unit-revisions.json")
    check({key: value[0] for key, value in rev.items()} == units, "unit labels")
    for key, (label, revision) in {**props, **rev}.items():
        check((label is None and revision is None and key in props) or (text(label) and revision > 0), key)
    for qid, item in wd.items():
        check(qid == item["qid"] and item["revision"] > 0 and datetime.fromisoformat(item["retrieved"]).tzinfo, qid)
        for p, claims in item["claims"].items():
            check(p in props, (qid, p))
            for value, rank, qualifiers in claims:
                check(value is not None and rank in ("normal", "preferred") and isinstance(qualifiers, dict), (qid, p))
                if isinstance(value, list) and len(value) == 2 and str(value[1]).startswith("Q"):
                    check(value[1] in units, (qid, value))
    return wd, props, units


def normalized(s):
    return re.sub(r"\W", "", str(s or "").casefold())


def fresh(k):
    return k.startswith("wd.") or k == "cityLinks" or re.fullmatch(r"P\d+", k)


def flags(ev, refs, path, action, reason):
    warnings = []
    new = {k for k in refs if fresh(k)}
    desc = normalized(ev.get("wd.description"))
    duplicate = desc and desc == normalized(ev.get("facts.shortDescription"))
    if "wd.description" in new and duplicate:
        warnings.append("Описание повторяет facts.shortDescription")
    distinct = new - {"wd.label"} - ({"wd.description"} if duplicate else set())
    if any('"P582"' in js(ev[k]) for k in new if k.startswith("P")):
        warnings.append("Среди значений есть P582. Сверить период")
    if action == "candidate":
        if not distinct:
            warnings.append("Нет отдельного нового поля после исключения имени и повтора описания")
        if distinct == {"cityLinks"}:
            warnings.append("Только связи по городу")
        basic = {"P17", "P131", "P625", "P1082", "P571", "P1619", "P2046", "P1174", "P1435"}
        if "cityLinks" in distinct and distinct != {"cityLinks"} and distinct <= basic | {"cityLinks", "P31"}:
            warnings.append("Связи по городу дополнены лишь типом или служебными полями")
        if distinct and distinct <= basic | {"P31"}:
            warnings.append("Сверить новизну типа или достаточность служебных полей")
        if distinct == {"P31"} and any(
            normalized(item) in {normalized(ev.get(k)) for k in ("kind", "subtype")}
            for item in re.findall(r"[a-zA-Z ]+", js(ev["P31"][1]))
        ):
            warnings.append("Возможен повтор типа")
        if path.startswith("/rps_country") and len(ev.get("countries", [])) > 1:
            warnings.append("Сверить основание именно для выбранной страны")
        if distinct & {"P206", "P706"} or re.search(r"доступ|открыт|маршрут|безопас|в центр|находится|берег|прибреж|побереж|остров|океан|впада|речн|морск|у поднож|сторон[аеуы]|границ|пешком", reason, re.I):
            warnings.append("Проверить географию, доступ или период по прямым данным")
    return warnings


def breakdown(rows):
    result = []
    for group in (None, "rps", "rps_country", "rps_interest", "rps_country_interest"):
        for status in COUNTS:
            subset = [r for r in rows if r["prior_status"] == status and
                      (group is None or r["path"].split("/")[1] == group)]
            counts = Counter(r["action"] for r in subset)
            result.append(dict(group=group or "all", prior_status=status, ids=len({r["id"] for r in subset}),
                               paths=len(subset), **{a: counts[a] for a in ACTIONS}))
    return result


def publish(files, places, rows, metadata):
    check(len(places) == 1160 and len({(r["id"], r["path"]) for r in rows}) == len(rows) == 2133, "coverage")
    check(Counter(r["prior_status"] for r in rows) == COUNTS, "prior paths")
    files["places.csv"] = table(places)
    files["contexts.csv"] = table(rows)
    files["counts.csv"] = table(breakdown(rows))
    for name, subset in {
        "candidate": [r for r in rows if r["action"] == "candidate"],
        "hold": [r for r in rows if r["action"] == "hold"],
        "scope": [r for r in rows if r["action"] == "scope"],
        "controls": [r for r in rows if r["prior_status"] == "consistent"],
        "flags": [r for r in rows if r["review_flags"]],
    }.items():
        files[name+".csv"] = table(subset, list(rows[0]))
    totals = Counter(r["action"] for r in rows)
    control_scope = sum(r["prior_status"] == "consistent" and r["action"] == "scope" for r in rows)
    flagged = sum(bool(r["review_flags"]) for r in rows)
    changed = sum(bool(r["override"]) for r in rows)
    summary = "\n".join(f'| {row["group"]} | {row["prior_status"]} | {row["paths"]} | {row["candidate"]} | {row["hold"]} | {row["scope"]} | {row["control"]} |' for row in breakdown(rows))
    files["README.md"] = f"""# 01R · Проверка нехватки данных по 1 160 местам

**Только для редакторов. Импорт запрещён.** Новых баллов нет. Ни один вывод сам по себе не разрешает повторную оценку.

Сначала проверьте [сомнения в типе, привязке или границах объекта](scope.csv) ({totals['scope']} путей), затем [сигналы для ручной проверки](flags.csv) ({flagged}). Для [возможных новых оснований](candidate.csv) ({totals['candidate']}) убедитесь, что конкретный признак отсутствовал в исходных полях, относится к тому же объекту, периоду, стране и теме. Только подтверждённый факт можно вынести на отдельную слепую переоценку. [Пробелы](hold.csv) ({totals['hold']}) остаются открытыми.

[Контроль](controls.csv) охватывает все 366 исходных consistent, включая {control_scope} путей со статусом scope. Остальные control не отправлять повторно. Несколько действий у одного места возможны. Другие 460 мест из первой очереди исключены.

| Вид пути | Исходный статус | Пути | candidate | hold | scope | control |
|---|---|---:|---:|---:|---:|---:|
{summary}

[Итоги по видам пути](counts.csv) содержат также число уникальных мест внутри строки. Строки all уже включают четыре вида пути. [Места](places.csv) и [все 2 133 контекста](contexts.csv) связаны по id. Для каждого пути сохранены исходный вопрос, вывод модели и окончательное действие. Редакторских уточнений — {changed}. При уточнении ссылки относятся к исходному ответу. Вопросы и ответы модели не являются источниками фактов.

## Проверяемость

[Цитируемые поля](proof.csv) связаны по id и path. Значение из пакета показано рядом с полным полем свежего снимка, если оно есть. Поля P в packet_value сверены со снимком по значениям, единицам, подписям, рангам и уточнениям. В пакетах пропущен ранг normal, единица 1 обозначена unitless. В raw_value сохранено всё поле снимка, включая возможные дополнительные варианты. Утверждения записаны как массивы из значения, ранга и уточнений. P580 и P582 обозначают начало и конец, P585 — дату значения. Наличие P582 у варианта не означает закрытия места. Сверяйте [единицы](sources/unit-revisions.json), [свойства](sources/properties.json) и [подписи](sources/labels.json). Пустые подписи не расшифровывать по догадке. Структурированные сведения Wikidata CC0 могут содержать ошибки. Версия и время получения в строке относятся только к свежей карточке Wikidata.

Для пакетов U хеши вычислены при сборке. Предварительного манифеста U нет. Исходные поля каталога и facts получены из 126 локальных пакетов, сверенных с ответами и контрольными суммами. Для cityLinks применялись совпадение страны и названия города с единственным действующим поселением каталога и радиус около 10 км. Выбрано до шести объектов по ID. Это не доказательство доступности или положения в центре. Сигналы в flags эвристические. Совпадение описаний проверяется без регистра и пунктуации, тип, географические выводы и периоды требуют ручной сверки даже при отсутствии сигнала.

[Происхождение и хеши входов](provenance.json) · [Контрольные суммы файлов](SHA256SUMS) · [Условия задания](TASK.md). В архиве только текущая проверка, поля проекта и структурированные сведения Wikidata CC0. Нет журналов, сторонних текстов или числовых оценок.
""".encode()
    for key, value in list(HASH.items()):
        check(sha((D/key).read_bytes()) == value, ("input changed", key))
    files["provenance.json"] = encode(dict(metadata, inputs_sha256=HASH))
    files["SHA256SUMS"] = "".join(f"{sha(data)}  {name}\n" for name, data in sorted(files.items())).encode()
    archive = io.BytesIO()
    with zipfile.ZipFile(archive, "w") as z:
        for name, data in sorted(files.items()):
            z.writestr(zipfile.ZipInfo(name), data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(archive) as z:
        check(z.testzip() is None and all(z.read(k) == v for k, v in files.items()), "zip")
    out = R/"report"
    for name, data in {**files, "review1160.zip": archive.getvalue()}.items():
        dest = out/name
        dest.parent.mkdir(parents=True, exist_ok=True)
        tmp = dest.with_suffix(dest.suffix+".tmp")
        tmp.write_bytes(data)
        tmp.replace(dest)
    print(totals, "flags", flagged, "overrides", changed)


def packet_claim(value, rank, qualifiers, labels, units):
    if isinstance(value, str) and re.fullmatch(r"Q[0-9]+", value):
        value += " " + (labels.get(value) or "")
    elif isinstance(value, list) and len(value) == 2 and isinstance(value[1], str):
        value = value + ["unitless" if value[1] == "1" else units[value[1]]]
    return [value] + (["preferred"] if rank == "preferred" else []) + ([qualifiers] if qualifiers else [])


def validate_card(record, local, source, selection, props, labels, units):
    uid = record["id"]
    card, prior = local
    ev = record["evidence"]
    check(record["prior"] == prior, ("prior", uid))
    original = {k: v for k, v in card.items() if k not in ("id", "facts", "paths")}
    original.update({"facts."+k: v for k, v in card["facts"].items()})
    for k, v in original.items():
        check(ev.get(k) == v, ("local", uid, k, v, ev.get(k)))
    for key, value in ev.items():
        if key in original or key == "cityLinks":
            continue
        if key in ("wd.label", "wd.description"):
            check(value == source[key[3:]], (uid, key))
        else:
            check(key in source["claims"] and value[0] == props[key][0] and value[1], (uid, key, value))
            check(len(value) == 2 and isinstance(value[1], list), (uid, key))
            offered = Counter(js(packet_claim(*claim, labels, units)) for claim in source["claims"][key])
            extra = Counter(map(js, value[1])) - offered
            check(not extra, ("claim mismatch", uid, key, extra))
    links = ev.get("cityLinks", [])
    check(len(links) == int(selection["city_links"]) <= 6, (uid, "cityLinks"))
    check(len({link["id"] for link in links}) == len(links), (uid, "duplicate links"))
    for link in links:
        check(set(link) == {"id", "name", "subtype", "city", "countryCodes"}
              and link["id"] != uid and set(link["countryCodes"]).intersection(card["countries"]), (uid, link))


def decisions(record, answer, source, corrections):
    uid, ev = record["id"], record["evidence"]
    check(set(answer) == {"id", "finding", "decisions"} and uid == answer["id"] and text(answer["finding"]), uid)
    check(isinstance(answer["decisions"], list) and len(answer["decisions"]) == len(record["prior"]), uid)
    for prior, decision in zip(record["prior"], answer["decisions"], strict=True):
        path, status, question = prior
        check(isinstance(decision, list) and len(decision) == 3, (uid, path, decision))
        initial, refs, explanation = decision
        check(initial in ACTIONS and text(explanation), (uid, path, decision))
        check(isinstance(refs, list) and 1 <= len(refs) <= 5 and len(refs) == len(set(refs))
              and all(k in ev and ev[k] not in (None, "", []) for k in refs), (uid, path, refs))
        override = corrections.pop((uid, path), None)
        action, reason = (override["action"], override["reason"]) if override else (initial, explanation)
        allowed = ("scope", "control") if status == "consistent" else ACTIONS[:3]
        check(action in allowed and text(reason), (uid, path, decision))
        check(action != "candidate" or any(map(fresh, refs)), ("candidate refs", uid, path, refs))
        warnings = flags(ev, refs, path, action, reason)
        if len(answer["finding"].split()) > 30 or len(explanation.split()) > 30:
            warnings.append("Исходный текст длиннее 30 слов")
        yield dict(path=path, prior_status=status, action=action, reason=reason,
                   review_flags=" | ".join(warnings), refs=js(refs), prior_question=question,
                   original_action=initial, original_reason=explanation, override=reason if override else "")


def build(check_only):
    HASH.clear()
    selected, local, metadata = originals()
    wd, props, units = sources(selected)
    raw(R/"report.py")
    metadata["fetch"] = read(R/"fetch-complete.json")
    check(metadata["fetch"]["records"] == len(selected), "fetch coverage")
    files = {k: raw(R/k) for k in ("TASK.md", "selection.csv")}
    for name in ("unit-revisions.json", "properties.json", "units.json"):
        files["sources/"+name] = raw(R/name)
    related = set(re.findall(r'\bQ\d+\b', js(wd)))
    labels = {k: v for k, v in read(D/"review460/labels.json").items() if k in related}
    labels.update(read(R/"labels.json"))
    files["sources/labels.json"] = encode(labels)
    corrections = {}
    if (R/"overrides.json").exists():
        corrections = unique(((x["id"], x["path"]), x) for x in read(R/"overrides.json"))
        files["overrides.json"] = raw(R/"overrides.json")
    expected = {f"U{i:03}.json" for i in range(1,117)}
    inputs, outputs = ({p.name for p in (R/sub).glob("U*.json")} for sub in ("input", "out"))
    check(outputs <= inputs <= expected, "U packet names")
    check(check_only or inputs == outputs == expected, f"Not complete: {len(inputs)} inputs and {len(outputs)} outputs")
    seen = set()
    places, rows, proof = [], [], []
    for name in sorted(inputs):
        batch = read(R/"input"/name)
        answers = read(R/"out"/name) if name in outputs else [None]*10
        check(isinstance(answers, list) and len(answers) == len(batch["places"]) == 10, name)
        check(isinstance(batch["criteria"], dict), name)
        files["criteria/"+name] = encode(batch["criteria"])
        for record, answer in zip(batch["places"], answers, strict=True):
            uid = record["id"]
            qid = uid.removeprefix("wd:")
            check(uid in selected and uid not in seen, (name, uid))
            seen.add(uid)
            source, ev = wd[qid], record["evidence"]
            validate_card(record, local[uid], source, selected[uid], props, labels, units)
            if name not in outputs:
                continue
            src = f"sources/{qid}.json"
            files[src] = encode(dict(wikidata=source, evidence=ev))
            ident = dict(id=uid, name=ev["name"])
            trace = dict(source_file=src, source_sha256=sha(files[src]),
                         version=f'https://www.wikidata.org/w/index.php?title={qid}&oldid={source["revision"]}',
                         retrieved=source["retrieved"], packet=name[:-5], original_packet=selected[uid]["packet"])
            per_card = list(decisions(record, answer, source, corrections))
            counts = Counter(row["action"] for row in per_card)
            places.append(dict(**ident, countries=js(ev["countries"]), groups=js(ev["groups"]),
                               finding=answer["finding"], contexts=len(per_card), **{a: counts[a] for a in ACTIONS},
                               paths=js({r["path"]: r["action"] for r in per_card}), **trace))
            for row in per_card:
                rows.append(dict(**ident, **row, finding=answer["finding"], **trace))
                for k in json.loads(row["refs"]):
                    value = source["claims"].get(k, ev[k])
                    kind = "Wikidata CC0" if k.startswith(("P", "wd.")) else (
                        "facts · Wikidata CC0" if k.startswith("facts.") else "Каталог проекта")
                    ids = set(re.findall(r'\bQ\d+\b', js(value)))
                    proof.append(dict(**ident, path=row["path"], action=row["action"], field=k,
                                      origin=kind, packet_value=js(ev[k]), raw_value=js(value),
                                      units=js({q: units[q] for q in sorted(ids & units.keys())}),
                                      labels=js({q: labels[q] for q in sorted(ids & labels.keys())}), **trace))
    print(f"Validated {len(inputs)} inputs, {len(outputs)} outputs, {len(places)} places, {len(rows)} contexts")
    if check_only:
        return
    check(seen == selected.keys() and not corrections, ("unmatched overrides", corrections))
    status = read(R/"status.json")
    check(status["batches"] == status["expected"] == 116 and status["places"] == len(places)
          and status["contexts"] == len(rows)
          and Counter(status["actions"]) == Counter(r["original_action"] for r in rows), "final U totals")
    files["proof.csv"] = table(proof)
    metadata.update(source="Project catalog and structured Wikidata CC0. Review only. No scores.",
                    labels="review1160/labels.json supplemented by relevant review460/labels.json keys")
    publish(files, places, rows, metadata)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    build(parser.parse_args().check)
