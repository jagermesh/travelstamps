"""Offline developer handoff. Reads local classification rules and explicit editorial decisions only."""
import ast
import csv
import hashlib
import io
import json
import runpy
import re
import zipfile
from collections import Counter, defaultdict
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
REVIEW = HERE.parent
ROOT = REVIEW.parents[5]
SCRIPTS = ROOT / "Scripts"
CATALOG = ROOT / "Roampass/Resources/catalog.json"
ACTIONS = ("change", "hold", "policy", "keep")
KAZBEK = "wd:Q207680"
FIELDS = ("id", "name", "countryCodes", "region", "regions", "regionCountries", "city", "latitude",
          "longitude", "kind", "subtype", "biome", "interests", "interest", "countryOnly", "umbrella",
          "retired", "feat", "ai_featured")
EDITABLE = set(FIELDS) - {"id", "retired", "feat", "ai_featured", "interest"}
SOURCES = {}
RULES = runpy.run_path(str(SCRIPTS / "rps_import.py"), run_name="classification_only")
PROPERTIES = ("P131", "P361", "P527", "P1889", "P276", "P706", "P1435", "P814", "P31", "P17",
              "P793", "P571", "P1619", "P1365", "P279", "P2046", "P2044", "P366", "P206", "P625")


def require(ok, target):
    if not ok:
        raise ValueError(str(target))


def sha(data):
    return hashlib.sha256(data).hexdigest()


def raw(file):
    data = file.read_bytes()
    key = str(file.relative_to(ROOT))
    require(SOURCES.setdefault(key, sha(data)) == sha(data), key)
    return data


def unique(pairs):
    obj = {}
    for k, v in pairs:
        require(k not in obj, ("duplicate key", k))
        obj[k] = v
    return obj


def load(file):
    return json.loads(raw(file), object_pairs_hook=unique)


def encoded(value):
    return (json.dumps(value, ensure_ascii=False, allow_nan=False, indent=2) + "\n").encode()


