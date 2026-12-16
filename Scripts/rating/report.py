#!/usr/bin/env python3
"""Builds docs/rating-prototype-report.md (Russian) from ratings.json, breakdown.json, signals.json and the snapshot.

    python3 Scripts/rating/report.py --catalog <catalog.json> --details <details.sqlite> [--out docs/rating-prototype-report.md]
Static commentary (known weaknesses, proposals) is read from Scripts/rating/report_notes.md when it exists.
"""
import argparse
import collections
import copy
import os
import statistics
import sys

import lib

sys.path.insert(0, lib.SCRIPTS)


def md(rows, head):
    out = ["| " + " | ".join(head) + " |", "| " + " | ".join("---" for _ in head) + " |"]
    for r in rows:
        out.append("| " + " | ".join(str(c) for c in r) + " |")
    return "\n".join(out)


def fmt(v, nd=1):
    return "" if v is None else ("%.*f" % (nd, v))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--details", default=lib.DEFAULT_DETAILS)
    ap.add_argument("--out", default=os.path.join(lib.ROOT, "docs", "rating-prototype-report.md"))
    args = ap.parse_args()

    cat = lib.load_json(args.catalog)
    places = sorted(cat["places"], key=lambda p: p["id"])
    byid = {p["id"]: p for p in places}
    details = lib.load_details(args.details)
    R = lib.load_json(os.path.join(lib.RATINGS, "ratings.json"))
    B = lib.load_json(os.path.join(lib.RATINGS, "breakdown.json"))
    S = lib.load_json(lib.SIGNALS_PATH)
    meta, rat, bd = R["meta"], R["places"], B["places"]
    sig = S["signals"]
    N = len(places)
    out = []
    w = out.append

    def cr_for(pid, cc):
        r = rat[pid]
        return r.get("cratings", {}).get(cc, r["crating"])

    def nm(pid):
        p = byid[pid]
        return "%s" % p["name"].replace("|", "/")

    # ---------------------------------------------------------------- header
    w("# Прототип рейтинга (этап 1): отчёт для ревью владельца\n")
    w("Статус: **офлайн-прототип, ничего не применено**. `catalog.json`, `details.sqlite`, `geo.json`, приложение и существующие скрипты не изменены. "
      "Спецификация: `docs/catalog-algorithms-final.md` (разделы 3-5, 7, ревизия 2). Все числа ниже посчитаны скриптами `Scripts/rating/` по снимку входов.\n")
    w("## Снимок входов\n")
    w(md([
        ["catalog.json sha256", "`%s`" % meta["catalogSha256"]],
        ["details.sqlite sha256", "`%s`" % meta["detailsSha256"]],
        ["мест в снимке", N],
        ["дата входных сигналов (Wikidata)", meta["inputsSnapshotDate"]],
        ["версия конфига / референса", "%s / %s (заморожен на том же снимке)" % (meta["configVersion"], meta["referenceVersion"])],
        ["источники", "только Wikidata (CC0, SPARQL) плюс поля catalog/details; просмотры Википедии не используются"],
        ["сигналы собраны полностью", "да" if meta["signalsComplete"] else "**нет (частично)**, см. покрытие"],
        ["overrides.json применён", "да" if meta["overridesApplied"] else "нет (файла нет)"],
    ], ["Параметр", "Значение"]))
    w("")

    # ---------------------------------------------------------------- 1 coverage
    w("## 1. Покрытие данных\n")
    cnt = collections.Counter()
    for p in places:
        s = sig.get(p["id"][3:], {})
        d = details.get(p["id"], {})
        if "sitelinks" in s:
            cnt["sitelinks получены"] += 1
            if s["sitelinks"]["wp"] > 0:
                cnt["статья в Википедии (>=1)"] += 1
            if s["sitelinks"]["wv"]:
                cnt["статья в Wikivoyage (любой язык)"] += 1
            if "en" in s["sitelinks"]["wv"]:
                cnt["статья в Wikivoyage (en)"] += 1
        for k, label in (("P1174", "посетители P1174 (Wikidata)"), ("P3872", "пассажиры P3872"), ("P1082", "население P1082"),
                         ("P2044", "высота над уровнем моря P2044"), ("P2660", "заметность P2660"), ("P2046", "площадь P2046 (Wikidata)"),
                         ("P2048", "высота объекта P2048"), ("P2043", "длина P2043"), ("P4511", "глубина P4511"),
                         ("inceptionYear", "год основания P571 (Wikidata)"), ("designations", "охранный статус P1435"),
                         ("highPointOf", "высшая точка страны P610"), ("summitSet", "Seven Summits / восьмитысячники")):
            if s.get(k):
                cnt[label] += 1
        for k, label in (("annualVisitors", "посетители (details.annualVisitors)"), ("areaSquareKm", "площадь (details)"),
                         ("elevationMeters", "высота (details)"), ("inceptionYear", "год основания (details)"),
                         ("website", "официальный сайт (details)")):
            if d.get(k) is not None:
                cnt[label] += 1
    w("Покрытие по сигналам (из %d мест):\n" % N)
    w(md([[k, v, "%.1f%%" % (100.0 * v / N)] for k, v in sorted(cnt.items())], ["Сигнал", "Мест", "Доля"]))
    pop_eq = sum(1 for p in places if sig.get(p["id"][3:], {}).get("sitelinks", {}).get("wp", -1) == (p.get("pop") or 0))
    w("\nСверка: число статей Википедии из Wikidata совпадает с `pop` каталога у %d из %d мест (расхождения: каталог собран раньше, слияния и удаления sitelinks, исключена abstract.wikipedia).\n" % (pop_eq, N))
    ap_total = meta["airports"]["total"]
    w("**Аэропорты: пассажиры P3872 есть у %d из %d (%.1f%%).** Порог покрытия для `skey` по спецификации 70%%: %s.\n" % (
        meta["airports"]["withPassengers"], ap_total, 100.0 * (meta["airports"]["coverage"] or 0),
        "выполнен" if meta["airports"]["skeyRuleMet"] else "**не выполнен, список аэропортов остаётся по `rating`**"))

    # per type
    fams = collections.defaultdict(list)
    for pid in rat:
        fams[bd[pid]["family"]].append(pid)
    rows = []
    for fam in sorted(fams, key=lambda f: -len(fams[f])):
        ids = fams[fam]
        n = len(ids)
        app = collections.Counter()
        pres = collections.Counter()
        for pid in ids:
            b = bd[pid]
            miss = set(b["missing"])
            sg = set(b["signals"])
            names = set(sg) | miss
            for nme in names:
                app[nme] += 1
                if nme not in miss:
                    pres[nme] += 1
        confs = [bd[pid]["confidence"] for pid in ids]
        fb = sum(1 for pid in ids if rat[pid]["fallback"])
        cov = ", ".join("%s %d%%" % (k, round(100.0 * pres[k] / n)) for k in sorted(app) if app[k] >= 0.5 * n or pres[k] > 0)
        rows.append([fam, n, "%.2f" % statistics.mean(confs), fb, cov])
    w("\nПокрытие по типам (доля мест, где сигнал присутствует; `sl`: R; `wv`: Wikivoyage известен; остальные: сигналы S и T). Сигнал, неприменимый к типу, не показан; «status/summit/highpoint» это флаги, не измерения.\n")
    w(md(rows, ["Тип (family)", "Мест", "Средняя достоверность", "Запасное значение", "Покрытие сигналов"]))
    w("")

    # ---------------------------------------------------------------- 2 orders
    w("## 2. Старый порядок (`pop`) и новый (`rating`)\n")
    w("Старый порядок: `pop` по убыванию, затем имя и id. Новый: `rating` по убыванию, затем `pop`, затем id (спецификация 3.4). "
      "Списки стран (GB, UA, US) упорядочены по `crating` для этой страны (Home scope). Airports: `skey` (пассажиры), затем `rating`. "
      "В списки входят все места (featured и нет). Колонка «Было» это место в этом же списке по `pop`.\n")

    def old_key(p):
        return (-(p.get("pop") or 0), p["name"], p["id"])

    def table(title, plist, newkey, show_skey=False, cc=None):
        old_rank = {p["id"]: i + 1 for i, p in enumerate(sorted(plist, key=old_key))}
        new = sorted(plist, key=newkey)[:30]
        rows = []
        for i, p in enumerate(new, 1):
            pid = p["id"]
            r = rat[pid]
            row = [i, nm(pid), ",".join(p["countryCodes"][:2]), p["subtype"], p.get("pop") or 0]
            if show_skey:
                row.append(r.get("skey", ""))
            row += [fmt(r["rating"]), fmt(cr_for(pid, cc) if cc else r["crating"]), "%.2f" % r["confidence"], old_rank[pid]]
            rows.append(row)
        head = ["Новое", "Место", "Страна", "Subtype", "pop"] + (["skey, тыс."] if show_skey else []) + ["rating", "crating", "conf", "Было"]
        old30 = {p["id"] for p in sorted(plist, key=old_key)[:30]}
        new30 = {p["id"] for p in new}
        w("### %s (мест в списке: %d)\n" % (title, len(plist)))
        w(md(rows, head))
        left = [nm(p["id"]) + " (%d)" % old_rank[p["id"]] for p in sorted(plist, key=old_key)[:30] if p["id"] not in new30]
        w("\nОбщих мест в старом и новом топ-30: %d из 30. Вышли из старого топ-30 (было): %s.\n" % (
            len(old30 & new30), "; ".join(left[:15]) if left else "нет"))

    nk = lambda p: (-rat[p["id"]]["rating"], -(p.get("pop") or 0), p["id"])
    table("Global (все места)", places, nk)
    for cc in ("GB", "UA", "US"):
        lst = [p for p in places if cc in p["countryCodes"]]
        table("%s (Home, по crating)" % cc, lst, lambda p, cc=cc: (-cr_for(p["id"], cc), -(p.get("pop") or 0), p["id"]), cc=cc)
    lists = [
        ("Landmarks (monument, tower, bridge, skyscraper, waterfall, landmark, tourist_attraction)", lambda p: bd[p["id"]]["family"] == "attraction", nk, False),
        ("Historic sites (archaeological_site, castle, temple, mosque, cathedral, basilica, gate)", lambda p: bd[p["id"]]["family"] == "historic", nk, False),
        ("World Heritage (world_heritage)", lambda p: p["subtype"] == "world_heritage", nk, False),
        ("National parks", lambda p: p["subtype"] == "national_park", nk, False),
        ("Airports (skey, затем rating)", lambda p: p["subtype"] == "airport",
         lambda p: (0 if "skey" in rat[p["id"]] else 1, -rat[p["id"]].get("skey", 0), -rat[p["id"]]["rating"], p["id"]), True),
        ("Mountains", lambda p: p["subtype"] == "mountain", nk, False),
        ("Museums", lambda p: p["subtype"] == "museum", nk, False),
        ("Lakes", lambda p: p["subtype"] == "lake", nk, False),
        ("Cities layer (тег regionalCities)", lambda p: "regionalCities" in (p.get("interests") or []), nk, False),
    ]
    for title, f, key, sk in lists:
        table(title, [p for p in places if f(p)], key, show_skey=sk)

    # ---------------------------------------------------------------- 3 pairs
    pairs = lib.load_json(os.path.join(lib.HERE, "pairs.json"))
    w("## 3. Контрольные пары (40)\n")
    w("В спецификации готового списка пар нет (есть примеры в `docs/catalog-algorithms-proposal.md`), поэтому 40 пар составлены здесь (`Scripts/rating/pairs.json`): "
      "известное место должно получить `rating` **строго выше** неизвестного. Часть пар (с пометкой «pop inverts») ломается в старом порядке по `pop`. Ничья считается провалом.\n")
    prow, fails = [], []
    old_ok = 0
    for i, pr in enumerate(pairs, 1):
        hi, lo = pr["hi"], pr["lo"]
        rh, rl = rat[hi], rat[lo]
        ok = rh["rating"] > rl["rating"]
        pok = (byid[hi].get("pop") or 0) > (byid[lo].get("pop") or 0)
        old_ok += pok
        prow.append([i, "%s (%s)" % (nm(hi), byid[hi]["subtype"]), "%s (%s)" % (nm(lo), byid[lo]["subtype"]),
                     "%s / %s" % (fmt(rh["rating"]), fmt(rl["rating"])), "%.2f / %.2f" % (rh["confidence"], rl["confidence"]),
                     "да" if pok else "нет", "PASS" if ok else "**FAIL**"])
        if not ok:
            fails.append((i, pr, hi, lo))
    npass = len(pairs) - len(fails)
    w(md(prow, ["№", "Должно быть выше", "Должно быть ниже", "rating", "conf", "Порядок по pop верен", "Итог"]))
    w("\n**Итог: %d из %d пар пройдено (%.0f%%); по старому порядку `pop` верно %d из %d.**\n" % (
        npass, len(pairs), 100.0 * npass / len(pairs), old_ok, len(pairs)))
    if fails:
        w("### Причины провалов\n")
        for i, pr, hi, lo in fails:
            bh, bl = bd[hi], bd[lo]
            comp = lambda b: ", ".join("%s=%s" % (k, fmt(v, 2) if v is not None else "?") for k, v in b["components"].items())
            reason = []
            if bh["confidence"] < bl["confidence"]:
                reason.append("у «известного» ниже достоверность (%.2f против %.2f), сжатие тянет его вниз" % (bh["confidence"], bl["confidence"]))
            if bh["components"]["R"] is not None and bl["components"]["R"] is not None and bh["components"]["R"] <= bl["components"]["R"]:
                reason.append("известность R не выше (sitelinks: pop %s против %s)" % (byid[hi].get("pop") or 0, byid[lo].get("pop") or 0))
            for k in "TSU":
                if bh["components"][k] is None and bl["components"][k] is not None:
                    reason.append("у «известного» нет компонента %s (нет данных), у второго есть" % k)
                elif bh["components"][k] is not None and bl["components"][k] is not None and bh["components"][k] < bl["components"][k]:
                    reason.append("компонент %s ниже (%.1f против %.1f)" % (k, bh["components"][k], bl["components"][k]))
            if bh["ratingSource"] == "fallback":
                reason.append("у «известного» запасное значение (нет данных)")
            if bl["precedenceTrace"]:
                reason.append("у второго сработали правила: %s" % bl["precedenceTrace"])
            if bh["precedenceTrace"]:
                reason.append("у первого сработали правила: %s" % bh["precedenceTrace"])
            w("- **Пара %d** (%s): %s (R,T,S,U: %s; raw %s; conf %.2f) против %s (%s; raw %s; conf %.2f). Причины: %s." % (
                i, pr["note"], nm(hi), comp(bh), fmt(bh["raw"], 2), bh["confidence"], nm(lo), comp(bl), fmt(bl["raw"], 2),
                bl["confidence"], "; ".join(reason) if reason else "компоненты сравнимы, разницу съедает сжатие и округление"))
        w("")

    # ---------------------------------------------------------------- 4 breakdowns
    w("## 4. Подробная разбивка (примеры)\n")
    examples = [("wd:Q627508", "Hoverla"), ("wd:Q8703", "Gatwick"), ("wd:Q8691", "Heathrow"), ("wd:Q39671", "Stonehenge"),
                ("wd:Q9202", "Statue of Liberty"), ("wd:Q1374", "Matterhorn"), ("wd:Q648902", "Lake Bled"), ("wd:Q131633", "Hallstatt"),
                ("wd:Q1033019", "Hallstatt-Dachstein Salzkammergut (объект ЮНЕСКО)")]
    for pid, label in examples:
        if pid not in rat:
            continue
        p, r, b = byid[pid], rat[pid], bd[pid]
        w("### %s (`%s`)\n" % (label, pid))
        w("subtype `%s`, family `%s`, профиль весов `%s`, страны %s, pop %s. **rating %s, crating %s, confidence %.2f** (cov %s, indep %s, fresh %s, match %s), источник `%s`%s." % (
            p["subtype"], b["family"], b["class"], ",".join(p["countryCodes"]), p.get("pop") or 0, fmt(r["rating"]), fmt(r["crating"]),
            r["confidence"], b["confidenceParts"]["cov"], b["confidenceParts"]["indep"], b["confidenceParts"]["fresh"], b["confidenceParts"]["match"],
            b["ratingSource"], (", skey %s тыс. пассажиров" % r["skey"]) if "skey" in r else ""))
        w("")
        w(md([[k, fmt(b["components"][k], 2) if b["components"][k] is not None else "нет данных", b["weightsUsed"].get(k, "")] for k in "RTSU"],
             ["Компонент", "Значение 0..10", "Вес после перераспределения"]))
        w("\nraw %s; после сжатия по confidence (prior класса %s) %s; потолки/полы/правила: %s. Региональная часть crating: %s. Нет данных по: %s. Язык: распределение статей Википедии по 10 языкам набора Λ: %s из 10, Wikivoyage языков: %s." % (
            fmt(b["raw"], 2), b["priorClass"], fmt(b["shrunk"], 2), b["precedenceTrace"] or "не сработали", b["rg"],
            ", ".join(b["missing"]) or "ничего", b["spread"], b["wvLangs"]))
        w("\nВходные значения: `%s`\n" % b["signals"])

    # ---------------------------------------------------------------- 5 low confidence
    w("## 5. Низкая достоверность\n")
    comp_ids = [pid for pid in rat if not rat[pid]["fallback"]]
    cs = [rat[pid]["confidence"] for pid in comp_ids]
    thr = collections.Counter("<0.3" if c < 0.3 else "0.3-0.5" if c < 0.5 else "0.5-0.7" if c < 0.7 else ">=0.7" for c in cs)
    w("Распределение confidence среди мест с вычисленным рейтингом (%d): %s; запасное значение (confidence 0): %d мест. Среднее %.2f, медиана %.2f.\n" % (
        len(cs), dict(thr), N - len(cs), statistics.mean(cs), statistics.median(cs)))
    flagged = sorted([pid for pid in comp_ids if bd[pid]["raw"] is not None and bd[pid]["raw"] >= 7 and rat[pid]["confidence"] < 0.4],
                     key=lambda x: (rat[x]["confidence"], x))
    w("Список ручной проверки (raw >= 7 и conf < 0.4, вкладка Flagged): **%d мест**%s.\n" % (len(flagged), "" if flagged else ""))
    if flagged:
        w(md([[nm(x), byid[x]["subtype"], byid[x]["countryCodes"][0], fmt(bd[x]["raw"], 1), fmt(rat[x]["rating"]), "%.2f" % rat[x]["confidence"], ", ".join(bd[x]["missing"])]
              for x in flagged[:40]], ["Место", "Subtype", "Страна", "raw", "rating", "conf", "Чего нет"]))
    low = sorted(comp_ids, key=lambda x: (rat[x]["confidence"], -(byid[x].get("pop") or 0), x))[:40]
    w("\n40 мест с самой низкой достоверностью (вычисленный рейтинг):\n")
    w(md([[nm(x), byid[x]["subtype"], byid[x]["countryCodes"][0], byid[x].get("pop") or 0, fmt(rat[x]["rating"]), "%.2f" % rat[x]["confidence"],
           ", ".join(bd[x]["missing"])] for x in low], ["Место", "Subtype", "Страна", "pop", "rating", "conf", "Чего нет"]))
    byfam_low = collections.Counter(bd[x]["family"] for x in comp_ids if rat[x]["confidence"] < 0.4)
    w("\nМест с conf < 0.4 по типам: %s.\n" % dict(byfam_low.most_common()))
    fb = [pid for pid in rat if rat[pid]["fallback"]]
    w("Места с запасным значением (все компоненты неизвестны): %d. Первые 15: %s.\n" % (
        len(fb), "; ".join("%s (pop %s, rating %s)" % (nm(x), byid[x].get("pop") or 0, fmt(rat[x]["rating"])) for x in sorted(fb)[:15])))

    # ---------------------------------------------------------------- 6 distributions
    w("## 6. Распределение rating по типам\n")
    w("Корзины по 1.0 (последняя 9.0-10.0); столбец ≈ доля мест типа (каждый символ `#` около 2%).\n")
    groups = collections.OrderedDict()
    groups["ВСЕ"] = list(rat)
    for fam in sorted(fams, key=lambda f: -len(fams[f])):
        groups[fam] = fams[fam]
    w("```")
    for g, ids in groups.items():
        vals = [rat[x]["rating"] for x in ids]
        bins = [0] * 10
        for v in vals:
            bins[min(9, int(v))] += 1
        w("%s: n=%d mean=%.2f median=%.2f max=%.1f; >=8.0: %d (%.1f%%)" % (g, len(vals), statistics.mean(vals), statistics.median(vals), max(vals),
                                                                       sum(1 for v in vals if v >= 8), 100.0 * sum(1 for v in vals if v >= 8) / len(vals)))
        for i, c in enumerate(bins):
            w("  %d-%d | %-50s %d" % (i, i + 1, "#" * int(round(50.0 * c / len(vals) / 2.0 * 2)) if c else "", c))
    w("```\n")

    # ---------------------------------------------------------------- 7 featured
    w("## 7. Что изменилось бы в featured, если бы вместо score использовался rating (только счёт, ничего не применено)\n")
    try:
        import featured_lib as fl
        base = {p["id"]: p for p in cat["places"]}

        def run(scorefn):
            ps = [copy.deepcopy(p) for p in cat["places"]]
            old = fl.score
            fl.score = scorefn
            try:
                fl.annotate(ps, details)
            finally:
                fl.score = old
            return {p["id"]: p["_feat"] for p in ps}
        cur = {p["id"]: p.get("feat", True) is not False for p in cat["places"]}
        sim_old = run(fl.score)
        sim_new = run(lambda p, det: rat[p["id"]]["rating"])
        agree = sum(1 for k in cur if cur[k] == sim_old[k])
        kept = sum(1 for k in cur if cur[k] and sim_new[k])
        added = [k for k in cur if not cur[k] and sim_new[k]]
        dropped = [k for k in cur if cur[k] and not sim_new[k]]
        w("Для оценки взят тот же селектор, что у `apply_featured.py` (`featured_lib.annotate`: верхние 35%% по стране, ЮНЕСКО, малые страны, минимум 40), score заменён на `rating`. Воспроизведение текущего featured прежним score совпало на %d из %d мест (расхождения: каталог пересобирается, `feat` в снимке мог быть посчитан раньше).\n" % (agree, N))
        w(md([["featured сейчас (в снимке)", sum(cur.values())], ["featured при rating вместо score", sum(sim_new.values())],
              ["остались", kept], ["добавились", len(added)], ["выпали", len(dropped)]], ["Показатель", "Мест"]))
        for title, ids in (("Добавились", added), ("Выпали", dropped)):
            c1 = collections.Counter(byid[x]["subtype"] for x in ids).most_common(8)
            c2 = collections.Counter(byid[x]["countryCodes"][0] for x in ids).most_common(8)
            w("\n%s: по subtype %s; по странам %s." % (title, c1, c2))
        # per kind
        kinds = collections.Counter()
        for k in cur:
            kinds[(byid[k]["kind"], cur[k], sim_new[k])] += 1
        w("\nПо kind (kind, было, стало: мест): %s.\n" % {"%s,%s,%s" % k: v for k, v in sorted(kinds.items())})
    except Exception as e:  # report must still be produced
        w("Симуляция не выполнена: %s\n" % e)

    pvp = os.path.join(lib.RATINGS, "pv", "ratings.json")
    if os.path.exists(pvp):
        P = lib.load_json(pvp)
        pr = P["places"]
        w("## 9a. До и после просмотров Википедии\n")
        w("Просмотры: %s, медиана 12 месячных значений на язык (CC0, bulk dumps). `rating` до: только sitelinks; после: R = 10·(0,6·PVs + 0,4·Q(sitelinks)), `crating` с местными языками. Выход: `Scripts/ratings/pv/`.\n" % (
            P["meta"].get("pageviewsMonths")))
        prow, bp, ap_ = [], 0, 0
        for i, pr_ in enumerate(pairs, 1):
            a, b = rat[pr_["hi"]]["rating"] > rat[pr_["lo"]]["rating"], pr[pr_["hi"]]["rating"] > pr[pr_["lo"]]["rating"]
            bp += a
            ap_ += b
            prow.append([i, nm(pr_["hi"]), nm(pr_["lo"]), "%s / %s" % (fmt(rat[pr_["hi"]]["rating"]), fmt(rat[pr_["lo"]]["rating"])),
                         "%s / %s" % (fmt(pr[pr_["hi"]]["rating"]), fmt(pr[pr_["lo"]]["rating"])), "PASS" if a else "FAIL", "PASS" if b else "FAIL"])
        w(md(prow, ["№", "Выше", "Ниже", "rating до", "rating после", "до", "после"]))
        w("\n**Контрольные пары: до %d из 40, после %d из 40.**\n" % (bp, ap_))
        ex = [("wd:Q627508", "Hoverla"), ("wd:Q8703", "Gatwick"), ("wd:Q8691", "Heathrow"), ("wd:Q131633", "Hallstatt"), ("wd:Q648902", "Lake Bled")]
        w(md([[n, fmt(rat[i]["rating"]), fmt(pr[i]["rating"]), fmt(rat[i]["crating"]), fmt(pr[i]["crating"]), "%.2f" % rat[i]["confidence"], "%.2f" % pr[i]["confidence"]] for i, n in ex],
             ["Место", "rating до", "rating после", "crating до", "crating после", "conf до", "conf после"]))
        top = lambda d: sorted(places, key=lambda p: (-d[p["id"]]["rating"], -(p.get("pop") or 0), p["id"]))[:15]
        w("\nГлобальный топ-15 после просмотров: %s.\n" % "; ".join("%s %s" % (nm(p["id"]), fmt(pr[p["id"]]["rating"])) for p in top(pr)))
        for label, f in (("города и столицы", lambda p: p["subtype"] in ("city", "capital")), ("достопримечательности (Landmarks)", lambda p: bd[p["id"]]["family"] == "attraction"),
                         ("аэропорты", lambda p: p["subtype"] == "airport")):
            ids = [p["id"] for p in places if f(p)]
            w("- %s: средний rating до %.2f, после %.2f; доля >= 8: до %.1f%%, после %.1f%%." % (
                label, statistics.mean(rat[i]["rating"] for i in ids), statistics.mean(pr[i]["rating"] for i in ids),
                100.0 * sum(rat[i]["rating"] >= 8 for i in ids) / len(ids), 100.0 * sum(pr[i]["rating"] >= 8 for i in ids) / len(ids)))
        w("")
    notes = os.path.join(lib.HERE, "report_notes.md")
    if os.path.exists(notes):
        w(open(notes, encoding="utf-8").read())
    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")
    print("wrote", args.out, "lines", len(out))


if __name__ == "__main__":
    main()
