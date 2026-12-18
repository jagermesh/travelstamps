#!/usr/bin/env python3
"""Phase 1 of the facts job (2026-12-18): collects population and other fun facts for the catalog places from Wikidata (CC0) only. Nothing in the app,
catalog.json or details.sqlite is changed. Resumable and polite: wbgetentities (claims only, 50 ids per request, 1.2 s apart, gzip, Retry-After honoured),
raw responses trimmed to the properties below and cached in Scripts/.cache/facts/ (entities-NNNN.json per batch of 50 ids, labels.json for linked items).
Usage: python3 Scripts/collect_facts.py [--limit N]      then python3 Scripts/facts_report.py (offline) for support/facts-probe.md."""
import gzip
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import build_catalog as bc

API = "https://www.wikidata.org/w/api.php"
CACHE = bc.CACHE / "facts"
PACE = 1.2
BATCH = 50
PROPS = {   # only facts that are fun to a traveller (owner 2026-12-18); dry or administrative fields (time zone, languages, operator, codes) are left out
    "P1082": "population", "P571": "inception", "P576": "dissolved", "P1619": "opened", "P1435": "heritage", "P2046": "area", "P2044": "elevation",
    "P2048": "height", "P2043": "length", "P1101": "floors", "P1174": "visitors", "P84": "architect", "P149": "style", "P112": "founder",
    "P138": "namedAfter", "P1449": "nickname", "P1451": "motto", "P610": "highestPoint", "P2660": "prominence", "P1436": "collectionSize",
    "P31": "instanceOf",   # superlative classes ("tallest building", "oldest ...") are picked from the labels
    "P61": "discoverer", "P793": "significantEvent", "P1344": "participantIn", "P825": "dedicatedTo", "P1056": "products",   # candidates to sample
}
QUAL = ("P585", "P580", "P582", "P642", "P459")
_last = [0.0]


def get(params):
    q = API + "?" + urllib.parse.urlencode(dict(params, format="json", formatversion="2"))
    delay = 5
    for attempt in range(5):
        wait = PACE - (time.time() - _last[0])
        if wait > 0:
            time.sleep(wait)
        _last[0] = time.time()
        req = urllib.request.Request(q, headers={"User-Agent": bc.USER_AGENT, "Accept-Encoding": "gzip"})
        try:
            with urllib.request.urlopen(req, timeout=90) as r:
                body = r.read()
                if r.headers.get("Content-Encoding") == "gzip":
                    body = gzip.decompress(body)
            return json.loads(body)
        except urllib.error.HTTPError as e:
            ra = e.headers.get("Retry-After")
            s = float(ra) if ra and ra.isdigit() else delay
            print(f"  HTTP {e.code}, retry in {min(s, 90):.0f}s", file=sys.stderr)
            time.sleep(min(s, 90)); delay *= 2
        except Exception as e:
            print(f"  {type(e).__name__}: {e}, retry in {delay}s", file=sys.stderr)
            time.sleep(delay); delay *= 2
    raise RuntimeError("request failed after retries")


def value(dv):
    t, v = dv["type"], dv["value"]
    if t == "quantity":
        return {"a": float(v["amount"]), "u": v["unit"].rsplit("/", 1)[-1] if v["unit"] != "1" else None}
    if t == "time":
        return {"t": v["time"], "p": v["precision"], "c": v["calendarmodel"].rsplit("/", 1)[-1]}
    if t == "wikibase-entityid":
        return {"q": v["id"]}
    if t == "monolingualtext":
        return {"s": v["text"], "l": v["language"]}
    if t == "string":
        return {"s": v}
    return None


def trim(entity):
    out = {}
    for pid, name in PROPS.items():
        stmts = []
        for c in entity.get("claims", {}).get(pid, []):
            ms = c.get("mainsnak", {})
            if ms.get("snaktype") != "value" or c.get("rank") == "deprecated":
                continue
            v = value(ms["datavalue"])
            if v is None:
                continue
            st = {"v": v, "r": c.get("rank", "normal")[0]}
            qs = {}
            for qp in QUAL:
                for q in c.get("qualifiers", {}).get(qp, []):
                    if q.get("snaktype") == "value":
                        qv = value(q["datavalue"])
                        if qv:
                            qs.setdefault(qp, []).append(qv)
            if qs:
                st["q"] = qs
            stmts.append(st)
        if stmts:
            out[name] = stmts
    return out


def main(limit=None):
    CACHE.mkdir(parents=True, exist_ok=True)
    ids = sorted((p["id"][3:] for p in json.load(open(bc.ROOT / "Roampass/Resources/catalog.json"))["places"] if p["id"].startswith("wd:")), key=lambda q: int(q[1:]))
    batches = [ids[k:k + BATCH] for k in range(0, len(ids), BATCH)]
    if limit:
        batches = batches[:limit]
    n_req, t0 = 0, time.time()
    for bi, chunk in enumerate(batches):
        path = CACHE / f"entities-{bi:04d}.json"
        if path.exists() and json.load(open(path)).get("ids") == chunk:
            continue
        data = get({"action": "wbgetentities", "ids": "|".join(chunk), "props": "claims"})
        n_req += 1
        ents = data.get("entities", {})
        if isinstance(ents, list):
            ents = {e["id"]: e for e in ents}
        res = {q: trim(ents[q]) for q in chunk if q in ents and "missing" not in ents[q]}
        json.dump({"ids": chunk, "places": res}, open(path, "w"), ensure_ascii=False)
        if bi % 20 == 0:
            print(f"  batch {bi + 1}/{len(batches)} ({time.time() - t0:.0f}s)", file=sys.stderr)
    linked = set()
    for bi in range(len(batches)):
        for pl in json.load(open(CACHE / f"entities-{bi:04d}.json"))["places"].values():
            for stmts in pl.values():
                for s in stmts:
                    for v in [s["v"]] + [x for xs in s.get("q", {}).values() for x in xs]:
                        if "q" in v:
                            linked.add(v["q"])
                        if v.get("u"):
                            linked.add(v["u"])
    lp = CACHE / "labels.json"
    labels = json.load(open(lp)) if lp.exists() else {}
    todo = sorted((q for q in linked if q not in labels), key=lambda q: int(q[1:]))
    for k in range(0, len(todo), 50):
        chunk = todo[k:k + 50]
        data = get({"action": "wbgetentities", "ids": "|".join(chunk), "props": "labels", "languages": "en"})
        n_req += 1
        ents = data.get("entities", {})
        if isinstance(ents, list):
            ents = {e["id"]: e for e in ents}
        for q in chunk:
            labels[q] = ((ents.get(q, {}).get("labels", {}) or {}).get("en", {}) or {}).get("value")
        json.dump(labels, open(lp, "w"), ensure_ascii=False)
    print(f"requests this run: {n_req}; places {len(ids)}; linked items {len(linked)}; {time.time() - t0:.0f}s", file=sys.stderr)


if __name__ == "__main__":
    main(int(sys.argv[sys.argv.index("--limit") + 1]) if "--limit" in sys.argv else None)
