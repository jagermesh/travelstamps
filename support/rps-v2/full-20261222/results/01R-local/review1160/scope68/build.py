"""Local scope review. Python 3.10+. No network access or source modifications."""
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
PARENT = ROOT.parent
EXCLUDE = {"Q976", "Q702", "Q2698511", "Q3176822", "Q16036047"}
ACTIONS = ("change", "policy", "hold", "keep")
FIELDS = ("name", "countries", "groups", "kind", "subtype", "coordinates")
HASHES = {}


def check(condition, msg):
    if not condition:
        raise ValueError(msg)


def unique(pairs):
    items = {}
    for k, v in pairs:
        check(k not in items, ("duplicate", k))
        items[k] = v
    return items


def sha(data):
    return hashlib.sha256(data).hexdigest()


def raw(path):
    data = path.read_bytes()
    name = path.relative_to(PARENT).as_posix()
    check(HASHES.setdefault(name, sha(data)) == sha(data), name)
    return data


def parse(data):
    return json.loads(data, object_pairs_hook=unique)


def js(data):
    return json.dumps(data, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def encoded(data):
    return (js(data) + "\n").encode()


def csv_bytes(rows, keys=None):
    s = io.StringIO(newline="")
    writer = csv.DictWriter(s, fieldnames=keys or list(rows[0]))
    writer.writeheader()
    writer.writerows(rows)
    return s.getvalue().encode("utf-8-sig")


def source_rows(data, delim=","):
    return list(csv.DictReader(io.StringIO(data.decode("utf-8-sig")), delimiter=delim, quoting=csv.QUOTE_NONE if delim == "\t" else csv.QUOTE_MINIMAL))


def selection():
    checksums = unique((path, value) for value, path in
                       (line.split("  ", 1) for line in raw(PARENT/"report/SHA256SUMS").decode().splitlines()))

    def verified(path):
        data = raw(PARENT/"report"/path)
        check(sha(data) == checksums[path], path)
        return data

    scope = source_rows(verified("scope.csv"))
    check(scope == [r for r in source_rows(verified("contexts.csv")) if r["action"] == "scope"], "scope mismatch")
    paths = unique(((r["id"], r["path"]), r) for r in scope)
    questions = defaultdict(list)
    for r in scope:
        check(r["prior_question"].strip() and r["reason"].strip(), r["id"])
        questions[r["id"]].append(r)
    check(len(paths) == 114 and len(questions) == 68, "scope coverage")
    check(Counter(r["prior_status"] for r in scope) == Counter(insufficient=72, consistent=42), "prior totals")
    candidates = defaultdict(list)
    for r in source_rows(verified("candidate.csv")):
        uid = r["id"]
        if uid in questions:
            check((uid, r["path"]) not in paths and r["path"] not in candidates[uid], uid)
            candidates[uid].append(r["path"])
    check(len(candidates) == 5 and sum(map(len, candidates.values())) == 8, "candidate overlap")
    catalog = {}
    for uid, items in questions.items():
        path = f"sources/{uid[3:]}.json"
        data = verified(path)
        check(all(r["source_file"] == path and r["source_sha256"] == sha(data) for r in items), path)
        ev = parse(data)["evidence"]
        catalog[uid] = {k: ev[k] for k in FIELDS}
        check(all(r["name"] == ev["name"] for r in items), uid)
    return questions, candidates, catalog


def collect(folder, selected=None):
    items = {}
    for path in sorted(folder.glob("part*.json")):
        for qid, item in parse(raw(path)).items():
            if selected is not None and qid not in selected:
                continue
            check(qid not in items and re.fullmatch(r"Q\d+", qid) and qid == item["qid"], qid)
            check(item["revision"] > 0 and datetime.fromisoformat(item["retrieved"]).tzinfo, qid)
            check(set(item) == {"qid", "revision", "retrieved", "label", "description", "claims"}, qid)
            items[qid] = item
    return items


def version(wd):
    return f'https://www.wikidata.org/w/index.php?title={wd["qid"]}&oldid={wd["revision"]}'


def sources(questions):
    qids = {uid[3:] for uid in questions}
    main = collect(PARENT, qids)
    check(main.keys() == qids, "main sources")
    extra = collect(ROOT/"cc0")
    check(EXCLUDE <= extra.keys(), "auxiliary exclusions")
    extra = {k: v for k, v in extra.items() if k not in EXCLUDE}
    check(len(extra) == 41 and not qids.intersection(extra), "auxiliary sources")
    for uid, rows in questions.items():
        item = main[uid[3:]]
        check(parse(raw(PARENT/"report"/rows[0]["source_file"]))["wikidata"] == item, uid)
        check(all(r["version"] == version(item) and r["retrieved"] == item["retrieved"] for r in rows), uid)
    files = {"sources/main.json": encoded(main), "sources/cc0.json": encoded(extra)}
    index = []
    for file, pack in (("sources/main.json", main), ("sources/cc0.json", extra)):
        for qid, wd in pack.items():
            index.append(dict(qid=qid, label=wd["label"], revision=wd["revision"], retrieved=wd["retrieved"],
                              version=version(wd), file=file+"#/"+qid, file_sha256=sha(files[file])))
    files["sources.csv"] = csv_bytes(index)
    return main, extra, files


def editorial(questions, files):
    wiki = {}
    if (ROOT/"wiki.json").exists():
        wiki = parse(raw(ROOT/"wiki.json"))
        check(wiki.keys() <= questions.keys(), "wiki IDs")
        for uid, links in wiki.items():
            check(isinstance(links, list) and len(set(links)) == len(links), uid)
            check(all(re.fullmatch(r"https://en\.wikipedia\.org/w/index\.php\?oldid=[1-9]\d*", s) for s in links), uid)
        files["wiki.json"] = encoded(wiki)
    if not (ROOT/"decisions.tsv").exists():
        return None, wiki
    rows = source_rows(raw(ROOT/"decisions.tsv"), "\t")
    check(rows and all(list(r) == ["id", "action", "rationale"] and r["action"] in ACTIONS
                       and r["rationale"].strip() and not re.search(r"https?://", r["rationale"]) for r in rows), "decision format")
    decisions = unique((r["id"], r) for r in rows)
    check(decisions.keys() == questions.keys(), ("IDs", decisions.keys() ^ questions.keys()))
    return decisions, wiki


def build():
    raw(ROOT/"build.py")
    questions, candidates, catalog = selection()
    main, extra, files = sources(questions)
    decisions, wiki = editorial(questions, files)
    if decisions is None:
        print("Verified 68 IDs, 114 paths, 41 related sources. Awaiting decisions.tsv. Nothing published.")
        return
    places, paths = [], []
    for uid in sorted(questions, key=lambda k: (ACTIONS.index(decisions[k]["action"]), int(k[4:]))):
        item, detail, group = main[uid[3:]], decisions[uid], questions[uid]
        common = dict(id=uid, name=catalog[uid]["name"], action=detail["action"], rationale=detail["rationale"])
        related = sorted(extra.keys() & set(re.findall(r"\bQ\d+\b", js(item["claims"]))))
        refs = dict(qid=item["qid"], revision=item["revision"], version=version(item), retrieved=item["retrieved"],
                    linked_cc0=js(related), wiki_links=js(wiki.get(uid, [])))
        values = {k: js(v) if isinstance(v, list) else v for k, v in catalog[uid].items() if k != "name"}
        places.append(dict(**common, **values, scope_paths=len(group),
                           former_control=sum(r["prior_status"] == "consistent" for r in group),
                           candidate_paths=js(candidates.get(uid, [])), **refs))
        for r in group:
            paths.append(dict(**common, path=r["path"], prior_status=r["prior_status"], prior_question=r["prior_question"],
                              review_action=r["action"], review_reason=r["reason"], review_refs=r["refs"], **refs))
    files["places.csv"] = csv_bytes(places)
    files["paths.csv"] = csv_bytes(paths)
    for name, actions in (("developer", {"change"}), ("pending", {"policy", "hold"})):
        files[name+".csv"] = csv_bytes([r for r in places if r["action"] in actions], list(places[0]))
    files["overlap.csv"] = csv_bytes([r for r in places if r["id"] in candidates])
    totals = Counter(r["action"] for r in places)
    table = "\n".join(f'| {a} | {totals[a]} | {sum(r["action"] == a for r in paths)} |' for a in ACTIONS)
    wiki_note = (f'В [списке ссылок](wiki.json) указаны версии страниц Wikipedia для {sum(bool(v) for v in wiki.values())} мест. '
                 'Сохранены только ссылки. Текст статей в пакет не включён.' if wiki else "")
    controls = sum(bool(r["former_control"]) for r in places)
    files["README.md"] = f"""# 01R · Что проверить по 68 карточкам

**Редакционный разбор. Импорт запрещён.** Каталог и оценки не изменены. Решение относится к карточке. Вопросы по отдельным путям остаются самостоятельными.

| Действие | Места | Пути scope |
|---|---:|---:|
{table}
| Всего | 68 | 114 |

[Предложения разработчику](developer.csv) содержат только change. Сначала сверить идентичность и значения полей. Сохранить стабильные ID и посещения. Оценки между путями не переносить. В [отдельной очереди](pending.csv) policy требует решения владельца, hold требует дополнительных фактов. Для keep сохранить текущую карточку. Ни одно действие не означает готовности к оценке.

[Все карточки](places.csv) включают исходную выборку полей каталога, решение и его обоснование. В [114 путях](paths.csv) сохранены исходный вопрос или вывод, статус и причина передачи на проверку. Из них 72 ранее имели статус insufficient. Ещё 42 пути у {controls} мест ранее считались consistent, но на повторной проверке получили scope. Поле action показывает решение по месту, review_action — исход проверки пути.

[Пять пересечений](overlap.csv) требуют отдельного внимания. У этих мест есть ещё восемь путей candidate. Они перечислены в candidate_paths, не входят в 114 путей и не получают решения автоматически. Сначала проверить границы объекта и применимость каждого нового основания.

## Источники

[Указатель версий](sources.csv) связывает QID, ревизию и время получения с [68 основными](sources/main.json) и [41 дополнительной](sources/cc0.json) записями Wikidata CC0. linked_cc0 перечисляет прямые совпадения QID в утверждениях основного снимка с дополнительным набором. Связь сама по себе не доказывает тождество. В claims указаны значение, ранг и уточнения. P582 обозначает конец отдельного утверждения. Данные могут быть ошибочны. review_refs передаёт названия полей исходной проверки, а не дополнительные утверждения каталога.

{wiki_note}

[Хеши входов](provenance.json) приведены относительно review1160. [SHA256SUMS](SHA256SUMS) покрывает содержимое ZIP, кроме самого списка сумм. Базовые файлы сверены с предыдущим манифестом. Проверены уникальность ID, совпадение путей и ревизий, числа исходных статусов и пересечения.
""".encode()
    files["provenance.json"] = encoded({"inputs_sha256": HASHES, "catalog_fields": FIELDS,
                                       "sources": "Local catalog subset, Wikidata CC0, original editorial decisions"})
    for path, digest in HASHES.items():
        check(sha((PARENT/path).read_bytes()) == digest, path)
    files["SHA256SUMS"] = "".join(f"{sha(v)}  {k}\n" for k, v in sorted(files.items())).encode()
    stream = io.BytesIO()
    with zipfile.ZipFile(stream, "w") as z:
        for name, data in sorted(files.items()):
            z.writestr(zipfile.ZipInfo(name), data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(stream) as z:
        check(z.testzip() is None and all(z.read(k) == v for k, v in files.items()), "ZIP")
    for name, data in {**files, "scope68.zip": stream.getvalue()}.items():
        destination = ROOT/"report"/name
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(data)
        check(destination.read_bytes() == data, destination)
    print(totals, len(paths), sha(stream.getvalue()))


if __name__ == "__main__":
    build()