def compact(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def csv_bytes(rows, header):
    buf = io.StringIO(newline="")
    w = csv.DictWriter(buf, fieldnames=header)
    w.writeheader()
    w.writerows(rows)
    return buf.getvalue().encode("utf-8-sig")


def source_set(folder, count):
    result = {}
    for file in sorted(folder.glob("part*.json")):
        for qid, item in load(file).items():
            require(item["qid"] == qid and qid not in result and item["revision"] > 0, qid)
            require(datetime.fromisoformat(item["retrieved"]).tzinfo and item["claims"], qid)
            result[qid] = item
    require(len(result) == count, folder)
    return result


def constant(file, name):
    for stmt in ast.parse(raw(SCRIPTS / file)).body:
        if isinstance(stmt, ast.Assign) and any(getattr(t, "id", None) == name for t in stmt.targets):
            return ast.literal_eval(stmt.value)
    raise ValueError(name)


def inputs():
    selected = defaultdict(list)
    for name in ("catalog", "watchlist"):
        stream = io.StringIO(raw(REVIEW / "report" / (name + ".csv")).decode("utf-8-sig"))
        for row in csv.DictReader(stream):
            selected[row["id"]].append(row)
    require(len(selected) == 40, "catalog + watchlist")
    snapshot = load(CATALOG)
    places = {p["id"]: {k: p[k] for k in FIELDS if k in p} for p in snapshot["places"]}
    require(len(places) == len(snapshot["places"]) and set(selected) <= places.keys(), "stable IDs")
    countries = {x["countryCode"] for x in snapshot["countries"]}
    series = {"wd:" + q for q in constant("serial_parts.py", "SERIES")}
    for uid in selected:
        require(not places[uid].get("retired") and uid not in snapshot.get("aliases", {}), uid)
        require(bool(places[uid].get("umbrella")) == (uid in series), ("umbrella", uid))
    raw(SCRIPTS / "rps_import.py")
    raw(SCRIPTS / "interest_sets.py")
    for name in ("Place", "Catalog", "CatalogLookup"):
        raw(ROOT / "Roampass/Core" / (name + ".swift"))
    order = constant("build_catalog.py", "INTEREST_ORDER")
    require(set(order) == RULES["INTEREST_GROUPS"], "Interest mapping drift")
    primary = source_set(REVIEW, 460)
    extra = source_set(REVIEW / "related40", 35)
    labels = load(REVIEW / "labels.json") | load(REVIEW / "related40/labels.json")
    types = load(REVIEW / "type-check.json")
    for qid in ("Q1081138", "Q148837"):
        t = types["data"][qid]
        extra[qid] = dict(qid=qid, revision=t["revision"], retrieved=types["retrieved"],
                          label=t["labels"].get("en"), description=t.get("en"), claims={},
                          multilingual_labels=t["labels"], record_kind="type label check only")
        labels[qid] = extra[qid]["label"]
    for uid in selected:
        require(uid[3:] in primary and uid.startswith("wd:Q"), uid)
    return selected, places, countries, order, primary, extra, labels


def classify(card, order):
    base = RULES["base_group"](card["kind"], card["subtype"])
    tags = card.get("interests", [card["interest"]] if card.get("interest") else [])
    require(len(set(tags)) == len(tags) and set(tags) <= set(order), card["id"])
    tags = [i for i in order if i in tags]
    groups = ([base] if base else []) + tags
    codes = card["countryCodes"]
    paths = (["/rps"] + ["/rps_country/" + c for c in codes] +
             ["/rps_interest/" + g for g in groups] +
             [f"/rps_country_interest/{c}/{g}" for c in codes for g in groups])
    require(len(paths) == len(set(paths)) == (1 + len(codes)) * (1 + len(groups)), card["id"])
    featured = card.get("ai_featured", card.get("feat", True))
    restricted = bool(card.get("countryOnly")) or "RU" in codes
    umbrella = bool(card.get("umbrella"))
    active = not umbrella and not card.get("retired")

    def scenario(include_base):
        # Catalog.categoryPlaces merges the featured and full base buckets. Place.groups
        # gates base membership on isFeatured. Both admit an enabled interest independently.
        base_groups = [base] if base and include_base and active else []
        all_groups = base_groups + (tags if active else [])
        return dict(groups_all=all_groups, groups_no_interests=base_groups,
                    global_all=not restricted and bool(all_groups),
                    global_no_interests=not restricted and bool(base_groups),
                    home_all=codes if all_groups else [], home_no_interests=codes if base_groups else [])

    return dict(base=base, interests=tags, rps_groups=groups, paths=paths,
                isFeatured=featured, isCountryOnly=restricted, umbrella=umbrella,
                hidden_until_visited=umbrella, full_category=scenario(True),
                featured_or_interest=scenario(featured))


def propose(card, decision, countries):
    uid = card["id"]
    target = decision["target"]
    require(isinstance(target, dict) and set(target) <= EDITABLE, (uid, target))
    require(decision["action"] in ACTIONS and bool(target) == (decision["action"] == "change"), uid)
    require(all(isinstance(decision[k], str) and decision[k].strip() for k in ("proposal", "acceptance", "reason")), uid)
    after = card.copy()
    for key, value in target.items():
        if value is None:
            after.pop(key, None)
        else:
            after[key] = value
    require(card["id"] == after["id"] and (not target or after != card), ("no effective change", uid))
    require(after["kind"] in ("national", "regional", "protected", "landmark") and after["subtype"], uid)
    require(after["countryCodes"] and set(after["countryCodes"]) <= countries, uid)
    require(all(code in after["countryCodes"] for code in after.get("regionCountries", {}).values()), uid)
    if uid == KAZBEK:
        require(after["countryCodes"] == ["GE"] and after["region"] == "Mtskheta-Mtianeti"
                and after["regions"] == ["Mtskheta-Mtianeti"] and not after.get("countryOnly"), "Kazbek target")
    return after


def present(data, labels):
    if isinstance(data, str) and labels.get(data):
        return f"{data} ({labels[data]})"
    if isinstance(data, list):
        return [present(v, labels) for v in data]
    if isinstance(data, dict):
        return {k: present(v, labels) for k, v in data.items()}
    return data


def claims(item, prop, labels):
    out = []
    for value, rank, quals in item["claims"].get(prop, []):
        record = dict(value=present(value, labels), rank=rank)
        if quals:
            record["qualifiers"] = present(quals, labels)
        if "P582" in quals:
            record["end_specified"] = True
        out.append(record)
    return out


def evidence(item, labels):
    return dict(qid=item["qid"], label=item["label"], description=item["description"],
                revision=item["revision"], retrieved=item["retrieved"],
                source=f"https://www.wikidata.org/w/index.php?title={item['qid']}&oldid={item['revision']}",
                **{k: claims(item, k, labels) for k in PROPERTIES if k in item["claims"]})


def verify_fields(records, target):
    fields = list(target)
    for row in records:
        for col in ("check_field", "fields_to_check"):
            for key in row.get(col, "").split(" | "):
                key = {"countries": "countryCodes", "groups": "interests",
                       "coordinates": "latitude | longitude"}.get(key, key)
                fields.extend(k for k in key.split(" | ") if k and not k.startswith("facts"))
    return " | ".join(dict.fromkeys(["id", "name", *fields]))


def row_for(decision, selected, places, countries, order, primary, related, labels):
    uid = decision["id"]
    card = places[uid]
    proposed = propose(card, decision, countries)
    before, after = classify(card, order), classify(proposed, order)
    src = evidence(primary[uid[3:]], labels)
    links = [x.removeprefix("wd:") for x in decision["related"]]
    require(len(links) == len(set(links)), ("duplicate related", uid))
    external = []
    for qid in links:
        require(qid in related or qid in primary, (uid, qid))
        record = related[qid] if qid in related else primary[qid]
        external.append(dict(qid=qid, label=record["label"], revision=record["revision"],
                             file=f"sources/{qid}.json", in_catalog="wd:" + qid in places))
    old, new = before["paths"], after["paths"]
    removed = [k for k in old if k not in new]
    added = [k for k in new if k not in old]
    recheck = [k for k in new if k in old and proposed != card]
    if uid == KAZBEK:
        require(before["isCountryOnly"] and not after["isCountryOnly"] and after["full_category"]["global_all"]
                and after["featured_or_interest"]["global_all"], uid)
        require(added == ["/rps_country/GE", "/rps_country_interest/GE/landmarks",
                          "/rps_country_interest/GE/mountains"], added)
    changes = {}
    for field in decision["target"]:
        changes[field] = dict(changed=card.get(field) != proposed.get(field) or (field in card) != (field in proposed),
                              before_present=field in card, before=card.get(field),
                              proposed_present=field in proposed, proposed=proposed.get(field))
    detail = dict(id=uid, action=decision["action"], current=card, proposed=proposed, delta=changes,
                  before=before, after=after, removed=removed, added=added, recheck=recheck)
    visibility = ("isFeatured", "isCountryOnly", "umbrella", "hidden_until_visited",
                  "full_category", "featured_or_interest")
    row = dict(id=uid, name=card["name"], action=decision["action"], reason=decision["reason"],
               proposal=decision["proposal"], acceptance=decision["acceptance"],
               fields_to_verify=verify_fields(selected[uid], decision["target"]),
               actual=compact(card), proposed_fields=compact(decision["target"]),
               groups_before=compact(before["rps_groups"]), groups_after=compact(after["rps_groups"]),
               isFeatured=before["isFeatured"], umbrella=before["umbrella"],
               full_groups_before=compact(before["full_category"]["groups_all"]),
               full_groups_after=compact(after["full_category"]["groups_all"]),
               featured_or_interest_before=compact(before["featured_or_interest"]["groups_all"]),
               featured_or_interest_after=compact(after["featured_or_interest"]["groups_all"]),
               visibility_before=compact({k: before[k] for k in visibility}),
               visibility_after=compact({k: after[k] for k in visibility}),
               paths_before=" | ".join(old), paths_after=" | ".join(new),
               retire=" | ".join(removed), new_evaluations=" | ".join(added),
               recheck_unchanged_keys=" | ".join(recheck), wd_label=src["label"],
               wd_description=src["description"], P31=compact(src.get("P31", [])), P17=compact(src.get("P17", [])),
               relations=compact({k: src[k] for k in PROPERTIES if k in src and k not in ("P31", "P17")}),
               revision=src["revision"], retrieved=src["retrieved"], source=src["source"],
               source_file=f"sources/{uid[3:]}.json", related=compact(external))
    return row, detail


def documentation(rows, details):
    counts = Counter(r["action"] for r in rows)
    total = lambda field: sum(len(d[field]) for d in details)
    n_before = sum(len(d["before"]["paths"]) for d in details)
    n_after = sum(len(d["after"]["paths"]) for d in details)
    return f"""# 40 карточек · задание разработчику

[Все решения](places.csv) · [Изменения полей](deltas.json) · [Карточки и последствия](impact.json) · [Редакторский разбор](decisions.json)

**Только предложения.** Каталог, данные посетителей и оценки не менялись. В подборке 38 мест из проверки каталога и две дополнительные карточки. Для каждого ID есть основание, предложение и критерий приёмки. Назначение другого ID и перенос посещений не допускаются.

| Решение | Мест | Действие |
|---|---:|---|
| [change](change.csv) | {counts['change']} | Проверить и реализовать только предложенные поля |
| [keep](keep.csv) | {counts['keep']} | Сохранить карточку |
| [hold](hold.csv) | {counts['hold']} | Уточнить факты до изменения |
| [policy](policy.csv) | {counts['policy']} | Согласовать правило классификации с владельцем |

## Проверка последствий

1. Сверить actual и proposed_fields. В deltas.json признаки before_present и proposed_present отличают отсутствие поля от пустого массива. Признак changed=false обозначает подтверждение прежнего значения. Для keep, hold и policy в расчёте сохраняется исходное состояние.
2. Исправлять источник каталога с учётом pin_from_previous и apply_overrides. После пересборки проверить итоговые теги, включая interest_sets, и состав серий serial_parts. Сохранить стабильные ID, алиасы и привязки посещений. Не добавлять теги автоматически по одному P31.
3. Для RPS учтены все применимые группы до фильтра Featured и пользовательских настроек. Всего {n_before} ключей до предложений и {n_after} после. Из них к исключению — {total('removed')}, к новой оценке — {total('added')}. Ещё у {total('recheck')} ключей изменённых карточек путь совпадает, но смысл нужно проверить. Баллы не переносить. После актуализации снимка отдельно проверить импортёр на целевой базе.
4. [Видимость по двум сценариям](visibility.csv) рассчитана без визитов и при включённых базовых группах. all означает, что включены все интересы, no_interests — что они выключены. home перечисляет страны. Сводные карточки серий скрыты до визита. RU или countryOnly исключает карточку из Global. У городов, столиц и аэропортов типа landmark базовой группы нет.

### Полный список и Featured

- **full_category**. В полном списке Catalog.categoryPlaces сначала идут Featured, затем остальные места базовой группы. После предложенных изменений у {sum(bool(d['after']['base']) and not d['after']['isFeatured'] and not d['after']['umbrella'] for d in details)} карточек вне Featured и вне сводных серий есть базовая группа. Они остаются доступны в её полном списке в соответствующей стране даже без интересов.
- **featured_or_interest**. В Place.groups и Place.isShown базовая группа учитывается только при isFeatured=true. В обоих сценариях включённый интерес даёт доступ к своей группе независимо от Featured.

[Калимнос](sources/Q527809.json) и [Имброс](sources/Q658437.json) выходят из regionalCities и появляются в полном списке Landmarks даже при выключенных интересах. В Featured они не попадают. [USS Cairo](sources/Q3545006.json) уже есть в полном списке Landmarks и сохраняет это место. Дополнительно он появится в Museums при включённом интересе.

**[Казбек](sources/Q207680.json)**. Для wd:Q207680 оставить только GE. В region и единственном элементе regions указать Mtskheta-Mtianeti. Проверить появление в Global и Home GE, исключение из Home RU и отсутствие оставшихся привязок к RU. Заново оценить три ключа — /rps_country/GE, /rps_country_interest/GE/landmarks и /rps_country_interest/GE/mountains. Владелец выбрал только страну. Регион предложен по полю regions исходного каталога и связи P131 с [Q203339](sources/Q203339.json) в Wikidata.

## Доказательства

[Структурированные данные Wikidata CC0](evidence.csv) содержат версии и даты получения, [связанные записи](related.csv) помогают различать одноимённые объекты и части серий. Папка sources включает 40 основных записей, 35 связанных и две выписки из [проверки типов](type-check.json). Для выписок доступны только подписи и описание. [Подписи](labels.json) помогают читать QID. Список related не подтверждает тождество. P582 указывает окончание периода, P580 — начало. Отсутствие уточнения не доказывает текущий статус. Древнегреческий полис Q148837 не подтверждает современный город. Ошибки в Wikidata возможны. Доступность места отдельно не подтверждалась.

[Происхождение и правила](provenance.json) · [Контрольные суммы](SHA256SUMS). Все файлы предназначены для внутреннего разбора. В приложение их не включать.
""".encode()


def save(files):
    out = HERE / "report"
    out.mkdir(exist_ok=True)
    files["SHA256SUMS"] = "".join(f"{sha(v)}  {k}\n" for k, v in sorted(files.items())).encode()
    for name, data in files.items():
        path = out / name
        path.parent.mkdir(exist_ok=True, parents=True)
        path.write_bytes(data)
        require(path.read_bytes() == data, name)
    zip_path = out / "catalog40.zip"
    with zipfile.ZipFile(zip_path, "w") as z:
        for name, data in sorted(files.items()):
            z.writestr(zipfile.ZipInfo("catalog40/" + name), data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(zip_path) as z:
        require(z.testzip() is None and len(z.namelist()) == len(files), zip_path)
        for name, data in files.items():
            require(z.read("catalog40/" + name) == data, name)
    print(zip_path)


def main():
    selected, places, countries, order, primary, extra, labels = inputs()
    decisions = load(HERE / "decisions.json")
    require(len(decisions) == 40 and {x["id"] for x in decisions} == set(selected), "decisions coverage")
    decisions.sort(key=lambda d: (ACTIONS.index(d["action"]), int(d["id"][4:])))
    rows, details = [], []
    sources = {uid[3:]: primary[uid[3:]] for uid in selected}
    require(not sources.keys() & extra.keys(), "Conflicting source revisions")
    sources.update(extra)
    for d in decisions:
        row, detail = row_for(d, selected, places, countries, order, primary, extra, labels)
        rows.append(row)
        details.append(detail)
        for qid in d["related"]:
            q = qid.removeprefix("wd:")
            if q not in sources:
                sources[q] = primary[q]
    files = {f"sources/{key}.json": encoded(value) for key, value in sorted(sources.items())}
    files["type-check.json"] = raw(REVIEW / "type-check.json")
    files["labels.json"] = encoded(labels)
    files["places.csv"] = csv_bytes(rows, list(rows[0]))
    visibility = []
    for detail in details:
        for stage in ("before", "after"):
            state = detail[stage]
            for scenario in ("full_category", "featured_or_interest"):
                view = state[scenario]
                visibility.append(dict(id=detail["id"], name=detail["current"]["name"], stage=stage,
                                       scenario=scenario, base=state["base"], isFeatured=state["isFeatured"],
                                       umbrella=state["umbrella"], isCountryOnly=state["isCountryOnly"],
                                       **{k: " | ".join(v) if isinstance(v, list) else v for k, v in view.items()}))
    files["visibility.csv"] = csv_bytes(visibility, list(visibility[0]))
    for action in ACTIONS:
        files[action + ".csv"] = csv_bytes([r for r in rows if r["action"] == action], list(rows[0]))
    evidence_rows = []
    for qid, rec in sorted(sources.items()):
        item = evidence(rec, labels)
        current = places.get("wd:" + qid)
        evidence_rows.append(dict(qid=qid, name=item["label"], description=item["description"],
                                  revision=item["revision"], retrieved=item["retrieved"], source=item["source"],
                                  source_file=f"sources/{qid}.json", catalog=compact(current) if current else "",
                                  referenced_by=" | ".join(d["id"] for d in decisions if
                                      qid in {q.removeprefix("wd:") for q in d["related"]}),
                                  statements=compact({p: item[p] for p in PROPERTIES if p in item})))
    files["evidence.csv"] = csv_bytes(evidence_rows, list(evidence_rows[0]))
    files["related.csv"] = csv_bytes([x for x in evidence_rows if x["qid"] in extra or x["referenced_by"]], list(evidence_rows[0]))
    files["impact.json"] = encoded(details)
    files["deltas.json"] = encoded([dict(id=d["id"], fields=d["delta"]) for d in details if d["delta"]])
    files["decisions.json"] = raw(HERE / "decisions.json")
    files["README.md"] = documentation(rows, details)
    files["provenance.json"] = encoded(dict(
        use="Offline review only. No app import, numeric scores or user data.",
        sources="Local catalog fields and Wikidata CC0 structured data. Decisions are editorial proposals.",
        license="https://creativecommons.org/publicdomain/zero/1.0/",
        field_model="Unlisted optional fields retain their prior values. A null in target removes that field.",
        rules="Place.swift, Catalog.swift, CatalogLookup.swift and Scripts/rps_import.py. Visibility is conditional on the scenario described in README.",
        labels="QID labels are for readability. Claim ranks and qualifiers are preserved in sources.",
        source_sha256=dict(sorted(SOURCES.items())), script_sha256=sha(Path(__file__).read_bytes())))
    for ref in re.findall(r"\]\(([^)]+)\)", files["README.md"].decode()):
        require(ref == "SHA256SUMS" or ref in files, ref)
    save(files)
    print(Counter(x["action"] for x in rows))


if __name__ == "__main__":
    main()
