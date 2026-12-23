#!/usr/bin/env python3
"""Appends (or replaces) section 11 "Experiment 2" in docs/rating-prototype-report.md from Scripts/ratings/v2 outputs.
Run after report.py (report.py regenerates the whole file and drops this section)."""
import argparse
import collections
import math
import os
import statistics

import lib
import score_pairs as sp

MARK = "## 11. Эксперимент 2: три рейтинга"


def md(rows, head):
    return "\n".join(["| " + " | ".join(head) + " |", "| " + " | ".join("---" for _ in head) + " |"] +
                     ["| " + " | ".join(str(c) for c in r) + " |" for r in rows])


def spearman(a, b):
    def rk(v):
        idx = sorted(range(len(v)), key=lambda i: v[i])
        out = [0.0] * len(v)
        i = 0
        while i < len(idx):
            j = i
            while j + 1 < len(idx) and v[idx[j + 1]] == v[idx[i]]:
                j += 1
            for k in range(i, j + 1):
                out[idx[k]] = (i + j) / 2.0
            i = j + 1
        return out
    x, y = rk(a), rk(b)
    mx, my = sum(x) / len(x), sum(y) / len(y)
    den = math.sqrt(sum((p - mx) ** 2 for p in x) * sum((q - my) ** 2 for q in y))
    return sum((p - mx) * (q - my) for p, q in zip(x, y)) / den if den else 0.0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default=lib.DEFAULT_CATALOG)
    ap.add_argument("--doc", default=os.path.join(lib.ROOT, "docs", "rating-prototype-report.md"))
    args = ap.parse_args()
    cat = lib.load_catalog(args.catalog)
    places = cat["places"]
    byid = {p["id"]: p for p in places}
    alias = cat.get("aliases", {})
    R = lib.load_json(os.path.join(lib.RATINGS, "v2", "ratings.json"))
    B = lib.load_json(os.path.join(lib.RATINGS, "v2", "breakdown.json"))["places"]
    meta, r = R["meta"], R["places"]
    N = len(places)
    nm = lambda i: byid[i]["name"].replace("|", "/")
    out = [MARK, ""]
    w = out.append
    w("Эксперимент 2 по решению владельца: три значения на место (`globalRating`, `categoryRating`, `countryRating`) и confidence; веса и константы единого рейтинга из разделов 1-10 больше не подгонялись. Код: `Scripts/rating/compute_v2.py`, выход `Scripts/ratings/v2/`, снимок %s (catalog sha256 `%s`), просмотры за %s-%s. Приложение рейтинг не использует.\n" % (
        meta["inputsSnapshotDate"], meta["catalogSha256"], meta["pageviewMonths"][0], meta["pageviewMonths"][-1]))

    # composition
    w("### 11.1. Из чего на самом деле состоит globalRating\n")
    W = meta["weights"]
    comp = {c: [b["components"][c] for b in B.values()] for c in "FTSC"}
    known = {c: sum(1 for v in comp[c] if v is not None) for c in "FTSC"}
    strongF = sum(1 for b in B.values() if b["known"]["F"] == 1.0)
    weakF = sum(1 for b in B.values() if b["known"]["F"] == 0.5)
    ids = sorted(r)
    g = [r[i]["globalRating"] for i in ids]
    rows = []
    desc = {"F": "известность в мире: просмотры Википедии (среднее трёх лучших языков, 60%) и число языковых версий (40%), выпуклое растяжение верха (степень 6)",
            "T": "интерес туристов: посетители P1174 (где есть) и Wikivoyage (английская статья и число языков; только английская цифра 0/1 плюс процентиль числа языков)",
            "S": "значимость и статус с малым весом: ЮНЕСКО 0,8, охрана 0,35-0,6, столица 0,6, возраст не выше 0,7",
            "C": "специфика типа: флаги (Seven Summits, высшая точка страны) и процентиль величины внутри типа (высота, площадь, население)"}
    for c in "FTSC":
        vals = [B[i]["components"][c] if B[i]["components"][c] is not None else B[i]["priorsUsed"].get(c, 0) for i in ids]
        rows.append([c, "%d%%" % round(100 * W[c]), desc[c], "%d (%.0f%%)" % (known[c], 100.0 * known[c] / N), "%.2f" % spearman(vals, g)])
    w(md(rows, ["Компонент", "Вес", "Что внутри", "Мест с данными", "Spearman с globalRating"]))
    w("\nF: сильная оценка (есть просмотры) у %d мест, слабая (только sitelinks, вес доказательности 0,5) у %d. **Реальные данные есть у F (почти везде) и у части T и S; C почти полностью состоит из процентиля величины и редких флагов, T на %.0f%% мест это только Wikivoyage, посетителей мало (Wikidata P1174 и details: около 5%%).** Поэтому globalRating по факту это известность (F, 45%%) плюс слабый сигнал «есть путеводитель» (T), статус и возраст (S), а категорийные величины в нём не доминируют. Недостающий компонент заменяется осторожным prior (25-й процентиль компонента в семействе типов: F %.2f, T %.2f, S %.2f, C %.2f глобально), вес не переносится, нулей и потолков нет; confidence это сумма весов известных компонентов (слабые считаются вдвое).\n" % (
        strongF, weakF, 100.0 * (1 - sum(1 for b in B.values() if "visitors" in b["signals"]) / max(1, known["T"])),
        meta["priors"]["F|*"], meta["priors"]["T|*"], meta["priors"]["S|*"], meta["priors"]["C|*"]))
    w("Версии: первый прогон (v2a, F без растяжения) дал 20 из 40 на черновых парах: процентильная известность плоская (8% мест получали F выше 9), любое известное место набирало 9,8; добавлено растяжение F^6 и степень 2 у числа языков Wikivoyage (v2b, текущее): 27 из 40. Подгонка шла только по парам `tune`.\n")

    # cross-type sanity
    order = sorted(ids, key=lambda i: (-r[i]["globalRating"], -(byid[i].get("pop") or 0), i))
    rank = {i: n + 1 for n, i in enumerate(order)}
    w("### 11.2. Межтиповая проверка\n")
    w("Топ-30 по globalRating:\n")
    w(md([[n + 1, nm(i), byid[i]["subtype"], ",".join(byid[i]["countryCodes"][:2]), r[i]["globalRating"], r[i]["categoryRating"], r[i]["countryRating"], "%.2f" % r[i]["confidence"]]
          for n, i in enumerate(order[:30])], ["#", "Место", "Subtype", "Страна", "global", "category", "country", "conf"]))
    ex = [("wd:Q243", "Eiffel Tower"), ("wd:Q10285", "Colosseum"), ("wd:Q9202", "Statue of Liberty"), ("wd:Q131633", "Hallstatt"),
          ("wd:Q648902", "Lake Bled"), ("wd:Q8691", "Heathrow"), ("wd:Q5513", "Lake Baikal"), ("wd:Q627508", "Hoverla")]
    w("\nГде оказались ключевые места:\n")
    w(md([[n, rank[i], r[i]["globalRating"], r[i]["categoryRating"], r[i]["countryRating"], "%.2f" % r[i]["confidence"],
           B[i]["components"], B[i]["priorsUsed"]] for i, n in ex if i in r], ["Место", "Ранг в мире (из %d)" % N, "global", "category", "country", "conf", "F,T,S,C", "prior вместо"]))

    # pairs
    w("\n### 11.3. Оценочные пары\n")
    pairs = sp.load_pairs()
    res, fails = sp.score(pairs, r)
    rows = [[k, s, "%d из %d (%.0f%%)" % (ok, n, 100.0 * ok / n if n else 0)] for (k, s), (ok, n, miss) in sorted(res.items())]
    w(md(rows, ["kind", "split", "Пройдено"]))
    w("\nHoldout-пар пока нет (владелец и художник пишут настоящие пары; формат в `Scripts/rating/README-pairs.md`). Сейчас в файле 40 **черновых** пар агента (`source=agent-draft`, все cross, все tune): это не эталон, а заготовка для правки. Код оценки не содержит подгонки и не отдаёт holdout-пары. Не проходят: %s.\n" % (
        "; ".join("%s (%s против %s)" % (p["note"], r[p["a"]]["globalRating"], r[p["b"]]["globalRating"]) for p in fails)))
    old = lib.load_json(os.path.join(lib.HERE, "pairs.json"))
    ok_old = sum(1 for p in old if r[p["hi"]]["globalRating"] > r[p["lo"]]["globalRating"])
    w("Старые 40 пар (только справочно): %d из 40 по globalRating.\n" % ok_old)

    # review list
    w("### 11.4. Список ручной проверки: высокий рейтинг при низкой достоверности\n")
    rev = sorted([i for i in ids if r[i]["globalRating"] >= 6.0 and r[i]["confidence"] < 0.8],
                 key=lambda i: (-r[i]["globalRating"], i))
    w("Порог: globalRating >= 6,0 и confidence < 0,8 (у confidence максимум 1,0 при всех четырёх компонентах). Мест: **%d**. Первые 40:\n" % len(rev))
    w(md([[nm(i), byid[i]["subtype"], byid[i]["countryCodes"][0], r[i]["globalRating"], "%.2f" % r[i]["confidence"], ",".join(sorted(B[i]["priorsUsed"])) or "-"]
          for i in rev[:40]], ["Место", "Subtype", "Страна", "global", "conf", "Компоненты по prior"]))

    # must-see
    ms = lib.load_json(os.path.join(lib.HERE, "mustsee_candidates.json"))["items"]
    byc = collections.defaultdict(list)
    for i in ids:
        byc[byid[i]["countryCodes"][0]].append(i)
    crank = {}
    for c, lst in byc.items():
        for n, i in enumerate(sorted(lst, key=lambda i: (-r[i]["globalRating"], i))):
            crank[i] = (n + 1, len(lst))
    present, absent, miss_w, miss_c = [], [], [], []
    for e in ms:
        i = alias.get(e["id"], e["id"])
        if i not in r:
            absent.append(e)
            continue
        present.append(e)
        pw = rank[i] / N
        cn, ct = crank[i]
        if pw > 0.15:
            miss_w.append((e, i, pw))
        if ct >= 7 and cn / ct > 0.15:
            miss_c.append((e, i, cn, ct))
    w("\n### 11.5. Независимый список must-see (валидация)\n")
    w("`Scripts/rating/mustsee_candidates.json`: %d кандидатов из Wikidata (объекты ЮНЕСКО с 45+ языковыми версиями и по пять самых «языковых» туристических достопримечательностей каждой страны), построен без обращения к арт-списку и файлам Art/. Из них в каталоге есть %d, нет в каталоге %d. Среди имеющихся **ниже топ-15%% мира по globalRating: %d**, **ниже топ-15%% своей страны (страны с 7+ местами): %d**.\n" % (
        len(ms), len(present), len(absent), len(miss_w), len(miss_c)))
    w("Ниже топ-15% мира (первые 40 по числу языков):\n")
    w(md([[e["name"].replace("|", "/"), e["iso"], e["source"], e["sitelinks"], r[i]["globalRating"], "%.0f%%" % (100 * pw), "%.2f" % r[i]["confidence"]]
          for e, i, pw in sorted(miss_w, key=lambda t: -t[0]["sitelinks"])[:40]], ["Кандидат", "Страна", "Источник", "Языков", "global", "Позиция в мире", "conf"]))
    w("\nНиже топ-15% своей страны (первые 30):\n")
    w(md([[e["name"].replace("|", "/"), e["iso"], e["sitelinks"], r[i]["globalRating"], "%d из %d" % (cn, ct)]
          for e, i, cn, ct in sorted(miss_c, key=lambda t: -t[0]["sitelinks"])[:30]], ["Кандидат", "Страна", "Языков", "global", "Место в стране"]))
    w("\nНет в каталоге (первые 30 по числу языков): %s.\n" % "; ".join("%s (%s)" % (e["name"], e["iso"]) for e in sorted(absent, key=lambda e: -e["sitelinks"])[:30]))

    w("### 11.6. Выводы и ограничения\n")
    w("- globalRating это в основном известность; T опирается на Wikivoyage, который покрывает города и направления, а не памятники, поэтому города и регионы получают лишний T (Krasnodar, Kherson выше Angkor Wat и Christ the Redeemer). Это ограничение сигнала, а не веса.\n"
      "- Места без статьи Wikivoyage получают prior по T, а не ноль; для памятников prior ниже, чем у городов с длинным путеводителем.\n"
      "- Растяжение F (степень 6) подобрано по распределению и по `tune`-парам; перед использованием нужны настоящие пары владельца и художника с holdout.\n"
      "- Конфликт данных: часть мест каталога дублируется или классифицирована иначе (Byblos, Assur как world_heritage), это влияет на S и C.\n")

    doc = open(args.doc, encoding="utf-8").read()
    if MARK in doc:
        doc = doc[:doc.index(MARK)].rstrip() + "\n\n"
    else:
        doc = doc.rstrip() + "\n\n"
    open(args.doc, "w", encoding="utf-8").write(doc + "\n".join(out) + "\n")
    print("section 11 written;", len(rev), "review,", len(miss_w), "must-see misses worldwide")


if __name__ == "__main__":
    main()
